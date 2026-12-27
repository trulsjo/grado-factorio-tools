<#
.SYNOPSIS
    A hook for agent sessions: refuses a soft or mixed `git reset` onto a commit HEAD does not
    descend from, which leaves the working tree at HEAD's files under another line's history. Exit 2
    refuses the command before it runs and says to rebase first; exit 0 lets it run, judged and
    passed, holding no such reset, or said on stdout to be NOT checked.

.DESCRIPTION
    WHY (grado-factorio-tools#482). On PR #477's branch a session folded a commit by
    `git reset -q --soft origin/main; git reset -q`, where origin/main had moved on since the branch
    began. HEAD and the index went to origin/main and the files stayed the branch's, so the next
    commit of a whole file undid what main had gained in it, and five files main had changed stood
    as unstaged reverts. Every staged check passed, and only a read of the diff before the push
    found it. Truls ruled at #482's triage, 2026-12-20, that the reset is refused where it starts.

    HOW A CONSUMER WIRES IT. In its tracked .claude/settings.json, a PreToolUse hook on the two
    shell tools, matcher `Bash|PowerShell`, whose command is the first example below (ADR 0004).
    This repository wires it from scripts/ in its own. The session hands the hook the tool call as
    JSON on stdin: this reads `tool_name`, `tool_input.command` and `cwd`. The `case` starts this
    script only when that JSON names `reset`, since starting PowerShell takes a second and the hook
    runs before every shell command. Where the script is not there, as in a clone whose submodule
    was never fetched, the wired command lets the shell command run and prints JSON that names the
    missing path and tells the agent it was not checked, as refuse-git-discard.ps1's wiring does;
    -SelfTest runs both branches of the wiring.

    WHAT IT REFUSES. `git reset --soft <rev>`, and a mixed reset, `git reset <rev>` or
    `git reset --mixed <rev>`, with other options beside them or not, as `-q`, where <rev> names a
    commit that is not an ancestor of HEAD (`git merge-base --is-ancestor <rev> HEAD` exits 1) in
    the repository the command runs in. One that HEAD is behind, as origin/main from a main not yet
    pulled, is refused too.

    WHAT IT LETS THROUGH, in silence. A reset onto an ancestor of HEAD, as
    `git reset --soft HEAD~2`, or onto HEAD; one onto any commit whose files the tracked files
    already are, and for `--soft` whose files the index already holds too (`git diff --quiet <rev>`
    and `git diff --cached --quiet <rev>`), as `git reset --soft ORIG_HEAD` undoing a fold, which
    leaves nothing to undo the target's work; `git reset` with no commit; one with paths, as
    `git reset -- <path>`, `git reset <rev> -- <path>` or `git reset <path>`, or with `-p` or
    `--pathspec-from-file`, which moves no HEAD; `--hard`, `--merge` and `--keep`, which move the
    tree with HEAD and are refuse-git-discard.ps1's on a dirty tree; and every other command.

    WHERE IT READS THE REPOSITORY, and how it finds a git call in a command, is
    refuse-git-discard.ps1's, from the one reading both load, hook-matcher.ps1's Get-GitCallVerdict:
    the call's `cwd`, moved by a `cd` and its kin earlier in the command and by `git -C`, with a
    call that may run in either of two places judged in each. That script's header says the whole of
    it. One thing is read here that is not there: under the Bash tool an unquoted `@{...}` or
    `^{...}` is part of its word, so `HEAD@{1}`, `@{u}` and `main^{commit}` are read as the commits
    they name.

    IT FAILS OPEN, LOUDLY. Where it cannot tell, it lets the command run and prints, on stdout, JSON
    whose additionalContext tells the agent the command was NOT checked: a target git cannot resolve
    to a commit, as one through a variable or a substitution, which is not expanded; a reset where
    git can read no HEAD, as outside a repository; a reset onto a commit HEAD does not descend from
    where git cannot compare the files with it, as on an index it cannot read; a git call that names
    its repository with `--git-dir` or `--work-tree`; a move it does not follow before the reset; a
    command whose quotes it cannot pair; a call that holds no command; and any call where
    hook-matcher.ps1, beside it, cannot be loaded.

    WHAT IT CANNOT SEE. A person's own command, and CI. Any other way a tree comes to sit on another
    line than HEAD, as `git checkout <older commit> -- .`, `git checkout -B`, `git branch -f` or
    `git update-ref`. What an earlier part of the same command changes: HEAD, the target, the
    tracked files and the index are read before any of it runs, so
    `git fetch && git reset --soft origin/main` is judged by origin/main as it stood,
    `git rebase origin/main && git reset --soft origin/main`, on a HEAD that does not descend from
    origin/main, is refused where the files or the index as they stood differ from origin/main's,
    and passes where they are already origin/main's, and
    `git restore --source HEAD --staged --worktree . && git reset --soft main` on files and an index
    already main's passes, though the reset then runs on HEAD's. An option cut short, which git
    takes for the whole: `--har`, read as none of `--hard`, `--merge` and `--keep`, so refused as
    mixed, and `--pat`, read as no `--patch`, so `git reset --pat main` is refused. A git call this
    does not see as one, which passes in silence: `command git …` and `env git …`, and one whose git
    option before the subcommand takes a word apart, as `git --namespace x reset --soft main`, where
    `x` is read as the subcommand. In a shallow clone, an ancestor past the cut, which reads as
    none. A command whose JSON does not hold `reset` whole, as `git re''set --soft main`, which bash
    runs as `git reset`: the wired `case` does not start this script for it, as each hook wired by
    ADR 0004's form reads the raw text so. And what refuse-git-discard.ps1's header lists of the
    shared reading: an alias, a variable, a function or a script that runs git, some of the shell's
    keywords, and both shells' quoting, read roughly.

.PARAMETER SelfTest
    Build a scratch repository whose branch began before main's last commit, and prove, each under
    the Bash tool and the PowerShell tool: the sequence of #482 and each refused form refused; each
    let-through form let through; a target that does not resolve, and the other cases above, NOT
    checked; `git -C` and a `cd` judged where they point. Then run as the script: the refusal's
    words, the NOT-checked JSON, a move whose name holds a zero-width space read as none under each
    tool, and a copy with no hook-matcher.ps1 beside it. Then the first example's command, and the
    command -Settings wires, through sh. Needs git, and sh: the one on the path, or the one Git for
    Windows ships. Exit 0 means every case held.

.PARAMETER Settings
    With -SelfTest: the .claude/settings.json whose PreToolUse command naming this script the wired
    cases run, with that file's repository as the project, and whose matchers must start it for both
    shell tools. Defaults to this repository's own. A consumer runs it on its own file to know its
    wiring still reaches the hook.

.EXAMPLE
    The wired command: the PreToolUse hook a consumer puts in its .claude/settings.json, as HOW A
    CONSUMER WIRES IT says. The script takes no option.

        i=$(cat); case $i in *reset*) h="$CLAUDE_PROJECT_DIR/vendor/grado-factorio-tools/scripts/refuse-non-ancestor-reset.ps1"; if [ -f "$h" ]; then printf '%s' "$i" | pwsh -NoProfile -File "$h"; else m='refuse-non-ancestor-reset: vendor/grado-factorio-tools/scripts/refuse-non-ancestor-reset.ps1 was not found, so this command was NOT checked by the reset hook. git submodule update --init fetches the script.'; printf '{"systemMessage":"%s","hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"%s"}}' "$m" "$m"; fi;; esac

.EXAMPLE
    To check it, on a branch that began before origin/main's tip. The first is refused with exit 2,
    the second passes with exit 0:

        '{"cwd":".","tool_input":{"command":"git reset --soft origin/main"}}' | pwsh -NoProfile -File scripts/refuse-non-ancestor-reset.ps1; $LASTEXITCODE
        '{"cwd":".","tool_input":{"command":"git reset --soft HEAD~1"}}' | pwsh -NoProfile -File scripts/refuse-non-ancestor-reset.ps1; $LASTEXITCODE
#>

#Requires -Version 7
[CmdletBinding()]
param(
    [switch] $SelfTest,
    [string] $Settings
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
# Loaded in a try, so that a missing or broken file is said as NOT checked below, not lost in a
# bare error exit.
$loadError = $null
try { . "$PSScriptRoot/hook-matcher.ps1" } catch { $loadError = $_.Exception.Message }

# Where a `git reset` with the arguments $Words moves HEAD alone, the tree left as it is, as
# @{ Target; Soft }; nothing for one that names no commit or may name one with paths, one that takes
# paths by an option, and one whose mode moves the tree too.
function Get-ResetTarget {
    param([string[]] $Words)
    $operands = [Collections.Generic.List[string]]::new()
    $mode = '--mixed'
    $optionsEnded = $false
    foreach ($w in $Words) {
        if ($optionsEnded) { return }
        if ($w -ceq '--') { $optionsEnded = $true }
        elseif ($w -ceq '--patch' -or $w -cmatch '^-[a-zA-Z]*p' -or $w -clike '--pathspec-from-file*') { return }
        elseif ($w -cin '--soft', '--mixed', '--hard', '--merge', '--keep') { $mode = $w }
        elseif ($w -notlike '-?*') { $operands.Add($w) }
    }
    if ($operands.Count -ne 1 -or $mode -cin '--hard', '--merge', '--keep') { return }
    @{ Target = $operands[0]; Soft = $mode -ceq '--soft' }
}

# What to do with $Command run from $Cwd, as hook-matcher.ps1's Get-GitCallVerdict answers:
# @{ Refuse = <reason> }, @{ Unchecked = <why> }, or $null.
function Get-ResetRefusal {
    param([AllowEmptyString()] [string] $Command, [string] $Cwd, [switch] $GitBash)
    Get-GitCallVerdict -Command $Command -Cwd $Cwd -GitBash:$GitBash -RefBraces -Risk {
        param($Git)
        if ($Git.Subcommand -ceq 'reset') { Get-ResetTarget $Git.Uncommented }
    } -Judge {
        param([string] $At, [hashtable] $Reset, [hashtable] $Git)
        $target = $Reset.Target
        $head = git -C $At rev-parse --verify --quiet 'HEAD^{commit}' 2>$null
        if ($LASTEXITCODE) { return @{ Unchecked = "git could not read a commit at HEAD in $At for ``$($Git.Call)``." } }
        $onto = git -C $At rev-parse --verify --quiet "$target^{commit}" 2>$null
        if ($LASTEXITCODE) {
            # No commit, so git reads the word as a path, which a mixed reset takes and moves no
            # HEAD: a file there, or one the index still names.
            if (-not $Reset.Soft) {
                if (Test-Path -LiteralPath ([IO.Path]::Combine($At, $target))) { return }
                $null = git -C $At ls-files --error-unmatch -- $target 2>$null
                if (-not $LASTEXITCODE) { return }
            }
            return @{ Unchecked = "git could not resolve ``$target`` to a commit in $At for ``$($Git.Call)``." }
        }
        git -C $At merge-base --is-ancestor $onto $head 2>$null
        $ancestry = $LASTEXITCODE
        if ($ancestry -eq 1) {
            # Where the tracked files, and for --soft the index too, are already the target's, as
            # in the undoing of a fold with ORIG_HEAD, the reset leaves nothing to undo the target's
            # work (PR #610's review, finding I). git diff --quiet exits 1 on a difference, and
            # above 1 where it could not compare, as on an index it cannot read: that is said as
            # NOT checked, not taken for a difference (PR #610's review, turn 2, Codex 7).
            $compares = @('diff') + @(if ($Reset.Soft) { 'diff --cached' })
            foreach ($c in $compares) {
                git -C $At @($c -split ' ') --quiet $onto -- 2>$null
                if ($LASTEXITCODE -gt 1) { return @{ Unchecked = "git could not compare the files in $At with ``$target``'s (``git $c`` exited $LASTEXITCODE) for ``$($Git.Call)``." } }
                if ($LASTEXITCODE) { break }
            }
            if (-not $LASTEXITCODE) { return }
            @{ Refuse = "``$($Git.Call)`` in $At would move HEAD from $head onto $onto, ``$target``, which HEAD does not descend from. The working tree would stay at HEAD's files under the target's history, so a commit made from it undoes what the target gained." }
        }
        elseif ($ancestry) { @{ Unchecked = "git could not say in $At whether HEAD descends from ``$target`` for ``$($Git.Call)``." } }
    }
}

# The JSON that tells the agent a command was let through unchecked, and why.
function Format-Unchecked {
    param([string] $Why)
    $text = "refuse-non-ancestor-reset: $Why, so this command was NOT checked for a reset onto a commit HEAD does not descend from."
    @{ systemMessage = $text; hookSpecificOutput = @{ hookEventName = 'PreToolUse'; additionalContext = $text } } | ConvertTo-Json -Compress
}

if ($SelfTest) {
    # Said first, not lost in the error of the first case that calls into it.
    if ($loadError) { Write-Host "FAILED - self-test: hook-matcher.ps1, beside this script, could not be loaded ($loadError)."; exit 1 }
    $temp = Join-Path ([IO.Path]::GetTempPath()) "refuse-non-ancestor-reset-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    $repo = Join-Path $temp 'repo'; $outside = Join-Path $temp 'outside'
    New-Item -ItemType Directory -Path $repo, $outside | Out-Null
    $script:failures = 0; $script:n = 0
    $check = {
        param([string] $Name, [bool] $Ok, [string] $Said)
        $script:n++
        Write-Host ("self-test {0}: {1} -- {2}" -f $script:n, $Name, $(if ($Ok) { 'ok' } else { 'FAILED' }))
        if (-not $Ok) { $script:failures++; if ($Said) { Write-Host "    $Said" } }
    }
    $verdict = { param($r) if (-not $r) { 'through' } elseif ($r.ContainsKey('Refuse')) { 'refused' } else { 'unchecked' } }
    # $Command from $Cwd, which must get $Want under each tool, with $Holds in its reason.
    $both = {
        param([string] $Name, [string] $Command, [string] $Cwd, [string] $Want, [string] $Holds = '')
        $got = foreach ($bash in $true, $false) {
            $r = Get-ResetRefusal $Command $Cwd -GitBash:$bash
            $said = if ($r) { "$($r['Refuse'])$($r['Unchecked'])" } else { '' }
            @{ Ok = (& $verdict $r) -ceq $Want -and $said.Contains($Holds); Said = "$($bash ? 'Bash' : 'PowerShell'): $(& $verdict $r) $said" }
        }
        & $check "${Name}: $Want, under each tool" (-not @($got | Where-Object { -not $_.Ok })) (($got | ForEach-Object { $_.Said }) -join ' | ')
    }
    # The fixtures' git, and each process it starts, reads no config of the machine's, as a
    # core.hooksPath would run its hooks on each commit here.
    $globalWas = $env:GIT_CONFIG_GLOBAL
    $projectWas = $env:CLAUDE_PROJECT_DIR
    $pathWas = $env:PATH
    try {
        $env:GIT_CONFIG_GLOBAL = Join-Path $temp 'global.gitconfig'
        Set-Content -LiteralPath $env:GIT_CONFIG_GLOBAL -Value "[user]`n`tname = self-test`n`temail = self-test@example.invalid"
        $write = { param([string] $Name, [string] $Text) Set-Content -LiteralPath (Join-Path $repo $Name) -Value $Text }
        git -C $repo init --quiet --initial-branch=main
        if ($LASTEXITCODE) { throw 'git init failed; the self-test needs git.' }
        & $write 'doc.md' 'one'; & $write 'other.md' 'one'
        git -C $repo add -A; git -C $repo commit --quiet -m one
        # The branch, two commits on; then main, one commit on, which the branch lacks.
        git -C $repo switch --quiet -c work
        foreach ($t in 'two', 'three') { & $write 'doc.md' $t; git -C $repo commit --quiet -am $t }
        git -C $repo switch --quiet main
        & $write 'other.md' 'main'; git -C $repo commit --quiet -am main
        git -C $repo switch --quiet work
        git -C $repo branch --quiet --set-upstream-to=main work
        $head = git -C $repo rev-parse HEAD
        $main = git -C $repo rev-parse main

        & $both 'the sequence of #482, a soft reset onto main and a mixed one after it' 'git reset -q --soft main; git reset -q' $repo 'refused' 'git reset -q --soft main'
        foreach ($c in 'git reset --soft main', 'git reset main', 'git reset --mixed main', 'git reset -q main', 'git reset main -q',
            "git reset --soft $main", 'git reset --soft main --', 'git reset --hard --soft main', "git reset '@{u}'",
            'git status && git reset main', 'git reset main # fold', 'git reset --soft main 2>/dev/null',
            'git 2>/dev/null reset --soft main', 'git 2> /dev/null reset --soft main', 'git -C . 2>/dev/null reset main',
            'git -C 2>/dev/null . reset --soft main', 'git -c 2> /dev/null core.quotepath=off reset main') {
            & $both "``$c``" $c $repo 'refused'
        }
        foreach ($c in 'git reset --soft HEAD~1', 'git reset HEAD~2', 'git reset --mixed HEAD~1', 'git reset --soft HEAD', 'git reset HEAD', "git reset $head",
            'git reset', 'git reset -q', 'git reset # main', 'git reset -- doc.md', 'git reset main -- doc.md', 'git reset main doc.md', 'git reset doc.md', 'git reset -p main', 'git reset -qp main', 'git reset --patch main', 'git reset -- main',
            'git reset --pathspec-from-file=list main', 'git reset --hard main', 'git reset --merge main', 'git reset --keep main', 'git reset --soft --hard main',
            'git log main', 'echo git reset main', "git '2>x' reset --soft main", 'git commit -m "git reset --soft main"') {
            & $both "``$c``" $c $repo 'through'
        }
        # A file gone from the tree and still in the index is a path git takes.
        Remove-Item -LiteralPath (Join-Path $repo 'other.md')
        & $both '`git reset other.md`, a file deleted and not staged so' 'git reset other.md' $repo 'through'
        git -C $repo restore other.md
        # A target HEAD is behind is no ancestor of it.
        git -C $repo switch --quiet --detach 'main~1'
        & $both 'a reset forward, onto a commit that descends from HEAD' 'git reset main' $repo 'refused'
        git -C $repo switch --quiet work
        # A fold undone: after `git reset --soft HEAD~1` the files and the index are ORIG_HEAD's.
        git -C $repo reset --quiet --soft 'HEAD~1'
        & $both 'a fold undone, `git reset --soft ORIG_HEAD`, the files and the index ORIG_HEAD''s' 'git reset --soft ORIG_HEAD' $repo 'through'
        & $both 'a fold undone by a mixed reset, `git reset ORIG_HEAD`' 'git reset ORIG_HEAD' $repo 'through'
        & $both 'a reset onto main, whose files the tree is not, after the fold' 'git reset --soft main' $repo 'refused'
        # The index moved back to HEAD~1, the files still the fold's top's, named by its commit, as
        # this reset moved ORIG_HEAD: a soft reset keeps that index under the top, and is refused; a
        # mixed one resets it, and passes.
        git -C $repo reset --quiet
        & $both 'a soft reset onto the fold''s top, whose files the tree is and the index is not' "git reset --soft $head" $repo 'refused'
        & $both 'a mixed reset onto the fold''s top, whose files the tree is and the index is not' "git reset $head" $repo 'through'
        # A tracked file changed: the tree is the top's no more.
        & $write 'doc.md' 'changed'
        & $both 'a mixed reset onto the fold''s top, a tracked file changed since' "git reset $head" $repo 'refused'
        git -C $repo reset --quiet --hard $head
        # An index git cannot read: the compare fails, which is no difference; its bytes put back.
        $index = Join-Path $repo '.git/index'; $kept = [IO.File]::ReadAllBytes($index)
        [IO.File]::WriteAllText($index, 'not an index')
        & $both 'a reset onto main where git cannot read the index' 'git reset --soft main' $repo 'unchecked' 'git could not compare the files'
        & $both 'a mixed reset onto main where git cannot read the index' 'git reset main' $repo 'unchecked' 'git could not compare the files'
        [IO.File]::WriteAllBytes($index, $kept)

        foreach ($c in 'git reset --soft nowhere', 'git reset $base', 'git reset --soft "$(git merge-base HEAD main)"', 'git reset --soft doc.md') {
            & $both "``$c``, a target that does not resolve" $c $repo 'unchecked' 'git could not resolve'
        }
        & $both 'a reset outside any repository' 'git reset --soft main' $outside 'unchecked' 'git could not read a commit at HEAD'
        & $both 'a call naming --git-dir' "git --git-dir=$repo/.git reset --soft main" $repo 'unchecked' 'names its repository'
        & $both 'an unpaired quote around a git call' 'git reset "main' $repo 'unchecked' 'its quotes could not be paired'
        & $both 'a call that holds no command' ' ' $repo 'unchecked' 'held no command'
        & $both 'a reset after a move this does not follow' 'cd -; git reset main' $repo 'unchecked' 'moves where this does not follow'
        # A call that cannot be checked does not end the reading: one after it is judged.
        & $both 'a reset onto main after one whose target does not resolve' 'git reset --soft nowhere || git reset --soft main' $repo 'refused' 'git reset --soft main'
        & $both 'a reset onto main after a call naming --git-dir' "git --git-dir=$repo/.git status; git reset --soft main" $repo 'refused' 'git reset --soft main'
        & $both 'a reset onto an ancestor after one whose target does not resolve' 'git reset --soft nowhere; git reset --soft HEAD~1' $repo 'unchecked' 'git could not resolve'

        & $both '`git -C` into the repository, from outside it' "git -C `"$repo`" reset --soft main" $outside 'refused' $repo
        & $both '`git -C` out of the repository' "git -C `"$outside`" reset --soft main" $repo 'unchecked' $outside
        & $both 'a `cd` into the repository' "cd `"$repo`" && git reset --soft main" $outside 'refused' $repo
        & $both 'a `cd` out of the repository' "cd `"$outside`" && git reset --soft main" $repo 'unchecked' $outside
        & $both 'a `cd` that may not run, the reset judged where the session stood too, and the move named' "false && cd `"$outside`"; git reset --soft main" $repo 'refused' 'may not run'

        # Unquoted braces: bash's alone, pwsh reads them otherwise.
        $reflog = Get-ResetRefusal 'git reset --soft @{u}' $repo -GitBash
        $past = Get-ResetRefusal 'git reset --soft HEAD@{0}' $repo -GitBash
        # Split at the `^{`, main~1^ would be judged, or main^ here, which the branch descends from.
        $peeled = foreach ($c in 'git reset --soft main^{commit}', 'git reset main^{}') { & $verdict (Get-ResetRefusal $c $repo -GitBash) }
        & $check 'an unquoted `main^{commit}` and `main^{}` are refused under the Bash tool, as main is' ("$peeled" -ceq 'refused refused') "$peeled"
        & $check 'an unquoted `@{u}`, main here, is refused under the Bash tool, and `HEAD@{0}` let through' ((& $verdict $reflog) -ceq 'refused' -and (& $verdict $past) -ceq 'through') "@{u}: $(& $verdict $reflog) | HEAD@{0}: $(& $verdict $past)"

        $call = { param([string] $Command, [string] $Tool = 'Bash') @{ tool_name = $Tool; cwd = $repo; tool_input = @{ command = $Command } } | ConvertTo-Json -Compress }
        $run = { param([string] $Json, [string] $Script = $PSCommandPath) $text = $Json | pwsh -NoProfile -File $Script 2>&1 | Out-String; @{ Code = $LASTEXITCODE; Text = $text } }
        # One line, so a path or a sentence is looked for whole.
        $told = { param($Got) try { $j = $Got.Text | ConvertFrom-Json; if ($j.hookSpecificOutput.hookEventName -ceq 'PreToolUse' -and $j.systemMessage -ceq $j.hookSpecificOutput.additionalContext) { [string] $j.systemMessage } } catch { '' } }
        $refused = & $run (& $call 'git reset --soft main')
        & $check 'run as the script, the refusal exits 2 and names the target and HEAD by commit, why, and a rebase onto origin/main first' ($refused.Code -eq 2 -and
            $refused.Text.Contains("from $head onto $main") -and $refused.Text.Contains('undoes what the target gained') -and $refused.Text.Contains('git rebase origin/main')) "$($refused.Code) $($refused.Text)"
        $open = & $run (& $call 'git reset --soft nowhere' 'PowerShell')
        & $check 'run as the script, a target that does not resolve exits 0 and tells the agent it was NOT checked, naming it' ($open.Code -eq 0 -and "$(& $told $open)" -match 'could not resolve `nowhere`.*NOT checked') "$($open.Code) $($open.Text)"
        $silent = & $run (& $call 'git reset --soft HEAD~1')
        $broken = & $run 'not json'
        & $check 'run as the script, a reset onto an ancestor exits 0 in silence, and a call that cannot be read exits 0 and is said NOT checked' ($silent.Code -eq 0 -and -not $silent.Text.Trim() -and $broken.Code -eq 0 -and "$(& $told $broken)" -match 'NOT checked') "$($silent.Code) $($silent.Text) | $($broken.Code) $($broken.Text)"
        # Neither shell has a command so named, so the reset runs where the shell stood (#596); a
        # real `cd` beside it leaves the repository, and the reset is NOT checked there.
        $wrong = @(foreach ($tool in 'Bash', 'PowerShell') {
                foreach ($case in @("c$([char] 0x200B)d", 'refused'), @('cd', 'unchecked')) {
                    $r = & $run (& $call "$($case[0]) '$outside'; git reset --soft main" $tool)
                    $got = if ($r.Code -eq 2) { 'refused' } elseif ($r.Code -eq 0 -and "$(& $told $r)" -match 'NOT checked') { 'unchecked' } else { "exit $($r.Code) $($r.Text)" }
                    if ($got -cne $case[1]) { "$tool, $($case[1]) expected: $got" }
                }
            })
        & $check 'run as the script, `c<U+200B>d <outside>; git reset --soft main` is refused under each tool, and with `cd` NOT checked' ($wrong.Count -eq 0) ($wrong -join '; ')
        $lone = Join-Path $outside (Split-Path $PSCommandPath -Leaf)
        Copy-Item -LiteralPath $PSCommandPath -Destination $lone
        $alone = & $run (& $call 'git reset --soft main') $lone
        & $check 'a copy with no hook-matcher.ps1 beside it exits 0 and says the call was NOT checked, naming that file' ($alone.Code -eq 0 -and "$(& $told $alone)" -match '(?s)hook-matcher\.ps1.*NOT checked') "$($alone.Code) $($alone.Text)"

        # The wiring: the first example's command, and the settings file's.
        $form = [regex]::Match((Get-Content -LiteralPath $PSCommandPath -Raw), 'i=\$\(cat\).*?esac').Value
        $sh = (Get-Command sh -ErrorAction SilentlyContinue)?.Source ?? (Join-Path (git --exec-path) '../../../usr/bin/sh.exe')
        # The wired line runs `cat`, beside Git for Windows' sh, which a PATH without it lacks.
        $env:PATH = "$(Split-Path $sh)$([IO.Path]::PathSeparator)$env:PATH"
        $wire = {
            param([string] $Project, [string] $Command, [string] $Line)
            $env:CLAUDE_PROJECT_DIR = $Project
            $text = (& $call $Command) | & $sh -c $Line 2>&1 | Out-String
            @{ Code = $LASTEXITCODE; Text = $text }
        }
        # A project whose vendor/ holds the two files the hook needs, as a consumer's pin does.
        $consumer = Join-Path $temp 'consumer'
        $pinned = Join-Path $consumer 'vendor/grado-factorio-tools/scripts'
        New-Item -ItemType Directory -Path $pinned | Out-Null
        Copy-Item -LiteralPath $PSCommandPath, (Join-Path $PSScriptRoot 'hook-matcher.ps1') -Destination $pinned
        $fRefused = & $wire $consumer 'git reset --soft main' $form
        $fPlain = & $wire $consumer 'git status' $form
        $fAbsent = & $wire $outside 'git reset --soft main' $form
        & $check 'the first example''s command refuses with exit 2, passes a plain command, and where the script is not there exits 0 and names the missing path to the agent' ($fRefused.Code -eq 2 -and $fRefused.Text -match 'Refused: ' -and
            $fPlain.Code -eq 0 -and -not $fPlain.Text.Trim() -and $fAbsent.Code -eq 0 -and "$(& $told $fAbsent)" -match 'vendor/grado-factorio-tools/scripts/refuse-non-ancestor-reset\.ps1 was not found') "refused: $($fRefused.Code) $($fRefused.Text) | plain: $($fPlain.Code) $($fPlain.Text) | absent: $($fAbsent.Code) $($fAbsent.Text)"
        $Settings = (Resolve-Path -LiteralPath ($Settings ? $Settings : (Join-Path $PSScriptRoot '../.claude/settings.json'))).Path
        $read = Get-HookWiring -Event PreToolUse -Script (Split-Path $PSCommandPath -Leaf) -Path $Settings
        if ($read.Command) {
            $project = Split-Path (Split-Path $Settings -Parent) -Parent
            $sRefused = & $wire $project 'git reset --soft main' $read.Command
            $sPlain = & $wire $project 'git status' $read.Command
            & $check "the command $Settings wires refuses with exit 2 and a reason, and passes a plain command" ($sRefused.Code -eq 2 -and $sRefused.Text -match 'Refused: ' -and $sPlain.Code -eq 0 -and -not $sPlain.Text.Trim()) "refused: $($sRefused.Code) $($sRefused.Text) | plain: $($sPlain.Code) $($sPlain.Text)"
            # A consumer's line, which runs the vendored copy, says so where that copy is not there
            # (ADR 0004); this repository's own runs its own script, always there.
            if ($read.Command -match 'vendor/grado-factorio-tools/') {
                $sAbsent = & $wire $outside 'git reset --soft main' $read.Command
                & $check "the command $Settings wires, run where the vendored script is not there, exits 0 and names the missing path to the agent" ($sAbsent.Code -eq 0 -and
                    "$(& $told $sAbsent)" -match 'refuse-non-ancestor-reset\.ps1 was not found') "absent: $($sAbsent.Code) $($sAbsent.Text)"
            }
        }
        else { & $check "the command $Settings wires refuses with exit 2 and a reason, and passes a plain command" $false "$Settings wires no command that names this script" }
        # Where no entry wires the hook, the case fails saying so, not on reading an empty list.
        $unstarted = @(if ($read.Entries) { Get-UnstartedShellTool -Entry $read.Entries })
        & $check 'the matchers of the entries that wire the hook start it for the Bash tool and for the PowerShell tool' ($read.Entries -and -not $unstarted) $(if ($read.Entries) { "the matcher $(Get-EntryMatcher $read.Entries) does not start the hook for $($unstarted -join ' or ')" } else { "$Settings wires no entry that names this script" })
    }
    finally {
        $env:GIT_CONFIG_GLOBAL = $globalWas
        $env:CLAUDE_PROJECT_DIR = $projectWas
        $env:PATH = $pathWas
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Host ''
    if ($script:failures) { Write-Host "FAILED - self-test: $($script:failures) of $($script:n) case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $($script:n) cases."
    exit 0
}

# Read and written in UTF-8, as the session writes and reads it, through streams of their own:
# setting [Console]'s encodings would set the code page of a console the hook may share.
$utf8 = [Text.UTF8Encoding]::new($false)
$stdout = [IO.StreamWriter]::new([Console]::OpenStandardOutput(), $utf8)
$stderr = [IO.StreamWriter]::new([Console]::OpenStandardError(), $utf8)
$stdout.AutoFlush = $stderr.AutoFlush = $true
if ($loadError) { $stdout.WriteLine((Format-Unchecked "hook-matcher.ps1, beside this script, could not be loaded ($loadError)")); exit 0 }
try {
    $call = [IO.StreamReader]::new([Console]::OpenStandardInput(), $utf8).ReadToEnd() | ConvertFrom-Json
    $command = if ($call -and $call.PSObject.Properties['tool_input'] -and $call.tool_input.PSObject.Properties['command']) { [string] $call.tool_input.command } else { '' }
    $cwd = if ($call -and $call.PSObject.Properties['cwd'] -and $call.cwd) { [IO.Path]::GetFullPath([string] $call.cwd) } else { (Get-Location).Path }
    $gitBash = $call -and $call.PSObject.Properties['tool_name'] -and [string] $call.tool_name -ceq 'Bash'
    $verdict = Get-ResetRefusal -Command $command -Cwd $cwd -GitBash:$gitBash
}
catch { $verdict = @{ Unchecked = "the tool call could not be read ($($_.Exception.Message))" } }
if ($verdict -and $verdict.ContainsKey('Unchecked')) { $stdout.WriteLine((Format-Unchecked $verdict.Unchecked)); exit 0 }
if ($verdict) {
    $stderr.WriteLine(@"
Refused: $($verdict.Refuse)
Rebase first, in a call of its own, since HEAD is read before this command runs: git rebase origin/main
Then fold onto a commit HEAD descends from, as git reset --soft origin/main is after that rebase.
"@)
    exit 2
}
exit 0
