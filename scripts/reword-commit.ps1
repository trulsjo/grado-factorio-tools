<#
.SYNOPSIS
    Rewords one commit of an unpushed branch from a message file, whether or not it is the tip,
    replays the commits above it, and shows that no tree changed: one line per rewritten commit, old
    hash and new.

.DESCRIPTION
    WHERE IT CAME FROM (grado-factorio-tools#356, #329 ruling 2). grado-factorio-modpack's
    scripts/reword-commit.ps1 at 233822d, read 2026-11-14. What changed in the move: the commit
    check is the commit-check.ps1 beside this script, not one under vendor/; the repository's
    commit-scopes.txt reaches it, as its commit-msg hook hands it on (#317 ruling 2), with
    -ScopeFile for another; the refusal of a pushed commit names no page of that repository's.

    WHY (grado-factorio-modpack#207). A finding in a commit message is fixed by rewording that
    commit, and the reviewer is given the new hash and checks that the tree did not change.
    `git commit --amend` reaches the tip only, and a session has no interactive rebase. On
    grado-factorio-modpack's PR #205 (2026-10-09) the ticket commit was reworded twice, the second
    time under the commit of fixes.

    WHAT IT DOES. Each commit from the named one to the tip is written again with `git commit-tree`:
    the same tree, author and author date, on the new parent. The named commit takes the message
    file; the others keep their message. The commit check then reads the new commits, and if it
    rejects one the branch is not moved. Until the move nothing has changed, so a refusal or a
    rejected message leaves the branch where it was. The index and the working tree are not touched.

    WHAT IT REFUSES, changing nothing: a name that is no commit; a commit that is not in
    <base>..HEAD; a commit already on origin/<branch>, because once the branch is pushed the message
    stays; staged changes in the index; a detached HEAD; a merge commit among those to replay; a
    branch that moved while it ran, as by a commit made then, which is kept.

    WHICH REPOSITORY, AND WHICH main (#655). The one it is run in, whatever GIT_DIR or another of
    git's repository variables says: git-environment-lib.ps1 clears them for the run and puts them
    back after it. With no -Base, the remote-tracking branch, by its full name, so a tag named
    origin/main is not read in its place. A setting handed on in GIT_CONFIG_COUNT goes with them, so
    the new commits' committer is the one the repository's and the user's own settings name.

    WHAT IT CANNOT SEE. Whether the new message is true: that is the reviewer's. A tag that has the
    name -Base is given, as origin/main typed there, which git reads before the branch; or, with no
    -Base and no such branch, a tag spelled refs/remotes/origin/main, which git reads in its place.
    A push to a remote other than `origin`, or one this clone has not fetched. A commit-msg hook is
    not run: the commit check beside this script is run directly, and a check of the repository's
    own that its hook chains, as the modpack's member-change-check.ps1, is not. Where the commit
    check is not there, it says the messages were NOT checked and goes on. The committer date is the
    time of the rewrite. The replaced commits stay in the reflog.

.PARAMETER Commit
    The commit to reword: a hash, or anything `git rev-parse` takes.

.PARAMETER MessageFile
    The file holding the new message, whole. Trailing blank lines are dropped.

.PARAMETER Base
    Where the branch left: commits in <Base>..HEAD can be reworded. Handed to git as typed. The
    remote-tracking branch origin/main unless said, by its full name, refs/remotes/origin/main.

.PARAMETER ScopeFile
    The scope list the commit check holds the new messages to. Defaults to commit-scopes.txt at the
    repository's top, where there is one; where there is none, any scope passes, as commit-check.ps1
    does without it.

.PARAMETER SelfTest
    Prove, giving no -Base, that GIT_DIR naming another repository and a tag named origin/main
    change neither the repository nor the commits reworded, and that a tip and a commit below the
    tip are reworded with trees, authors, dates and later
    messages kept, that a commit off the branch, one already pushed, staged changes, a detached HEAD
    and a merge commit to replay are refused, and that a rejected message, a scope the repository's
    commit-scopes.txt or -ScopeFile does not list among them, leaves the branch where it was. A copy
    of the script beside a commit check that commits proves a branch moved while it runs keeps that
    commit, and beside one that leaves the branch's lock file, that git's reason is shown and no
    move is claimed. Needs git, for a fixture repository in a temp directory, built once and copied
    for each case, and commit-check.ps1 beside this script. Its git, and each process it starts,
    reads a global config of its own, empty (#542), so a value the machine's global config sets, as
    a core.hooksPath, is not seen by it.

.EXAMPLE
    From a consumer's root:

        pwsh -File vendor/grado-factorio-tools/scripts/reword-commit.ps1 -Commit 879f5e5 -MessageFile ../scratch/message.txt

.EXAMPLE
    pwsh -File scripts/reword-commit.ps1 -SelfTest
#>

#Requires -Version 7
[CmdletBinding()]
param(
    [string] $Commit,
    [string] $MessageFile,
    [string] $Base = 'refs/remotes/origin/main',
    [string] $ScopeFile,
    [switch] $SelfTest
)

$ErrorActionPreference = 'Stop'
# git's output is UTF-8, and a subject here opens with an emoji.
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$check = Join-Path $PSScriptRoot 'commit-check.ps1'
$utf8 = [System.Text.UTF8Encoding]::new($false)
. "$PSScriptRoot/git-environment-lib.ps1"

function Invoke-SelfTest {
    $new = '🔧 chore(repo): say it another way'
    # A fixed committer date, which the runs below inherit, so the hashes the self-test prints are
    # the same on every run (grado-factorio-modpack#407). Each fixture commit gives its own author
    # date.
    $env:GIT_COMMITTER_DATE = '2026-01-05T12:00:00+00:00'
    $fixture = {
        $temp = Join-Path ([IO.Path]::GetTempPath()) "reword-commit-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
        New-Item -ItemType Directory -Path $temp -Force | Out-Null
        $git = { git -C $temp -c core.autocrlf=false -c commit.gpgsign=false @args | Out-Null; if ($LASTEXITCODE -ne 0) { throw "git $args failed; the self-test needs git." } }
        & $git init --quiet --initial-branch=work
        & $git config user.name 'Sélf Tèst'
        & $git config user.email selftest@example.invalid
        & $git config commit.gpgsign false
        foreach ($n in 0..3) {
            Add-Content -LiteralPath (Join-Path $temp 'a.txt') -Value "line $n"
            & $git add -A
            & $git commit --quiet --date "2026-01-0$($n + 1)T12:00:00+00:00" -m "📝 docs(repo): add line $n" -m "The body of commit $n."
            if ($n -eq 0) { & $git update-ref refs/remotes/origin/main HEAD }
        }
        [IO.File]::WriteAllText((Join-Path $temp 'new.txt'), "$new`n`nA new body.`n", $utf8)
        [IO.File]::WriteAllText((Join-Path $temp 'bad.txt'), "not a conventional message`n", $utf8)
        $temp
    }
    $self = $PSCommandPath
    $run = { param([string] $temp, [string] $commit, [string] $file, [string[]] $more = @(), [string] $script = $self)
        Push-Location $temp
        try { $text = (& pwsh -NoProfile -File $script -Commit $commit -MessageFile (Join-Path $temp $file) @more 2>&1 | Out-String) } finally { Pop-Location }
        @{ Code = $LASTEXITCODE; Text = $text } }
    $log = { param([string] $temp, [string] $format, [string] $range) @(git -C $temp log --reverse "--format=$format" $range) -join "`n" }
    $refused = { param([string] $temp, [hashtable] $r, [string] $before, [string] $why)
        if ($r.Code -ne 1 -or $r.Text -notmatch $why) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
        $r.Code -eq 1 -and $r.Text -match $why -and (git -C $temp rev-parse HEAD) -eq $before }
    $cases = @(
        @{ Name = 'the tip is reworded: new message, same tree, the commit below it untouched'; Test = { param($t)
            $tree = git -C $t rev-parse 'HEAD^{tree}'; $below = git -C $t rev-parse HEAD~1
            $r = & $run $t HEAD new.txt
            if ($r.Code -ne 0) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
            $r.Code -eq 0 -and (git -C $t log -1 --format=%s) -eq $new -and (git -C $t rev-parse 'HEAD^{tree}') -eq $tree -and (git -C $t rev-parse HEAD~1) -eq $below } }
        @{ Name = 'a commit below the tip is reworded: later messages, authors, dates and every tree kept, the working tree untouched, each pair of hashes printed'; Test = { param($t)
            Add-Content -LiteralPath (Join-Path $t 'a.txt') -Value 'not staged'
            $old = @(git -C $t rev-list --reverse origin/main..HEAD)
            $was = @{ Later = & $log $t '%B' 'HEAD~2..HEAD'; Authors = & $log $t '%an <%ae> %aI' 'origin/main..HEAD'; Trees = & $log $t '%T' 'origin/main..HEAD' }
            $r = & $run $t HEAD~2 new.txt
            Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ')
            $now = @(git -C $t rev-list --reverse origin/main..HEAD)
            $printed = -not (0..2 | Where-Object { $r.Text -notmatch "$($old[$_].Substring(0, 7)).*$($now[$_].Substring(0, 7))" })
            $r.Code -eq 0 -and $printed -and $now[0] -ne $old[0] -and $now[2] -ne $old[2] -and
                (git -C $t log -1 --format=%s HEAD~2) -eq $new -and (git -C $t log -1 --format=%b HEAD~2) -match 'A new body' -and
                (& $log $t '%B' 'HEAD~2..HEAD') -eq $was.Later -and (& $log $t '%an <%ae> %aI' 'origin/main..HEAD') -eq $was.Authors -and
                $was.Authors -match 'Sélf Tèst' -and (& $log $t '%T' 'origin/main..HEAD') -eq $was.Trees -and
                (Get-Content -LiteralPath (Join-Path $t 'a.txt'))[-1] -eq 'not staged' -and -not (git -C $t diff --cached --name-only) } }
        @{ Name = 'a commit that is not on the branch is refused'; Test = { param($t)
            $before = git -C $t rev-parse HEAD
            & $refused $t (& $run $t origin/main new.txt) $before 'origin/main is not in origin/main\.\.HEAD\.' } }
        @{ Name = 'with GIT_DIR naming another repository, the tip of the one it is run in is reworded, and the other''s branch does not move (#655)'; Test = { param($t)
            $foreign = Join-Path $t 'foreign'
            Copy-Item -LiteralPath $template -Destination $foreign -Recurse -Force
            $theirs = git -C $foreign rev-parse refs/heads/work
            $env:GIT_DIR = Join-Path $foreign '.git'
            try { $r = & $run $t HEAD new.txt } finally { Remove-Item Env:GIT_DIR }
            Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ')
            $r.Code -eq 0 -and (git -C $t log -1 --format=%s) -eq $new -and (git -C $foreign rev-parse refs/heads/work) -eq $theirs } }
        # The tag on the root and origin/main on the commit above it, so a base read from the tag
        # would let that commit be reworded.
        @{ Name = 'with an older tag named origin/main, a commit on the branch origin/main is refused, that branch there or not (#655)'; Test = { param($t)
            git -C $t update-ref refs/remotes/origin/main HEAD~2; git -C $t tag origin/main HEAD~3
            $before = git -C $t rev-parse HEAD
            $beside = & $refused $t (& $run $t HEAD~2 new.txt) $before 'HEAD~2 is not in origin/main\.\.HEAD\.'
            git -C $t update-ref -d refs/remotes/origin/main
            $alone = & $refused $t (& $run $t HEAD~2 new.txt) $before 'HEAD~2 is not in origin/main\.\.HEAD\.'
            Write-Host "    beside the branch: $(if ($beside) { 'refused' } else { 'NOT refused' }); without it: $(if ($alone) { 'refused' } else { 'NOT refused' })"
            $beside -and $alone } }
        @{ Name = 'with a tag named origin/main on a commit of the branch, that commit is reworded, and the commit check reads its new message, as it rejects a bad one (#655)'; Test = { param($t)
            git -C $t tag origin/main HEAD~1
            $before = git -C $t rev-parse HEAD
            $bad = & $refused $t (& $run $t HEAD~1 bad.txt) $before 'the commit check rejected a message'
            $r = & $run $t HEAD~1 new.txt
            Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ')
            $bad -and $r.Code -eq 0 -and (git -C $t log -1 --format=%s HEAD~1) -eq $new } }
        @{ Name = 'a commit already on the branch''s remote is refused, and the one above it is not'; Test = { param($t)
            git -C $t update-ref refs/remotes/origin/work HEAD~1
            $before = git -C $t rev-parse HEAD
            (& $refused $t (& $run $t HEAD~1 new.txt) $before 'already on origin/work') -and (& $run $t HEAD new.txt).Code -eq 0 } }
        @{ Name = 'staged changes are refused'; Test = { param($t)
            Add-Content -LiteralPath (Join-Path $t 'a.txt') -Value 'staged'; git -C $t add a.txt
            $before = git -C $t rev-parse HEAD
            & $refused $t (& $run $t HEAD new.txt) $before 'staged changes' } }
        @{ Name = 'a message the commit check rejects leaves the branch where it was'; Test = { param($t)
            $before = git -C $t rev-parse HEAD
            & $refused $t (& $run $t HEAD~1 bad.txt) $before 'rejected' } }
        # The repository's scope list reaches the check, untracked here so the tree stays clean:
        # a scope it does not list is rejected, one it lists passes.
        @{ Name = 'a scope the repository''s commit-scopes.txt does not list is rejected, and one it lists passes'; Test = { param($t)
            [IO.File]::WriteAllText((Join-Path $t 'commit-scopes.txt'), "repo`n", $utf8)
            [IO.File]::WriteAllText((Join-Path $t 'unlisted.txt'), "🔧 chore(other): say it another way`n", $utf8)
            [IO.File]::WriteAllText((Join-Path $t 'listed.txt'), "🔧 chore(repo): say it another way`n", $utf8)
            $before = git -C $t rev-parse HEAD
            (& $refused $t (& $run $t HEAD unlisted.txt) $before "'other' is not a scope this repository lists") -and (& $run $t HEAD listed.txt).Code -eq 0 } }
        # -ScopeFile names a list where the top holds none, so without it any scope passes: a
        # scope it does not list is rejected, and one it lists passes.
        @{ Name = '-ScopeFile''s list is the one the check holds the message to'; Test = { param($t)
            $list = Join-Path $t 'elsewhere/scopes.txt'
            New-Item -ItemType Directory -Path (Split-Path $list) | Out-Null
            [IO.File]::WriteAllText($list, "repo`n", $utf8)
            [IO.File]::WriteAllText((Join-Path $t 'unlisted.txt'), "🔧 chore(other): say it another way`n", $utf8)
            $before = git -C $t rev-parse HEAD
            (& $refused $t (& $run $t HEAD unlisted.txt @('-ScopeFile', $list)) $before "'other' is not a scope this repository lists") -and
                (& $run $t HEAD new.txt @('-ScopeFile', $list)).Code -eq 0 } }
        @{ Name = 'a detached HEAD is refused, and the branch is left where it was'; Test = { param($t)
            $before = git -C $t rev-parse HEAD
            git -C $t checkout --quiet --detach 2>&1 | Out-Null
            (& $refused $t (& $run $t HEAD~1 new.txt) $before 'HEAD is detached') -and (git -C $t rev-parse refs/heads/work) -eq $before } }
        # A side branch merged above HEAD~1: rewording below the merge would replay it.
        @{ Name = 'a merge commit among those to replay is refused'; Test = { param($t)
            git -C $t checkout --quiet -b side HEAD~1 2>&1 | Out-Null
            Add-Content -LiteralPath (Join-Path $t 'b.txt') -Value 'side'
            git -C $t add b.txt; git -C $t commit --quiet -m '📝 docs(repo): add b' 2>&1 | Out-Null
            git -C $t checkout --quiet work 2>&1 | Out-Null
            git -C $t merge --quiet --no-ff side -m '📝 docs(repo): merge side' 2>&1 | Out-Null
            $before = git -C $t rev-parse HEAD
            & $refused $t (& $run $t HEAD~2 new.txt) $before 'is a merge commit' } }
        # A copy of the script beside a commit check that commits on the branch, as a second
        # session would while this one runs: that commit is kept, and the replay is not written.
        @{ Name = 'a branch that moves while it runs keeps the new commit, and the reword is refused'; Test = { param($t)
            $copy = Join-Path $t 'tools'
            New-Item -ItemType Directory -Path $copy | Out-Null
            Copy-Item -LiteralPath $self, (Join-Path $PSScriptRoot 'git-environment-lib.ps1') -Destination $copy
            [IO.File]::WriteAllText((Join-Path $copy 'commit-check.ps1'), "git commit --quiet --allow-empty -m '📝 docs(repo): meanwhile' | Out-Null`nexit 0`n", $utf8)
            $r = & $run $t HEAD~1 new.txt @() (Join-Path $copy 'reword-commit.ps1')
            if ($r.Code -ne 1 -or $r.Text -notmatch 'moved from') { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
            $r.Code -eq 1 -and $r.Text -match 'moved from' -and (git -C $t log -1 --format=%s work) -eq '📝 docs(repo): meanwhile' -and
                (git -C $t log -1 --format=%s work~1) -eq '📝 docs(repo): add line 3' } }
        # The same copy beside a commit check that leaves the branch's lock file in place: the
        # ref cannot be written though it has not moved, so git's reason is shown, not a move.
        @{ Name = 'a branch git cannot lock is not moved, and git''s reason is shown, not a move'; Test = { param($t)
            $copy = Join-Path $t 'tools'
            New-Item -ItemType Directory -Path $copy | Out-Null
            Copy-Item -LiteralPath $self, (Join-Path $PSScriptRoot 'git-environment-lib.ps1') -Destination $copy
            [IO.File]::WriteAllText((Join-Path $copy 'commit-check.ps1'), "Set-Content -LiteralPath '.git/refs/heads/work.lock' -Value ''`nexit 0`n", $utf8)
            $before = git -C $t rev-parse HEAD
            $r = & $run $t HEAD~1 new.txt @() (Join-Path $copy 'reword-commit.ps1')
            $ok = $r.Code -eq 1 -and $r.Text -match 'work\.lock' -and $r.Text -match 'could not move work' -and $r.Text -notmatch 'moved from' -and
                (git -C $t rev-parse refs/heads/work) -eq $before
            if (-not $ok) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
            $ok } }
    )
    $failures = 0
    $n = 0
    # The fixtures' git, and each process it starts, reads a global config of its own, empty: a
    # global core.hooksPath would run the machine's own hooks on each fixture commit, about 20
    # processes a commit on the development machine (#542, as #536 for warn-skipped-install.ps1).
    $callerGlobal = $env:GIT_CONFIG_GLOBAL
    $globalConfig = New-TemporaryFile
    $env:GIT_CONFIG_GLOBAL = $globalConfig.FullName
    # The fixture is built once and copied for each case, a copy of its folder, .git and all, which
    # starts no process: its commits' dates are fixed, so each copy is the repository a build
    # would make, hash for hash (#542).
    $template = $null
    try {
        $template = & $fixture
        foreach ($c in $cases) {
            $n++
            $temp = $null
            $ok = try {
                $temp = Join-Path ([IO.Path]::GetTempPath()) "reword-commit-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
                Copy-Item -LiteralPath $template -Destination $temp -Recurse -Force
                [bool] (& $c.Test $temp)
            }
            catch { Write-Host "    threw: $($_.Exception.Message)"; $false } finally { if ($temp) { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue } }
            Write-Host ("self-test {0}/{1}: {2} -- {3}" -f $n, $cases.Count, $c.Name, $(if ($ok) { 'ok' } else { 'FAILED' }))
            if (-not $ok) { $failures++ }
        }
    }
    catch { $failures++; Write-Host "    the fixture was not built: $($_.Exception.Message)" }
    finally {
        if ($template) { Remove-Item -LiteralPath $template -Recurse -Force -ErrorAction SilentlyContinue }
        $env:GIT_CONFIG_GLOBAL = $callerGlobal; Remove-Item -LiteralPath $globalConfig -Force -ErrorAction SilentlyContinue
    }
    Remove-Item Env:GIT_COMMITTER_DATE -ErrorAction SilentlyContinue
    Write-Host ''
    if ($failures) { Write-Host "FAILED - self-test: $failures of $($cases.Count) case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $($cases.Count) cases."
    exit 0
}

function Stop-Refused([string] $why) { Write-Host "REFUSED - reword-commit: $why Nothing was changed."; exit 1 }

$cleared = Clear-GitEnvironment
try {
    if ($SelfTest) { Invoke-SelfTest }
    if (-not $Commit -or -not $MessageFile) { throw 'Say what to reword: -Commit <sha> -MessageFile <path>, or -SelfTest.' }
    if (-not (Test-Path -LiteralPath $MessageFile)) { throw "There is no message file at $MessageFile." }

    $sha = git rev-parse --verify --quiet "$Commit^{commit}"
    if ($LASTEXITCODE -ne 0) { Stop-Refused "$Commit names no commit here." }
    $branch = git symbolic-ref --quiet --short HEAD
    if ($LASTEXITCODE -ne 0) { Stop-Refused 'HEAD is detached, so there is no branch to move.' }
    # The tip is read once, here: the replay is built from it, and the branch moves only if it is
    # still there, so a commit made while this runs is not overwritten.
    $tip = git rev-parse HEAD
    $commits = @(git rev-list --reverse "$Base..$tip")
    $at = [array]::IndexOf($commits, $sha)
    # The default base is a full name, so that git reads the branch and never a tag origin/main; the
    # message names it as origin/main (#655).
    if ($at -lt 0) { Stop-Refused "$Commit is not in $($Base -replace '^refs/remotes/')..HEAD." }
    git show-ref --verify --quiet "refs/remotes/origin/$branch"
    if ($LASTEXITCODE -eq 0) {
        git merge-base --is-ancestor $sha "refs/remotes/origin/$branch"
        if ($LASTEXITCODE -eq 0) { Stop-Refused "$Commit is already on origin/$branch. Once the branch is pushed the message stays, and the pull request's body says what holds." }
    }
    git diff --cached --quiet
    if ($LASTEXITCODE -ne 0) { Stop-Refused 'The index holds staged changes.' }
    $replay = @($commits[$at..($commits.Count - 1)])
    foreach ($c in $replay) {
        if (@((git rev-list --parents -n 1 $c) -split ' ').Count -gt 2) { Stop-Refused "$($c.Substring(0, 7)) is a merge commit, which this does not replay." }
    }

    # Write each commit again on its new parent: same tree, author and author date.
    $sign = if ((git config --get --type=bool commit.gpgsign) -eq 'true') { @('-S') } else { @() }
    $scratch = [IO.Path]::GetTempFileName()
    $parent = git rev-parse "$sha^"
    $map = [ordered] @{}
    try {
        foreach ($c in $replay) {
            # git writes the old message itself, so no code page stands between the two commits.
            if ($c -eq $sha) { $message = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $MessageFile)) }
            else { git log -1 --format=%B "--output=$scratch" $c; $message = [IO.File]::ReadAllText($scratch) }
            [IO.File]::WriteAllText($scratch, (($message -replace "`r`n", "`n").TrimEnd() + "`n"), $utf8)
            $env:GIT_AUTHOR_NAME, $env:GIT_AUTHOR_EMAIL, $env:GIT_AUTHOR_DATE = git log -1 --format='%an%n%ae%n%aI' $c
            $made = git commit-tree @sign -p $parent -F $scratch "$c^{tree}"
            if ($LASTEXITCODE -ne 0 -or -not $made) { throw "git commit-tree failed on $c. Nothing was changed." }
            $map[$c] = $made
            $parent = $made
        }
    }
    finally {
        Remove-Item -LiteralPath $scratch -Force -ErrorAction SilentlyContinue
        Remove-Item Env:GIT_AUTHOR_NAME, Env:GIT_AUTHOR_EMAIL, Env:GIT_AUTHOR_DATE -ErrorAction SilentlyContinue
    }

    foreach ($c in $map.Keys) {
        if ((git rev-parse "$c^{tree}") -ne (git rev-parse "$($map[$c])^{tree}")) { Write-Host "FAILED - reword-commit: the tree of $c changed. Nothing was changed on the branch."; exit 1 }
    }
    if (-not $ScopeFile) {
        $listed = Join-Path (git rev-parse --show-toplevel) 'commit-scopes.txt'
        if (Test-Path -LiteralPath $listed) { $ScopeFile = $listed }
    }
    if (Test-Path -LiteralPath $check) {
        $scopes = if ($ScopeFile) { @('-ScopeFile', $ScopeFile) } else { @() }
        $out = & pwsh -NoProfile -File $check -Range "$Base..$parent" @scopes 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0) {
            Write-Host $out.TrimEnd()
            Write-Host "FAILED - reword-commit: the commit check rejected a message. Nothing was changed: $branch is still at $((git rev-parse --short HEAD))."
            exit 1
        }
    }
    else { Write-Host "reword-commit: $check not found, so the messages were NOT checked." }

    $said = git update-ref -m "reword-commit: $($sha.Substring(0, 7))" "refs/heads/$branch" $parent $tip 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) {
        Write-Host $said.TrimEnd()
        # git gives one failure for a moved ref and for one it could not lock or write: the tip read
        # again tells them apart.
        $now = git rev-parse --verify --quiet "refs/heads/$branch"
        if ($now -and $now -ne $tip) { Write-Host "FAILED - reword-commit: $branch moved from $($tip.Substring(0, 7)) to $($now.Substring(0, 7)) while this ran, so it was not moved. Nothing was changed: run it again on the new tip." }
        else { Write-Host "FAILED - reword-commit: git could not move $branch, for the reason above. Nothing was changed: it is still at $($tip.Substring(0, 7))." }
        exit 1
    }

    foreach ($c in $map.Keys) {
        $old = $c.Substring(0, 7); $made = $map[$c].Substring(0, 7)
        if ($c -eq $sha) { Write-Host "The message of $old was reworded, new $made`: ``git log -1 --format=%B $made``, and ``git diff $old $made`` is empty." }
        else { Write-Host "$old was replayed above it as $made, message kept: ``git diff $old $made`` is empty." }
    }
    Write-Host "OK - reword-commit: $($map.Count) commit(s) rewritten on $branch, every tree unchanged."
}
finally { Restore-GitEnvironment $cleared }
