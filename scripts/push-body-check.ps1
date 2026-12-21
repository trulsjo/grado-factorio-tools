<#
.SYNOPSIS
    Run by .githooks/pre-push with git's ref lines on stdin: refuses a push of a branch whose open
    pull request's body cites a run of the check workflow that ran on another commit than the one
    pushed. Exit 1 refuses, naming each run and the wording to put in its place. Exit 0 means no
    such run was found, or that a line says which body was NOT checked, and why.

.DESCRIPTION
    WHY (grado-factorio-tools#487). A body cites CI's run on the pull request's head, so a push
    leaves it citing the head before's, and CI's body check fails the new head for that alone, as it
    did on PRs #477, #577 and #602. docs/agents/issue-tracker.md has the body say the check passed
    locally from before the push until CI has passed. This holds that, before the push leaves.

    WHAT IT READS. Git gives pre-push a line for each ref it pushes: the local ref and its commit,
    the remote ref and its commit. A line whose remote ref is a branch and whose local commit is not
    all zeros, which is a deletion, is checked, with that commit as the head, whatever HEAD is. A
    tag is not. For each, `gh pr list --head <branch> --state open` gives the open pull requests of
    this repository from its own branch of that name, a fork's left out, each with its body as it
    stands on GitHub. Which runs a body cites, and where each ran, is cited-run-lib.ps1's reading,
    as pr-body-check.ps1 -CheckRuns has it.

    IT MAKES A NETWORK CALL: one for each branch pushed, and one for each run a body cites.

    WHAT IT REFUSES, exit 1 and the push stopped: a body citing a run of the check workflow that ran
    on another commit than the one pushed. Nothing else a body holds is refused here: a cited run on
    that commit that failed, or is of another workflow, and each other finding, is
    pr-body-check.ps1's, in the refuse-pr-body.ps1 hook and in CI.

    WHAT IT LETS THROUGH, SAYING THE BODY WAS NOT CHECKED: a branch with no open pull request; gh
    not there, not signed in or failing, as with no network; a cited run gh cannot read, or whose
    reading fails, as on its JSON broken or a job without its steps, the body's other runs still
    judged; an entry in gh's list of pull requests that is none, as a null, the others still judged;
    and anything else it fails on. A push is not stopped by what this could not read.

    WHAT IT LETS THROUGH too, saying so: a push given with -RemoteUrl, as the hook gives git's, to a
    URL that names none of the repositories origin's push URLs name, as a fork or a mirror, whose
    pull requests are not read. A GitHub URL names its repository by owner and name, in any case, so
    its HTTPS and SSH spellings are one, the scheme's default port written or not. That port is
    known only as `:22` for SSH and `:443` for HTTPS: written otherwise, as `:022`, it reads as
    another port, and the push is let through so. Any other URL is read as written. Run without
    -RemoteUrl, it takes the push to be origin's.

    WHAT IT CANNOT SEE. A body edited after it was read. A run cited in words cited-run-lib.ps1 does
    not read. An origin whose push URL names another repository than its fetch URL: gh, given no
    repository, lists the pull requests of the one it resolves from the remotes' fetch URLs, so the
    body read is not the pushed repository's, and a push may be refused on it. And a push with
    --no-verify, which runs no hook.

.PARAMETER SelfTest
    Run the cases that hold this header, naming each as it runs: the ref lines and the verdict on
    each body with gh stood in, then pushes in a scratch repository through .githooks/pre-push
    itself, with a gh of their own first on the path. Needs git, and no network.

.EXAMPLE
    As .githooks/pre-push runs it, git's lines on stdin:

        pwsh -NoProfile -File scripts/push-body-check.ps1
#>

#Requires -Version 7
[CmdletBinding()]
param([switch] $SelfTest, [string] $RemoteUrl)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
# Loaded in a try: a missing or broken file is said as NOT checked below and stops no push.
$loadError = $null
try { . "$PSScriptRoot/cited-run-lib.ps1" } catch { $loadError = $_.Exception.Message }

# The branches git's pre-push lines push a commit to, as @{ Branch; Commit }: no tag, no deletion.
# The local ref is as it was typed, which may hold a space, as `HEAD@{1 day ago}`.
function Get-PushedBranch {
    param([string[]] $Lines)
    foreach ($line in $Lines) {
        if ($line -cmatch '^.+ ([0-9a-f]+) refs/heads/(\S+) [0-9a-f]+\s*$' -and $Matches[1] -notmatch '^0+$') { @{ Branch = $Matches[2]; Commit = $Matches[1] } }
    }
}

# Whether $Url names one of $Urls' repositories: on GitHub, by owner and name in any case, so the
# HTTPS and SSH spellings of one repository match (PR #612's review, turn 2, Codex 6), with the
# scheme's default port written or not, 22 for SSH and 443 for HTTPS (turn 3, Codex 7); elsewhere,
# as written.
function Test-SameRemote {
    param([string] $Url, [string[]] $Urls)
    $id = {
        param([string] $u)
        $u = $u -replace '\A(ssh://(?:[^@/]+@)?github\.com):22/', '$1/' -replace '\A(https://(?:[^@/]+@)?github\.com):443/', '$1/'
        if ($u -match '\Agit@github\.com:|\A(?:https|ssh)://(?:[^@/]+@)?github\.com/') { if ($u -match 'github\.com[/:]([^/]+/[^/]+?)(?:\.git)?/?\z') { $Matches[1] } }
    }
    $want = & $id $Url
    foreach ($u in $Urls) {
        $got = & $id $u
        if (($want -and $got) ? ($want -eq $got) : ($Url -ceq $u)) { return $true }
    }
    $false
}

# What the open pull requests from $Branch say of a push of $Commit to it, as @{ Refused; Unchecked
# }, each a list of sentences. $ListOpen gives them, each with a number, a body and whether it is a
# fork's, or a string of what went wrong; $ReadRun gives a run, as Get-RunCheck asks.
function Get-PushProblem {
    param([Parameter(Mandatory)] [string] $Branch, [Parameter(Mandatory)] [string] $Commit, [Parameter(Mandatory)] [string] $Top,
        [string] $Repo, [Parameter(Mandatory)] [scriptblock] $ListOpen, [Parameter(Mandatory)] [scriptblock] $ReadRun)
    $open = @(& $ListOpen $Branch)
    if ($open.Count -eq 1 -and $open[0] -is [string]) { return @{ Refused = @(); Unchecked = @("gh could not list the open pull requests of ${Branch}: $($open[0])") } }
    # Only objects are pull requests: an entry that is none, as a null, is said and left (PR #612's
    # review, turn 2, finding B).
    $prs = @($open | Where-Object { $_ -is [Management.Automation.PSCustomObject] })
    $refused = @(); $unchecked = @()
    if ($prs.Count -lt $open.Count) { $unchecked += "gh's list of the open pull requests of $Branch held $($open.Count - $prs.Count) entry or entries that are no pull request" }
    $own = @($prs | Where-Object { -not $_.PSObject.Properties['isCrossRepository']?.Value })
    if (-not $own) { return @{ Refused = @(); Unchecked = @($unchecked) + "$Branch has no open pull request" } }
    foreach ($pr in $own) {
        $read = Get-RunCheck -Text "$($pr.body)" -Head $Commit -Top $Top -Repo $Repo -ReadRun $ReadRun
        $refused += @($read.OffHead | ForEach-Object { "the body of pull request #$($pr.number) cites run $($_.Id), which ran on $($_.Commit), not on $Commit, the commit pushed to $Branch" })
        $unchecked += @($read.Unread | ForEach-Object { "the body of pull request #$($pr.number) cites run $($_.Id), which gh could not read: $($_.Why)" })
    }
    @{ Refused = $refused; Unchecked = $unchecked }
}

if ($SelfTest) {
    if ($loadError) { Write-Host "FAILED - self-test: cited-run-lib.ps1, beside this script, could not be loaded ($loadError)."; exit 1 }
    $temp = Join-Path ([IO.Path]::GetTempPath()) "push-body-check-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    $work = Join-Path $temp 'work'; $bin = Join-Path $temp 'bin'
    New-Item -ItemType Directory -Path $bin, (Join-Path $work '.github/workflows'), (Join-Path $work 'scripts') | Out-Null
    $script:failures = 0; $script:n = 0
    $check = {
        param([string] $Name, [bool] $Ok, [string] $Said)
        $script:n++
        Write-Host ("self-test {0}: {1} -- {2}" -f $script:n, $Name, $(if ($Ok) { 'ok' } else { 'FAILED' }))
        if (-not $Ok) { $script:failures++; if ($Said) { Write-Host "    $Said" } }
    }
    $platform = if ($IsWindows) { 'Windows' } elseif ($IsMacOS) { 'macOS' } else { 'Linux' }
    $kept = $env:PATH, $env:GIT_CONFIG_GLOBAL
    try {
        Set-Content -LiteralPath (Join-Path $work '.github/workflows/check.yml') -Value "name: check`njobs:`n  check:`n    steps:`n      - name: Self-tests`n        run: pwsh -NoProfile -File scripts/check.ps1"

        $a = 'a' * 40; $b = 'b' * 40; $zeros = '0' * 40
        $lines = "refs/heads/x $a refs/heads/topic/one $b", "HEAD@{1 day ago} $b refs/heads/two $zeros", "(delete) $zeros refs/heads/gone $a", "refs/tags/v1 $a refs/tags/v1 $zeros"
        $pushed = @(Get-PushedBranch $lines | ForEach-Object { "$($_.Branch) $($_.Commit)" })
        & $check 'each branch pushed is read, with the commit pushed to it, and nothing else' ($pushed.Count -eq 2 -and "$pushed" -ceq "topic/one $a two $b") ($pushed -join ' | ')
        & $check 'a deletion is not read' (-not ($pushed -like 'gone *')) ($pushed -join ' | ')
        & $check 'a tag is not read' (-not ($pushed -like '*v1*')) ($pushed -join ' | ')

        $https = 'https://github.com/octo/repo.git'
        $same = @(@('git@github.com:octo/repo.git', 'ssh://git@github.com/octo/repo', 'https://github.com/Octo/Repo/', 'ssh://git@github.com:22/octo/repo.git', 'https://github.com:443/octo/repo.git') | Where-Object { Test-SameRemote $_ @($https) })
        $apart = @(@('git@github.com:octo/other.git', 'https://github.com/fork/repo.git', 'https://gitlab.com/octo/repo.git', 'https://github.com.evil/octo/repo.git', 'ssh://git@github.com:2222/octo/repo.git', 'https://github.com:22/octo/repo.git') | Where-Object { Test-SameRemote $_ @($https) })
        & $check 'a push URL names origin''s GitHub repository in any of its spellings and case, its default port written or not, and no other repository, host or port' ($same.Count -eq 5 -and $apart.Count -eq 0) "same: $same; apart: $apart"
        & $check 'a URL off GitHub is origin''s only as written' ((Test-SameRemote '/srv/r.git' @('/srv/r.git')) -and -not (Test-SameRemote '/srv/R.git' @('/srv/r.git'))) ''

        # Runs as gh gives them, each with the check.ps1 step's conclusion, by id.
        $fakeRun = { param([string] $Commit, [string] $Conclusion = 'success', [string] $Workflow = 'check')
            [pscustomobject]@{ headSha = $Commit; workflowName = $Workflow; jobs = @([pscustomobject]@{ name = 'windows-latest'; steps = @([pscustomobject]@{ name = 'Self-tests'; conclusion = $Conclusion }) }) } }
        $runs = @{ '111111111' = & $fakeRun $a; '222222222' = & $fakeRun $b; '333333333' = & $fakeRun $a 'failure'; '444444444' = & $fakeRun $b 'success' 'release' }
        $readRun = { param([string] $Id) if ($runs.ContainsKey($Id)) { $runs[$Id] } else { 'no such run' } }
        # The verdict on a push of $a to topic, whose pull request #7 has the body $Body.
        $verdict = {
            param([string] $Body, [bool] $Fork = $false)
            Get-PushProblem -Branch 'topic' -Commit $a -Top $work -Repo 'octo/repo' -ReadRun $readRun -ListOpen { [pscustomobject]@{ number = 7; body = $Body; isCrossRepository = $Fork } }
        }
        $said = { param([hashtable] $Got) "refused: $($Got.Refused -join ' | ') unchecked: $($Got.Unchecked -join ' | ')" }
        $got = & $verdict 'CI''s run 222222222 passed, as run 111111111 did.'
        & $check 'a body citing a run of another commit is refused, naming the pull request, that run alone and its commit' (@($got.Refused).Count -eq 1 -and @($got.Unchecked).Count -eq 0 -and
            $got.Refused[0] -ceq "the body of pull request #7 cites run 222222222, which ran on $b, not on $a, the commit pushed to topic") (& $said $got)
        $none = & $verdict 'passed locally, on Windows'
        & $check 'a body citing no run goes through, with nothing said' (-not $none.Refused -and -not $none.Unchecked) (& $said $none)
        $same = & $verdict 'run 111111111 and https://github.com/octo/repo/actions/runs/111111111'
        & $check 'a body whose cited runs are on the commit pushed goes through, with nothing said' (-not $same.Refused -and -not $same.Unchecked) (& $said $same)
        $failed = & $verdict 'run 333333333'; $other = & $verdict 'run 444444444'
        & $check 'a run on the commit pushed that failed, and one of another workflow on another commit, are not refused here' (-not $failed.Refused -and -not $other.Refused) "$(& $said $failed) / $(& $said $other)"
        $unread = & $verdict 'run 999999999'
        & $check 'a run gh cannot read is not refused, and is said to be unread, with why' (-not $unread.Refused -and "$($unread.Unchecked)" -match 'run 999999999, which gh could not read: no such run') (& $said $unread)
        # A run gh gives without its commit, and one without its jobs (PR #612's review, finding B).
        # A throw is a verdict here, so a case fails on it and the cases after it run.
        $runs['555555555'] = [pscustomobject]@{ headSha = $null; workflowName = 'check'; jobs = @() }
        $runs['666666666'] = [pscustomobject]@{ headSha = $b; workflowName = 'check' }
        $caught = { param([string] $Body) try { & $verdict $Body } catch { @{ Refused = @(); Unchecked = @("threw: $($_.Exception.Message)") } } }
        $blank = & $caught 'run 555555555'; $jobless = & $caught 'run 666666666'
        & $check 'a run gh gives no commit for is not refused, and is said to be unread' (-not $blank.Refused -and "$($blank.Unchecked)" -match 'run 555555555, which gh could not read: gh gave no commit for it') (& $said $blank)
        & $check 'a run of another commit that gh gives no jobs for is refused on its commit, and read, not said to be unread' ("$($jobless.Refused)" -match "run 666666666, which ran on $b, not on $a" -and
            -not $jobless.Unchecked) (& $said $jobless)
        $runs['121212121'] = [pscustomobject]@{ headSha = $b; jobs = @() }
        $nameless = & $caught 'run 121212121'
        & $check 'a run of another commit gh gives no workflow name for is not refused, and is said to be unread' (-not $nameless.Refused -and
            "$($nameless.Unchecked)" -match 'run 121212121, which gh could not read: gh gave no workflow name for it') (& $said $nameless)
        # A run whose job has no steps, one whose reading throws, as on gh's JSON broken, and a null
        # in gh's list (PR #612's review, turn 2, finding B): each said, the rest still judged.
        $runs['777777777'] = [pscustomobject]@{ headSha = $b; workflowName = 'check'; jobs = @([pscustomobject]@{ name = 'windows-latest' }) }
        $stepless = & $caught 'run 777777777'
        & $check 'a run of another commit whose job gh gives no steps for is refused on its commit, and said to be unread' ("$($stepless.Refused)" -match "run 777777777, which ran on $b, not on $a" -and
            "$($stepless.Unchecked)" -match 'run 777777777, which gh could not read: reading it failed') (& $said $stepless)
        $readRunWas = $readRun
        $readRun = { param([string] $Id) if ($Id -ceq '888888888') { throw 'Conversion from JSON failed' } else { & $readRunWas $Id } }
        $broken = & $caught 'run 888888888, then run 222222222'
        $readRun = $readRunWas
        & $check 'a body citing a run whose reading throws, then a run of another commit, is refused for the second, the first said to be unread' ("$($broken.Refused)" -match 'run 222222222, which ran on' -and
            "$($broken.Unchecked)" -match 'run 888888888, which gh could not read: reading it failed: Conversion from JSON failed') (& $said $broken)
        $nulled = try { Get-PushProblem -Branch 'topic' -Commit $a -Top $work -Repo 'octo/repo' -ReadRun $readRun -ListOpen { $null; [pscustomobject]@{ number = 7; body = 'run 222222222'; isCrossRepository = $false } } }
        catch { @{ Refused = @(); Unchecked = @("threw: $($_.Exception.Message)") } }
        & $check 'a null in gh''s list of pull requests is said and left, and the pull request beside it judged' ("$($nulled.Refused)" -match 'pull request #7 cites run 222222222' -and
            "$($nulled.Unchecked)" -match 'held 1 entry or entries that are no pull request') (& $said $nulled)
        $fork = & $verdict 'run 222222222' $true
        & $check 'a pull request from a fork''s branch of that name is not this push''s' (-not $fork.Refused -and "$($fork.Unchecked)" -ceq 'topic has no open pull request') (& $said $fork)

        # Pushes through the hook itself, to a bare repository beside this one. The branch pushed is
        # at the first commit, and HEAD at the second; scripts/check.ps1 is a stand-in that says it
        # ran, so a case holds that this script runs before it, and that a push refused never
        # reaches it (PR #612's review, finding C).
        $env:GIT_CONFIG_GLOBAL = Join-Path $temp 'global.gitconfig'
        Set-Content -LiteralPath $env:GIT_CONFIG_GLOBAL -Value "[user]`n`tname = self-test`n`temail = self-test@example.invalid"
        Copy-Item -LiteralPath $PSCommandPath, (Join-Path $PSScriptRoot 'cited-run-lib.ps1') -Destination (Join-Path $work 'scripts')
        $ran = 'stand-in check.ps1 ran'
        Set-Content -LiteralPath (Join-Path $work 'scripts/check.ps1') -Value "Write-Host '$ran'"
        git init --quiet --bare (Join-Path $temp 'remote.git')
        git -C $work init --quiet --initial-branch=main; git -C $work add -A; git -C $work commit --quiet -m one
        if ($LASTEXITCODE) { throw 'git commit failed; the self-test needs git.' }
        $first = git -C $work rev-parse HEAD
        git -C $work commit --quiet --allow-empty -m two
        $second = git -C $work rev-parse HEAD
        git -C $work remote add origin (Join-Path $temp 'remote.git')
        git -C $work config core.hooksPath ((Join-Path (Split-Path $PSScriptRoot -Parent) '.githooks') -replace '\\', '/')
        (& $fakeRun $first | ConvertTo-Json -Depth 6 -Compress) | Set-Content -LiteralPath (Join-Path $bin 'run-111111111.json')
        (& $fakeRun $second | ConvertTo-Json -Depth 6 -Compress) | Set-Content -LiteralPath (Join-Path $bin 'run-222222222.json')
        if ($IsWindows) { Set-Content -LiteralPath (Join-Path $bin 'gh.cmd') -Value "@if `"%1`"==`"pr`" (type `"%~dp0pr-%4.json`") else (type `"%~dp0run-%3.json`")" }
        else { Set-Content -LiteralPath (Join-Path $bin 'gh') -Value "#!/bin/sh`nd=`$(dirname `"`$0`")`nif [ `"`$1`" = pr ]; then cat `"`$d/pr-`$4.json`"; else cat `"`$d/run-`$3.json`"; fi"; chmod +x (Join-Path $bin 'gh') }
        $env:PATH = "$bin$([IO.Path]::PathSeparator)$env:PATH"
        # A push of the first commit to $Branch, its pull request's body $Body, $null for none.
        $push = {
            param([string] $Branch, $Body)
            $listed = if ($null -eq $Body) { '[]' } else { ConvertTo-Json -Compress -InputObject @(@{ number = 12; body = $Body; isCrossRepository = $false }) }
            Set-Content -LiteralPath (Join-Path $bin "pr-$Branch.json") -Value $listed
            $text = git -C $work push origin "${first}:refs/heads/$Branch" 2>&1 | Out-String
            $code = $LASTEXITCODE
            @{ Code = $code; Text = $text; There = [bool] (git -C $work ls-remote origin "refs/heads/$Branch") }
        }
        $stopped = & $push 'stale' '**`check.ps1`:** CI''s run 222222222 passed on every job.'
        & $check 'a push through .githooks/pre-push is stopped, the commit pushed judged and not HEAD, naming the local-run wording with this platform' ($stopped.Code -ne 0 -and -not $stopped.There -and
            $stopped.Text.Contains("run 222222222, which ran on $second, not on $first") -and $stopped.Text.Contains("passed locally, on $platform, in the pre-push hook") -and -not $stopped.Text.Contains($ran)) "$($stopped.Code) $($stopped.Text)"
        $went = & $push 'fresh' '**`check.ps1`:** CI''s run 111111111 passed on every job.'
        & $check 'a push whose body cites a run on the commit pushed, which is not HEAD, goes through, with no body said to be unchecked' ($went.Code -eq 0 -and $went.There -and $went.Text -notmatch 'body was NOT checked' -and $went.Text.Contains($ran)) "$($went.Code) $($went.Text)"
        # The same stale body, pushed to another remote, not origin: its pull request is not read.
        git init --quiet --bare (Join-Path $temp 'mirror.git')
        git -C $work remote add mirror (Join-Path $temp 'mirror.git')
        Set-Content -LiteralPath (Join-Path $bin 'pr-stale.json') -Value (ConvertTo-Json -Compress -InputObject @(@{ number = 12; body = 'run 222222222'; isCrossRepository = $false }))
        $mirrored = git -C $work push mirror "${first}:refs/heads/stale" 2>&1 | Out-String
        $mirroredCode = $LASTEXITCODE
        & $check 'a push to another remote than origin goes through, with a line naming its URL and saying the body was not checked' ($mirroredCode -eq 0 -and
            $mirrored -match 'mirror\.git, which is not origin''s, so .* NOT checked') "$mirroredCode $mirrored"
        # Origin's URL a POSIX path, as Git for Windows' sh would rewrite it unless told not to: the
        # push is origin's, and its stale body stopped (PR #612's review, turn 2, Fable 5).
        $posix = if ($IsWindows) { '/' + $temp.Substring(0, 1).ToLowerInvariant() + $temp.Substring(2).Replace('\', '/') + '/remote.git' } else { Join-Path $temp 'remote.git' }
        git -C $work remote set-url origin $posix
        $posixPush = & $push 'posix' 'run 222222222'
        git -C $work remote set-url origin (Join-Path $temp 'remote.git')
        & $check 'a push to an origin whose URL is a POSIX path is read as origin''s, and its stale body stopped' ($posixPush.Code -ne 0 -and
            $posixPush.Text.Contains("run 222222222, which ran on $second")) "$posix $($posixPush.Code) $($posixPush.Text)"
        # Origin on GitHub, run as the hook runs it with the URL git gives: its SSH spelling with
        # port 22 written is origin's, and the stale body is refused; with another port it is read
        # as written, another remote's (PR #612's review, turn 3, Codex 7).
        git -C $work remote set-url origin 'https://github.com/octo/repo.git'
        $byUrl = {
            param([string] $Url)
            $text = "refs/heads/stale $first refs/heads/stale $('0' * 40)" | pwsh -NoProfile -WorkingDirectory $work -File $PSCommandPath -RemoteUrl $Url 2>&1 | Out-String
            @{ Code = $LASTEXITCODE; Text = $text }
        }
        $port22 = & $byUrl 'ssh://git@github.com:22/octo/repo.git'
        $port2222 = & $byUrl 'ssh://git@github.com:2222/octo/repo.git'
        git -C $work remote set-url origin (Join-Path $temp 'remote.git')
        & $check 'origin''s GitHub repository given as an SSH URL with port 22 is read as origin''s, its stale body refused; with port 2222, as another remote''s' ($port22.Code -eq 1 -and
            $port22.Text.Contains("run 222222222, which ran on $second") -and $port2222.Code -eq 0 -and $port2222.Text -match "which is not origin's, so .* NOT checked") "22: $($port22.Code) $($port22.Text) 2222: $($port2222.Code) $($port2222.Text)"
        # Two branches in one push, the first's answer no JSON: the second's verdict is still read.
        Set-Content -LiteralPath (Join-Path $bin 'pr-a-broken.json') -Value '{not json'
        Set-Content -LiteralPath (Join-Path $bin 'pr-z-stale.json') -Value (ConvertTo-Json -Compress -InputObject @(@{ number = 13; body = 'run 222222222'; isCrossRepository = $false }))
        $both = git -C $work push origin "${first}:refs/heads/a-broken" "${first}:refs/heads/z-stale" 2>&1 | Out-String
        $bothCode = $LASTEXITCODE
        & $check 'a push of two branches, one whose pull request cannot be read, is stopped for the other, naming the one that failed' ($bothCode -ne 0 -and
            $both -match 'reading a-broken failed: .* NOT checked' -and $both.Contains("pull request #13 cites run 222222222, which ran on $second")) "$bothCode $both"
        $without = & $push 'without' $null
        & $check 'a push of a branch with no open pull request goes through, with a line saying no body was checked and why' ($without.Code -eq 0 -and $without.There -and $without.Text -match 'without has no open pull request, so .* NOT checked') "$($without.Code) $($without.Text)"
        $bodyAt = $without.Text.IndexOf('NOT checked'); $checkAt = $without.Text.IndexOf($ran)
        & $check 'the hook reads the body before it runs check.ps1' ($bodyAt -ge 0 -and $checkAt -gt $bodyAt) "body line at $bodyAt, check at ${checkAt}: $($without.Text)"
        # A gh that fails, as with no network.
        if ($IsWindows) { Set-Content -LiteralPath (Join-Path $bin 'gh.cmd') -Value "@echo error connecting to api.github.com 1>&2`r`n@exit /b 1" }
        else { Set-Content -LiteralPath (Join-Path $bin 'gh') -Value "#!/bin/sh`necho error connecting to api.github.com >&2`nexit 1" }
        $offline = & $push 'offline' 'run 222222222'
        & $check 'a push where gh fails goes through, with a line saying the body was not checked and what gh said' ($offline.Code -eq 0 -and $offline.There -and $offline.Text -match 'error connecting to api\.github\.com, so .* NOT checked') "$($offline.Code) $($offline.Text)"
        # No gh to be found. A runner may keep gh beside git and pwsh, as ubuntu-latest does in
        # /usr/bin, so the script is run by pwsh's own path, with a PATH holding a git shim alone.
        $shims = Join-Path $temp 'shims'
        New-Item -ItemType Directory -Path $shims | Out-Null
        $gitExe = (Get-Command git -CommandType Application)[0].Source
        if ($IsWindows) { Set-Content -LiteralPath (Join-Path $shims 'git.cmd') -Value "@`"$gitExe`" %*" }
        else { Set-Content -LiteralPath (Join-Path $shims 'git') -Value "#!/bin/sh`nexec '$gitExe' `"`$@`""; chmod +x (Join-Path $shims 'git') }
        $pathWas = $env:PATH
        Push-Location -LiteralPath $work
        try {
            $env:PATH = $shims
            $noGh = "refs/heads/nogh $first refs/heads/nogh $zeros" | & ([Environment]::ProcessPath) -NoProfile -File (Join-Path $work 'scripts/push-body-check.ps1') 2>&1 | Out-String
            $noGhCode = $LASTEXITCODE
        }
        finally { $env:PATH = $pathWas; Pop-Location }
        & $check 'with no gh to be found, the body is not checked, a line saying so, exit 0' ($noGhCode -eq 0 -and $noGh -match 'gh was not found, so .* NOT checked') "$noGhCode $noGh"
        Remove-Item -LiteralPath (Join-Path $work 'scripts/cited-run-lib.ps1')
        $alone = & $push 'alone' 'run 222222222'
        & $check 'a push where cited-run-lib.ps1 is not beside the script goes through, with a line naming it and saying the body was not checked' ($alone.Code -eq 0 -and $alone.There -and $alone.Text -match 'cited-run-lib\.ps1, beside this script, could not be loaded .* NOT checked') "$($alone.Code) $($alone.Text)"
        Remove-Item -LiteralPath (Join-Path $work 'scripts/push-body-check.ps1')
        $gone = & $push 'gone' 'run 222222222'
        & $check 'a push where the hook finds no push-body-check.ps1 goes through, a line saying the body was not checked, and runs check.ps1' ($gone.Code -eq 0 -and $gone.There -and
            $gone.Text -match 'push-body-check\.ps1 not found, so the pull request.s body was NOT checked' -and $gone.Text.Contains($ran)) "$($gone.Code) $($gone.Text)"
    }
    finally {
        $env:PATH, $env:GIT_CONFIG_GLOBAL = $kept
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Host ''
    if ($script:failures) { Write-Host "FAILED - self-test: $($script:failures) of $($script:n) case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $($script:n) cases."
    exit 0
}

$refused = @(); $unchecked = @()
try {
    $given = if ([Console]::IsInputRedirected) { [Console]::In.ReadToEnd() } else { '' }
    $branches = @(Get-PushedBranch ($given -split '\r?\n'))
    if (-not $branches) { exit 0 }
    if ($loadError) { throw "cited-run-lib.ps1, beside this script, could not be loaded ($loadError)" }
    $top = git rev-parse --show-toplevel
    $origin = git remote get-url origin 2>$null
    # Git hands pre-push the URL with pushurl and pushInsteadOf applied, as `get-url --push` gives
    # them (PR #612's review, finding A).
    if ($PSBoundParameters.ContainsKey('RemoteUrl') -and -not (Test-SameRemote $RemoteUrl @(git remote get-url --push --all origin 2>$null))) {
        throw "the push goes to $RemoteUrl, which is not origin's"
    }
    $repo = if ("$origin" -match 'github\.com[/:]([^/]+/[^/]+?)(?:\.git)?/?$') { $Matches[1] } else { '' }
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'gh was not found' }
    $listOpen = { param([string] $Name) Read-GhJson -Arguments @('pr', 'list', '--head', $Name, '--state', 'open', '--json', 'number,body,isCrossRepository') }
    $readRun = { param([string] $Id) Read-GhJson -Arguments @('run', 'view', $Id, '--json', 'headSha,workflowName,jobs') }
    # Each branch in a try of its own, so one that fails leaves the others' verdicts read.
    foreach ($p in $branches) {
        try {
            $got = Get-PushProblem -Branch $p.Branch -Commit $p.Commit -Top $top -Repo $repo -ListOpen $listOpen -ReadRun $readRun
            $refused += $got.Refused; $unchecked += $got.Unchecked
        }
        catch { $unchecked += "reading $($p.Branch) failed: $($_.Exception.Message)" }
    }
}
catch { $unchecked += $_.Exception.Message }
foreach ($u in $unchecked) { [Console]::Error.WriteLine("pre-push: $($u -replace '\s+', ' '), so the pull request's body was NOT checked for a run of another commit.") }
if ($refused) {
    foreach ($r in $refused) { [Console]::Error.WriteLine("pre-push: $r.") }
    $platform = if ($IsWindows) { 'Windows' } elseif ($IsMacOS) { 'macOS' } else { 'Linux' }
    [Console]::Error.WriteLine(@"
CI would fail the new head for that. Until CI has passed on it, the body says instead:

    **``check.ps1``:** passed locally, on $platform, in the pre-push hook.

scripts/set-check-evidence.ps1 <body file> rewrites the body's line to that, where it has one. Post the body with gh pr edit --body-file, then push again.
"@)
    exit 1
}
exit 0
