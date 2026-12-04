<#
.SYNOPSIS
    A SessionStart hook for agent sessions: warns when the clone a session starts in skipped an
    install step, core.hooksPath not set to .githooks or a submodule not initialised. Where it finds
    either, it prints JSON whose systemMessage and additionalContext name each step and the command
    that takes it; where it finds neither, it prints nothing. It always exits 0: a session is never
    stopped by it.

.DESCRIPTION
    WHY (grado-factorio-tools#317 ruling 6, #357). A consumer's clone takes two install steps that
    git does not track: `git config core.hooksPath .githooks`, without which git runs none of the
    repository's hooks, and `git submodule update --init`, without which vendor/ is empty and every
    script the consumer resolves from there is missing. A clone that skipped the first commits and
    pushes past its gates and says nothing.

    HOW A CONSUMER WIRES IT. In its tracked .claude/settings.json, a SessionStart hook whose command
    is the first example below: the form ADR 0004 rules for a shared hook, with no `case`, since a
    session starts once. Where the script is not there, the submodule was never fetched, and the
    command's own branch says so, naming the missing path. Whether this repository wires it in its
    own settings is not ruled (#357).

    WHAT IT WARNS OF, in the repository -Root names:
    - core.hooksPath, read with `git config --show-scope --type=path --get`, that does not name the
      root's .githooks directory, where the root holds one. The path is resolved against the root
      before it is compared (#462), so `./.githooks/` and the directory's full path name it as
      `.githooks` does; on Windows the two are compared in any case. A repository with no such
      directory has no hooks to skip, and is not warned of. The warning names the scope git read
      the path from, in git's word for it, as "(from the global config)", for every scope, local
      included (#547); a path not set names none. A path from the global or system scope is a step
      found skipped too: the clone's own value would override it. A path set in the environment the
      script itself runs in, through GIT_CONFIG_COUNT or GIT_CONFIG_PARAMETERS, as `git -c` passes
      it on, is read as well, and named "(from the command config)": the command the warning names
      does not override that one (PR #548's review, finding C).
    - each submodule `git submodule status` marks `-`, not initialised, named by its whole path,
      spaces included (#462).
    Each of those is a step found skipped, and the warning opens them with "this clone skipped an
    install step." A check it could not make is said in other words, opened with "a check for
    skipped install steps could not be made." (#462): where git cannot read the root as a
    repository, where it cannot read core.hooksPath (an exit other than 1, given alone, but for 129,
    named as a git before 2.26 refusing --show-scope), where it cannot list the submodules, and
    where the script itself fails. A warning holding both says each.

    WHAT IT CANNOT SEE. A hooks directory that is not .githooks, or a hook file that is not
    executable off Windows, where git skips it. A submodule initialised at a commit other than the
    pin, which `git submodule status` marks `+` and follow-pin.ps1 is for. A hooks path given to
    another process, in its environment or for one command, as `git -c core.hooksPath=... commit`
    run in a terminal; and one reaching .githooks through a link, which is compared as the path it
    spells. What a global or system hooks folder hands on: one may run some of the repository's own
    hooks, as through a config key its hooks read; the script does not look into it, and the warning
    says git runs none of them all the same (#547). A submodule path git prints quoted. Whether the
    session shows the warning: what the client does with a SessionStart hook's output is not
    measured here.

.PARAMETER Root
    The repository to read. The wiring gives "$CLAUDE_PROJECT_DIR". Defaults to the current
    directory.

.PARAMETER SelfTest
    Build scratch repositories and prove: a clone with core.hooksPath unset is warned of, and so is
    one with a submodule not initialised, naming its path, a path with a space whole; one that needs
    neither prints nothing, with the hooks path written ./.githooks/. Of a repository with .githooks
    and no submodule, read by Get-HooksPathFinding alone, so that no case of the hooks path starts
    `git submodule status`, a shell script of about 40 processes (#540): one with the path set
    elsewhere, and one with it set to another repository's .githooks in full, are warned of, a path
    set naming its scope, a path holding a tab whole; one with it set in the global config only is
    warned of, naming that scope; one set to its own .githooks in full prints nothing; the full path
    in capitals is warned of nothing on Windows and warned of elsewhere; a path written from ~ is
    warned of by git's expansion of it. Those cases do not see a hooks path's finding beside a
    submodule's, nor Get-SkippedInstall handing its top on, which the clone's cases hold; a
    repository with no .githooks directory is not warned of its hooks path; a git that refuses
    --show-scope leaves the hooks path not checked, not unset; the script run on a clone with a path
    set in its own config, and on one with it set in the global config only, prints the scope of
    each; a directory outside any repository is said to be not checked, and the script run there
    says a check could not be made and not that a step was skipped; a skip found and a check not
    made are each opened in their own words. Then the first example's command, run through sh, where
    the project holds no script exits 0 and prints JSON naming the missing path, and for this
    repository runs the script. A settings file's command naming this script, found by its name
    among the SessionStart entries, is run with this repository's scripts: it must warn the clone
    that skipped a step and say nothing for the one that did not, a command that never runs the
    script fails that, and a file with no SessionStart entry wires none. With -Settings, that file's
    command is held to the same. Its git, and each process it starts, reads no system config and a
    global config of its own, empty but where a case writes to it (#536), so a value either sets on
    the machine it runs on is not seen by it; the script's own run reads both. A hooks path set in
    the environment it runs in, through GIT_CONFIG_COUNT or GIT_CONFIG_PARAMETERS, still reaches its
    git, over each fixture's own value: run so, it fails most of its cases. Needs git, and sh: the
    one on the path, or the one Git for Windows ships.

.PARAMETER Settings
    With -SelfTest: a consumer's .claude/settings.json, whose SessionStart command naming this
    script is run on the self-test's two clones, with this repository's scripts in place of the path
    it names. The first command of any entry that names it is taken (#315 ruling 3). Without it no
    settings file of a repository is read, since this repository does not wire the hook.

.EXAMPLE
    The wired command: the SessionStart hook a consumer puts in its .claude/settings.json, as HOW A
    CONSUMER WIRES IT says. It gives -Root, the one option, the project.

        cat >/dev/null; h="$CLAUDE_PROJECT_DIR/vendor/grado-factorio-tools/scripts/warn-skipped-install.ps1"; if [ -f "$h" ]; then pwsh -NoProfile -File "$h" -Root "$CLAUDE_PROJECT_DIR"; else m='warn-skipped-install: vendor/grado-factorio-tools/scripts/warn-skipped-install.ps1 was not found: the submodule is not initialised, so this clone was NOT checked for skipped install steps. git submodule update --init fetches it.'; printf '{"systemMessage":"%s","hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}' "$m" "$m"; fi

.EXAMPLE
    To check it, from a repository root. It prints nothing where nothing was skipped:

        pwsh -NoProfile -File scripts/warn-skipped-install.ps1 -Root .; $LASTEXITCODE
#>

#Requires -Version 7
[CmdletBinding()]
param(
    [string] $Root = '.',
    [switch] $SelfTest,
    [string] $Settings
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function New-Finding {
    <#  One finding: a step found skipped ($Kind 'skipped') or a check that could not be made ('not
        checked'), and the sentence that says it.  #>
    param([Parameter(Mandatory)] [ValidateSet('skipped', 'not checked')] [string] $Kind, [Parameter(Mandatory)] [string] $Text)
    [pscustomobject] @{ Kind = $Kind; Text = $Text }
}

function Get-HooksPathFinding {
    <#  What the repository whose top is $Top, as git rev-parse --show-toplevel gives it, was found
        to skip of its hooks, as findings (New-Finding): none where it has no .githooks directory or
        core.hooksPath names it; else the hooks path skipped, or a read of it that git could not
        make.  #>
    param([Parameter(Mandatory)] [string] $Top)
    $hooksDir = Join-Path $Top '.githooks'
    if (-not (Test-Path -LiteralPath $hooksDir -PathType Container)) { return }
    # In a string, so an unset path is '' and not $null: [string] of no output is $null.
    # --type=path expands a leading ~ as git does where it reads the hooks; --show-scope puts the
    # scope git read it from, and a tab, before it (#547).
    $read = "$(git -C $Top config --show-scope --type=path --get core.hooksPath 2>$null)"; $readCode = $LASTEXITCODE
    # git config --get exits 1 where the key is not set. Any other failure, as a git before 2.26
    # refusing --show-scope with 129, is a check not made, not a path unset (PR #548's review,
    # finding E). Only 129 is named as an old git; another exit, as 128 where a config file cannot
    # be parsed, is given alone (finding L).
    if ($readCode -and $readCode -ne 1) {
        $cause = if ($readCode -eq 129) { ', as a git before 2.26 does, which has no --show-scope' } else { '' }
        return New-Finding 'not checked' "git could not read core.hooksPath of $Top (exit $readCode$cause), so the hooks path was NOT checked."
    }
    $scope, $path = if ($read) { $read -split "`t", 2 } else { '', '' }
    # Resolved against the top, where git runs the hooks from, so that ./.githooks/ and the
    # directory's full path name it as .githooks does. Windows's paths are compared in any case.
    $full = { param([string] $p) [IO.Path]::GetFullPath($p, $Top).TrimEnd('\', '/') }
    $same = $path.Trim() -and $(if ($IsWindows) { (& $full $path.Trim()) -ieq (& $full $hooksDir) } else { (& $full $path.Trim()) -ceq (& $full $hooksDir) })
    if (-not $same) {
        $was = if ($path) { "is $path (from the $scope config)" } else { 'is not set' }
        New-Finding 'skipped' "core.hooksPath $was, so git runs none of this repository's hooks: git config core.hooksPath .githooks"
    }
}

function Get-SkippedInstall {
    <#  What the repository at $Dir was found to skip, as findings (New-Finding): each install step
        it skipped, as a sentence that names the command that takes it, and each check git could not
        make, as a sentence saying so.  #>
    param([Parameter(Mandatory)] [string] $Dir)
    $top = git -C $Dir rev-parse --show-toplevel 2>$null
    if ($LASTEXITCODE -or -not $top) { return New-Finding 'not checked' "git could not read $Dir as a repository, so it was NOT checked for skipped install steps." }
    Get-HooksPathFinding -Top $top
    $status = @(git -C $top submodule status 2>$null)
    if ($LASTEXITCODE) { return New-Finding 'not checked' "git could not list the submodules of $top, so they were NOT checked." }
    foreach ($line in $status) {
        # The whole rest of the line: git prints no describe for a submodule it has not
        # initialised, and a path may hold spaces.
        if ($line -match '^-[0-9a-f]+ (.+)$') { New-Finding 'skipped' "the submodule $($Matches[1]) is not initialised: git submodule update --init" }
    }
}

# The JSON a SessionStart hook prints for $Findings, or nothing where there are none. A step found
# skipped and a check not made are each opened in their own words, so that a check that did not run
# never reads as a skip found.
function Format-Warning {
    param([object[]] $Findings)
    if (-not $Findings) { return }
    $skipped = @($Findings | Where-Object Kind -ceq 'skipped' | ForEach-Object Text)
    $unchecked = @($Findings | Where-Object Kind -ceq 'not checked' | ForEach-Object Text)
    $parts = @(
        if ($skipped) { "this clone skipped an install step. $($skipped -join ' Also, ')" }
        if ($unchecked) { "a check for skipped install steps could not be made. $($unchecked -join ' Also, ')" }
    )
    $text = "warn-skipped-install: $($parts -join ' Separately, ')"
    @{ systemMessage = $text; hookSpecificOutput = @{ hookEventName = 'SessionStart'; additionalContext = $text } } | ConvertTo-Json -Compress
}

if ($SelfTest) {
    $temp = Join-Path ([IO.Path]::GetTempPath()) "warn-skipped-install-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    New-Item -ItemType Directory -Path $temp | Out-Null
    # The fixtures' git reads no global and no system config (#536): a machine's own
    # core.hooksPath would reach each clone that sets none, and its hooks would run on each fixture
    # commit. Set in the environment, so the processes the self-test starts read none either, and
    # put back as they were in the finally below, for a self-test run in the caller's process (PR
    # #548's review, finding D); an unset one is unset again.
    $globalConfig = Join-Path $temp 'global.gitconfig'
    New-Item -ItemType File -Path $globalConfig | Out-Null
    $callerGlobal = $env:GIT_CONFIG_GLOBAL; $callerNoSystem = $env:GIT_CONFIG_NOSYSTEM
    $env:GIT_CONFIG_GLOBAL = $globalConfig; $env:GIT_CONFIG_NOSYSTEM = '1'
    $failures = 0; $n = 0
    $check = {
        param([string] $Name, [bool] $Ok, [string] $Said)
        $script:n++
        Write-Host ("self-test {0}: {1} -- {2}" -f $script:n, $Name, $(if ($Ok) { 'ok' } else { 'FAILED' }))
        if (-not $Ok) { $script:failures++; if ($Said) { Write-Host "    $Said" } }
    }
    try {
        # No param block: a declared parameter would take git's own -A as its name.
        $git = { $at = $args[0]; $a = @($args | Select-Object -Skip 1); git -C $at -c protocol.file.allow=always @a 2>&1 | Out-Null; if ($LASTEXITCODE) { throw "git $($a -join ' ') failed in $at" } }
        $commit = { param([string] $at) & $git $at add -A; & $git $at -c user.name=t -c user.email=t@t commit --quiet -m one }
        # The sentences of what a directory was found to skip.
        $said = { param([string] $at) @(Get-SkippedInstall $at | ForEach-Object Text) }
        # A repository to stand as the submodule, and one that holds it twice, once at a path with
        # a space, with .githooks and the hooks path set: a clone that needs neither step.
        $sub = Join-Path $temp 'sub'; $whole = Join-Path $temp 'whole'
        foreach ($r in $sub, $whole) { New-Item -ItemType Directory -Path $r | Out-Null; & $git $r init --quiet }
        Set-Content -LiteralPath (Join-Path $sub 'a.txt') -Value 'one'; & $commit $sub
        New-Item -ItemType Directory -Path (Join-Path $whole '.githooks') | Out-Null
        Set-Content -LiteralPath (Join-Path $whole '.githooks/commit-msg') -Value '#!/bin/sh'
        & $git $whole submodule add --quiet $sub vendor/tools
        & $git $whole submodule add --quiet $sub 'vendor/tool kit'
        & $commit $whole
        & $git $whole config core.hooksPath .githooks
        # A clone of it, which git makes with no hooks path and no submodule initialised.
        $clone = Join-Path $temp 'clone'
        & $git $temp clone --quiet $whole $clone
        $none = @(& $said $whole)
        & $check 'a clone with the hooks path set and its submodule initialised is warned of nothing' (-not $none) ($none -join ' | ')
        $both = @(& $said $clone)
        & $check 'a fresh clone is warned that core.hooksPath is not set, naming the command' ([bool] ($both -match 'core\.hooksPath is not set.*git config core\.hooksPath \.githooks')) ($both -join ' | ')
        & $check 'and that its submodule is not initialised, naming its path and the command' ([bool] ($both -match 'the submodule vendor/tools is not initialised: git submodule update --init')) ($both -join ' | ')
        & $check 'a submodule not initialised whose path holds a space is named by its whole path' ([bool] ($both -cmatch '^the submodule vendor/tool kit is not initialised: ')) ($both -join ' | ')
        # Read from a folder below the top, which has no .githooks of its own: the hooks path is
        # read at the top Get-SkippedInstall finds, not at the folder it is given (PR #549's
        # review, finding H).
        $below = New-Item -ItemType Directory -Path (Join-Path $clone 'below') -Force
        $fromBelow = @(& $said $below.FullName)
        & $check 'a fresh clone read from a folder below its top is warned that core.hooksPath is not set' ([bool] ($fromBelow -match 'core\.hooksPath is not set')) ($fromBelow -join ' | ')
        & $git $clone config core.hooksPath ./.githooks/
        & $git $clone submodule update --init --quiet
        $fixed = @(& $said $clone)
        & $check 'the clone with both steps taken, the hooks path written ./.githooks/, is warned of nothing' (-not $fixed) ($fixed -join ' | ')
        # The cases of the hooks path alone read a repository with .githooks and no submodule, by
        # Get-HooksPathFinding, given the top as Get-SkippedInstall reads it, so each starts no
        # `git submodule status`, a shell script of about 40 processes (#540). They do not see the
        # submodule findings beside a hooks path's, which the cases above hold, nor that
        # Get-SkippedInstall hands its top to Get-HooksPathFinding, which the case read from below
        # the top holds.
        $hooks = Join-Path $temp 'hooks'
        New-Item -ItemType Directory -Path (Join-Path $hooks '.githooks') -Force | Out-Null; & $git $hooks init --quiet
        $hookSaid = { param([string] $at) @(Get-HooksPathFinding (git -C $at rev-parse --show-toplevel) | ForEach-Object Text) }
        & $git $hooks config core.hooksPath hooks
        $elsewhere = @(& $hookSaid $hooks)
        & $check 'a hooks path set elsewhere is warned of, naming it and its scope' ([bool] ($elsewhere -match 'core\.hooksPath is hooks \(from the local config\), so git runs none')) ($elsewhere -join ' | ')
        # A path holding a tab: --show-scope puts a tab between the scope and the path, so the
        # read splits at the first alone (PR #548's review, finding H).
        & $git $hooks config core.hooksPath "a`tb/hooks"
        $tabbed = @(& $hookSaid $hooks)
        & $check 'a hooks path holding a tab is warned of whole, naming its scope' ([bool] ($tabbed -cmatch "^core\.hooksPath is a`tb/hooks \(from the local config\), so git runs none")) ($tabbed -join ' | ')
        & $git $hooks config core.hooksPath (Join-Path $hooks '.githooks')
        $inFull = @(& $hookSaid $hooks)
        & $check 'a hooks path naming the repository''s .githooks by its full path is warned of nothing' (-not $inFull) ($inFull -join ' | ')
        & $git $hooks config core.hooksPath (Join-Path $whole '.githooks')
        $another = @(& $hookSaid $hooks)
        & $check 'a full hooks path naming another repository''s .githooks is warned of, naming it' ([bool] ($another -match 'core\.hooksPath is .*whole.*\.githooks \(from the local config\), so git runs none')) ($another -join ' | ')
        # The repository's full path in capitals: the same directory on Windows, another elsewhere.
        & $git $hooks config core.hooksPath (Join-Path $hooks '.githooks').ToUpperInvariant()
        $inCapitals = @(& $hookSaid $hooks)
        if ($IsWindows) { & $check 'on Windows, a full hooks path naming the repository''s .githooks in other case is warned of nothing' (-not $inCapitals) ($inCapitals -join ' | ') }
        else { & $check 'off Windows, a full hooks path naming the repository''s .githooks in other case is warned of, naming it' ([bool] ($inCapitals -match 'core\.hooksPath is .*HOOKS.*\.GITHOOKS \(from the local config\), so git runs none')) ($inCapitals -join ' | ') }
        # A leading ~, read as git expands it to the home directory, where no .githooks of this
        # repository is: the warning names the expanded path. Written into the config file, not
        # through git config: PowerShell 7.6 expands a leading ~ in a native command's argument
        # itself, so git would store the home's full path.
        & $git $hooks config --unset core.hooksPath
        Add-Content -LiteralPath (Join-Path $hooks '.git/config') -Value "[core]`n`thooksPath = ~/no-such-clone/.githooks"
        $tilde = @(& $hookSaid $hooks)
        & $git $hooks config --unset core.hooksPath
        # A hooks path the repository does not set, read from the self-test's own global config
        # (#547): warned of naming that scope. The file is emptied again for the cases after it.
        $globalHooks = Join-Path $temp 'global-hooks'
        & $git $temp config --file $globalConfig core.hooksPath $globalHooks
        $fromGlobal = @(& $hookSaid $hooks)
        Set-Content -LiteralPath $globalConfig -Value ''
        & $check 'a hooks path written from ~ is read as git expands it, and warned of by that path' ([bool] ($tilde -match '^core\.hooksPath is [^~]\S*no-such-clone/\.githooks \(from the local config\), so git runs none')) ($tilde -join ' | ')
        & $check 'a hooks path the repository does not set, read from the global config, is warned of, naming that scope' ([bool] ($fromGlobal -cmatch "^core\.hooksPath is $([regex]::Escape($globalHooks)) \(from the global config\), so git runs none")) ($fromGlobal -join ' | ')
        $bare = Join-Path $temp 'bare'
        New-Item -ItemType Directory -Path $bare | Out-Null; & $git $bare init --quiet
        $noHooks = @(& $hookSaid $bare)
        & $check 'a repository with no .githooks directory is not warned of its hooks path' (-not $noHooks) ($noHooks -join ' | ')
        # A git that refuses --show-scope, as one before 2.26 does with exit 129 (PR #548's
        # review, finding E): the hooks path is said to be NOT checked, not unset. A function named
        # git stands in for it while Get-HooksPathFinding reads $whole, whose hooks path is set. The
        # finding's kind is held as well as its text: Format-Warning opens a 'skipped' one as a
        # step skipped (PR #548's review, finding J).
        # The warning names an old git for exit 129 alone (finding L).
        $wholeTop = git -C $whole rev-parse --show-toplevel
        $gitExe = (Get-Command git -CommandType Application | Select-Object -First 1).Source
        $shimExit = 129
        function script:git { if ($args -contains '--show-scope') { $global:LASTEXITCODE = $shimExit; return }; & $gitExe @args }
        $oldGit = try { @(Get-HooksPathFinding $wholeTop) } finally { Remove-Item -LiteralPath Function:\git }
        $oldGitTexts = @($oldGit | ForEach-Object Text)
        $unread = @($oldGit | Where-Object { $_.Text -match '^git could not read core\.hooksPath .*NOT checked' })
        & $check 'a git that refuses --show-scope with 129 leaves the hooks path NOT checked, as a check not made, naming an old git, and does not warn it unset' ([bool] ($unread.Count -eq 1 -and $unread[0].Kind -ceq 'not checked' -and $unread[0].Text -match '\(exit 129, as a git before 2\.26 does, which has no --show-scope\)' -and -not ($oldGitTexts -match 'is not set'))) (@($oldGit | ForEach-Object { "$($_.Kind): $($_.Text)" }) -join ' | ')
        # A read failing with another exit, as 128 where a config file cannot be parsed, is a
        # check not made too, given by its exit code alone: an old git is not its cause.
        $shimExit = 128
        function script:git { if ($args -contains '--show-scope') { $global:LASTEXITCODE = $shimExit; return }; & $gitExe @args }
        $badRead = try { @(Get-HooksPathFinding $wholeTop) } finally { Remove-Item -LiteralPath Function:\git }
        $badReadTexts = @($badRead | ForEach-Object Text)
        $unread = @($badRead | Where-Object { $_.Text -match '^git could not read core\.hooksPath .*NOT checked' })
        & $check 'a read of the hooks path failing with 128 leaves it NOT checked, as a check not made, giving the exit code alone and naming no old git' ([bool] ($unread.Count -eq 1 -and $unread[0].Kind -ceq 'not checked' -and $unread[0].Text -match '\(exit 128\)' -and -not ($badReadTexts -match '2\.26') -and -not ($badReadTexts -match 'is not set'))) (@($badRead | ForEach-Object { "$($_.Kind): $($_.Text)" }) -join ' | ')
        $outside = Join-Path $temp 'outside'
        New-Item -ItemType Directory -Path $outside | Out-Null
        $notRepo = @(& $said $outside)
        & $check 'a directory outside any repository is said to be NOT checked' ([bool] ($notRepo -match 'NOT checked')) ($notRepo -join ' | ')
        # The script itself: JSON for a clone that skipped a step, nothing for one that did not,
        # exit 0 for both.
        & $git $clone config --unset core.hooksPath
        $warned = pwsh -NoProfile -File $PSCommandPath -Root $clone 2>&1 | Out-String; $warnedCode = $LASTEXITCODE
        $quiet = pwsh -NoProfile -File $PSCommandPath -Root $whole 2>&1 | Out-String; $quietCode = $LASTEXITCODE
        $told = try { $warned | ConvertFrom-Json } catch { $null }
        $ok = $warnedCode -eq 0 -and $told -and $told.hookSpecificOutput.hookEventName -ceq 'SessionStart' -and
            $told.hookSpecificOutput.additionalContext -match 'core\.hooksPath is not set' -and $told.systemMessage -ceq $told.hookSpecificOutput.additionalContext -and
            $quietCode -eq 0 -and -not $quiet.Trim()
        & $check 'run on a clone that skipped a step it exits 0 and prints SessionStart JSON; on one that did not, exits 0 and prints nothing' $ok "warned: $warnedCode $warned | quiet: $quietCode $quiet"
        # The scope, as the script prints it (#547, PR #548's review finding B): a path the clone
        # sets, and one only the global config sets. Unset and emptied again for the cases after.
        $toldOf = { (pwsh -NoProfile -File $PSCommandPath -Root $clone 2>&1 | Out-String | ConvertFrom-Json).hookSpecificOutput.additionalContext }
        & $git $clone config core.hooksPath hooks
        $localRun = try { & $toldOf } catch { "unreadable: $($_.Exception.Message)" }
        & $git $clone config --unset core.hooksPath
        & $git $temp config --file $globalConfig core.hooksPath $globalHooks
        $globalRun = try { & $toldOf } catch { "unreadable: $($_.Exception.Message)" }
        Set-Content -LiteralPath $globalConfig -Value ''
        & $check 'run on a clone with a hooks path set elsewhere, it names the scope it read the path from, local or global' ([bool] ($localRun -match 'core\.hooksPath is hooks \(from the local config\), so git runs none' -and $globalRun -cmatch "core\.hooksPath is $([regex]::Escape($globalHooks)) \(from the global config\), so git runs none")) "local: $localRun | global: $globalRun"
        # Outside a repository nothing was checked, and the warning says that, not that a step
        # was skipped.
        $unread = pwsh -NoProfile -File $PSCommandPath -Root $outside 2>&1 | Out-String; $unreadCode = $LASTEXITCODE
        $toldUnread = try { ($unread | ConvertFrom-Json).hookSpecificOutput.additionalContext } catch { '' }
        & $check 'run outside a repository it exits 0 and says a check could not be made and nothing was checked, not that a step was skipped' ($unreadCode -eq 0 -and $toldUnread -cmatch '^warn-skipped-install: a check for skipped install steps could not be made\. .*NOT checked' -and $toldUnread -notmatch 'skipped an install step') "$unreadCode $unread"
        # A skip found and a check not made in one result: each opened as it is.
        $mixed = (Format-Warning @((New-Finding 'skipped' 'Step one.'), (New-Finding 'not checked' 'Check two.'), (New-Finding 'skipped' 'Step three.')) | ConvertFrom-Json).systemMessage
        & $check 'a skip found and a check not made are each opened in their own words' ($mixed -ceq 'warn-skipped-install: this clone skipped an install step. Step one. Also, Step three. Separately, a check for skipped install steps could not be made. Check two.') $mixed
        # The first example's form, read from the header so the command shown is the command run.
        $form = [regex]::Match((Get-Content -LiteralPath $PSCommandPath -Raw), 'cat >/dev/null;.*?; fi').Value
        $sh = (Get-Command sh -ErrorAction SilentlyContinue)?.Source ?? (Join-Path (git --exec-path) '../../../usr/bin/sh.exe')
        $env:PATH = "$(Split-Path $sh)$([IO.Path]::PathSeparator)$env:PATH"
        $wire = {
            param($project, $line)
            $env:CLAUDE_PROJECT_DIR = $project
            $text = '{"hook_event_name":"SessionStart"}' | & $sh -c $line 2>$null | Out-String
            @{ Code = $LASTEXITCODE; Text = $text }
        }
        $absent = & $wire $outside $form
        $here = & $wire $clone $form.Replace('$CLAUDE_PROJECT_DIR/vendor/grado-factorio-tools/scripts/', ($PSScriptRoot -replace '\\', '/') + '/')
        $ok = try {
            $parsed = $absent.Text | ConvertFrom-Json
            $form -and $absent.Code -eq 0 -and $parsed.hookSpecificOutput.hookEventName -ceq 'SessionStart' -and
                $parsed.hookSpecificOutput.additionalContext -match 'vendor/grado-factorio-tools/scripts/warn-skipped-install\.ps1 was not found' -and
                $parsed.systemMessage -ceq $parsed.hookSpecificOutput.additionalContext -and
                $here.Code -eq 0 -and ($here.Text | ConvertFrom-Json).hookSpecificOutput.additionalContext -match 'core\.hooksPath is not set'
        } catch { $false }
        & $check 'the first example''s command, where the script is not there, exits 0 and names the missing path; where it is, runs it on the project' $ok "absent: $($absent.Code) $($absent.Text) | here: $($here.Code) $($here.Text)"
        # The wiring a settings file holds, found by this script's name among the SessionStart
        # entries (#315 ruling 3) by hook-matcher.ps1's Get-HookWiring, which reads each key only
        # where it stands. The wired command is run with this repository's scripts in place of a
        # consumer's vendor/ or scripts/ path, on the clone that skipped a step, which it must warn
        # of, and on the one that skipped none, where it must print nothing: a command that never
        # runs the script passes the second and fails the first.
        . "$PSScriptRoot/hook-matcher.ps1"
        $wiredCommand = { param([string] $path) (Get-HookWiring -Path $path -Event SessionStart -Script (Split-Path $PSCommandPath -Leaf)).Command }
        $scriptsDir = ($PSScriptRoot -replace '\\', '/') + '/'
        $wiredWarns = {
            param([string] $line)
            $local = $line.Replace('$CLAUDE_PROJECT_DIR/vendor/grado-factorio-tools/scripts/', $scriptsDir).Replace('$CLAUDE_PROJECT_DIR/scripts/', $scriptsDir)
            $warns = & $wire $clone $local; $silent = & $wire $whole $local
            $told = try { $warns.Text | ConvertFrom-Json } catch { $null }
            @{ Ok = [bool] ($warns.Code -eq 0 -and $told -and $told.hookSpecificOutput.additionalContext -match 'core\.hooksPath is not set' -and $silent.Code -eq 0 -and -not $silent.Text.Trim())
                Said = "skipped: $($warns.Code) $($warns.Text) | whole: $($silent.Code) $($silent.Text)" }
        }
        $fixture = Join-Path $temp 'settings.json'
        $write = { param([string[]] $commands) @{ hooks = @{ SessionStart = @(@{ hooks = @($commands | ForEach-Object { @{ type = 'command'; command = $_ } }) }) } } | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixture }
        & $write @('echo first', $form)
        $named = & $wiredCommand $fixture
        $real = if ($named) { & $wiredWarns $named } else { @{ Ok = $false; Said = 'no command found' } }
        & $write @(': # warn-skipped-install.ps1')
        $stub = & $wiredWarns (& $wiredCommand $fixture)
        @{ hooks = @{ PreToolUse = @() } } | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $fixture
        $none = try { & $wiredCommand $fixture } catch { "threw: $($_.Exception.Message)" }
        & $check 'a settings file''s command naming this script is found and warns a clone that skipped a step and says nothing for one that did not; a command that never runs the script fails that; a file with no SessionStart entry wires none' ($named -ceq $form -and $real.Ok -and -not $stub.Ok -and -not $none) "named: $($real.Said) | stub held: $($stub.Ok) | none: $none"
        if ($Settings) {
            $Settings = (Resolve-Path -LiteralPath $Settings).Path
            $wired = & $wiredCommand $Settings
            $ran = if ($wired) { & $wiredWarns $wired }
            & $check "the SessionStart command $Settings wires for this script warns a clone that skipped a step and says nothing for one that did not" ([bool] ($wired -and $ran.Ok)) $(if ($wired) { $ran.Said } else { "$Settings wires no SessionStart command that names this script" })
        }
    }
    catch { & $check 'the fixture was built' $false $_.Exception.Message }
    finally {
        $env:GIT_CONFIG_GLOBAL = $callerGlobal; $env:GIT_CONFIG_NOSYSTEM = $callerNoSystem
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Host ''
    if ($failures) { Write-Host "FAILED - self-test: $failures of $n case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $n cases."
    exit 0
}

try { Format-Warning @(Get-SkippedInstall $Root) }
catch {
    # Loud, and not a stop: a session starts whatever this finds.
    Format-Warning (New-Finding 'not checked' "it could not read $Root ($($_.Exception.Message)), so the clone was NOT checked for skipped install steps.")
}
exit 0
