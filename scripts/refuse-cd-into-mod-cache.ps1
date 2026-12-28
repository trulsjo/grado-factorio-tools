<#
.SYNOPSIS
    A hook for agent sessions: refuses a shell command that changes directory into a mod cache,
    .mod-cache/ under the repository root it is given, or each directory -CacheName names there.
    Exit 2 refuses the command before it runs and says what to do instead; exit 0 lets it run.

.DESCRIPTION
    WHY (grado-factorio-modpack#150, where this was written). An agent session's tooling writes
    state files into whatever directory its shell stands in. On 2026-10-05 a command that changed
    directory into a mod in the cache left two state directories there, one of them inside the mod,
    and a file inside a mod is part of what the game loads. Reading the cache by path from the
    repository root leaves nothing behind.

    HOW A CONSUMER WIRES IT. This repository cannot, and keeps no mod cache to guard (#323 ruling
    7): a session reads its hooks from the consumer's own tracked settings. In
    .claude/settings.json, a PreToolUse hook on the two shell tools, matcher `Bash|PowerShell`,
    whose command is the first example below, the wired command (ADR 0004). A consumer that names
    other caches gives them after -CacheName on its own line, and in the `case` with each letter in
    both cases, as the example has it.

    The session hands the hook the tool call as JSON on stdin: this reads `tool_input.command` and
    `cwd`. The `case` starts this script only when that JSON holds the cache's name, in
    either case since Windows opens the folder by both (#657), because starting PowerShell took a
    second on the machine it was written on (2026-10-06) and the hook runs before every shell
    command.

    WHERE THE SCRIPT IS NOT THERE (grado-factorio-tools#115), as in a clone whose submodule was
    never fetched, the wired command lets the shell command run and prints JSON that tells the agent
    it was not checked. Without that branch pwsh exits 64 for the missing file (measured 2026-10-08,
    PowerShell 7.6.6). What reaches the agent from that exit was not measured. By the account of
    grado-factorio-modpack#228, read 2026-10-12, a wiring of that repository's that said so on
    stderr and exited 1 was measured on 2026-10-11 with Claude Code 2.1.296, and what the tool call
    returned to the agent held nothing of it. -SelfTest holds a wiring to telling the agent, the
    consumer's too when it is given -Settings: a case runs the wired command for a project that
    holds no hook script, and fails unless that exits 0 and prints, on stdout, JSON whose
    hookSpecificOutput names the PreToolUse event and carries an additionalContext that is not
    empty. So a quote that breaks the JSON fails here; a percent sign that only mangles the message
    does not. The case has no switch to leave it out. A consumer whose wiring refuses the command in
    that branch, or says nothing, fails it, and is to tell the agent and let the command run, as the
    wired command does.

    WHAT IT REFUSES. A cd, chdir, pushd, sl, Set-Location or Push-Location, standing where a command
    can stand, whose target resolves to the cache or anything under it: relative or absolute, and on
    Windows with either slash, as C:\... or C:/.... In a call the Bash tool makes on Windows, Git
    Bash's /c/... is read as C:/..., by hook-matcher.ps1's ConvertFrom-GitBashPath, as
    refuse-git-discard.ps1 and refuse-pr-body.ps1 read it, and WSL's /mnt/c/... is too, by this
    script alone: Git Bash has no /mnt/c, so the cd it refuses would fail, where a discard hook's
    git call read so would be judged where it does not run. A /mnt/c/... the shared reading would
    decline without its /mnt, as one with a line feed in it, is read as written, and so is
    /MNT/c/.... In a call the PowerShell tool makes, each is read as written, as pwsh reads it,
    C:\c\... (#568, ruled at triage 2026-12-07); and so in a call that names no tool, as
    refuse-git-discard.ps1 reads one (PR #564's review, finding A). A leading ~ is the home
    directory under either. Where hook-matcher.ps1 cannot be loaded, the command runs and is said to
    be NOT checked, as for a call it cannot read: on stderr, exit 1. A relative target is resolved
    from where the earlier ones in the command left the shell, and from where it started, since one
    in a subshell does not last. A target it cannot resolve - one holding a variable, a substitution
    or a wildcard
    - is refused if it holds the cache's name. And any command at all while the shell already stands
    in the cache, unless it begins by changing directory out.

    WHAT IT LETS THROUGH. Everything else, and so a command that reads, lists or searches the cache
    by path, and a script that is given a path and never stands there, as fetch-mods.ps1,
    get-dump.ps1 and the load harness are.

    WHAT IT CANNOT SEE. A script or program that changes directory itself. A target that reaches the
    cache through a variable, a wildcard, a link or a junction whose text does not say so. `git -C`,
    and a tool's own working-directory option. Off Windows,
    a target written with a backslash, which pwsh takes as a separator there and this does not
    (ruled for grado-factorio-tools#113); and /c/... or /mnt/c/... is read there as the path it
    says, not as a drive. Anything under WSL, where it has not been run. It reads the command as
    text and does not parse the shell, so `cd .mod-cache` where a command could stand is refused
    inside a quoted string too: after a `;`, `&`, `|`, `(` or `{`, or at the start of a line. And
    whether a consumer's settings still reach it, unless -SelfTest is given them. That reads the
    wired command and the matchers of the entries that run it, and nothing else of the settings: not
    a handler's `if`, which narrows further, and not whether a session reads a matcher as
    hook-matcher.ps1 does.

    TO CHECK IT, run the second example below.

.PARAMETER Root
    The repository whose cache is guarded. The wiring gives "$CLAUDE_PROJECT_DIR". Without it
    nothing is checked, which is said on stderr with exit 1, not 2.

.PARAMETER CacheName
    The cache directories' names under the root, comma-separated, each guarded alike (#323 ruling
    7). Defaults to .mod-cache, which is where fetch-mods.ps1 puts one. A consumer with other names
    gives them here and in the wiring's `case`, each letter in both cases. The refusal names the
    cache the command would stand in.

.PARAMETER SelfTest
    Prove it refuses what it should and lets the rest through, that a wired command reaches it, and
    that the wiring tells the agent where the script is not there. A cd to the cache by /c/... or
    /mnt/c/... is refused in a Bash call, and let through in a PowerShell call or one naming no
    tool; ~ is read under both; and with hook-matcher.ps1 not beside a copy of the script, a call is
    NOT checked, exit 1 naming it, and that copy's -SelfTest fails at once, naming it. With
    -Settings, also that the matcher beside that command starts the hook for both shell tools. The
    cases that run the wiring need sh: the one on the path, or the one Git for Windows ships. Off
    Windows the cases that are a Windows way of writing a path are not run, and each says so on its
    line: a backslash as separator, Git Bash's /c/... and WSL's /mnt/c/.... What each platform
    printed, and when, is in docs/measurements.md.

.PARAMETER Settings
    With -SelfTest: a consumer's .claude/settings.json. The cases that run the wiring then run the
    command wired there, the first command of any PreToolUse entry that names this script, found by
    its name and not by its place (#315 ruling 3), with that file's repository as the project, where
    they would otherwise run the first example's command against this script. A consumer runs this
    to know its wiring still reaches the hook, and still tells the agent when it cannot. A last
    case, run only with -Settings, reads the matcher of that entry (grado-factorio-tools#120) and
    fails, naming the tool and the file, unless a session would start the hook for the Bash tool and
    for the PowerShell tool. An entry with no matcher passes: it is started for every tool. How a
    matcher is read is in hook-matcher.ps1. The example's command comes from no file and has no
    matcher, so without -Settings none is read.

.EXAMPLE
    The wired command: the PreToolUse hook a consumer puts in its .claude/settings.json, as
    HOW A CONSUMER WIRES IT says. It gives -CacheName its default, .mod-cache; a consumer with
    other caches names each there and in the `case`. Where the script is not there, it names the
    missing path to the agent and lets the command run.

        i=$(cat); case $i in *[Mm][Oo][Dd]-[Cc][Aa][Cc][Hh][Ee]*) h="$CLAUDE_PROJECT_DIR/vendor/grado-factorio-tools/scripts/refuse-cd-into-mod-cache.ps1"; if [ -f "$h" ]; then printf '%s' "$i" | pwsh -NoProfile -File "$h" -Root "$CLAUDE_PROJECT_DIR" -CacheName .mod-cache; else m='refuse-cd-into-mod-cache: vendor/grado-factorio-tools/scripts/refuse-cd-into-mod-cache.ps1 was not found, so this command was NOT checked by the mod-cache hook. git submodule update --init fetches the script.'; printf '{"systemMessage":"%s","hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"%s"}}' "$m" "$m"; fi;; esac

.EXAMPLE
    To check it, from a repository root. The first is refused with exit 2, the second passes
    with exit 0:

        '{"cwd":".","tool_input":{"command":"cd .mod-cache/a-set && ls"}}' | pwsh -NoProfile -File scripts/refuse-cd-into-mod-cache.ps1 -Root .; $LASTEXITCODE
        '{"cwd":".","tool_input":{"command":"ls .mod-cache/a-set"}}' | pwsh -NoProfile -File scripts/refuse-cd-into-mod-cache.ps1 -Root .; $LASTEXITCODE
#>

#Requires -Version 7
[CmdletBinding()]
param(
    [string] $Root,
    [string[]] $CacheName = @('.mod-cache'),
    [switch] $SelfTest,
    [string] $Settings
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ConvertFrom-GitBashPath, which refuse-git-discard.ps1 and refuse-pr-body.ps1 read a path with
# too, and Get-HookWiring and Get-UnstartedShellTool for -SelfTest. Loaded here so that a file
# not there is said, not thrown.
$loadError = $null
try { . "$PSScriptRoot/hook-matcher.ps1" } catch { $loadError = $_.Exception.Message }

# Under pwsh -File, -CacheName a,b arrives as one string.
$CacheName = @($CacheName | ForEach-Object { $_ -split ',' } | ForEach-Object Trim | Where-Object { $_ })

function Test-EntersCache {
    <#  Whether $Command, run by a shell standing in $Cwd, would stand in $Root/$CacheName.  #>
    param(
        [Parameter(Mandatory)] [AllowEmptyString()] [string] $Command,
        [Parameter(Mandatory)] [string] $Cwd,
        [Parameter(Mandatory)] [string] $Root,
        [string] $CacheName = '.mod-cache',
        [switch] $GitBash
    )

    # ~ becomes what .NET resolves, under either tool. In a Bash call on Windows, Git Bash's
    # /c/... becomes C:/... by hook-matcher.ps1's ConvertFrom-GitBashPath, and so does WSL's
    # /mnt/c/..., read here alone: Git Bash has no /mnt/c, so a cd there fails, and the shared
    # reading would put a discard hook's git call where it does not run (#568). /mnt is taken off
    # only where the shared reading then converts the rest, so a path it declines, as one with a
    # line feed, is read as written, /mnt and all; a carriage return is converted, as it is there.
    # pwsh roots /c/... on the current drive, so a PowerShell call's path is read as written. Off
    # Windows /c/... is the directory it says.
    $native = {
        param($p)
        $p = $p -replace '^~(?=$|[\\/])', $HOME
        if (-not $GitBash) { return $p }
        if ($IsWindows -and $p -cmatch '\A/mnt(/[a-zA-Z](?:/.*)?)\z') { $p = $Matches[1] }
        ConvertFrom-GitBashPath $p
    }
    $cache = [IO.Path]::GetFullPath((Join-Path $Root $CacheName))
    $inside = { param($p) $p -eq $cache -or $p.StartsWith($cache + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) }

    $start = $here = [IO.Path]::GetFullPath((& $native $Cwd), $Root)
    $moves = [regex]::Matches($Command,
        '(?:^|[;&|({\n]|\b(?:then|do|else|if|elif|while|until)\s)\s*(?:cd|chdir|pushd|sl|Set-Location|Push-Location)\s+(?:--?\w*\s+)*("[^"]*"|''[^'']*''|[^\s;&|)}]+)', 'IgnoreCase')
    if ((& $inside $here) -and -not ($moves.Count -and $moves[0].Index -eq 0)) { return $true }
    foreach ($m in $moves) {
        $target = $m.Groups[1].Value.Trim('"', "'")
        if ($target -match '[$`%*?]') {
            if ($target -match [regex]::Escape($CacheName)) { return $true }
            continue
        }
        $here = [IO.Path]::GetFullPath((& $native $target), $here)
        if ((& $inside $here) -or (& $inside ([IO.Path]::GetFullPath((& $native $target), $start)))) { return $true }
    }
    $false
}

if ($SelfTest) {
    if ($loadError) { Write-Host "FAILED - self-test: hook-matcher.ps1, beside this script, could not be loaded ($loadError)."; exit 1 }
    $fixture = Join-Path ([IO.Path]::GetTempPath()) 'refuse-cd-selftest/repo'
    # The fixture as Git Bash writes it. Off Windows there is no drive to name, and the cases
    # that use this are not run: /c stands in so that their lines still show the form.
    $posix = if ($IsWindows) { "/$($fixture.Substring(0, 1).ToLower())" + ($fixture.Substring(2) -replace '\\', '/') } else { "/c$fixture" }
    # Each: the command, where the shell stands (relative to the root), whether it is refused,
    # and, on one that is a Windows way of writing a path, a mark that it is. A case is the Bash
    # tool's unless its fifth item names the tool: PowerShell, or '' for a call naming none.
    $cases = @(
        @('cd .mod-cache', '.', $true),
        @('cd .mod-cache/Grado_ABC/flib/prototypes && ls', '.', $true),
        @('cd ./.mod-cache/', '.', $true),
        @('if cd .mod-cache; then ls; fi', '.', $true),
        @('cd -P .mod-cache', '.', $true),
        @('(cd docs && ls); cd .mod-cache', '.', $true),
        @("cd `"$fixture\.mod-cache\Grado_ABC`"", '.', $true, 'windows'),
        @("cd '$posix/.mod-cache' && pwd", '.', $true, 'windows'),
        @("cd /mnt$posix/.mod-cache", '.', $true, 'windows'),
        # WSL's mount point is /mnt, in lower case; /MNT/c/... is read as written.
        @("cd /MNT$posix/.mod-cache", '.', $false, 'windows'),
        # Just outside the /mnt match: /mntx/c/... is no mount point, and taken as one it would be
        # the cache.
        @("cd /mntx$posix/.mod-cache", '.', $false, 'windows'),
        # A bare drive is its root, as Git Bash's cd /c goes to C:\, not the drive's current
        # directory, which from inside the cache would be the cache.
        @("cd $($posix.Substring(0, 2)) && ls", "$posix/.mod-cache/Grado_ABC", $false, 'windows'),
        @("cd /mnt$($posix.Substring(0, 2)) && ls", "$posix/.mod-cache/Grado_ABC", $false, 'windows'),
        # Git Bash's /c/... and WSL's /mnt/c/... are read as drives in a Bash call alone: pwsh
        # roots /c/... on the current drive, as C:\c\... (#568, ruled at triage 2026-12-07).
        @("Set-Location '$posix/.mod-cache'", '.', $false, 'windows', 'PowerShell'),
        @("Set-Location /mnt$posix/.mod-cache", '.', $false, 'windows', 'PowerShell'),
        @("cd '$posix/.mod-cache'", '.', $false, 'windows', ''),
        @("cd /mnt$posix/.mod-cache", '.', $false, 'windows', ''),
        @('ls', "$posix/.mod-cache/Grado_ABC", $true, 'windows'),
        @('ls', "$posix/.mod-cache/Grado_ABC", $false, 'windows', 'PowerShell'),
        @('git status; cd .mod-cache', '.', $true),
        @('ls && (cd .mod-cache/Grado_ABC; ls)', '.', $true),
        @('Set-Location -LiteralPath .mod-cache\Grado_ABC', '.', $true, 'windows'),
        @('Push-Location .mod-cache; Get-ChildItem; Pop-Location', '.', $true),
        @('pushd .mod-cache', '.', $true),
        @('cd ../.mod-cache/Grado_ABC', 'docs', $true),
        @('cd docs && cd ../.mod-cache', '.', $true),
        @('cd "$CACHE/.mod-cache/Grado_ABC"', '.', $true),
        @('ls', '.mod-cache/Grado_ABC', $true),
        @('cd flib', '.mod-cache/Grado_ABC', $true),
        @('git status && cd ../..', '.mod-cache/Grado_ABC', $true),
        @('cd ../.. && git status', '.mod-cache/Grado_ABC', $false),
        @("cd `"$fixture`"", '.mod-cache', $false),
        @('ls .mod-cache/Grado_ABC', '.', $false),
        @('grep -rn "name" .mod-cache/Grado_ABC/flib/info.json', '.', $false),
        @('Get-ChildItem -LiteralPath .mod-cache/Grado_ABC -Recurse', '.', $false),
        @('git -C .mod-cache/Grado_ABC/flib log', '.', $false),
        @('pwsh -File scripts/stage-pack.ps1 Grado_ABC', '.', $false),
        @('pwsh -File scripts/get-dump.ps1 Grado_ABC', '.', $false),
        @('pwsh -File vendor/grado-factorio-tools/scripts/load-harness.ps1 ".mod-cache/Grado_ABC"', '.', $false),
        @('cd docs && ls', '.', $false),
        @('cd .mod-cache-notes', '.', $false),
        @('cd .mod-cache/..', '.', $false),
        @('cd docs && cd agents', '.', $false),
        @('cd -', '.', $false),
        @('git commit -m "never cd .mod-cache again"', '.', $false),
        @('echo cd .mod-cache', '.', $false),
        @('', '.', $false)
    )
    $failures = 0
    $skipped = 0
    $n = 0
    # The last case reads a settings file, and without -Settings there is none.
    $total = $cases.Count + 10 + [bool] $Settings
    foreach ($c in $cases) {
        $n++
        $tool = if ($c.Count -gt 4) { $c[4] } else { 'Bash' }
        $case = '{0} from {1}, {2}: {3}' -f $(if ($c[2]) { 'refused' } else { 'allowed' }), $c[1], $(if ($tool) { "the $tool tool" } else { 'no tool named' }), $c[0]
        if ($c.Count -gt 3 -and -not $IsWindows) {
            $skipped++
            Write-Host ("self-test {0}/{1}: {2} -- skipped: a Windows way of writing a path, not run off Windows" -f $n, $total, $case)
            continue
        }
        $cwd = if ($c[1].StartsWith('/')) { $c[1] } else { Join-Path $fixture $c[1] }
        $got = Test-EntersCache -Command $c[0] -Cwd $cwd -Root $fixture -GitBash:($tool -ceq 'Bash')
        $ok = $got -eq $c[2]
        Write-Host ("self-test {0}/{1}: {2} -- {3}" -f $n, $total, $case, $(if ($ok) { 'ok' } else { 'FAILED' }))
        if (-not $ok) { $failures++ }
    }
    # An absolute path whose first directory is one letter, which is what Git Bash's drive form
    # looks like: off Windows it is that directory, and must not be read as a drive, nor /mnt/t/...
    # lose its /mnt. Each is a Bash call, the one that converts on Windows.
    $n++
    $letter = if ($IsWindows) { $fixture -replace '\\', '/' } else { '/t/refuse-cd-selftest/repo' }
    $ok = (Test-EntersCache -Command "cd `"$letter/.mod-cache`"" -Cwd $letter -Root $letter -GitBash) -and
        (Test-EntersCache -Command 'ls' -Cwd "$letter/.mod-cache/Grado_ABC" -Root $letter -GitBash) -and
        -not (Test-EntersCache -Command "cd `"$letter/docs`"" -Cwd $letter -Root $letter -GitBash)
    if (-not $IsWindows) {
        $ok = $ok -and (Test-EntersCache -Command "cd /mnt$letter/.mod-cache" -Cwd "/mnt$letter" -Root "/mnt$letter" -GitBash)
    }
    Write-Host ("self-test {0}/{1}: refused from {2}: cd {2}/.mod-cache, and ls from inside it; allowed: cd {2}/docs{3}, under the Bash tool -- {4}" -f $n, $total, $letter, $(if ($IsWindows) { '' } else { "; refused from /mnt{0}: cd /mnt{0}/.mod-cache" -f $letter }), $(if ($ok) { 'ok' } else { 'FAILED' }))
    if (-not $ok) { $failures++ }
    # ~ is expanded for both tools, as Git Bash and pwsh each expand it: the cd hook's own reading,
    # which the shared ConvertFrom-GitBashPath does not hold (#568). cd ~ runs from inside the
    # cache, where a ~ read as a directory's name would leave the shell there.
    $n++
    $tilde = { param($c, $from, $bash) Test-EntersCache -Command $c -Cwd $from -Root $HOME -GitBash:$bash }
    $inCache = Join-Path $HOME '.mod-cache'
    $ok = (& $tilde 'cd ~/.mod-cache' $HOME $true) -and (& $tilde 'cd ~/.mod-cache' $HOME $false) -and -not (& $tilde 'cd ~' $inCache $true) -and -not (& $tilde 'cd ~' $inCache $false)
    Write-Host ("self-test {0}/{1}: with the root at the home directory, cd ~/.mod-cache refused, and cd ~ from inside the cache allowed, under the Bash tool and under PowerShell -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
    if (-not $ok) { $failures++ }
    # A /mnt path the shared reading declines keeps its /mnt: one with a line feed, with the root
    # at <drive>:\c\..., and /mnt/cd/..., just outside the match, with the root at <drive>:\cd\...;
    # with /mnt taken off, each read as written would be the cache. A carriage return is no line
    # feed: that path is converted, and with the root at c:\refuse-cd-selftest it is the cache.
    $n++
    if ($IsWindows) {
        $atC = "$($fixture.Substring(0, 2))\c\refuse-cd-selftest"
        $atCd = "$($fixture.Substring(0, 2))\cd\refuse-cd-selftest"
        $ok = -not (Test-EntersCache -Command "cd `"/mnt/c/refuse-cd-selftest/a`n/../.mod-cache`"" -Cwd $atC -Root $atC -GitBash) -and
            -not (Test-EntersCache -Command 'cd /mnt/cd/refuse-cd-selftest/.mod-cache' -Cwd $atCd -Root $atCd -GitBash) -and
            (Test-EntersCache -Command "cd `"/mnt/c/refuse-cd-selftest/a`r/../.mod-cache`"" -Cwd 'c:\refuse-cd-selftest' -Root 'c:\refuse-cd-selftest' -GitBash)
        Write-Host ("self-test {0}/{1}: with the root at {2}, cd /mnt/c/refuse-cd-selftest/a<line feed>/../.mod-cache allowed, and with it at {3}, cd /mnt/cd/refuse-cd-selftest/.mod-cache, each read with its /mnt; with it at c:\refuse-cd-selftest, the same with a carriage return refused -- {4}" -f $n, $total, $atC, $atCd, $(if ($ok) { 'ok' } else { 'FAILED' }))
        if (-not $ok) { $failures++ }
    }
    else {
        $skipped++
        Write-Host ("self-test {0}/{1}: a /mnt/c/... path with a line feed or a carriage return in it, and /mnt/cd/... -- skipped: a Windows way of writing a path, not run off Windows" -f $n, $total)
    }
    # hook-matcher.ps1, which holds ConvertFrom-GitBashPath, not beside the script: a call is let
    # through and said to be NOT checked, on stderr with exit 1 as for a call it cannot read, and
    # the copy's -SelfTest fails at once, naming the file. The copy never reaches this case: its
    # load check stops it first, and with that check reverted its first case does, as
    # Test-EntersCache calls ConvertFrom-GitBashPath under $ErrorActionPreference Stop.
    $n++
    $alone = Join-Path ([IO.Path]::GetTempPath()) "refuse-cd-alone-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    try {
        New-Item -ItemType Directory $alone | Out-Null
        Copy-Item -LiteralPath $PSCommandPath -Destination $alone
        $copy = Join-Path $alone (Split-Path $PSCommandPath -Leaf)
        # Its streams apart: the header says NOT checked goes to stderr, and stdout stays empty.
        $loneErr = Join-Path $alone 'stderr.txt'
        $lone = @{ Out = (@{ tool_name = 'Bash'; cwd = $fixture; tool_input = @{ command = 'cd .mod-cache' } } | ConvertTo-Json -Compress) | pwsh -NoProfile -File $copy -Root $fixture 2> $loneErr | Out-String }
        $lone.Code = $LASTEXITCODE
        $lone.Text = Get-Content -Raw -LiteralPath $loneErr
        $loneTest = @{ Text = pwsh -NoProfile -File $copy -SelfTest 2>&1 | Out-String }
        $loneTest.Code = $LASTEXITCODE
    }
    finally {
        Remove-Item -LiteralPath $alone -Recurse -Force -ErrorAction SilentlyContinue
    }
    $ok = $lone.Code -eq 1 -and "$($lone.Text)" -match 'NOT checked' -and "$($lone.Text)" -match 'hook-matcher\.ps1' -and -not $lone.Out.Trim() -and
        $loneTest.Code -eq 1 -and $loneTest.Text -match 'FAILED - self-test: hook-matcher\.ps1, beside this script, could not be loaded' -and $loneTest.Text -notmatch 'self-test 1/'
    Write-Host ("self-test {0}/{1}: with hook-matcher.ps1 not beside it, a call is NOT checked, exit 1 naming the file, and -SelfTest fails at once naming it -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
    if (-not $ok) { $failures++; Write-Host "    call: $($lone.Code), stdout: $($lone.Out) stderr: $($lone.Text)"; Write-Host "    self-test: $($loneTest.Code) $($loneTest.Text)" }
    $n++
    $named = { param($c) Test-EntersCache -Command $c -Cwd $fixture -Root $fixture -CacheName 'kept-mods' }
    $ok = (& $named 'cd kept-mods/a-set') -and (& $named 'cd "$HERE/kept-mods"') -and -not (& $named 'cd .mod-cache')
    Write-Host ("self-test {0}/{1}: a cache given another name is the one guarded, and .mod-cache is then not -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
    if (-not $ok) { $failures++ }
    # -CacheName as a list (#323 ruling 7), given as the wiring gives it, one comma-separated
    # string under pwsh -File: each cache is refused, and named in the refusal; the rest passes.
    $n++
    $listed = {
        param($command)
        $text = (@{ cwd = $fixture; tool_input = @{ command = $command } } | ConvertTo-Json -Compress) |
            pwsh -NoProfile -File $PSCommandPath -Root $fixture -CacheName '.mod-cache,kept-mods' 2>&1 | Out-String
        @{ Code = $LASTEXITCODE; Text = $text }
    }
    $first = & $listed 'cd .mod-cache/a-set'
    $second = & $listed 'cd kept-mods/a-set'
    $neither = & $listed 'cd docs'
    $ok = $first.Code -eq 2 -and $first.Text -match '\.mod-cache/<set>' -and $second.Code -eq 2 -and $second.Text -match 'kept-mods/<set>' -and
        $neither.Code -eq 0 -and -not $neither.Text.Trim()
    Write-Host ("self-test {0}/{1}: run with -CacheName '.mod-cache,kept-mods', a cd into either is refused and names it, and a cd elsewhere passes -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
    if (-not $ok) { $failures++; foreach ($r in $first, $second, $neither) { Write-Host "    $($r.Code) $($r.Text)" } }
    # The tool the call names, as the script reads it from the JSON: Git Bash's /c/... into the
    # cache is refused from the Bash tool, and let through from the PowerShell tool, from a call
    # naming none (#568), and from one naming bash, which is no tool the session has.
    $n++
    if ($IsWindows) {
        $byTool = {
            param($tool)
            $call = @{ cwd = $fixture; tool_input = @{ command = "cd '$posix/.mod-cache'" } }
            if ($tool) { $call.tool_name = $tool }
            $text = ($call | ConvertTo-Json -Compress) | pwsh -NoProfile -File $PSCommandPath -Root $fixture 2>&1 | Out-String
            @{ Code = $LASTEXITCODE; Text = $text }
        }
        $asBash = & $byTool 'Bash'
        $asPwsh = & $byTool 'PowerShell'
        $asNone = & $byTool $null
        $asLower = & $byTool 'bash'
        $ok = $asBash.Code -eq 2 -and $asPwsh.Code -eq 0 -and -not $asPwsh.Text.Trim() -and $asNone.Code -eq 0 -and -not $asNone.Text.Trim() -and
            $asLower.Code -eq 0 -and -not $asLower.Text.Trim()
        Write-Host ("self-test {0}/{1}: run on cd '{2}/.mod-cache', refused from the Bash tool, let through from PowerShell, from a call naming no tool and from one naming bash -- {3}" -f $n, $total, $posix, $(if ($ok) { 'ok' } else { 'FAILED' }))
        if (-not $ok) { $failures++; foreach ($r in $asBash, $asPwsh, $asNone, $asLower) { Write-Host "    $($r.Code) $($r.Text)" } }
    }
    else {
        $skipped++
        Write-Host ("self-test {0}/{1}: run on cd '{2}/.mod-cache' by the tool named -- skipped: a Windows way of writing a path, not run off Windows" -f $n, $total, $posix)
    }
    # The wiring as the session runs it: a hook's command, through sh, with the tool call on
    # stdin. Exit 2 and the reason for one, exit 0 and silence for the others. The command is the
    # consumer's when -Settings names its file, and otherwise the one the header shows, with
    # this repository as the project so that it finds this script.
    # The entry is found by the script's name, wherever it stands among the PreToolUse entries
    # (#315 ruling 3), and its first command that names the script is the one run.
    $names = [regex]::Escape((Split-Path $PSCommandPath -Leaf))
    # Read by hook-matcher.ps1's Get-HookWiring, which reads each key only where it stands, so
    # a file with no PreToolUse entry wires nothing, which is what is said.
    # The first example's form, read from the header so the command shown is the command run.
    $form = [regex]::Match((Get-Content -LiteralPath $PSCommandPath -Raw), 'i=\$\(cat\).*?esac').Value
    # The entry named, not the first: a settings file whose first entry wires another command.
    $n++
    $other = Join-Path ([IO.Path]::GetTempPath()) "refuse-cd-settings-$([guid]::NewGuid().ToString('N').Substring(0, 8)).json"
    try {
        @{ hooks = @{ PreToolUse = @(
                    @{ matcher = 'Bash'; hooks = @(@{ type = 'command'; command = 'echo other' }) },
                    @{ matcher = 'Bash|PowerShell'; hooks = @(@{ type = 'command'; command = 'echo first' }, @{ type = 'command'; command = $form }) }
                ) } } | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $other
        $second = Get-HookWiring -Event PreToolUse -Script (Split-Path $PSCommandPath -Leaf) -Path $other
        @{ hooks = @{ SessionStart = @() } } | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $other
        $none = try { Get-HookWiring -Event PreToolUse -Script (Split-Path $PSCommandPath -Leaf) -Path $other } catch { @{ Entries = 'threw'; Command = $_.Exception.Message } }
    }
    finally { Remove-Item -LiteralPath $other -Force -ErrorAction SilentlyContinue }
    $ok = $second.Entries -and $second.Entries[0].matcher -ceq 'Bash|PowerShell' -and $second.Command -ceq $form -and -not $none.Entries -and -not $none.Command
    Write-Host ("self-test {0}/{1}: the wiring is read from the command that names this script, not from the first entry or its first command; a file with no PreToolUse entry wires none -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
    if (-not $ok -and $none.Entries -eq 'threw') { Write-Host "    the file with no PreToolUse entry threw: $($none.Command)" }
    if (-not $ok) { $failures++ }
    $n++
    if ($Settings) {
        $Settings = (Resolve-Path -LiteralPath $Settings).Path
        $read = Get-HookWiring -Event PreToolUse -Script (Split-Path $PSCommandPath -Leaf) -Path $Settings
        $entry = $read.Entries
        $wired = $read.Command
        if (-not $wired) { Write-Host "    $Settings wires no command that names this script" }
        $project = Split-Path (Split-Path $Settings -Parent) -Parent
    }
    else {
        $wired = $form.Replace('/vendor/grado-factorio-tools/scripts/', '/scripts/')
        $project = Split-Path $PSScriptRoot -Parent
    }
    $env:CLAUDE_PROJECT_DIR = $project
    # Git for Windows keeps its sh, and the cat beside it, off the path PowerShell sees.
    $sh = (Get-Command sh -ErrorAction SilentlyContinue)?.Source ?? (Join-Path (git --exec-path) "../../../usr/bin/sh.exe")
    $env:PATH = "$(Split-Path $sh)$([IO.Path]::PathSeparator)$env:PATH"
    $through = {
        param($command, $line = $wired, $at = $project)
        $text = (@{ cwd = $at; tool_input = @{ command = $command } } | ConvertTo-Json -Compress) | & $sh -c $line 2>&1 | Out-String
        @{ Code = $LASTEXITCODE; Text = $text }
    }
    $refused = & $through 'cd .mod-cache/Grado_ABC && ls'
    $byPath = & $through 'ls .mod-cache/Grado_ABC'
    $plain = & $through 'git status'
    # In capitals, which Windows opens the cache by too, through that command and, for a -Settings
    # that wires its own, through the first example's as well (#657). `cwd` is `.`, which the script
    # reads from its -Root, so that the cache's name in the checkout's own path does not start it.
    $upper = & $through 'cd .MOD-CACHE/a' $wired '.'
    $env:CLAUDE_PROJECT_DIR = Split-Path $PSScriptRoot -Parent
    $upperForm = & $through 'cd .MOD-CACHE/a' $form.Replace('/vendor/grado-factorio-tools/scripts/', '/scripts/') '.'
    $env:CLAUDE_PROJECT_DIR = $project
    $inCapitals = -not @($upper, $upperForm | Where-Object { $_.Code -ne 2 -or $_.Text -notmatch 'Refused' })
    $ok = $inCapitals -and $refused.Code -eq 2 -and $refused.Text -match 'Refused' -and $refused.Text -match 'repository root' -and
        $byPath.Code -eq 0 -and -not $byPath.Text.Trim() -and $plain.Code -eq 0 -and -not $plain.Text.Trim()
    Write-Host ("self-test {0}/{1}: the wired hook refuses a cd into the cache with exit 2 and a reason, its name in capitals too, as the first example's does (#657), and passes a read by path and a plain command -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
    if (-not $ok) { $failures++; Write-Host "    refused: $($refused.Code) $($refused.Text)"; Write-Host "    read: $($byPath.Code) $($byPath.Text)"; Write-Host "    plain: $($plain.Code) $($plain.Text)"; Write-Host "    in capitals: $($upper.Code) $($upper.Text)"; Write-Host "    the first example's, in capitals: $($upperForm.Code) $($upperForm.Text)" }
    # The same command for a project with no hook script, as a clone without the submodule is:
    # the command runs, and what is printed tells the agent it was not checked.
    $n++
    $env:CLAUDE_PROJECT_DIR = $project = Join-Path $fixture 'no-hook-script'
    # Stdout alone, where the cases before take stderr too: what a hook prints for the session
    # to read is its stdout.
    $absent = @{ Text = (@{ cwd = $project; tool_input = @{ command = 'cd .mod-cache/Grado_ABC && ls' } } | ConvertTo-Json -Compress) | & $sh -c $wired 2>$null | Out-String }
    $absent.Code = $LASTEXITCODE
    # The first example's form names the missing path in both fields (ADR 0004); a consumer's own
    # wording is held only to telling the agent.
    $ok = $absent.Code -eq 0 -and $(try {
            $parsed = $absent.Text | ConvertFrom-Json
            $told = $parsed.hookSpecificOutput
            $told.hookEventName -ceq 'PreToolUse' -and [bool] ([string] $told.additionalContext).Trim() -and
                ($Settings -or ($told.additionalContext -match "vendor/grado-factorio-tools/scripts/$names" -and $parsed.systemMessage -ceq $told.additionalContext))
        } catch { $false })
    Write-Host ("self-test {0}/{1}: where the project holds no hook script, the wired command exits 0 and prints JSON telling the agent the command was not checked$(if (-not $Settings) { ', naming the missing path' }) -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
    if (-not $ok) { $failures++; Write-Host "    $($absent.Code) $($absent.Text)" }
    # Which tools the session starts that command for: the matchers of the entries that wire
    # it. The command the header shows comes from no file, and has no matcher to read.
    if ($Settings) {
        $n++
        $unstarted = @(Get-UnstartedShellTool -Entry $entry)
        foreach ($tool in $unstarted) { Write-Host "    $Settings`: the matcher $(Get-EntryMatcher $entry) does not start the hook for the $tool tool" }
        Write-Host ("self-test {0}/{1}: the matcher of the entry that wires the hook starts it for the Bash tool and for the PowerShell tool -- {2}" -f $n, $total, $(if ($unstarted) { 'FAILED' } else { 'ok' }))
        if ($unstarted) { $failures++ }
    }
    Write-Host ''
    if ($failures) { Write-Host "FAILED - self-test: $failures of $total case(s) did not hold."; exit 1 }
    if ($skipped) { Write-Host "OK - self-test passed: $($total - $skipped) of $total cases; $skipped skipped off Windows, each named above."; exit 0 }
    Write-Host "OK - self-test passed: all $total cases."
    exit 0
}

try {
    if ($loadError) { throw "hook-matcher.ps1, beside this script, could not be loaded ($loadError)" }
    if (-not $Root) { throw 'no -Root was given, and the cache is found under it' }
    if (-not $CacheName) { throw 'no -CacheName was given, and each cache is named by it' }
    $Root = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Root)
    $call = [Console]::In.ReadToEnd() | ConvertFrom-Json
    # Only the Bash tool runs Git Bash; a call naming no tool is read as pwsh reads it, as
    # refuse-git-discard.ps1 reads one (PR #564's review, finding A).
    $gitBash = $call -and $call.PSObject.Properties['tool_name'] -and [string] $call.tool_name -ceq 'Bash'
    # The first cache the command would stand in, which the refusal names.
    $refuse = $CacheName | Where-Object { Test-EntersCache -Command ([string] $call.tool_input.command) -Cwd ([string] $call.cwd) -Root $Root -CacheName $_ -GitBash:$gitBash } | Select-Object -First 1
}
catch {
    # Loud, and not a refusal: a hook that cannot read its input must not stop every command.
    $what = if ($loadError) { 'could not load what it reads a path with' } else { 'could not read the tool call' }
    [Console]::Error.WriteLine("refuse-cd-into-mod-cache: $what, so the command was NOT checked: $($_.Exception.Message)")
    exit 1
}
if ($refuse) {
    [Console]::Error.WriteLine(@"
Refused: this command would stand in the mod cache, $(Join-Path $Root $refuse).
A session's tooling writes state files into the directory its shell stands in, and a file inside a
mod there is part of what the game loads. Run it from the repository root and name the cache by
path instead: ls $refuse/<set>, Get-ChildItem -LiteralPath $refuse/<set>, git -C <path>, or
a script given the path. If the shell already stands there, cd out first.
"@)
    exit 2
}
exit 0
