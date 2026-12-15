<#
.SYNOPSIS
    A hook for agent sessions: refuses a git command that would discard, overwrite or hide
    uncommitted work in the working tree it runs against. Exit 2 refuses the command before it runs
    and says what to do instead; exit 0 lets it run.

.DESCRIPTION
    WHY (grado-factorio-tools#224, from grado-factorio-modpack#366). On 2026-10-23 a reviewer
    subagent of a session ran `git checkout --detach` in that session's working tree and put the
    branch back. The tree was clean, so nothing was lost, by the reviewer's own report. On a tree
    with uncommitted work a checkout carries or refuses the changes, and a reset discards them. The
    risk is the same in every repository a session works in, so the hook lives here. Truls ruled
    what it refuses on 2026-10-25, in grado-factorio-modpack#366's triage.

    HOW A CONSUMER WIRES IT. In its tracked .claude/settings.json, a PreToolUse hook on the two
    shell tools, matcher `Bash|PowerShell`, whose command is the first example below (ADR 0004).
    This repository wires it from scripts/ in its own (#323 ruling 3). The session hands the hook
    the tool call as JSON on stdin: this reads `tool_input.command` and `cwd`. The `case` starts
    this script only when that JSON names one of the six subcommands, since starting PowerShell
    takes a second and the hook runs before every shell command. Where the script is not there, as
    in a clone whose submodule was never fetched, the wired command lets the shell command run and
    prints JSON that names the missing path and tells the agent it was not checked, as
    refuse-cd-into-mod-cache.ps1's wiring does; -SelfTest runs both branches of the wiring.

    WHAT IT REFUSES. A tree is dirty when a tracked file has changed, staged or not; an untracked
    file does not count, since a checkout refuses to overwrite one and a reset keeps it. On a dirty
    tree: `git checkout` with any argument but `-b`, so `git checkout <rev>`,
    `git checkout -- <path>` and `git checkout --detach`; `git switch` with any argument but `-c` or
    `--create`; `git reset --hard`, `--merge` or `--keep`; `git restore` without `--staged` or `-S`,
    or with `--worktree` or `-W`; and `git stash`, bare or with `push`, `save` or an option, which
    hides the work. A redirection, as `2>&1` or `> out.log`, is not read as an argument, so
    `git stash 2>&1` is a bare stash. On any tree with an untracked file: `git clean`, whatever its
    options, a dry run included, since those files are what it deletes; with `-x` or `-X`, alone or
    among other short options as in `-fdx`, on a tree with an ignored file too, which those delete
    (PR #252's review, 2026-10-26). It binds every caller, the main session and a subagent alike
    (Truls's ruling): the main session commits before it switches branches.

    WHAT IT LETS THROUGH. On a dirty tree: `git switch -c` and `git checkout -b`, which carry the
    work to a new branch; `git reset --soft` and a mixed `git reset`; `git restore --staged`;
    `git stash list`, `show`, `pop`, `apply` and the rest that hide nothing; and every other git
    command. Each of those forms on a clean tree, and `git clean` where nothing is untracked.

    WHERE IT READS THE TREE. In the repository the command would run in: the call's `cwd`, moved by
    a `cd`, `Set-Location` or `pushd` earlier in the command to a literal path, and by each
    `git -C <path>` the git call names. On Windows, in a call the Bash tool makes, a Git Bash path
    there, `/c` or `/c/...`, is read as `C:/...`, by hook-matcher.ps1's ConvertFrom-GitBashPath, as
    refuse-pr-body.ps1 reads a body file's path (#529). In a call the PowerShell tool makes, or one
    that names no tool, it is read as written, as pwsh reads it, `<drive>:\c\...`, and judged there:
    where git finds no tree there, as is usual, the command is NOT checked (Truls, 2026-12-06, PR
    #564's review, finding A); elsewhere a path is read as written. In a call the Bash tool makes, a
    move Git Bash has no command for, `Set-Location`, `sl`, `Push-Location` or `chdir`, fails there,
    so a git call after it that this would judge is NOT checked (Truls, 2026-12-07, PR #564's
    review, finding J), until a `cd` or `pushd` to a whole path says where the session stands, or
    unless the call's `git -C` names a whole path; a relative one after the lost move is NOT checked
    too (finding N). Under the Bash tool `Pop-Location` is such a move too, and so is a `cd`,
    `pushd` or `popd` in any case but lowercase, as `CD`, wherever a command stands, and one skipped
    is not named as a move that may not run (Truls, 2026-12-12, #590's ruling), after a leading
    redirection too, as in `>out CD <dir>; git restore a.txt` (#591). A skipped `chdir`, `sl`,
    `Set-Location`, `Push-Location` or `Pop-Location` is still named so under the Bash tool too, as
    under the PowerShell tool, where each is a move; #590 ruled on the three names alone (G).

    A MOVE THAT MAY NOT RUN, OR IS UNDONE (#572, ruled at triage 2026-12-07). Where the session may
    stand is followed down each branch the command can take, and a git call is judged at each place
    it may run: refused where any refuses, NOT checked where none refuses and one cannot be judged.
    A move after `&&` or `||` may not run, so a git call that runs either way, as in
    `false && cd <dir>; git restore a.txt`, is judged where the session stood and at `<dir>`; one
    that runs only if the move ran, as in `cd <dir> && git restore a.txt`, at `<dir>` alone; and one
    after `||` that runs only if the move failed, as in `cd <dir> || git restore a.txt`, where the
    session stood. Every command's result is read as not known but a move's, which is read as made;
    a failed move is read only by an `||` after it, in its and-or list, or after `!` an `&&`. A
    line break straight after `&&` or `||` goes on with the list, as in Git Bash and pwsh 7.6.10.
    `popd` and `Pop-Location` return to where the matching `pushd` or `Push-Location` started; one
    with none leaves the place not known, so a git call after it is NOT checked, as after a lost
    move. So does, under the Bash tool, a `pushd` with an option, as `-n` or `+1`, or with none, and
    a `popd` with any word, a redirection or a comment not counted, and under either a move of any
    kind it follows with no target, as a bare `cd`, `pushd`, `Set-Location` or `Push-Location`,
    `pushd -- -n` or `pushd # here`, a comment, a redirection and an option being no target (#582),
    and `cd -` or `cd +`: where each leaves the shell, and the stack, is not followed. Under the
    Bash tool, a move inside parentheses ends at the `)`: Git Bash runs them in a subshell. Under
    the PowerShell tool a move inside parentheses lasts, as it does inside `& { }` (pwsh 7.6.10,
    measured at triage), and a move inside braces is read as lasting under either tool: a group in
    Git Bash, and in pwsh as `& { }` runs it. A refusal or NOT checked says which move put the call
    where it was judged. A command that branches more than 64 ways is NOT checked.

    A COMMAND AFTER `!` (#582, ruled at triage 2026-12-11), under the Bash tool, runs as it would
    without the `!`, and is read so: a git call there is judged as the same call, a move there is
    followed, and a group or a subshell there is read as the same group or subshell. `!` flips the
    command's result, a group's or a subshell's at its end, and so which side of `&&` and `||`
    after it runs: after `! cd <dir>`, read as made, a git call after `||` runs at `<dir>`, and one
    after `&&` only where the move failed, where the session stood. A result not known stays not
    known, and a known one each `!` flips again. Under the PowerShell tool `!` is read as it was,
    a word that is no command: pwsh reads it as `-not`, fails to parse it before a command, and
    flips no side of `&&` or `||` (pwsh 7.6.11, measured at triage).

    A COMMAND AFTER A SHELL KEYWORD (#588, ruled at triage 2026-12-12), under the Bash tool, is read
    as the command after it: after `if`, `then`, `else`, `elif`, `while`, `until`, `do` or `time`,
    `time` with its `-p` and a `--` after either, one or more of them, in any order with `!`, as
    `time ! git ...` and `! time git ...`, which Git Bash 5.3.15 runs alike; after `--` a `-p` is a
    command, not time's option. A git call there is judged as the same call, and a `!` among those
    words is read as the section above reads it. A move there, a `cd`, `pushd` or `popd`, is not
    followed: after `if`, `while`, `until` or `time` it runs, after `elif`, `then`, `else` or `do`
    it may or may not, and this tells none of them apart, so where the shell stands after it is not
    known: a git call after it that this would judge is NOT checked, naming the move, as after a
    move with no target. A move Git Bash has no command for is lost there as anywhere. So `if false;
    then cd <clean>; fi; git restore a.txt` from a dirty tree is NOT checked, where it was refused
    before only because the move was not read. A word that closes a keyword's block, `fi`, `done` or
    `esac`, is a command this does not know, and a keyword is one only where it leads the command:
    `iffy`, `timer` or `echo if` is no keyword. Under the PowerShell tool keywords are read as
    before: pwsh's `if`, `while` and the like take their body in braces, which are read as a group.

    The tree is read as it stands before the command runs, so `git commit -am x && git switch main`
    on a dirty tree is refused: the commit goes in a call of its own, and the switch in the next.
    Every refusal says so, whatever the command holds (Truls, 2026-12-06, on #531), but that of a
    clean with `-x` or `-X` where a file is ignored: a plain `git add` skips ignored files, so it
    says to list the files with `git -C '<top>' status --ignored --short --untracked-files=normal`,
    the top of the tree the clean runs in, quoted for the shell the call came from (an apostrophe in
    it written `'\''` under the Bash tool, and under another doubled, as is a curly single quote,
    U+2018 to U+201B, which pwsh reads as one too), which names each file or directory, `!!` the
    ignored ones, even where `status.showUntrackedFiles` is `no`; then to move or delete by name
    what should go (#569). Where untracked files are there too and the clean has `-x`, which deletes
    them, among its options before any `--`, it says to commit as well (a `-X` clean leaves them, a
    `-x` after `--` is a pathspec, and one in `-e`'s or `--exclude`'s pattern is a pattern); where
    they are all it found, it says only that. It does not name `git clean -n`, which is refused as
    any clean is (Truls, 2026-12-07, on #569). A git call in a compound, after `&&`, `||`, `;`, `|`,
    `&` or a newline, or inside parentheses or braces, is found, and so is one after the assignments
    that lead a command, as `MSYS_NO_PATHCONV=1 git ...`, or under the Bash tool after `!` or a
    shell keyword, as the sections above say; a `x=y` word later in the call is an argument. Under
    the Bash tool a redirection before the command, among its assignments or after `!` or a keyword,
    is passed over with its target, in each form Get-RedirectionWordCount reads, `>out`, `> out`,
    `2>err`, `2>&1`, `>& out`, `>| out`, `&>out`, `&>> out`, `<<< x` or `<<- EOF`, and the git call
    or move after it is read as any other (Truls, 2026-12-12, #591's ruling); after a redirection
    `!` and a keyword are words, as bash reads them. A quoted or escaped one, as `'>out'`, is no
    redirection: bash runs it as a command (PR #595's review, finding B).

    IT FAILS OPEN, LOUDLY (Truls's ruling). Where it cannot tell, it lets the command run and
    prints, on stdout, JSON whose additionalContext tells the agent the command was NOT checked: a
    call that holds no command, a git call it would judge outside a repository or where git cannot
    read the tree, one that names its repository with `--git-dir` or `--work-tree`, a command whose
    quotes it cannot pair, and any call where hook-matcher.ps1, beside it, cannot be loaded. A
    command with no git call it judges is let through in silence. -SelfTest with that file not
    loaded fails at once, exit 1, naming it.

    WHAT IT CANNOT SEE. A git call it does not read as one: through an alias, git's own or the
    shell's, through a variable, through a shell function, as
    `function f { git "$@"; }; f restore a.txt`, which passes in silence from a dirty tree, or from
    a script or program that runs git itself. The shell keywords this does not read (#588's ruling),
    each a command it does not know, measured under the Bash tool from a dirty tree, Git Bash 5.3.15
    running each with `pwd` for the git call: `case` and its patterns, so a move in a branch whose
    pattern does not match is read as made, and `case x in y) cd <clean>;; esac; git restore a.txt`
    passes in silence where bash runs git in the dirty tree; `select`, whose body is read as any
    `do` body, though select reads its choice from stdin and with none runs no body, so
    `select x in 1; do git restore a.txt; break; done` is refused where it may not run; `function`,
    whose body is read where it is defined, not where it is called, so
    `function f { git restore a.txt; }` is refused though it runs nothing, and
    `function f { cd <clean>; }; git restore a.txt` passes in silence where bash runs git in the
    dirty tree; and `[[`, whose result is read as not known and whose `&&`, `||` and parentheses are
    read as the shell's, so `[[ -z x ]] || cd <clean>; git restore a.txt` is refused, naming the
    `cd` as one that may not run, where bash runs it and git in the clean tree. A keyword in quotes,
    which bash runs as a command it does not have, read as the keyword: from a dirty tree,
    `'if' cd <clean>; git restore a.txt` is NOT checked, naming the move, where bash fails the
    `'if'` and runs git in the dirty tree, and `'if' git restore a.txt` is refused though bash runs
    no git (PR #589's review, finding D). So is time's `-p` or `--` in quotes, read as time's option
    where bash runs it as a command: `time '--' cd <clean>; git restore a.txt` is NOT checked where
    bash runs git in the dirty tree, and `time '-p' git restore a.txt` is refused though bash runs
    no git (finding I). A group after a keyword, `{ ... }`, read as run, its move followed where a
    bare move there would not be: from a dirty tree,
    `if false; then { cd <clean>; }; fi; git restore a.txt` passes in silence where bash skips the
    group and runs git in the dirty tree (finding H); a subshell there, `( ... )`, does not last, so
    the same call with `(cd <clean>)` is refused. A redirection from a process substitution before
    the command, `< <(cmd) git ...`, read as a group and a command after it: the git call is still
    judged where the shell stands, which is where bash runs it (#591). A here-document's body, read
    as commands, measured from a dirty tree on 2026-12-12: `<<EOF cat`, a line `cd <clean>`, `EOF`,
    then `git restore a.txt` passes in silence, the `cd` followed, where bash runs git in the dirty
    tree; and `cat <<EOF`, a line `git restore a.txt`, `EOF` is refused though bash runs no git. A
    leading redirection whose operator touches the word before it, read as one word with it:
    `X=1> out git restore a.txt`, `>out< README.md git restore a.txt` and
    `2>&1> out git restore a.txt` pass in silence from a dirty tree, where bash runs git there (PR
    #595's review, finding C). A directory reached through a variable, a substitution or a wildcard.
    A move that does not last, read as if it did: one in a pipeline or before `&`, which Git Bash
    runs in a subshell, and one inside an `if`, `while` or `for` that no keyword leads, as on a line
    of its own or after a `;` there, or a pwsh script block run later, which may not run; so a git
    call after one is judged at the move's target alone, and passes in silence where that is clean
    though git runs in a dirty tree (#572 leaves the pipeline and `&` open). A move that fails, as a
    `cd` to a directory that is not there, read as made where no `||` follows it, or after `!` no
    `&&`. A `!` before a pipeline, which flips the result of the pipeline's last command, read as
    flipping its first's; with a move first, read as lasting by #572's pipeline limit above, a call
    refused before #582 can pass in silence: from a dirty tree,
    `! cd <clean> | false && git restore a.txt` is read as the move made and flipped, so the `&&` is
    skipped, where bash flips the `false`, runs git, and runs it in the dirty tree (PR #587's
    review, finding A). A comment between `&&` or `||` and a line break, which ends the skip there
    though the list goes on: from a dirty tree, `false && # note`, a line break, then
    `cd <clean>; git restore a.txt` passes in silence where git runs in the dirty one (finding M).
    Short options run together, as `git restore -SW`, and an option written `-bnew` or `--create=x`.
    A Git Bash call that turns path conversion off, as `MSYS_NO_PATHCONV=1 git -C /c/x ...`: git
    reads `/c/x` as written and fails, where this reads `C:/x`. Both shells' quoting is read
    roughly: a word in double or single quotes is one word with its quotes taken off, a backslash or
    backtick escapes the character after it, and nothing is expanded. And whether a session hands a
    subagent's calls to the hook at all, which is not measured. And whether the settings still reach
    it, unless -SelfTest is run on them: that reads the wired command and the matchers of the
    entries that run it, and nothing else of the settings.

    TO CHECK IT, run the second example below.

.PARAMETER SelfTest
    Build a scratch repository with a second branch, a clean one beside it and a directory outside
    both, and prove: each refused form refused on a dirty tree and let through on a clean one; a
    staged-only change counted as dirty; each let-through form let through on a dirty tree;
    `git clean` refused with an untracked file and let through without, and with `-x` or `-X`
    refused with an ignored file alone; run as the script, `-fdx` and `-f -X` with an ignored file
    advise the `git status --ignored` listing, `-fdx` with an untracked file alone, a plain clean
    and a dirty-tree restore the commit, `-fdx` with both the two, `-f -X` with both the listing
    alone, as with a `-x` after `--` or `>` or in an exclude pattern, and with an `x` before the
    `e` of `-fxe`, or a `-x` after an exclude pattern spelled `--`, the two, and each the line every
    refusal keeps; on a tree whose
    path holds an apostrophe, and on one that holds U+2019, the listing run through sh under the
    Bash tool and pwsh under the PowerShell tool, each listing the ignored file; a dirty tree whose
    path holds a non-ASCII
    character, the hook started in a console of its own, refused under either tool and named as
    spelled, and refused from a console it shares, set to 437 and the call piped in, leaving that
    console at 437, on Windows, where alone a console has code pages; a stash with a redirection
    refused; a form inside a compound found;
    `git -C` and a `cd` moving where the tree is read, and on Windows each with a Git Bash path,
    `/c/...`, refused under the Bash tool and NOT checked under another, which elsewhere is named as
    skipped; each move Git Bash has no command for, from the dirty tree to the clean one, NOT
    checked under the Bash tool, `Set-Location` let through under another and `cd` under the Bash
    tool, and one with no git call after it let through; after such a move, a `git -C`, `cd` or
    `pushd` to the dirty tree by its whole path refused, and by a relative one NOT checked; a move
    after `&&` or `||`, `popd` and `Pop-Location`, a `pushd` or `popd` with an option, a bare
    `pushd` and `cd -`, a `pushd --`, a `popd` with a redirection or a comment, a quoted word
    that opens `#` after `pushd` or `popd`, and pwsh's
    `pushd -Path` and `popd -PassThru`, a subshell and braces, each read as the section
    on a move that may not run says, the script run, and each refusal or NOT checked naming the
    move; a move of each kind with no target, a comment none, under either tool, NOT checked,
    named; under the Bash tool a git call, a move, a group and a subshell after `!`, each read as
    the section on a command after `!` says, `! !` flipping back and a group skipped whole not
    flipped, and under the PowerShell tool `! git restore a.txt` let through as before; a git call
    and a move after a shell keyword, each read as the section on a command after a shell keyword
    says; six pushes that may not run refused, and seven NOT checked, past the bound; a call that
    holds no command, one outside a repository, one with `--git-dir` and one with an unpaired quote
    let through with the NOT-checked message; the script run on a Git Bash path to the dirty tree,
    exit 2 under the Bash tool, and exit 0 with the NOT-checked JSON under the PowerShell tool,
    where the call names no tool and where it names `bash`, on Windows. Then the first example's
    command, run through sh, refuses with exit 2 and a reason, and where the project holds no hook
    script exits 0 and prints JSON that names the missing path to the agent. Then the command
    -Settings wires, found by this script's name: it refuses with exit 2 and passes a plain command,
    and the matchers of the entries that run it start it for the Bash tool and for the PowerShell
    tool. Needs git, and sh: the one on the path, or the one Git for Windows ships.

.PARAMETER Settings
    With -SelfTest: the .claude/settings.json whose PreToolUse command naming this script the wired
    cases run, with that file's repository as the project. The first command of any entry that names
    this script is taken, wherever it stands in the file (#315 ruling 3). Defaults to this
    repository's own, which check.ps1, and so CI, runs. A consumer runs it on its own file to know
    its wiring still reaches the hook.

.EXAMPLE
    The wired command: the PreToolUse hook a consumer puts in its .claude/settings.json, as HOW A
    CONSUMER WIRES IT says. The script takes no option.

        i=$(cat); case $i in *checkout*|*switch*|*reset*|*restore*|*stash*|*clean*) h="$CLAUDE_PROJECT_DIR/vendor/grado-factorio-tools/scripts/refuse-git-discard.ps1"; if [ -f "$h" ]; then printf '%s' "$i" | pwsh -NoProfile -File "$h"; else m='refuse-git-discard: vendor/grado-factorio-tools/scripts/refuse-git-discard.ps1 was not found, so this command was NOT checked by the discard hook. git submodule update --init fetches the script.'; printf '{"systemMessage":"%s","hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"%s"}}' "$m" "$m"; fi;; esac

.EXAMPLE
    To check it, in a repository with an uncommitted edit to a tracked file. The first is refused
    with exit 2, the second passes with exit 0:

        '{"cwd":".","tool_input":{"command":"git status && git reset --hard"}}' | pwsh -NoProfile -File scripts/refuse-git-discard.ps1; $LASTEXITCODE
        '{"cwd":".","tool_input":{"command":"git switch -c keep-this"}}' | pwsh -NoProfile -File scripts/refuse-git-discard.ps1; $LASTEXITCODE
#>

#Requires -Version 7
[CmdletBinding()]
param(
    [switch] $SelfTest,
    [string] $Settings
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
# ConvertFrom-GitBashPath, which refuse-pr-body.ps1 reads a path with too; and, for -SelfTest,
# Get-HookWiring. Loaded in a try, so that a missing or broken file is said as NOT checked below,
# not lost in a bare error exit.
$loadError = $null
try { . "$PSScriptRoot/hook-matcher.ps1" } catch { $loadError = $_.Exception.Message }

# The words of $Command, quotes taken off, with each operator that ends a command as a word of its
# own, and $null where a quote is left open: what is left over is the open quote. Comment marks a
# word that opens with a `#` as written, outside quotes: one that starts a comment (PR #576's
# review, finding P).
function Split-ShellCommand {
    param([AllowEmptyString()] [string] $Command, [switch] $GitBash)
    # Under the Bash tool, an `&` straight after `<` or `>` duplicates a descriptor, as `2>&1`, and
    # a `|` straight after `>` overrides noclobber, as `>|`: each is the word's, no operator
    # (#591). Each pair is matched whole, so an escaped `\>` or `\<` is no redirection and the `&`
    # or `|` after it stays an operator; under the PowerShell tool each is an operator, as before
    # (PR #595's review, finding A). Under the Bash tool `&>` and `&>>` send both streams to their
    # target, before the command or after it: each starts a word, its `&` no operator (finding B).
    $redirection = if ($GitBash) { '[<>]&|>\||' } else { '' }
    $both = if ($GitBash) { '&>>?' } else { '(?!)' }
    $part = '(?:' + $redirection + '[^\s;|&(){}"''\\`]|[\\`].|"(?:[^"\\`]|[\\`].)*"|''[^'']*'')'
    $ampersand = if ($GitBash) { '&(?!>)' } else { '&' }
    $pattern = '(?<op>&&|\|\||[;|\n(){}]|' + $ampersand + ')|(?<word>' + $both + $part + '*|' + $part + '+)|[ \t\r]+'
    $matched = [regex]::Matches($Command, $pattern)
    if (($matched | Measure-Object Length -Sum).Sum -ne $Command.Length) { return $null }
    # Redirection: the word as written, quotes kept, where it starts as a redirection does, and ''
    # where not: a quoted or escaped one, as `'>out'`, is a word bash runs or passes on (finding
    # B), and a quoted target joined on, as `<<<''`, is one word, not the operator alone (finding
    # J).
    , @(foreach ($m in $matched) {
            if ($m.Groups['op'].Success) { @{ Op = $m.Value } }
            elseif ($m.Groups['word'].Success) {
                @{ Word = $m.Value -replace '"|''', ''; Comment = $m.Value -like '#*'; Redirection = if ($m.Value -match '^(?:&>|[\d*]*[<>])') { $m.Value } else { '' } }
            }
        })
}

# How many words a redirection at $Word takes: 2 for one written apart from its target, as `2>`,
# `>`, `>&`, `>|`, `&>`, or the here-string's `<<<` and the here-document's `<<-` (finding D); 1
# for one with its target joined on, as `>/dev/null`, `2>&1` or `&>out`, which Split-ShellCommand
# keeps whole (#591; PR #595's review, finding B); 0 for a word that is none. Each caller gives
# $Word as written, so a quoted target joined on, as `<<<''`, is read as joined (finding J).
function Get-RedirectionWordCount {
    param([string] $Word)
    if ($Word -match '^(?:&>>?|[\d*]*(?:<<<|<<-|[<>]{1,2}[&|]?))$') { 2 } elseif ($Word -match '^(?:&>|[\d*]*[<>]{1,2})') { 1 } else { 0 }
}

# $Words less each redirection, with its target: a word that $Redirections, the splitter's, gives
# as written at its place. A quoted one, as `'&>'` or `'>'` after `-e`, is a word git takes, not a
# redirection (PR #595's review, finding K); and under the PowerShell tool no word starts with
# `&>`, its `&` an operator there.
function Remove-Redirection {
    param([string[]] $Words, [string[]] $Redirections)
    for ($k = 0; $k -lt $Words.Count; $k++) {
        $taken = if ($k -lt $Redirections.Count -and $Redirections[$k]) { Get-RedirectionWordCount $Redirections[$k] } else { 0 }
        if ($taken) { $k += $taken - 1; continue }
        $Words[$k]
    }
}

# What a git call's subcommand and arguments need of the tree to be refused: 'dirty', 'untracked',
# 'ignored' for a clean that deletes ignored files too, or nothing, which lets it through.
# $Redirections gives each word of $Rest as written where it is a redirection.
function Get-GitRisk {
    param([string] $Subcommand, [string[]] $Rest, [string[]] $Redirections)
    $Rest = @(Remove-Redirection $Rest $Redirections)
    $has = { param([string[]] $names) [bool] ($Rest | Where-Object { $_ -cin $names }) }
    switch -CaseSensitive ($Subcommand) {
        'checkout' { if ($Rest -and -not (& $has '-b')) { 'dirty' } }
        'switch' { if ($Rest -and -not (& $has '-c', '--create')) { 'dirty' } }
        'reset' { if (& $has '--hard', '--merge', '--keep') { 'dirty' } }
        'restore' { if (-not (& $has '--staged', '-S') -or (& $has '--worktree', '-W')) { 'dirty' } }
        'stash' { if (-not $Rest -or $Rest[0] -cin 'push', 'save' -or $Rest[0] -like '-*') { 'dirty' } }
        # -x or -X, alone or among other short options, as -fdx: ignored files are deleted too.
        'clean' { if ($Rest -cmatch '^-[^-]*[xX]') { 'ignored' } else { 'untracked' } }
    }
}

# The tree at $Dir: its top, whether a tracked file has changed, whether a file is untracked, and,
# with -Ignored, whether a file is ignored; $null where git cannot say, as outside a repository.
function Get-TreeState {
    param([string] $Dir, [switch] $Ignored)
    # Git prints UTF-8, and the listing's quoting reads the top's characters (PR #575's review,
    # finding P). Set for these calls alone and put back: it sets the code page of a console the
    # hook may share with its caller (finding T).
    $was = [Console]::OutputEncoding
    [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
    try {
        $top = git -C $Dir rev-parse --show-toplevel 2>$null
        if ($LASTEXITCODE) { return $null }
        $lines = @(git -C $Dir status --porcelain=v1 --untracked-files=normal @(if ($Ignored) { '--ignored' }) 2>$null)
        if ($LASTEXITCODE) { return $null }
    }
    finally { [Console]::OutputEncoding = $was }
    @{ Top = $top; Dirty = [bool] ($lines | Where-Object { $_ -notlike '`?`? *' -and $_ -notlike '!! *' })
        Untracked = [bool] ($lines | Where-Object { $_ -like '`?`? *' }); Ignored = [bool] ($lines | Where-Object { $_ -like '!! *' }) }
}

# What to do with $Command run from $Cwd: @{ Refuse = <reason> }, @{ Unchecked = <why> }, or $null
# to let it through in silence. The refusal of a clean with -x or -X holds three keys more, which
# pick its advice: Ignored, whether the tree holds an ignored file; Untracked, whether it holds an
# untracked file the clean deletes, as a -x clean does; and Top, the tree's top for the listing
# (#569). -GitBash where Git Bash runs it, the Bash tool: only there is
# `/c/...` a path to `C:/...`.
function Get-GitRefusal {
    param([AllowEmptyString()] [string] $Command, [string] $Cwd, [switch] $GitBash)
    $native = { param($p) if ($GitBash) { ConvertFrom-GitBashPath $p } else { $p } }
    if (-not $Command.Trim()) { return @{ Unchecked = 'the tool call held no command' } }
    $words = Split-ShellCommand $Command -GitBash:$GitBash
    if ($null -eq $words) {
        if ($Command -match '\bgit\b') { return @{ Unchecked = 'its quotes could not be paired, so its git calls could not be read' } }
        return $null
    }
    # Where the shell may stand, one branch each (#572): Dir, or Lost, why it is not known; Pushed,
    # the places a pushd saved; Saved, the places a subshell's `(` keeps for its `)`; Status of the
    # last command run, ok, fail or unknown; Skip, whether the branch skips the command now read,
    # and Depth, the groups it is inside while skipping; Failed, a move that failed, kept only to
    # the end of its and-or list, and FailedIn, the groups open where it failed; Notes, each move
    # that may not have run or was undone; and Last, the last move, which a subshell's `)` names
    # (PR #576's review, finding E: every branch holds it, which strict mode reads).
    $branches = [Collections.Generic.List[hashtable]]::new()
    $branches.Add(@{ Dir = $Cwd; Lost = $null; Pushed = @(); Saved = @(); Status = 'unknown'; Skip = $false; Depth = 0; Failed = $false; FailedIn = 0; Notes = @(); Last = $null })
    $copy = { param($b, $with) $c = $b.Clone(); foreach ($k in $with.Keys) { $c[$k] = $with[$k] }; $c }
    # A result as `!` flips it; one not known stays so. And for each group open, whether a `!`
    # leads it, which flips its result at its end (#582).
    $flipped = @{ ok = 'fail'; fail = 'ok'; unknown = 'unknown' }
    $flips = [Collections.Generic.Stack[bool]]::new()
    $keep = {
        param($list)
        $seen = @{}
        $kept = [Collections.Generic.List[hashtable]]::new()
        foreach ($b in $list) {
            $places = { param($list) (@($list) | ForEach-Object { if ($_) { "$($_.Dir)>$($_.Lost)" } else { '-' } }) -join '|' }
            $key = ($b.Dir, $b.Lost, (& $places $b.Pushed), (& $places $b.Saved), $b.Status, $b.Skip, $b.Depth, $b.Failed) -join "`t"
            if (-not $seen.ContainsKey($key)) { $seen[$key] = $true; $kept.Add($b) }
        }
        , $kept
    }
    # Why a call was judged where it was, naming each move that may not have run or was undone.
    $tells = { param($b, $lead = 'Judged there because') if ($b.Notes) { " $lead $($b.Notes -join '; and ')." } else { '' } }
    $segment = [Collections.Generic.List[string]]::new()
    # Each word of the segment as written where it is a redirection, not quoted, and '' where not
    # (findings B and J).
    $redirections = [Collections.Generic.List[string]]::new()
    $waits = $false
    # Where the segment's first comment word falls, if it holds one (finding P).
    $remark = -1
    foreach ($w in @($words) + @(@{ Op = 'end' })) {
        if (-not $w.ContainsKey('Op')) {
            if ($w.Comment -and $remark -lt 0) { $remark = $segment.Count }
            $segment.Add($w.Word); $redirections.Add($w.Redirection); continue
        }
        # Under the Bash tool, a `!` that leads a command flips its result, and the command runs as
        # without it, each `!` flipping it again (#582); one alone before `(` or `{` flips the
        # group's, at its end. Under the PowerShell tool `!` is pwsh's `-not`, read as a word. The
        # shell keywords that lead a command, `time` with its `-p` and `--`, in any order with
        # `!`, are passed over too, under the Bash tool alone (#588).
        $bang = 0
        $keyword = $false
        $lead = 0
        while ($GitBash -and $lead -lt $segment.Count) {
            if ($segment[$lead] -ceq '!') { $bang++ }
            elseif ($segment[$lead] -cin 'if', 'then', 'else', 'elif', 'while', 'until', 'do', 'time') {
                $keyword = $true
                if ($segment[$lead] -ceq 'time' -and $lead + 1 -lt $segment.Count -and $segment[$lead + 1] -ceq '-p') { $lead++ }
                if ($segment[$lead] -cin 'time', '-p' -and $lead + 1 -lt $segment.Count -and $segment[$lead + 1] -ceq '--') { $lead++ }
            }
            else { break }
            $lead++
        }
        $flip = $bang % 2 -eq 1
        $leadWords = @($segment | Select-Object -First $lead)
        # The assignments that lead a command, as `MSYS_NO_PATHCONV=1 git ...`; not a later one.
        # Under the Bash tool, a redirection before the command, among them or not, with its
        # target (#591): bash runs the command after it. After one, as after an assignment, `!`
        # and a keyword are words, as bash reads them.
        while ($lead -lt $segment.Count) {
            $taken = if ($GitBash -and $redirections[$lead]) { Get-RedirectionWordCount $redirections[$lead] } else { 0 }
            if ($segment[$lead] -match '^\w+=') { $lead++ }
            elseif ($taken) { $lead += $taken }
            else { break }
        }
        $s = @($segment | Select-Object -Skip $lead)
        # Each word of $s as written where it is a redirection, for Remove-Redirection (finding K).
        $sRedirections = [string[]] @($redirections | Select-Object -Skip $lead)
        # How many words after the command's name come before a comment.
        $uncommented = if ($remark -gt $lead) { $remark - $lead - 1 } else { $s.Count }
        $remark = -1
        # Whether a command came before the operator, an assignment alone counted (PR #576's
        # review, finding K).
        $had = $segment.Count -gt 0
        $segment.Clear()
        $redirections.Clear()
        if ($s) {
            # The command as a reason names it, a word holding a path quoted: one flat list, or two
            # words after it are joined as `System.Object[]` (PR #576's review, finding G).
            $written = (@($leadWords | ForEach-Object { "$_ " }) -join '') + ((@($s[0]) + @(@($s | Select-Object -Skip 1) | ForEach-Object { if ($_ -match '[\\/:]') { "'$_'" } else { $_ } })) -join ' ')
            $next = [Collections.Generic.List[hashtable]]::new()
            # The branches that skip the command, whose result `!` does not flip.
            $passed = [Collections.Generic.HashSet[hashtable]]::new()
            $judged = @()
            # Git Bash's `cd`, `pushd` and `popd` are lowercase alone: `CD` is no command there, and
            # no move (#590).
            $noBashMove = $GitBash -and $s[0] -in 'cd', 'pushd', 'popd' -and $s[0] -cnotin 'cd', 'pushd', 'popd'
            foreach ($b in $branches) {
                if ($b.Skip) {
                    $null = $passed.Add($b)
                    # A command skipped is no move, but named as one that may not run, inside a
                    # group skipped whole too (PR #576's review, finding F); one alone ends the
                    # skip, a group's `)` ends its.
                    if ($s[0] -in 'cd', 'chdir', 'pushd', 'sl', 'Set-Location', 'Push-Location', 'popd', 'Pop-Location' -and -not $noBashMove) { $b.Notes = @($b.Notes) + "``$written``, after ``$($b.SkipBy)``, may not run" }
                    if ($b.Depth -eq 0) { $b.Skip = $false }
                    $next.Add($b); continue
                }
                # A move Git Bash has no command for fails there, so where a git call after it runs
                # is not known (PR #564's review, finding J); so is `CD`, so every move test below
                # sees `cd`, `pushd` and `popd` in lowercase under the Bash tool.
                if ($noBashMove -or ($GitBash -and $s[0] -in 'chdir', 'sl', 'Set-Location', 'Push-Location', 'Pop-Location')) {
                    $next.Add((& $copy $b @{ Lost = "``$($s[0])`` is no Git Bash command"; Status = 'unknown'; Notes = @(); Last = $written })); continue
                }
                # A pushd with an option, as `-n` or `+1`, or with none, which swaps the top two;
                # a popd with any; and `cd -` or `cd +`, back or on through the places visited:
                # where each leaves the shell is not followed, so it is not known, and so is the
                # stack a pushd or popd leaves (PR #576's review, finding B, route (b)). Its words
                # are read less a redirection and a comment, a `#` word in quotes no comment
                # (finding P), and the options end at `--`; under the PowerShell tool, pushd and
                # popd are Push-Location and Pop-Location, read as before, `-Path` and `-PassThru`
                # included (finding L). A move with no word the move below takes for its target,
                # of any kind, as a bare `cd`, `pushd` or `Set-Location`, `pushd -- -n`, or
                # `pushd # here`, whose `#` opens a comment, is not known either, by name (finding
                # Q; #582): a bare `cd` in Git Bash goes home, which is not followed. So is a move
                # after a shell keyword, which is not followed (#588).
                $rest = @(Remove-Redirection @($s | Select-Object -Skip 1 | Select-Object -First $uncommented) @($sRedirections | Select-Object -Skip 1 | Select-Object -First $uncommented))
                $dash = [array]::IndexOf([string[]] $rest, '--')
                $opts = if ($dash -ge 0) { @($rest | Select-Object -First $dash) } else { $rest }
                $named = if ($dash -ge 0) { @($rest | Select-Object -Skip ($dash + 1)) } else { @($rest -notmatch '^[-+]') }
                $targets = @($rest | Where-Object { $_ -notlike '-*' })
                $afterKeyword = $keyword -and $s[0] -in 'cd', 'pushd', 'popd'
                if ($afterKeyword -or
                    ($GitBash -and $s[0] -ceq 'pushd' -and (-not $named -or @($opts -match '^[-+]'))) -or ($GitBash -and $s[0] -ceq 'popd' -and $rest) -or
                    ($s[0] -in 'cd', 'chdir', 'pushd', 'sl', 'Set-Location', 'Push-Location' -and $targets.Count -eq 0) -or
                    ($s[0] -in 'cd', 'chdir', 'sl', 'Set-Location' -and @($rest | Where-Object { $_ -in '-', '+' }))) {
                    $why = if ($afterKeyword) { "``$written`` moves after a shell keyword, which this does not follow" } else { "``$written`` moves where this does not follow" }
                    $stack = if ($s[0] -in 'pushd', 'popd', 'Push-Location') { , @(@{ Dir = $b.Dir; Lost = $why; Notes = @(); By = $written }) } else { , $b.Pushed }
                    $next.Add((& $copy $b @{ Lost = $why; Pushed = $stack; Status = 'unknown'; Notes = @(); Last = $written })); continue
                }
                # popd returns to where the matching pushd started; with none, where it stands is
                # not known (#572).
                if ($s[0] -in 'popd', 'Pop-Location') {
                    $push = if ($s[0] -ceq 'popd') { 'pushd' } else { 'Push-Location' }
                    if ($b.Pushed) {
                        $top = $b.Pushed[-1]
                        $next.Add((& $copy $b @{ Dir = $top.Dir; Lost = $top.Lost; Pushed = @($b.Pushed | Select-Object -SkipLast 1); Status = 'ok'
                                    Notes = @($top.Notes) + "``$($s[0])`` returns to where ``$($top.By)`` started"; Last = $written }))
                    }
                    else { $next.Add((& $copy $b @{ Lost = "``$($s[0])`` has no ``$push`` before it in the command"; Status = 'unknown'; Notes = @(); Last = $written })) }
                    continue
                }
                # A move to a literal directory lasts for what follows it, where it runs. One to a
                # whole path says where the session stands again after a lost move; a relative one
                # does not (PR #564's review, finding N). Where it fails, the shell stays: that
                # branch is kept for an `||` after it, and dropped at the and-or list's end.
                if ($s[0] -in 'cd', 'chdir', 'pushd', 'sl', 'Set-Location', 'Push-Location') {
                    # A relative move keeps the notes of how the branch got where it moves from; a
                    # move to a whole path says where it stands, and drops them (finding F).
                    $moved = & $copy $b @{ Status = 'ok'; Failed = $false }
                    if ($s[0] -in 'pushd', 'Push-Location') { $moved.Pushed = @($b.Pushed) + @{ Dir = $b.Dir; Lost = $b.Lost; Notes = $b.Notes; By = $written } }
                    # An empty target, as `cd ''`, leaves the shell where it is.
                    $target = $targets[0]
                    if ($target -and $target -notmatch '[$*?%]') {
                        $nativeTarget = & $native $target
                        $moved.Dir = [IO.Path]::GetFullPath($nativeTarget, $b.Dir)
                        if ([IO.Path]::IsPathFullyQualified($nativeTarget)) { $moved.Lost = $null; $moved.Notes = @() }
                    }
                    # After `!`, a move made fails, so what follows `||` runs where it moved, and a
                    # move that failed runs what follows `&&` (#582).
                    if ($flip) { $moved.Notes = @($moved.Notes) + "``$written`` is read as made, its result flipped by ``!``" }
                    $moved.Last = $written
                    $next.Add($moved)
                    $next.Add((& $copy $b @{ Status = 'fail'; Failed = $true; FailedIn = @($b.Saved).Count; Notes = @($b.Notes) + "``$written``, before ``$(if ($flip) { '&&' } else { '||' })``, may fail" }))
                    continue
                }
                $b.Status = 'unknown'
                if ($s[0] -match '^(.*[\\/])?git(\.exe)?$') { $judged += $b }
                $next.Add($b)
            }
            if ($flip) { foreach ($b in $next) { if (-not $passed.Contains($b)) { $b.Status = $flipped[$b.Status] } } }
            if ($judged) {
                $i = 1
                $atPath = $null
                while ($i -lt $s.Count -and $s[$i] -like '-*') {
                    if ($s[$i] -match '^--(git-dir|work-tree)') { return @{ Unchecked = "``git $($s[$i])`` names its repository, and this reads only the directory a git call runs in" } }
                    if ($s[$i] -ceq '-C') { $atPath = @($atPath) + (& $native $s[$i + 1]); $i += 2 }
                    elseif ($s[$i] -ceq '-c') { $i += 2 }
                    else { $i++ }
                }
                $risk = if ($i -lt $s.Count) { Get-GitRisk -Subcommand $s[$i] -Rest @($s | Select-Object -Skip ($i + 1)) -Redirections @($sRedirections | Select-Object -Skip ($i + 1)) }
                if ($risk) {
                    $call = "git $(@($s | Select-Object -Skip $i) -join ' ')"
                    # Only -x deletes the untracked files as well; -X leaves them, so it owes no
                    # commit. A redirection's target or a pathspec after `--` spelled `-x` is no
                    # option (PR #575's review, finding O). Nor is -e's pattern: the letters after
                    # an `e` in a cluster, or the word after one that ends in `e`, or after
                    # `--exclude` (finding S). The options end at a `--` that is no such pattern:
                    # `-e --` excludes `--` (finding U).
                    $options = @(Remove-Redirection @($s | Select-Object -Skip ($i + 1)) @($sRedirections | Select-Object -Skip ($i + 1)))
                    $deletesUntracked = $false
                    for ($k = 0; $k -lt $options.Count; $k++) {
                        if ($options[$k] -ceq '--') { break }
                        if ($options[$k] -ceq '--exclude') { $k++; continue }
                        if ($options[$k] -cnotmatch '^-[^-]') { continue }
                        $cluster = @($options[$k].Substring(1) -csplit 'e', 2)
                        if ($cluster[0] -cmatch 'x') { $deletesUntracked = $true }
                        if ($cluster.Count -eq 2 -and $cluster[1] -eq '') { $k++ }
                    }
                    $refusal = $unchecked = $null
                    foreach ($b in $judged) {
                        $at = $b.Dir
                        # A whole path after -C says where the call runs, a lost move or not.
                        $known = -not $b.Lost
                        foreach ($p in @($atPath | Where-Object { $_ })) {
                            $at = [IO.Path]::GetFullPath($p, $at)
                            if ([IO.Path]::IsPathFullyQualified($p)) { $known = $true }
                        }
                        if (-not $known) { $unchecked ??= "$($b.Lost), so where ``$call`` runs after it could not be told.$(& $tells $b 'It may run there because')"; continue }
                        $tree = Get-TreeState $at -Ignored:($risk -eq 'ignored')
                        if (-not $tree) { $unchecked ??= "git could not read a working tree at $at for ``$call``.$(& $tells $b 'It may run there because')"; continue }
                        # A refusal names the moves of each branch judged at this place, so a move
                        # skipped is named beside one that ran (finding F).
                        $here = @{ Notes = @($judged | Where-Object { $_.Dir -eq $b.Dir -and $_.Lost -eq $b.Lost } | ForEach-Object { $_.Notes } | Select-Object -Unique) }
                        if ($risk -eq 'ignored' -and ($tree.Untracked -or $tree.Ignored)) {
                            $refusal = @{ Refuse = "``$call`` would delete the untracked and ignored files in $($tree.Top), which are what it deletes.$(& $tells $here)"; Ignored = $tree.Ignored; Untracked = $tree.Untracked -and $deletesUntracked; Top = $tree.Top }
                        }
                        elseif ($risk -eq 'dirty' -and $tree.Dirty) {
                            $refusal = @{ Refuse = "``$call`` would discard, overwrite or hide uncommitted work in $($tree.Top): a tracked file there has changed, staged or not.$(& $tells $here)" }
                        }
                        elseif ($risk -eq 'untracked' -and $tree.Untracked) {
                            $refusal = @{ Refuse = "``$call`` would delete the untracked files in $($tree.Top), which are what it deletes.$(& $tells $here)" }
                        }
                        if ($refusal) { return $refusal }
                    }
                    if ($unchecked) { return @{ Unchecked = $unchecked.TrimEnd('.') } }
                }
            }
            $branches = & $keep $next
        }
        # What the operator does to each branch. The end of an and-or list drops a failed move's
        # branch: a move that fails is not read (#572's brief), only an `||` that answers one.
        $op = $w.Op
        # A line break straight after `&&` or `||` goes on with the and-or list, in either shell:
        # it ends no skip (PR #576's review, finding C). One after a command, an assignment alone
        # too, ends the list (finding K).
        if ($op -eq "`n" -and -not $had -and $waits) { continue }
        $waits = $op -in '&&', '||'
        if ($op -in '(', '{') { $flips.Push($flip) }
        # A `)` or `}` with none open, which neither shell runs, flips nothing.
        $flipGroup = $false
        if ($op -in ')', '}') { $null = $flips.TryPop([ref] $flipGroup) }
        $next = [Collections.Generic.List[hashtable]]::new()
        foreach ($b in $branches) {
            if ($op -in '(', '{') {
                if ($b.Skip) { $b.Depth++ }
                elseif ($op -eq '(' -and $GitBash) { $b.Saved = @($b.Saved) + , @{ Dir = $b.Dir; Lost = $b.Lost; Pushed = $b.Pushed; Notes = $b.Notes } }
                else { $b.Saved = @($b.Saved) + , $null }
                $next.Add($b); continue
            }
            if ($op -in ')', '}') {
                if ($b.Skip) {
                    if ($b.Depth -gt 0) { $b.Depth-- }
                    if ($b.Depth -eq 0) { $b.Skip = $false }
                    $next.Add($b); continue
                }
                # A branch that ran the group has its result flipped by a `!` before it; one that
                # skipped it whole, above, has not.
                $open = @($b.Saved).Count
                if ($flipGroup) {
                    $b = & $copy $b @{ Status = $flipped[$b.Status] }
                    # A move that failed in the group is answered by the other operator once the
                    # group's result is flipped (PR #587's review, finding C); one that failed
                    # before the group is not (finding J).
                    if ($b.Failed -and $b.FailedIn -ge $open) {
                        $n = @($b.Notes)
                        for ($i = $n.Count - 1; $i -ge 0; $i--) {
                            if ($n[$i] -match ', before `(&&|\|\|)`, may fail$') {
                                $other = if ($Matches[1] -eq '&&') { '||' } else { '&&' }
                                $n[$i] = $n[$i] -replace '`(&&|\|\|)`, may fail$', "``$other``, may fail"
                                break
                            }
                        }
                        $b.Notes = $n
                    }
                }
                if (@($b.Saved).Count) {
                    $was = @($b.Saved)[-1]
                    $b.Saved = @($b.Saved | Select-Object -SkipLast 1)
                    # A subshell's moves end at its `)`, under the Bash tool (#572), and so does a
                    # push made in it, which may not move at all (PR #576's review, finding A).
                    if ($was -and ($was.Dir -ne $b.Dir -or $was.Lost -ne $b.Lost)) {
                        $note = if ($b.Last) { "``$($b.Last)`` ends with its subshell, at the ``)``" } else { 'a move inside parentheses ends with its subshell, at the `)`' }
                        $b = & $copy $b @{ Dir = $was.Dir; Lost = $was.Lost; Pushed = $was.Pushed; Notes = @($was.Notes) + $note }
                    }
                    elseif ($was) { $b = & $copy $b @{ Pushed = $was.Pushed } }
                }
                # A move that failed in the group failed, once it ends, in the group around it.
                if ($open -and $b.FailedIn -ge $open) { $b = & $copy $b @{ FailedIn = $open - 1 } }
                $next.Add($b); continue
            }
            if ($b.Skip -and $b.Depth -gt 0) { $next.Add($b); continue }
            if ($op -in '&&', '||') {
                $runs = if ($op -eq '&&') { 'ok' } else { 'fail' }
                if ($b.Status -eq 'unknown') {
                    $next.Add((& $copy $b @{ Status = $runs; Skip = $false }))
                    $next.Add((& $copy $b @{ Status = $(if ($runs -eq 'ok') { 'fail' } else { 'ok' }); Skip = $true; SkipBy = $op }))
                }
                else { $b.Skip = $b.Status -ne $runs; $b.SkipBy = $op; $next.Add($b) }
                continue
            }
            # `;`, `&`, `|` and a line break end the and-or list; the next command runs anyway.
            if ($b.Failed) { continue }
            $b.Skip = $false
            $next.Add($b)
        }
        $branches = & $keep $next
        if (@($branches).Count -gt 64) { return @{ Unchecked = 'its moves branch more ways than this follows' } }
        if (-not @($branches).Count) { break }
    }
    $null
}

# The JSON that tells the agent a command was let through unchecked, and why.
function Format-Unchecked {
    param([string] $Why)
    $text = "refuse-git-discard: $Why, so this command was NOT checked for discarding uncommitted work."
    @{ systemMessage = $text; hookSpecificOutput = @{ hookEventName = 'PreToolUse'; additionalContext = $text } } | ConvertTo-Json -Compress
}

if ($SelfTest) {
    # Said first, not lost in the error of the first case that calls into it.
    if ($loadError) { Write-Host "FAILED - self-test: hook-matcher.ps1, beside this script, could not be loaded ($loadError)."; exit 1 }
    $temp = Join-Path ([IO.Path]::GetTempPath()) "refuse-git-discard-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    $repo = Join-Path $temp 'repo'; $clean = Join-Path $temp 'clean'; $outside = Join-Path $temp 'outside'
    New-Item -ItemType Directory -Path $repo, $clean, $outside -Force | Out-Null
    $failures = 0; $n = 0
    $check = {
        param([string] $Name, [bool] $Ok, [string] $Said)
        $script:n++
        Write-Host ("self-test {0}: {1} -- {2}" -f $script:n, $Name, $(if ($Ok) { 'ok' } else { 'FAILED' }))
        if (-not $Ok) { $script:failures++; if ($Said) { Write-Host "    $Said" } }
    }
    $verdict = { param($r) if (-not $r) { 'through' } elseif ($r.ContainsKey('Refuse')) { 'refused' } else { 'unchecked' } }
    try {
        foreach ($r in $repo, $clean) {
            git -C $r init --quiet; if ($LASTEXITCODE) { throw 'git init failed; the self-test needs git.' }
            git -C $r config user.email self-test@example.com; git -C $r config user.name self-test
            Set-Content -LiteralPath (Join-Path $r 'a.txt') -Value 'one'
            New-Item -ItemType Directory -Path (Join-Path $r 'sub'), (Join-Path $r '#sub') | Out-Null
            Set-Content -LiteralPath (Join-Path $r 'sub/b.txt') -Value 'one'
            Set-Content -LiteralPath (Join-Path $r '.gitignore') -Value '*.log'
            git -C $r add -A; git -C $r commit --quiet -m one; git -C $r branch other
        }
        $dirty = { Set-Content -LiteralPath (Join-Path $repo 'a.txt') -Value 'two' }
        $tidy = { git -C $repo checkout --quiet -- a.txt }
        $refused = 'git checkout other', 'git checkout -- a.txt', 'git checkout --detach', 'git switch other',
            'git reset --hard', 'git reset --merge', 'git reset --keep', 'git restore a.txt',
            'git restore --staged --worktree a.txt', 'git stash', 'git stash push -m keep', 'git stash -u',
            # A redirection is not the stash's argument; an assignment after `git` does not lead it.
            'git stash 2>&1', 'git stash > stash.log', 'git stash 2>/dev/null', 'git stash push -m note=wip'
        $through = 'git switch -c keep', 'git checkout -b keep', 'git reset --soft HEAD', 'git reset', 'git reset HEAD a.txt',
            'git restore --staged a.txt', 'git restore -S a.txt', 'git stash list', 'git stash list 2>&1', 'git status',
            'git checkout', 'git clean -fd'
        foreach ($c in $refused) {
            & $dirty; $onDirty = & $verdict (Get-GitRefusal $c $repo)
            & $tidy; $onClean = & $verdict (Get-GitRefusal $c $repo)
            & $check "``$c``: refused on a dirty tree, let through on a clean one" ($onDirty -eq 'refused' -and $onClean -eq 'through') "dirty: $onDirty, clean: $onClean"
        }
        & $dirty
        foreach ($c in $through) {
            $got = & $verdict (Get-GitRefusal $c $repo)
            & $check "``$c``: let through on a dirty tree" ($got -eq 'through') $got
        }
        git -C $repo add a.txt; & $tidy
        $staged = & $verdict (Get-GitRefusal 'git switch other' $repo)
        git -C $repo reset --quiet; & $tidy
        & $check 'a change that is only staged makes the tree dirty' ($staged -eq 'refused') $staged
        Set-Content -LiteralPath (Join-Path $repo 'sub/new.txt') -Value 'new'
        $withNew = & $verdict (Get-GitRefusal 'git clean -fd' $repo)
        $dryRun = & $verdict (Get-GitRefusal 'git clean -n' $repo)
        $notDirty = & $verdict (Get-GitRefusal 'git reset --hard' $repo)
        Remove-Item -LiteralPath (Join-Path $repo 'sub/new.txt')
        $without = & $verdict (Get-GitRefusal 'git clean -fd' $repo)
        & $check '`git clean` refused with an untracked file, a dry run too, and let through without; an untracked file alone does not make the tree dirty' ($withNew -eq 'refused' -and $dryRun -eq 'refused' -and $without -eq 'through' -and $notDirty -eq 'through') "with: $withNew, dry run: $dryRun, without: $without, reset --hard: $notDirty"
        # An ignored file only: what -x and -X delete, and a plain clean keeps.
        Set-Content -LiteralPath (Join-Path $repo 'sub/kept.log') -Value 'kept'
        $fdx = & $verdict (Get-GitRefusal 'git clean -fdx' $repo)
        $bigX = & $verdict (Get-GitRefusal 'git clean -f -X' $repo)
        $plain = & $verdict (Get-GitRefusal 'git clean -fd' $repo)
        # A quoted `&>` or `>` after `-e` is an exclude pattern, so the `-x` after it is read, under
        # either tool; just outside, a `>` as written takes `-x` as its target (PR #595's review,
        # finding K).
        $quotedPatterns = foreach ($c in "git clean -f -e '&>' -x", "git clean -f -e '>' -x", 'git clean -f > -x') {
            foreach ($bash in $false, $true) { "$c, $(if ($bash) { 'Bash' } else { 'PowerShell' }): $(& $verdict (Get-GitRefusal $c $repo -GitBash:$bash))" }
        }
        Remove-Item -LiteralPath (Join-Path $repo 'sub/kept.log')
        $noneIgnored = & $verdict (Get-GitRefusal 'git clean -fdx' $repo)
        & $check '`git clean -x` and `-X` refused with an ignored file, a plain clean not; `-x` let through with nothing ignored or untracked' ($fdx -eq 'refused' -and $bigX -eq 'refused' -and $plain -eq 'through' -and $noneIgnored -eq 'through') "-fdx: $fdx, -f -X: $bigX, -fd: $plain, -fdx with none: $noneIgnored"
        $wantPatterns = "git clean -f -e '&>' -x, PowerShell: refused", "git clean -f -e '&>' -x, Bash: refused",
            "git clean -f -e '>' -x, PowerShell: refused", "git clean -f -e '>' -x, Bash: refused",
            'git clean -f > -x, PowerShell: through', 'git clean -f > -x, Bash: through'
        & $check 'a quoted `&>` or `>` after `-e` hides no `-x`, under either tool; a `>` as written takes `-x` as its target' (($quotedPatterns -join "`n") -ceq ($wantPatterns -join "`n")) ($quotedPatterns -join ' | ')
        & $dirty
        $compound = 'git status && git reset --hard', 'git log -1; git stash', "echo x |`ngit checkout other", '(git switch other)',
            'MSYS_NO_PATHCONV=1 git checkout other', '& git reset --hard', 'git -c core.quotePath=false checkout other'
        foreach ($c in $compound) {
            $got = & $verdict (Get-GitRefusal $c $repo)
            & $check "a form in ``$($c -replace "`n", '\n')`` is found" ($got -eq 'refused') $got
        }
        $quoted = & $verdict (Get-GitRefusal 'git commit -m "never git reset --hard"; echo git checkout other' $repo)
        & $check 'a form inside quotes, or not where a command stands, is not a git call' ($quoted -eq 'through') $quoted
        $cases = [ordered]@{
            "``git -C`` to the dirty tree, from outside any repository" = @("git -C `"$repo`" reset --hard", $outside, 'refused')
            "``git -C`` to a clean tree, from the dirty one" = @("git -C `"$clean`" reset --hard", $repo, 'through')
            "``git -C`` relative, from the dirty tree's parent" = @('git -C repo checkout other', $temp, 'refused')
            'a `cd` into the dirty tree earlier in the command' = @("cd `"$repo`" && git switch other", $outside, 'refused')
            'a `cd` out of the dirty tree to a clean one' = @('cd ../clean; git switch other', $repo, 'through')
            'a git call outside any repository' = @('git reset --hard', $outside, 'unchecked')
            'a git call naming --git-dir' = @("git --git-dir=$repo/.git reset --hard", $repo, 'unchecked')
            'an unpaired quote around a git call' = @('git checkout "other', $repo, 'unchecked')
            'an unpaired quote with no git in it' = @('echo "x', $repo, 'through')
            'a command with no git call' = @('ls -la', $repo, 'through')
        }
        foreach ($name in $cases.Keys) {
            $c = $cases[$name]; $got = Get-GitRefusal $c[0] $c[1]
            $said = & $verdict $got
            & $check "${name}: $($c[2])" ($said -eq $c[2]) "$said $(if ($got) { $got.Values })"
        }
        # A Git Bash path to the dirty tree, as `/c/Users/...`, from a directory on the same drive
        # outside any repository (#529): under the Bash tool read as `C:/...` on Windows, not as
        # `C:\c\Users\...`; under any other tool read as written, where git finds no tree, so NOT
        # checked (Truls, 2026-12-06, PR #564's review, finding A): pwsh's `Set-Location /c/x`
        # fails, and the git call after it runs where the session stood.
        $bash = $repo -replace '\\', '/' -replace '^([a-zA-Z]):', { '/' + $_.Groups[1].Value.ToLower() }
        # Quoted, so a temp folder whose path holds a space is still one word.
        foreach ($c in "cd '$bash' && git restore a.txt", "git -C '$bash' restore a.txt") {
            if (-not $IsWindows) { & $check "``$($c -replace [regex]::Escape($bash), '/<drive>/...')``: skipped, a Git Bash path is read as one on Windows only" $true ''; continue }
            $asBash = Get-GitRefusal $c $outside -GitBash
            $asOther = Get-GitRefusal $c $outside
            & $check "``$c``, a Git Bash path to the dirty tree: refused under the Bash tool, NOT checked under another" ((& $verdict $asBash) -eq 'refused' -and (& $verdict $asOther) -eq 'unchecked') "Bash: $(& $verdict $asBash) $(if ($asBash) { $asBash.Values }) | other: $(& $verdict $asOther) $(if ($asOther) { $asOther.Values })"
        }
        # A move Git Bash has no command for, as `Set-Location`, fails there, and the git call after
        # it runs where the session stood: under the Bash tool NOT checked, whatever the path names
        # (Truls, 2026-12-07, PR #564's review, finding J). From the dirty tree to the clean one, a
        # move read as made would let it through; `cd` to the clean one is still read as a move.
        foreach ($move in 'Set-Location', 'sl', 'Push-Location', 'chdir') {
            $c = "$move '$clean'; git restore a.txt"
            $asBash = Get-GitRefusal $c $repo -GitBash
            & $check "``$move <clean>; git restore a.txt`` from the dirty tree under the Bash tool: NOT checked" ((& $verdict $asBash) -eq 'unchecked') "$(& $verdict $asBash) $(if ($asBash) { $asBash.Values })"
        }
        $c = "Set-Location '$clean'; git restore a.txt"
        $asOther = Get-GitRefusal $c $repo
        & $check "``Set-Location <clean>; git restore a.txt`` from the dirty tree under another tool: through, the move read as made" ((& $verdict $asOther) -eq 'through') "$(& $verdict $asOther) $(if ($asOther) { $asOther.Values })"
        $c = "cd '$clean'; git restore a.txt"
        $asBash = Get-GitRefusal $c $repo -GitBash
        & $check "``cd <clean>; git restore a.txt`` from the dirty tree under the Bash tool: through, the move read as made" ((& $verdict $asBash) -eq 'through') "$(& $verdict $asBash) $(if ($asBash) { $asBash.Values })"
        $c = "Set-Location '$clean'; ls"
        $asBash = Get-GitRefusal $c $repo -GitBash
        & $check "``Set-Location <clean>; ls`` under the Bash tool: through in silence, as no git call follows" ($null -eq $asBash) "$(& $verdict $asBash) $(if ($asBash) { $asBash.Values })"
        # After a lost move, a whole path in `git -C` or a later `cd` or `pushd` says where git
        # runs again, so the dirty tree is refused; a relative one, read against a place not known,
        # is still NOT checked (Truls, 2026-12-07, PR #564's review, finding N). Run from the temp
        # folder, where `repo` names the dirty tree, so reading a relative path as made would
        # refuse it.
        $lost = [ordered] @{
            "Set-Location '$clean'; git -C '$repo' restore a.txt" = 'refused'
            "Set-Location '$clean'; cd '$repo' && git restore a.txt" = 'refused'
            "Set-Location '$clean'; pushd '$repo' && git restore a.txt" = 'refused'
            "Set-Location '$clean'; git -C repo restore a.txt" = 'unchecked'
            "Set-Location '$clean'; cd repo && git restore a.txt" = 'unchecked'
        }
        foreach ($c in $lost.Keys) {
            $asBash = Get-GitRefusal $c $temp -GitBash
            $shown = $c.Replace("'$clean'", '<clean>').Replace("'$repo'", '<dirty>')
            & $check "``$shown`` under the Bash tool: $($lost[$c])" ((& $verdict $asBash) -eq $lost[$c]) "$(& $verdict $asBash) $(if ($asBash) { $asBash.Values })"
        }
        # A move that may not run, or is undone, is not read as lasting (#572, ruled at triage
        # 2026-12-07): a git call that may run either way is judged at both places, `popd` returns
        # to where the matching `pushd` started, and under the Bash tool a move inside parentheses
        # ends at the `)`. Each: the command, where it runs from, the tool, the verdict, and the
        # words the reason must hold, naming the move.
        $moves = @(
            @("false && cd '$clean'; git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'``, after ``&&``, may not run"),
            @("pushd '$clean'; popd; git restore a.txt", $repo, 'Bash', 'refused', "``popd`` returns to where ``pushd '$clean'`` started"),
            # A move of two words or more named whole.
            @("false && cd -P '$clean'; git restore a.txt", $repo, 'Bash', 'refused', "``cd -P '$clean'``, after ``&&``, may not run"),
            @("Set-Location '$clean'; false && cd '$clean'; git restore a.txt", $repo, 'Bash', 'unchecked', "``cd '$clean'``, after ``&&``, may not run"),
            @("Set-Location '$clean'; pushd '$clean'; popd; git restore a.txt", $repo, 'Bash', 'unchecked', "``popd`` returns to where ``pushd '$clean'`` started"),
            @("false && cd '$clean'; git restore a.txt", $repo, 'PowerShell', 'refused', "``cd '$clean'``, after ``&&``, may not run"),
            # A line break after `&&` or `||` goes on with the list; one after a command ends it.
            @("false &&`n  cd '$clean'; git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'``, after ``&&``, may not run"),
            @("true ||`n  cd '$clean'; git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'``, after ``||``, may not run"),
            @("false &&`n  Set-Location '$clean'; git restore a.txt", $repo, 'PowerShell', 'refused', "``Set-Location '$clean'``, after ``&&``, may not run"),
            @("false`n  cd '$clean'; git restore a.txt", $repo, 'Bash', 'through', ''),
            @("cd '$clean' && ls`n  git restore a.txt", $repo, 'Bash', 'through', ''),
            # A line break after a group's `}`, with no command between, still ends the list.
            @("cd '$clean' && { ls; }`n  git restore a.txt", $repo, 'Bash', 'through', ''),
            # An assignment alone is a command, so a line break after it ends the list.
            @("false && X=1`n  cd '$clean'; git restore a.txt", $repo, 'Bash', 'through', ''),
            @("pushd '$clean'; popd || X=1`n  cd '$repo'; git restore a.txt", $clean, 'Bash', 'refused', ''),
            @("Push-Location '$clean'; Pop-Location; git restore a.txt", $repo, 'PowerShell', 'refused', "``Pop-Location`` returns to where ``Push-Location '$clean'`` started"),
            @("cd '$clean' && git restore a.txt", $repo, 'Bash', 'through', ''),
            @("cd '$repo' && git restore a.txt", $clean, 'Bash', 'refused', ''),
            @("cd '$clean' || git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'``, before ``||``, may fail"),
            @("cd '$repo' || git restore a.txt", $clean, 'Bash', 'through', ''),
            @("(cd '$clean'); git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'`` ends with its subshell, at the ``)``"),
            @("(cd '$clean' && git restore a.txt)", $repo, 'Bash', 'through', ''),
            @("(Set-Location '$clean'); git restore a.txt", $repo, 'PowerShell', 'through', ''),
            # A lost move, or a popd, inside a subshell ends there under the Bash tool, named.
            @("(Set-Location '$clean'); git restore a.txt", $repo, 'Bash', 'refused', "``Set-Location '$clean'`` ends with its subshell, at the ``)``"),
            @("(popd); git restore a.txt", $repo, 'Bash', 'refused', '`popd` ends with its subshell, at the `)`'),
            # A push inside a subshell ends there too, one that does not move included.
            @("pushd '$clean'; (pushd .); popd; git restore a.txt", $repo, 'Bash', 'refused', "``popd`` returns to where ``pushd '$clean'`` started"),
            @("{ cd '$clean'; }; git restore a.txt", $repo, 'Bash', 'through', ''),
            @("false && (cd '$clean'; ls); git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'``, after ``&&``, may not run"),
            # A group skipped whole, not its first command alone: else the move after it is run.
            # A move in it is named as one that may not run, beside the subshell's end where both
            # are judged at one place; and a relative move keeps the notes before it.
            @("false && { ls; cd '$clean'; }; git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'``, after ``&&``, may not run"),
            @("false && (cd '$clean'); git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'`` ends with its subshell, at the ``)``; and ``cd '$clean'``, after ``&&``, may not run"),
            @("false && cd '$clean'; cd sub; git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'``, after ``&&``, may not run"),
            @("pushd '$clean'; pushd '$repo'; popd; git restore a.txt", $temp, 'Bash', 'through', ''),
            @("popd; git restore a.txt", $repo, 'Bash', 'unchecked', '`popd` has no `pushd` before it'),
            # A pushd or popd with an option, a bare pushd and `cd -` leave the place not known,
            # and the stack: a popd after them does not say where the shell stands again.
            @("pushd '$clean'; pushd '$repo'; popd +1; git restore a.txt", $repo, 'Bash', 'unchecked', '`popd +1` moves where this does not follow'),
            @("pushd '$repo'; popd -n; git restore a.txt", $clean, 'Bash', 'unchecked', '`popd -n` moves where this does not follow'),
            @("pushd '$clean'; popd -n; popd; git restore a.txt", $repo, 'Bash', 'unchecked', '`popd -n` moves where this does not follow'),
            @("pushd -n '$clean'; git restore a.txt", $repo, 'Bash', 'unchecked', "``pushd -n '$clean'`` moves where this does not follow"),
            @("pushd -n '$clean'; popd; git restore a.txt", $repo, 'Bash', 'unchecked', "``pushd -n '$clean'`` moves where this does not follow"),
            @("pushd '$clean'; pushd; git restore a.txt", $repo, 'Bash', 'unchecked', '`pushd` moves where this does not follow'),
            @("cd '$repo'; cd '$clean'; cd -; git restore a.txt", $clean, 'Bash', 'unchecked', '`cd -` moves where this does not follow'),
            # Not so a redirection or a comment, the options' end, or pwsh's own parameters.
            @("pushd -- '$repo'; git restore a.txt", $clean, 'Bash', 'refused', ''),
            @("pushd '$clean'; popd > /dev/null; git restore a.txt", $repo, 'Bash', 'refused', "``popd`` returns to where ``pushd '$clean'`` started"),
            @("pushd '$clean'; popd # back`ngit restore a.txt", $repo, 'Bash', 'refused', "``popd`` returns to where ``pushd '$clean'`` started"),
            # A word in quotes that opens `#` is no comment.
            @("pushd '#sub'; git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("pushd '$repo'; popd '#x'; git restore a.txt", $clean, 'Bash', 'unchecked', '`popd #x` moves where this does not follow'),
            @("pushd '$repo'; popd -n > /dev/null; git restore a.txt", $clean, 'Bash', 'unchecked', "``popd -n > '/dev/null'`` moves where this does not follow"),
            @("pushd -Path '$repo'; git restore a.txt", $clean, 'PowerShell', 'refused', ''),
            @("pushd -LiteralPath '$repo'; git restore a.txt", $clean, 'PowerShell', 'refused', ''),
            # A pushd with no target is not known, named, under either tool.
            @("pushd; git restore a.txt", $repo, 'PowerShell', 'unchecked', '`pushd` moves where this does not follow'),
            @("pushd -- -n; git restore a.txt", $repo, 'Bash', 'unchecked', '`pushd -- -n` moves where this does not follow'),
            @("pushd '$clean'; popd -PassThru; git restore a.txt", $repo, 'PowerShell', 'refused', "``popd`` returns to where ``pushd '$clean'`` started"),
            @("Pop-Location; git restore a.txt", $repo, 'PowerShell', 'unchecked', '`Pop-Location` has no `Push-Location` before it'),
            @("Push-Location '$clean'; Pop-Location; git restore a.txt", $repo, 'Bash', 'unchecked', '`Pop-Location` is no Git Bash command'),
            # Git Bash's `cd`, `pushd` and `popd` are lowercase alone; in any other case each is
            # no command there, after a keyword too (#590). Under the PowerShell tool `CD` is
            # pwsh's `cd`, and a git call is found in any case under either.
            @("CD '$clean'; git restore a.txt", $repo, 'Bash', 'unchecked', '`CD` is no Git Bash command'),
            @("Cd '$clean'; git restore a.txt", $repo, 'Bash', 'unchecked', '`Cd` is no Git Bash command'),
            @("PUSHD '$clean'; git restore a.txt", $repo, 'Bash', 'unchecked', '`PUSHD` is no Git Bash command'),
            @("pushd '$repo'; POPD; git restore a.txt", $clean, 'Bash', 'unchecked', '`POPD` is no Git Bash command'),
            @("if CD '$clean'; then :; fi; git restore a.txt", $repo, 'Bash', 'unchecked', '`CD` is no Git Bash command'),
            # Each other place a command stands: after `;`, `!`, an assignment, in a group and in
            # a subshell (PR #594's review, finding F).
            @("true; CD '$clean'; git restore a.txt", $repo, 'Bash', 'unchecked', '`CD` is no Git Bash command'),
            @("! CD '$clean'; git restore a.txt", $repo, 'Bash', 'unchecked', '`CD` is no Git Bash command'),
            @("X=1 CD '$clean'; git restore a.txt", $repo, 'Bash', 'unchecked', '`CD` is no Git Bash command'),
            @("{ CD '$clean'; }; git restore a.txt", $repo, 'Bash', 'unchecked', '`CD` is no Git Bash command'),
            @("( CD '$clean'; git restore a.txt )", $repo, 'Bash', 'unchecked', '`CD` is no Git Bash command'),
            # After `&&` or `||` the path that skips `CD` is judged too, in the dirty tree, and its
            # refusal wins (#572), as bash, `CD` failing, stays there (PR #594's review, B).
            @("true && CD '$clean'; git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("false || CD '$clean'; git restore a.txt", $repo, 'Bash', 'refused', ''),
            # What the change turned, each as #590 ruled (PR #594's review, finding A): refused to
            # NOT checked, a git call after `||` running in the dirty tree as bash runs it, and one
            # from the clean tree; NOT checked to refused, `POPD` leaving the stack for `popd`.
            @("CD '$clean' || git restore a.txt", $repo, 'Bash', 'unchecked', '`CD` is no Git Bash command'),
            @("CD '$repo'; git restore a.txt", $clean, 'Bash', 'unchecked', '`CD` is no Git Bash command'),
            @("pushd '$clean'; POPD; popd; git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("cd '$clean'; git restore a.txt", $repo, 'Bash', 'through', ''),
            @("GIT restore a.txt", $repo, 'Bash', 'refused', ''),
            @("CD '$clean'; git restore a.txt", $repo, 'PowerShell', 'through', ''),
            # A move with no target, of any kind, under either tool, leaves the place not known,
            # named; a comment is no target (#582). A bare Push-Location leaves the stack not
            # known too.
            @("cd; git restore a.txt", $repo, 'Bash', 'unchecked', '`cd` moves where this does not follow'),
            @("cd -- # here`ngit restore a.txt", $repo, 'Bash', 'unchecked', '`cd -- # here` moves where this does not follow'),
            @("Push-Location; git restore a.txt", $repo, 'PowerShell', 'unchecked', '`Push-Location` moves where this does not follow'),
            @("Set-Location; git restore a.txt", $repo, 'PowerShell', 'unchecked', '`Set-Location` moves where this does not follow'),
            @("sl; git restore a.txt", $repo, 'PowerShell', 'unchecked', '`sl` moves where this does not follow'),
            @("chdir > out.log; git restore a.txt", $repo, 'PowerShell', 'unchecked', '`chdir > out.log` moves where this does not follow'),
            @("Push-Location; Pop-Location; git restore a.txt", $repo, 'PowerShell', 'unchecked', '`Push-Location` moves where this does not follow'),
            @("pushd # here`ngit restore a.txt", $repo, 'PowerShell', 'unchecked', '`pushd # here` moves where this does not follow'),
            @("pushd # here`ngit restore a.txt", $repo, 'Bash', 'unchecked', '`pushd # here` moves where this does not follow'),
            # An empty word is a target, which leaves the shell where it stands (PR #587's review,
            # finding B).
            @("cd ''; git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("cd ''; git restore a.txt", $repo, 'PowerShell', 'refused', ''),
            # Under the Bash tool a command after `!` runs as without it, and `!` flips which side
            # of `&&` and `||` runs after it, a group's or a subshell's at its end (#582).
            @("! git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("! git restore a.txt", $clean, 'Bash', 'through', ''),
            @("! ! git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("! cd '$repo' || git restore a.txt", $clean, 'Bash', 'refused', "``! cd '$repo'`` is read as made, its result flipped by ``!``"),
            @("! cd '$clean' && git restore a.txt", $repo, 'Bash', 'refused', "``! cd '$clean'``, before ``&&``, may fail"),
            @("! cd '$repo' && git restore a.txt", $clean, 'Bash', 'through', ''),
            @("! ! cd '$repo' && git restore a.txt", $clean, 'Bash', 'refused', ''),
            @("! { git restore a.txt; }", $repo, 'Bash', 'refused', ''),
            @("! { cd '$repo'; }; git restore a.txt", $clean, 'Bash', 'refused', ''),
            @("! (cd '$repo'); git restore a.txt", $clean, 'Bash', 'through', ''),
            @("! { cd '$repo'; } || git restore a.txt", $clean, 'Bash', 'refused', ''),
            @("! { cd '$repo'; } && git restore a.txt", $clean, 'Bash', 'through', ''),
            # A move that failed in a group whose result `!` flips is answered by `&&`.
            @("! (cd '$clean') && git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'``, before ``&&``, may fail"),
            @("(cd '$clean') || git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'``, before ``||``, may fail"),
            # One that failed before the flipped group keeps its operator (finding J), and one
            # that failed in a group inside it is answered by `&&`.
            @("cd '$clean' || ! (ls) && git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'``, before ``||``, may fail"),
            @("(cd '$clean') || ! (ls) && git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'``, before ``||``, may fail"),
            @("! ( (cd '$clean') ) && git restore a.txt", $repo, 'Bash', 'refused', "``cd '$clean'``, before ``&&``, may fail"),
            # A group skipped whole is not flipped: its result is the skip's, here the popd's.
            @("pushd '$clean'; popd || ! { ls; } || cd '$repo'; git restore a.txt", $clean, 'Bash', 'through', ''),
            @("pushd '$clean'; popd || ! ls || cd '$repo'; git restore a.txt", $clean, 'Bash', 'through', ''),
            # A subshell's result is flipped at its `)`: popd made, so `&&` is skipped.
            @("pushd .; ! (popd) && cd '$repo'; git restore a.txt", $clean, 'Bash', 'through', ''),
            # Under the PowerShell tool `!` is read as before: a word, so no git call follows it.
            @("! git restore a.txt", $repo, 'PowerShell', 'through', ''),
            # Under the Bash tool a command after a shell keyword is read as the command, a `!`
            # among the keywords as above (#588).
            @("if git restore a.txt; then :; fi", $repo, 'Bash', 'refused', ''),
            @("if ! git restore a.txt; then :; fi", $repo, 'Bash', 'refused', ''),
            @("if true; then git restore a.txt; fi", $repo, 'Bash', 'refused', ''),
            @("if false; then :; else git restore a.txt; fi", $repo, 'Bash', 'refused', ''),
            @("if false; then :; elif git restore a.txt; then :; fi", $repo, 'Bash', 'refused', ''),
            @("while git restore a.txt; do break; done", $repo, 'Bash', 'refused', ''),
            @("until git restore a.txt; do :; done", $repo, 'Bash', 'refused', ''),
            @("for x in 1; do git restore a.txt; done", $repo, 'Bash', 'refused', ''),
            @("time git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("time -p git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("time ! git restore a.txt", $repo, 'Bash', 'refused', ''),
            # `-p` is time's option alone, and a `time` that ends the command times nothing. A `--`
            # after `time` or `time -p` ends its options, and an option after `--` is a command.
            @("if -p git restore a.txt; then :; fi", $repo, 'Bash', 'through', ''),
            @("time; git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("time -- git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("time -p -- git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("time -- -p git restore a.txt", $repo, 'Bash', 'through', ''),
            @("if -- git restore a.txt; then :; fi", $repo, 'Bash', 'through', ''),
            @("! time git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("if git restore a.txt; then :; fi", $clean, 'Bash', 'through', ''),
            @("time git restore a.txt", $clean, 'Bash', 'through', ''),
            # A move after a keyword is not followed, so where the shell stands after it is not
            # known, named.
            @("if cd '$repo'; then git restore a.txt; fi", $clean, 'Bash', 'unchecked', "``if cd '$repo'`` moves after a shell keyword"),
            @("if cd '$repo'; then :; fi; git restore a.txt", $clean, 'Bash', 'unchecked', "``if cd '$repo'`` moves after a shell keyword"),
            @("while cd '$repo'; do break; done; git restore a.txt", $clean, 'Bash', 'unchecked', "``while cd '$repo'`` moves after a shell keyword"),
            @("time cd '$repo'; git restore a.txt", $clean, 'Bash', 'unchecked', "``time cd '$repo'`` moves after a shell keyword"),
            @("if pushd '$repo'; then git restore a.txt; fi", $clean, 'Bash', 'unchecked', "``if pushd '$repo'`` moves after a shell keyword"),
            @("pushd '$clean'; if popd; then git restore a.txt; fi", $repo, 'Bash', 'unchecked', '`if popd` moves after a shell keyword'),
            @("if false; then cd '$clean'; fi; git restore a.txt", $repo, 'Bash', 'unchecked', "``then cd '$clean'`` moves after a shell keyword"),
            # Just outside: a word that only starts like a keyword, one in capitals, which bash runs
            # as a command it does not have, or a keyword as an argument.
            @("iffy git restore a.txt", $repo, 'Bash', 'through', ''),
            @("IF git restore a.txt", $repo, 'Bash', 'through', ''),
            @("timer git restore a.txt", $repo, 'Bash', 'through', ''),
            @("dog git restore a.txt", $repo, 'Bash', 'through', ''),
            @("echo if git restore a.txt", $repo, 'Bash', 'through', ''),
            # Under the PowerShell tool keywords are read as before: an `if`'s body is a group.
            @("if (`$true) { git restore a.txt }", $repo, 'PowerShell', 'refused', ''),
            # Under the Bash tool a redirection before the command, among its assignments or
            # after a keyword, is passed over with its target, and the command read (#591).
            @(">out git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("> out git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("2>err git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("X=1 >out git restore a.txt", $repo, 'Bash', 'refused', ''),
            @(">out X=1 git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("if >out git restore a.txt; then :; fi", $repo, 'Bash', 'refused', ''),
            @(">out cd '$clean'; git restore a.txt", $repo, 'Bash', 'through', ''),
            # A capitalised move after it is no Git Bash command, as alone (#590; PR #594's
            # review, finding C).
            @(">out CD '$clean'; GIT restore a.txt", $repo, 'Bash', 'unchecked', '`CD` is no Git Bash command'),
            # One that duplicates a descriptor is one word, its `&` no operator, before the
            # command or after it.
            @("2>&1 git restore a.txt", $repo, 'Bash', 'refused', ''),
            @(">&2 git restore a.txt", $repo, 'Bash', 'refused', ''),
            @(">& out git restore a.txt", $repo, 'Bash', 'refused', ''),
            @(">| out git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("cd '$clean' 2>&1; git restore a.txt", $repo, 'Bash', 'through', ''),
            # One before the move's target, which the move still reaches: NOT checked before #591,
            # the `&` an operator (PR #595's review, finding F).
            @("cd 2>&1 '$clean'; git restore a.txt", $repo, 'Bash', 'through', ''),
            # Just outside: an `&` or `|` after the redirection's word is an operator (PR #595's
            # review, finding E).
            @("echo 2>&1 & git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("echo >| b | git restore a.txt", $repo, 'Bash', 'refused', ''),
            # An escaped `>` or `<` is no redirection: the `&` or `|` after it is an operator, and
            # the git call after that is read; under the PowerShell tool so too, by its backtick.
            # After an escaped backslash a `>|` is one (PR #595's review, finding A), here
            # writing to a file named `git`: were its `|` an operator, the git call after it
            # would be refused (finding M).
            @('echo \>| git restore a.txt', $repo, 'Bash', 'refused', ''),
            @('echo \>& git restore a.txt', $repo, 'Bash', 'refused', ''),
            @('echo \<& git restore a.txt', $repo, 'Bash', 'refused', ''),
            @('echo `>| git restore a.txt', $repo, 'PowerShell', 'refused', ''),
            @('echo `>& git restore a.txt', $repo, 'PowerShell', 'refused', ''),
            # Under the PowerShell tool `>&` splits as before #591, its `&` an operator; pwsh
            # fails to parse this call, so its refusal stops nothing that would run.
            @('echo x >& git restore a.txt', $repo, 'PowerShell', 'refused', ''),
            @('echo \\>|git restore a.txt', $repo, 'Bash', 'through', ''),
            # `&>` and `&>>` are redirections, before the command or after its name; a quoted one
            # is a word bash runs as the command; and an `&` apart from the `>` is an operator
            # (PR #595's review, finding B).
            @("&>out git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("&>> out git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("echo &>out git restore a.txt", $repo, 'Bash', 'through', ''),
            @("echo &>out cd '$clean'; git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("'>out' cd '$clean'; git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("echo & >out git restore a.txt", $repo, 'Bash', 'refused', ''),
            # A here-string's `<<<` and a here-document's `<<-` take the word after them, joined
            # or apart; just outside, `<<` alone, as before (PR #595's review, finding D).
            @("<<< x git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("<<<x git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("<<- EOF git restore a.txt", $repo, 'Bash', 'refused', ''),
            @("<< EOF git restore a.txt", $repo, 'Bash', 'refused', ''),
            # An empty here-string written as quotes is joined to its `<<<`, read as written, not
            # as the bare operator; just outside, the quotes apart (finding J).
            @("<<<'' git restore a.txt", $repo, 'Bash', 'refused', ''),
            @('<<<"" git restore a.txt', $repo, 'Bash', 'refused', ''),
            @("<<< '' git restore a.txt", $repo, 'Bash', 'refused', ''),
            # Just outside: a redirection after the command's name, which makes `git` an
            # argument; and the PowerShell tool, where pwsh has no leading redirection.
            @("echo >out git restore a.txt", $repo, 'Bash', 'through', ''),
            @(">out git restore a.txt", $repo, 'PowerShell', 'through', '')
        )
        # The script itself, with the call on stdin: a refusal is exit 2 and a reason on stderr; a
        # call it cannot check is exit 0 and the JSON on stdout; one it lets through, exit 0 and
        # nothing.
        $run = {
            param($json)
            $out = $json | & pwsh -NoProfile -File $PSCommandPath 2>&1 | Out-String
            @{ Code = $LASTEXITCODE; Text = $out }
        }
        # Each move case runs the script, as the hook runs, not Get-GitRefusal in this process: a
        # throw is NOT checked only there (PR #576's review, finding J). Several run at once, each
        # pwsh taking seconds to start, and each result is kept by its case's place in the list, so
        # the cases are checked in the list's order (Truls, 2026-12-10, on the self-test's time).
        $hook = $PSCommandPath
        $ran = @(0..($moves.Count - 1) | ForEach-Object -ThrottleLimit ([Environment]::ProcessorCount) -Parallel {
                $m = ($using:moves)[$_]
                $out = @{ tool_name = $m[2]; cwd = $m[1]; tool_input = @{ command = $m[0] } } | ConvertTo-Json -Compress | & pwsh -NoProfile -File $using:hook 2>&1 | Out-String
                @{ At = $_; Code = $LASTEXITCODE; Text = $out }
            })
        $byPlace = @($null) * $moves.Count
        foreach ($r in $ran) { $byPlace[$r.At] = $r }
        for ($k = 0; $k -lt $moves.Count; $k++) {
            $m = $moves[$k]; $r = $byPlace[$k]
            $json = try { $r.Text | ConvertFrom-Json } catch { $null }
            $got, $said = if ($r.Code -eq 2) { 'refused', $r.Text }
            elseif ($r.Code -eq 0 -and $json) { 'unchecked', [string] $json.hookSpecificOutput.additionalContext }
            elseif ($r.Code -eq 0 -and -not $r.Text.Trim()) { 'through', '' }
            else { "exit $($r.Code)", $r.Text }
            $ok = $got -eq $m[3] -and (-not $m[4] -or $said.Contains($m[4]))
            $shown = $m[0].Replace("'$clean'", '<clean>').Replace("'$repo'", '<dirty>')
            $from = if ($m[1] -eq $repo) { 'the dirty tree' } elseif ($m[1] -eq $clean) { 'the clean tree' } else { 'the temp folder' }
            & $check "``$shown`` from $from under the $($m[2]) tool, the script run: $($m[3])$(if ($m[4]) { ', the reason naming the move' })" $ok "$got $said"
        }
        # Just outside a relative move: one to a whole path says where the shell stands, so the
        # refusal names no move before it. A pushd keeps the two branches apart, which one place,
        # stack and result would merge.
        $wholeRun = & $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = "false && pushd '$clean'; cd '$repo'; git restore a.txt" } } | ConvertTo-Json -Compress)
        & $check '`false && pushd <clean>; cd <dirty>; git restore a.txt` from the dirty tree under the Bash tool, the script run: refused, naming no move' ($wholeRun.Code -eq 2 -and $wholeRun.Text -notmatch 'may not run|Judged there') "$($wholeRun.Code) $($wholeRun.Text)"
        # A move skipped is named as one that may not run, each name the hook knows; a command
        # that is no move is not, nor `CD`, `PUSHD` or `POPD` under the Bash tool, where each is
        # no move (#590).
        # A list, not a hashtable, whose keys would hold `cd` and `CD` as one. Each move's own note,
        # by its name as written, so a note naming another passes for none (PR #594's review, D).
        $wrong = @(foreach ($move in 'cd', 'chdir', 'pushd', 'sl', 'Set-Location', 'Push-Location', 'popd', 'Pop-Location', 'echo', 'CD', 'PUSHD', 'POPD') {
                $r = & $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = "false && $move '$clean'; git restore a.txt" } } | ConvertTo-Json -Compress)
                $own = [regex]::Escape("``$move '$clean'``, after ``&&``, may not run")
                $got = if ($r.Code -ne 2) { "exit $($r.Code)" } elseif ($r.Text -cmatch $own) { 'named' }
                elseif ($r.Text -match 'may not run') { 'another named' } else { 'not named' }
                if ($got -cne $(if ($move -cin 'echo', 'CD', 'PUSHD', 'POPD') { 'not named' } else { 'named' })) { "${move}: $got" }
            })
        & $check '`false && <move> <clean>; git restore a.txt` from the dirty tree under the Bash tool, the script run: refused, naming each of the eight moves as one that may not run, and neither `echo` nor `CD`, `PUSHD` or `POPD`' ($wrong.Count -eq 0) ($wrong -join '; ')
        # The bound of 64 branches, on either side (PR #576's review, finding H): six pushes that
        # may not run, each to a directory of its own, still refused; seven NOT checked.
        $far = 1..7 | ForEach-Object { $d = Join-Path $temp "far$_"; $null = New-Item -ItemType Directory -Force $d; $d }
        $bound = foreach ($pushes in 6, 7) {
            $c = (@($far | Select-Object -First $pushes | ForEach-Object { "true && pushd '$_';" }) + 'git restore a.txt') -join ' '
            $r = & $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = $c } } | ConvertTo-Json -Compress)
            $json = try { $r.Text | ConvertFrom-Json } catch { $null }
            @{ N = $pushes; Code = $r.Code; Text = $r.Text; Told = [bool] ($json -and $json.hookSpecificOutput.additionalContext -match 'branch more ways than this follows') }
        }
        & $check 'six `true && pushd <dir>;` before `git restore a.txt` from the dirty tree, the script run: refused; seven: NOT checked, past the bound of 64 branches' ($bound[0].Code -eq 2 -and $bound[1].Code -eq 0 -and $bound[1].Told) (($bound | ForEach-Object { "$($_.N): $($_.Code) $($_.Text)" }) -join ' | ')
        $no = & $run '{"cwd":"."}'
        $outRun = & $run (@{ cwd = $outside; tool_input = @{ command = 'git stash' } } | ConvertTo-Json -Compress)
        $toldNo = try { ($no.Text | ConvertFrom-Json).hookSpecificOutput.additionalContext -match 'NOT checked' } catch { $false }
        $toldOut = try { ($outRun.Text | ConvertFrom-Json).hookSpecificOutput.additionalContext -match 'NOT checked' } catch { $false }
        & $check 'run on a call that holds no command, and on one outside a repository: exit 0 and the NOT-checked JSON' ($no.Code -eq 0 -and $toldNo -and $outRun.Code -eq 0 -and $toldOut) "$($no.Code) $($no.Text) | $($outRun.Code) $($outRun.Text)"
        # The tool the call names decides whether a Git Bash path is read as one: the Bash tool's
        # is refused, the PowerShell tool's, one naming no tool and one naming `bash`, the Bash
        # tool's name in another case, are NOT checked.
        if ($IsWindows) {
            & $dirty
            $byTool = foreach ($tool in 'Bash', 'PowerShell', $null, 'bash') {
                $call = @{ cwd = $outside; tool_input = @{ command = "cd '$bash'; git restore a.txt" } }
                if ($tool) { $call.tool_name = $tool }
                $r = & $run ($call | ConvertTo-Json -Compress)
                $told = try { ($r.Text | ConvertFrom-Json).hookSpecificOutput.additionalContext -match 'NOT checked' } catch { $false }
                @{ Tool = $tool ?? '(none)'; Code = $r.Code; Told = $told; Text = $r.Text }
            }
            & $check 'run with a Git Bash path to the dirty tree: exit 2 under the Bash tool; exit 0 and the NOT-checked JSON under the PowerShell tool, where the call names no tool, and where it names `bash`' ($byTool[0].Code -eq 2 -and -not @($byTool | Select-Object -Skip 1 | Where-Object { $_.Code -ne 0 -or -not $_.Told })) (($byTool | ForEach-Object { "$($_.Tool): $($_.Code) $($_.Text)" }) -join ' | ')
        }
        else { & $check 'run with a Git Bash path, by tool: skipped, a Git Bash path is read as one on Windows only' $true '' }
        # The advice each refusal of a clean gives (#569). A plain git add skips an ignored file,
        # and a dry-run clean is refused too, so the refusal of a clean with -x or -X lists by
        # git status, then says to move or delete by name; a plain clean's keeps the commit.
        & $tidy
        Set-Content -LiteralPath (Join-Path $repo 'sub/kept.log') -Value 'kept'
        # Run from the clean tree, `git -C` naming the dirty one, so the listing must name it.
        $ignoredRun = & $run (@{ tool_name = 'Bash'; cwd = $clean; tool_input = @{ command = "git -C '$repo' clean -fdx" } } | ConvertTo-Json -Compress)
        Remove-Item -LiteralPath (Join-Path $repo 'sub/kept.log')
        Set-Content -LiteralPath (Join-Path $repo 'sub/new.txt') -Value 'new'
        $untrackedRun = & $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = 'git clean -fd' } } | ConvertTo-Json -Compress)
        Remove-Item -LiteralPath (Join-Path $repo 'sub/new.txt')
        $listing = [regex]::Escape("git -C '$(git -C $repo rev-parse --show-toplevel)' status --ignored --short --untracked-files=normal")
        $listAdvice = "List them first, in a call of its own: $listing names each file or directory, !! the ignored ones\.\r?\nThen move or delete by name what should go: a plain git add skips ignored files\."
        $commitAdvice = 'Commit the work first, in a call of its own'
        & $check 'run on `git clean -fdx` with an ignored file: exit 2 and git status --ignored as the advice, not a commit; on `git clean -fd` with an untracked file: exit 2 and the commit advice' ($ignoredRun.Code -eq 2 -and $ignoredRun.Text -match $listAdvice -and $ignoredRun.Text -notmatch $commitAdvice -and $untrackedRun.Code -eq 2 -and $untrackedRun.Text -match $commitAdvice -and $untrackedRun.Text -notmatch 'status --ignored') "-fdx: $($ignoredRun.Code) $($ignoredRun.Text) | -fd: $($untrackedRun.Code) $($untrackedRun.Text)"
        # A clean with -x where nothing is ignored keeps the commit advice, which a commit can
        # follow there; with both, the listing and then the commit.
        Set-Content -LiteralPath (Join-Path $repo 'sub/new.txt') -Value 'new'
        $aloneRun = & $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = 'git clean -fdx' } } | ConvertTo-Json -Compress)
        Set-Content -LiteralPath (Join-Path $repo 'sub/kept.log') -Value 'kept'
        $bothRun = & $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = 'git clean -fdx' } } | ConvertTo-Json -Compress)
        Remove-Item -LiteralPath (Join-Path $repo 'sub/new.txt'), (Join-Path $repo 'sub/kept.log')
        & $check 'run on `git clean -fdx` with an untracked file alone: exit 2, the commit advice and no listing; with an untracked and an ignored file: the listing, then the commit advice' ($aloneRun.Code -eq 2 -and $aloneRun.Text -match $commitAdvice -and $aloneRun.Text -notmatch 'status --ignored' -and $bothRun.Code -eq 2 -and $bothRun.Text -match "$listAdvice\r?\n$commitAdvice") "untracked alone: $($aloneRun.Code) $($aloneRun.Text) | both: $($bothRun.Code) $($bothRun.Text)"
        # -X takes the listing as -x does, a dirty-tree restore the commit, and each advice is
        # followed by the line every refusal keeps.
        Set-Content -LiteralPath (Join-Path $repo 'sub/kept.log') -Value 'kept'
        $bigXRun = & $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = 'git clean -f -X' } } | ConvertTo-Json -Compress)
        # -X leaves an untracked file, so with both there it owes no commit.
        Set-Content -LiteralPath (Join-Path $repo 'sub/new.txt') -Value 'new'
        $bigXBothRun = & $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = 'git clean -f -X' } } | ConvertTo-Json -Compress)
        # A `-x` after `--` is a pathspec, and one after `>` a file the output goes to: neither
        # is the option.
        $pathspecRun = & $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = 'git clean -f -X -- -x sub' } } | ConvertTo-Json -Compress)
        $redirectRun = & $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = 'git clean -f -X > -x' } } | ConvertTo-Json -Compress)
        # Nor is an exclude pattern, in each form git takes; an `x` before the `e` in a cluster
        # is the option still.
        $excludeRuns = foreach ($form in '-f -X -e -x', '-f -X -ex', '-fXex', '-fXe -x', '-f -X --exclude -x') {
            , @("-f -X as $form, both", (& $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = "git clean $form" } } | ConvertTo-Json -Compress)))
        }
        $xBeforeERun = & $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = 'git clean -fxe keep' } } | ConvertTo-Json -Compress)
        # A pattern spelled `--` ends no options: the `-x` after it is the option. No `-X` beside
        # it: git refuses the two together (PR #575's review, finding W).
        $dashPatternRuns = foreach ($form in '-fd -e -- -x', '-fde -- -x') {
            , @("pattern -- in $form, both", (& $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = "git clean $form" } } | ConvertTo-Json -Compress)))
        }
        Remove-Item -LiteralPath (Join-Path $repo 'sub/kept.log'), (Join-Path $repo 'sub/new.txt')
        & $dirty
        $restoreRun = & $run (@{ tool_name = 'Bash'; cwd = $repo; tool_input = @{ command = 'git restore a.txt' } } | ConvertTo-Json -Compress)
        & $tidy
        $revision = '\r?\nTo read another revision without leaving this one: git show '
        $commitLine = 'Commit the work first, in a call of its own: the tree is read before this command runs\.'
        $kept = @(
            @('-f -X, an ignored file', $bigXRun, "$listAdvice$revision"), @('-f -X, both', $bigXBothRun, "$listAdvice$revision"),
            @('-f -X -- -x, both', $pathspecRun, "$listAdvice$revision"), @('-f -X > -x, both', $redirectRun, "$listAdvice$revision"),
            @($excludeRuns[0] + "$listAdvice$revision"), @($excludeRuns[1] + "$listAdvice$revision"),
            @($excludeRuns[2] + "$listAdvice$revision"), @($excludeRuns[3] + "$listAdvice$revision"),
            @($excludeRuns[4] + "$listAdvice$revision"),
            @('-fxe keep, both', $xBeforeERun, "$listAdvice\r?\n$commitLine$revision"),
            @($dashPatternRuns[0] + "$listAdvice\r?\n$commitLine$revision"), @($dashPatternRuns[1] + "$listAdvice\r?\n$commitLine$revision"),
            @('-fdx, an ignored file', $ignoredRun, "$listAdvice$revision"),
            @('-fdx, both', $bothRun, "$listAdvice\r?\n$commitLine$revision"), @('-fdx, untracked alone', $aloneRun, "$commitLine$revision"),
            @('-fd', $untrackedRun, "$commitLine$revision"), @('restore, dirty', $restoreRun, "$commitLine$revision"))
        # Each advice stands straight after the reason line, so nothing can come before it.
        $missed = @($kept | Where-Object { $_[1].Code -ne 2 -or $_[1].Text -notmatch "Refused: [^\r\n]*\r?\n$($_[2])" -or ($_[0] -like 'restore*' -and $_[1].Text -match 'status --ignored') -or ($_[0] -like '-f -X*' -and $_[1].Text -match $commitAdvice) })
        & $check 'run on `git clean -f -X` with an ignored file, and with an untracked one too, also with `-x` after `--` or `>` or in each form of exclude pattern: the listing and no commit; with `-fxe keep`, or a `-x` after a pattern spelled `--`, and both: the listing, then the commit; on a dirty-tree `git restore`: the commit advice; each clean''s advice and the restore''s followed by "To read another revision"' ($missed.Count -eq 0) (($missed | ForEach-Object { "$($_[0]): $($_[1].Code) $($_[1].Text)" }) -join ' | ')
        # A copy with no hook-matcher.ps1 beside it fails open loudly too, on a call it would
        # refuse (#529's pull request).
        $alone = New-Item -ItemType Directory -Path (Join-Path $temp 'alone')
        Copy-Item -LiteralPath $PSCommandPath -Destination $alone
        & $dirty
        $lone = (@{ cwd = $repo; tool_input = @{ command = 'git reset --hard' } } | ConvertTo-Json -Compress) | & pwsh -NoProfile -File (Join-Path $alone (Split-Path $PSCommandPath -Leaf)) 2>&1 | Out-String
        $loneCode = $LASTEXITCODE
        $toldLone = try { ($lone | ConvertFrom-Json).hookSpecificOutput.additionalContext -match '(?s)hook-matcher\.ps1, beside this script, could not be loaded.*NOT checked' } catch { $false }
        $loneTest = & pwsh -NoProfile -File (Join-Path $alone (Split-Path $PSCommandPath -Leaf)) -SelfTest 2>&1 | Out-String
        $loneTestCode = $LASTEXITCODE
        $saidLoneTest = $loneTest -match 'FAILED - self-test: hook-matcher\.ps1, beside this script, could not be loaded'
        & $check 'run from a copy with no hook-matcher.ps1 beside it: exit 0 and the NOT-checked JSON naming that file; its -SelfTest exits 1 naming that file' ($loneCode -eq 0 -and $toldLone -and $loneTestCode -eq 1 -and $saidLoneTest) "$loneCode $lone | -SelfTest: $loneTestCode $loneTest"
        # The wiring as the session runs it, through sh, for a project that holds this script and
        # for one that does not.
        # Read from the header's first example, so the command shown is the command run.
        $form = [regex]::Match((Get-Content -LiteralPath $PSCommandPath -Raw), 'i=\$\(cat\).*?esac').Value
        $wired = $form.Replace('/vendor/grado-factorio-tools/scripts/', '/scripts/')
        $sh = (Get-Command sh -ErrorAction SilentlyContinue)?.Source ?? (Join-Path (git --exec-path) '../../../usr/bin/sh.exe')
        $env:PATH = "$(Split-Path $sh)$([IO.Path]::PathSeparator)$env:PATH"
        $wire = {
            param($project, $command, $line = $wired)
            $env:CLAUDE_PROJECT_DIR = $project
            $text = (@{ cwd = $repo; tool_input = @{ command = $command } } | ConvertTo-Json -Compress) | & $sh -c $line 2>&1 | Out-String
            @{ Code = $LASTEXITCODE; Text = $text }
        }
        # The hook started as the session starts it: in a hidden console of its own, whose code
        # page is the system's, not this one's; written to and read in UTF-8. Its stderr comes
        # before its stdout.
        $runApart = {
            param($json)
            $info = [Diagnostics.ProcessStartInfo]::new((Get-Command pwsh).Source)
            foreach ($a in '-NoProfile', '-File', $PSCommandPath) { $info.ArgumentList.Add($a) }
            $info.UseShellExecute = $false; $info.CreateNoWindow = $true
            $info.RedirectStandardInput = $info.RedirectStandardOutput = $info.RedirectStandardError = $true
            $info.StandardInputEncoding = $info.StandardOutputEncoding = $info.StandardErrorEncoding = [Text.UTF8Encoding]::new($false)
            $p = [Diagnostics.Process]::Start($info)
            $err = $p.StandardError.ReadToEndAsync()
            $p.StandardInput.Write($json); $p.StandardInput.Close()
            $out = $p.StandardOutput.ReadToEnd()
            $p.WaitForExit()
            @{ Code = $p.ExitCode; Text = $err.Result + $out }
        }
        # The listing on a tree whose path holds an apostrophe, run as each tool's shell would run
        # it: sh under the Bash tool, pwsh under the PowerShell tool. Each must list the file. The
        # second tree's name holds U+2019, which pwsh reads as a quote too (finding P).
        $listed = foreach ($name in "it's", "it$([char] 0x2019)s") {
            $apos = Join-Path $temp $name
            New-Item -ItemType Directory -Path $apos | Out-Null
            git -C $apos init --quiet; git -C $apos config user.email self-test@example.com; git -C $apos config user.name self-test
            Set-Content -LiteralPath (Join-Path $apos '.gitignore') -Value '*.log'
            git -C $apos add -A; git -C $apos commit --quiet -m one
            Set-Content -LiteralPath (Join-Path $apos 'x.log') -Value 'log'
            foreach ($tool in 'Bash', 'PowerShell') {
                $said = (& $runApart (@{ tool_name = $tool; cwd = $apos; tool_input = @{ command = 'git clean -fdx' } } | ConvertTo-Json -Compress)).Text
                $listing = [regex]::Match($said, 'in a call of its own: (git -C .*? --untracked-files=normal) names').Groups[1].Value
                $out = if (-not $listing) { 'no listing' } elseif ($tool -eq 'Bash') { & $sh -c $listing 2>&1 | Out-String } else { pwsh -NoProfile -Command $listing 2>&1 | Out-String }
                @{ Tool = $tool; Ok = $out -match '!! x\.log'; Said = "$($tool): $listing -> $($out.Trim())" }
            }
        }
        & $check 'on a tree whose path holds an apostrophe, and on one whose path holds U+2019, the listing a `-fdx` refusal advises runs and lists the ignored file, through sh under the Bash tool and pwsh under the PowerShell tool' (-not @($listed | Where-Object { -not $_.Ok })) (($listed | ForEach-Object { $_.Said }) -join ' | ')
        # A tree whose path holds a non-ASCII character, read as the session writes it, in UTF-8.
        $accent = Join-Path $temp "caf$([char] 0xE9)"
        New-Item -ItemType Directory -Path $accent | Out-Null
        git -C $accent init --quiet; git -C $accent config user.email self-test@example.com; git -C $accent config user.name self-test
        Set-Content -LiteralPath (Join-Path $accent 'a.txt') -Value 'one'
        git -C $accent add -A; git -C $accent commit --quiet -m one
        Set-Content -LiteralPath (Join-Path $accent 'a.txt') -Value 'two'
        $accented = foreach ($tool in 'Bash', 'PowerShell') {
            $said = & $runApart (@{ tool_name = $tool; cwd = $accent; tool_input = @{ command = 'git restore a.txt' } } | ConvertTo-Json -Compress)
            @{ Ok = $said.Code -eq 2 -and $said.Text -match "uncommitted work in [^\r\n]*/caf$([char] 0xE9):"; Said = "$($tool): $($said.Code) $($said.Text)" }
        }
        & $check 'on a dirty tree whose path holds a non-ASCII character, `git restore` refused under the Bash tool and the PowerShell tool, the refusal naming the tree as it is spelled' (-not @($accented | Where-Object { -not $_.Ok })) (($accented | ForEach-Object { $_.Said }) -join ' | ')
        # The hook leaves the code pages of a console it shares as it found them (finding T).
        # .NET sets a console's code page only for a stream not redirected, so the hook runs as
        # from a terminal, the call piped in and its output to the console: in a hidden console
        # of its own, from a script that reads the pages before and after through a fresh pwsh.
        # The script sets that console to 437 first, and the case wants 437 before: a console
        # already at UTF-8, 65001, could not show a change. Only Windows has code pages.
        if ($IsWindows) {
            $callFile = Join-Path $temp 'call.json'; $pagesFile = Join-Path $temp 'pages.txt'; $shared = Join-Path $temp 'shared.ps1'
            [IO.File]::WriteAllText($callFile, (@{ tool_name = 'Bash'; cwd = $accent; tool_input = @{ command = 'git restore a.txt' } } | ConvertTo-Json -Compress))
            [IO.File]::WriteAllText($shared, @"
cmd /c chcp 437 | Out-Null
`$pages = { pwsh -NoProfile -Command '"in `$([Console]::InputEncoding.CodePage), out `$([Console]::OutputEncoding.CodePage)"' }
`$before = & `$pages
Get-Content -Raw -LiteralPath '$callFile' | pwsh -NoProfile -File '$PSCommandPath'
`$code = `$LASTEXITCODE
`$after = & `$pages
[IO.File]::WriteAllText('$pagesFile', "`$code|`$before|`$after")
"@)
            $info = [Diagnostics.ProcessStartInfo]::new((Get-Command pwsh).Source)
            foreach ($a in '-NoProfile', '-File', $shared) { $info.ArgumentList.Add($a) }
            $info.UseShellExecute = $false; $info.CreateNoWindow = $true
            $p = [Diagnostics.Process]::Start($info); $p.WaitForExit()
            $sharedCode, $pagesBefore, $pagesAfter = ([IO.File]::ReadAllText($pagesFile)) -split '\|'
            & $check 'the hook, run on that tree with the call piped in and its output to a console it shares, set to 437, refuses and leaves the console''s input and output code pages at 437' ($sharedCode -eq '2' -and $pagesBefore -eq 'in 437, out 437' -and $pagesBefore -eq $pagesAfter) "exit $sharedCode; before: $pagesBefore; after: $pagesAfter"
        }
        else { & $check 'the hook leaving a shared console''s code pages as it found them: skipped, a console has code pages on Windows only' $true '' }
        $tools = Split-Path $PSScriptRoot -Parent
        $wRefused = & $wire $tools 'git switch other'
        $wPlain = & $wire $tools 'git status'
        $wAbsent = & $wire $outside 'git switch other'
        # The missing path is named in both fields (ADR 0004).
        $toldAbsent = try {
            $parsed = $wAbsent.Text | ConvertFrom-Json
            $parsed.hookSpecificOutput.hookEventName -ceq 'PreToolUse' -and $parsed.hookSpecificOutput.additionalContext -match 'vendor/grado-factorio-tools/scripts/refuse-git-discard\.ps1 was not found' -and
                $parsed.systemMessage -ceq $parsed.hookSpecificOutput.additionalContext
        } catch { $false }
        # The advice says the commit goes in a call of its own (#531), leads with git show after
        # committing, and names no git worktree, which a hook on the development machine blocks
        # (Truls, 2026-10-26, on grado-factorio-tools#224).
        $advice = $wRefused.Text -match 'Commit the work first, in a call of its own: the tree is read before this command runs\.\r?\nTo read another revision without leaving this one: git show ' -and $wRefused.Text -notmatch 'worktree add'
        & $check 'the first example''s command refuses with exit 2, a reason, the commit as a call of its own and git show as the advice after committing, passes a plain command, and where the script is not there exits 0 and prints JSON naming the missing path to the agent' ($wRefused.Code -eq 2 -and $wRefused.Text -match 'Refused' -and $advice -and $wPlain.Code -eq 0 -and -not $wPlain.Text.Trim() -and $wAbsent.Code -eq 0 -and $toldAbsent) "refused: $($wRefused.Code) $($wRefused.Text) | plain: $($wPlain.Code) $($wPlain.Text) | absent: $($wAbsent.Code) $($wAbsent.Text)"
        # The wiring a settings file holds, found by this script's name wherever it stands among
        # the PreToolUse entries (#315 ruling 3): this repository's own unless -Settings names one.
        # Read by hook-matcher.ps1's Get-HookWiring, which reads each key only where it stands, so
        # a file with no PreToolUse entry wires nothing, which is what is said.
        $Settings = (Resolve-Path -LiteralPath ($Settings ? $Settings : (Join-Path $PSScriptRoot '../.claude/settings.json'))).Path
        $read = Get-HookWiring -Event PreToolUse -Script (Split-Path $PSCommandPath -Leaf) -Path $Settings
        $sRefused = $sPlain = $null
        if ($read.Command) {
            $project = Split-Path (Split-Path $Settings -Parent) -Parent
            $sRefused = & $wire $project 'git switch other' $read.Command
            $sPlain = & $wire $project 'git status' $read.Command
        }
        & $check "the command $Settings wires refuses with exit 2 and a reason, and passes a plain command" ($sRefused -and $sRefused.Code -eq 2 -and $sRefused.Text -match 'Refused' -and $sPlain.Code -eq 0 -and -not $sPlain.Text.Trim()) $(if (-not $read.Command) { "$Settings wires no command that names this script" } else { "refused: $($sRefused.Code) $($sRefused.Text) | plain: $($sPlain.Code) $($sPlain.Text)" })
        $unstarted = @(if ($read.Entries) { Get-UnstartedShellTool -Entry $read.Entries })
        & $check 'the matcher of the entry that wires the hook starts it for the Bash tool and for the PowerShell tool' ($read.Entries -and -not $unstarted) $(if ($read.Entries) { "$Settings`: the matcher $(Get-EntryMatcher $read.Entries) does not start the hook for $($unstarted -join ' or ')" } else { "$Settings wires no entry that names this script" })
        # The entry named, not the first: a settings file whose first entry, and whose named
        # entry's first command, wire another command.
        $fixture = Join-Path $temp 'settings.json'
        @{ hooks = @{ PreToolUse = @(
                    @{ matcher = 'Bash'; hooks = @(@{ type = 'command'; command = 'echo other' }) },
                    @{ matcher = 'Bash|PowerShell'; hooks = @(@{ type = 'command'; command = 'echo first' }, @{ type = 'command'; command = $form }) }
                ) } } | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixture
        $second = Get-HookWiring -Event PreToolUse -Script (Split-Path $PSCommandPath -Leaf) -Path $fixture
        @{ hooks = @{ SessionStart = @() } } | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $fixture
        $none = try { Get-HookWiring -Event PreToolUse -Script (Split-Path $PSCommandPath -Leaf) -Path $fixture } catch { @{ Entries = 'threw'; Command = $_.Exception.Message } }
        & $check 'the wiring is read from the command that names this script, not from the first entry or its first command; a file with no PreToolUse entry wires none' ($second.Entries -and $second.Entries[0].matcher -ceq 'Bash|PowerShell' -and $second.Command -ceq $form -and -not $none.Entries -and -not $none.Command) "named: $($second.Command) | none: $($none.Entries) $($none.Command)"
    }
    finally { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
    Write-Host ''
    if ($failures) { Write-Host "FAILED - self-test: $failures of $n case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $n cases."
    exit 0
}

# Written in UTF-8, as the session reads it, through writers of their own: setting
# [Console]::OutputEncoding would set the code page of a console the hook may share (finding T).
$utf8 = [Text.UTF8Encoding]::new($false)
$stdout = [IO.StreamWriter]::new([Console]::OpenStandardOutput(), $utf8)
$stderr = [IO.StreamWriter]::new([Console]::OpenStandardError(), $utf8)
$stdout.AutoFlush = $stderr.AutoFlush = $true
if ($loadError) { $stdout.WriteLine((Format-Unchecked "hook-matcher.ps1, beside this script, could not be loaded ($loadError)")); exit 0 }
try {
    # The session writes the call in UTF-8; read in the console's code page, as on Windows, a cwd
    # with a non-ASCII character in it names no tree (PR #575's review, finding R). Read through a
    # reader of its own, not by setting [Console]::InputEncoding, which sets the code page of a
    # console the hook may share with its caller, and leaves it so (finding T).
    $call = [IO.StreamReader]::new([Console]::OpenStandardInput(), $utf8).ReadToEnd() | ConvertFrom-Json
    $command = if ($call -and $call.PSObject.Properties['tool_input'] -and $call.tool_input.PSObject.Properties['command']) { [string] $call.tool_input.command } else { '' }
    $cwd = if ($call -and $call.PSObject.Properties['cwd'] -and $call.cwd) { [IO.Path]::GetFullPath([string] $call.cwd) } else { (Get-Location).Path }
    $gitBash = $call -and $call.PSObject.Properties['tool_name'] -and [string] $call.tool_name -ceq 'Bash'
    $verdict = Get-GitRefusal -Command $command -Cwd $cwd -GitBash:$gitBash
}
catch { $verdict = @{ Unchecked = "the tool call could not be read ($($_.Exception.Message))" } }
if ($verdict -and $verdict.ContainsKey('Unchecked')) { $stdout.WriteLine((Format-Unchecked $verdict.Unchecked)); exit 0 }
if ($verdict) {
    # A plain git add skips an ignored file, and a dry-run clean is refused too (#569). The
    # listing names the tree the clean runs in, which a `git -C` or a `cd` may have moved. It is
    # given only where a file is ignored; an untracked file a commit can hold keeps that advice.
    $commit = 'Commit the work first, in a call of its own: the tree is read before this command runs.'
    # The top in single quotes, as the shell the call came from reads them: sh ends the quote at an
    # apostrophe, so it is written '\'' there; pwsh ends it at a curly single quote too, U+2018 to
    # U+201B, and takes each doubled inside the quotes (PR #575's review, finding P).
    $top = if ($gitBash) { $verdict['Top'] -replace "'", "'\''" } else { $verdict['Top'] -replace "['$([char] 0x2018)-$([char] 0x201B)]", '$0$0' }
    $first = if ($verdict['Ignored']) {
        @"
List them first, in a call of its own: git -C '$top' status --ignored --short --untracked-files=normal names each file or directory, !! the ignored ones.
Then move or delete by name what should go: a plain git add skips ignored files.
"@
        if ($verdict['Untracked']) { $commit }
    }
    else { $commit }
    $first = @($first) -join "`n"
    $stderr.WriteLine(@"
Refused: $($verdict.Refuse)
$first
To read another revision without leaving this one: git show <rev>:<path>, git log -p,
or git blame <rev> -- <path>.
"@)
    exit 2
}
exit 0
