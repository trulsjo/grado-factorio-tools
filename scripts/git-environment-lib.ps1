#Requires -Version 7
<#
    Clears the environment variables that tell git which repository to read, so that a script reads
    the one it means to (grado-factorio-tools#655). Dot-source it:

        . "$PSScriptRoot/git-environment-lib.ps1"
        $cleared = Clear-GitEnvironment
        try { ... } finally { Restore-GitEnvironment $cleared }

    WHY. GIT_DIR and its kin outrank the folder git runs in, and `git -C` too. With GIT_DIR naming
    another repository, a check passed a branch commit's hash that it should refuse, and two scripts
    that write changed the other repository. Git sets them itself for the hooks it runs in a linked
    worktree and in a submodule, so a script a hook starts can be handed them.

    Clear-GitEnvironment [-Keep <names>] removes from this process each variable that `git rev-parse
    --local-env-vars` lists: the installed git's own list, so one a later git adds is cleared too.
    It removes those of $GIT_NOT_LISTED as well, which git reads and leaves off that list (git
    2.56.1): GIT_REFERENCE_BACKEND makes git read and write another repository's branches,
    GIT_ATTR_SOURCE names a tree to read .gitattributes from, and fails a command in a repository
    without it, and GIT_NAMESPACE hides a local repository's branches and tags from a fetch. It
    returns the ones it removed, by name, with their values. A process started after it is not
    handed them either.

    -Keep names those to leave as they are. A script a hook runs needs that where the variable says
    what the hook is to read: on `git commit <path>` GIT_INDEX_FILE names the index of that commit
    alone, and without it a check of the staged files reads what is not being committed; and
    `git -c <setting>` hands the setting on in GIT_CONFIG_PARAMETERS, so a check that reads a
    setting would miss it. #662 lists the scripts that keep one.

    Restore-GitEnvironment <what Clear returned> puts them back. An environment variable belongs to
    the whole process, so a script run inside a pwsh session, and not by `pwsh -File`, would leave
    the caller's git reading another repository than before. In a finally, it runs on `exit` too.

    WHAT FAILS. Clear-GitEnvironment throws where git gives no list, and has removed nothing then.

    WHAT IT CANNOT SEE. A variable that a later git reads, and that neither its list nor
    $GIT_NOT_LISTED holds, is left. So are GIT_CONFIG_GLOBAL, GIT_TRACE and GIT_CEILING_DIRECTORIES,
    which name no repository. What a kept variable names.

    WHAT ELSE GOES. The list holds GIT_CONFIG_COUNT and GIT_CONFIG_PARAMETERS, so a setting handed
    on in the environment, as a user.email or a safe.directory, is not read either.

    -SelfTest, run as a script, holds the cases; it needs git.
#>

$GIT_NOT_LISTED = 'GIT_REFERENCE_BACKEND', 'GIT_ATTR_SOURCE', 'GIT_NAMESPACE'

function Clear-GitEnvironment {
    param([string[]] $Keep = @())
    $names = @(git rev-parse --local-env-vars)
    if ($LASTEXITCODE -or -not $names) { throw 'git did not list the variables that name its repository, so none was cleared.' }
    $cleared = [ordered] @{}
    foreach ($name in $names + $GIT_NOT_LISTED) {
        if ($name -cin $Keep) { continue }
        $value = [Environment]::GetEnvironmentVariable($name)
        if ($null -eq $value) { continue }
        $cleared[$name] = $value
        Remove-Item -LiteralPath "Env:$name"
    }
    $cleared
}

function Restore-GitEnvironment {
    param([Parameter(Mandatory)] [System.Collections.IDictionary] $Cleared)
    foreach ($name in $Cleared.Keys) { [Environment]::SetEnvironmentVariable($name, $Cleared[$name]) }
}

# Only when run as a script. Dot-sourced, InvocationName is '.', and a caller's own -SelfTest is
# not this one. No param block, because dot-sourcing one would overwrite the caller's $SelfTest.
if ($MyInvocation.InvocationName -ne '.' -and $args -contains '-SelfTest') {
    $ErrorActionPreference = 'Stop'
    $temp = Join-Path ([IO.Path]::GetTempPath()) "git-environment-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    $repo = Join-Path $temp 'repo'; $other = Join-Path $temp 'other'
    New-Item -ItemType Directory -Path $temp | Out-Null
    $listed = @(git rev-parse --local-env-vars) + $GIT_NOT_LISTED
    # Each of these as the caller has it, put back when the cases end. Removed through Env:, as pwsh
    # hands SetEnvironmentVariable a $null as '', which sets the variable empty.
    $unset = { param([string[]] $names) foreach ($name in $names) { Remove-Item -LiteralPath "Env:$name" -ErrorAction SilentlyContinue } }
    $callers = [ordered] @{}
    foreach ($name in $listed) { $value = [Environment]::GetEnvironmentVariable($name); if ($null -ne $value) { $callers[$name] = $value } }
    $set = { param([string[]] $names) foreach ($name in $names) { [Environment]::SetEnvironmentVariable($name, "value of $name") } }
    $still = { @($listed | Where-Object { $null -ne [Environment]::GetEnvironmentVariable($_) }) -join ' ' }
    $cases = [ordered] @{
        'every variable git rev-parse --local-env-vars lists is cleared, and GIT_REFERENCE_BACKEND, GIT_ATTR_SOURCE and GIT_NAMESPACE, all set before the call, and another is left' = {
            $unlisted = 'GIT_REFERENCE_BACKEND', 'GIT_ATTR_SOURCE', 'GIT_NAMESPACE'
            & $set ($listed + $unlisted); $env:GIT_NOT_NAMED = 'mine'
            $null = Clear-GitEnvironment
            $left = $env:GIT_NOT_NAMED
            $kept = @($unlisted | Where-Object { Test-Path -LiteralPath "Env:$_" })
            & $unset (@($unlisted) + 'GIT_NOT_NAMED')
            Write-Host "    $($listed.Count) set; still set: '$(& $still)$kept'"
            $listed.Count -gt $unlisted.Count + 1 -and (& $still) -ceq '' -and -not $kept -and $left -ceq 'mine' }
        'each name -Keep gives is as it was, and the others are cleared' = {
            & $set $listed
            $null = Clear-GitEnvironment -Keep 'GIT_INDEX_FILE', 'GIT_CONFIG_COUNT'
            Write-Host "    still set: '$(& $still)'"
            (& $still) -ceq (@($listed | Where-Object { $_ -in 'GIT_INDEX_FILE', 'GIT_CONFIG_COUNT' }) -join ' ') -and $env:GIT_INDEX_FILE -ceq 'value of GIT_INDEX_FILE' -and
                $env:GIT_CONFIG_COUNT -ceq 'value of GIT_CONFIG_COUNT' }
        'what was cleared is put back with its value, one that was not set stays unset, and with none set there is nothing to put back' = {
            & $set 'GIT_DIR', 'GIT_PREFIX'
            $cleared = Clear-GitEnvironment
            $between = & $still
            Restore-GitEnvironment $cleared
            $after = & $still
            $values = $env:GIT_DIR -ceq 'value of GIT_DIR' -and $env:GIT_PREFIX -ceq 'value of GIT_PREFIX'
            $null = Clear-GitEnvironment
            $nothing = Clear-GitEnvironment
            Restore-GitEnvironment $nothing
            Write-Host "    between: '$between'; after: '$after'"
            $between -ceq '' -and $after -ceq 'GIT_DIR GIT_PREFIX' -and $values -and $nothing.Count -eq 0 -and (& $still) -ceq '' }
        'with GIT_DIR naming another repository, git -C reads that one before the call and its own after it, and so does a process started then' = {
            foreach ($r in $repo, $other) { git init --quiet $r; if ($LASTEXITCODE) { throw 'git init failed; the self-test needs git.' } }
            git -C $repo config self.test repo; git -C $other config self.test other
            $env:GIT_DIR = Join-Path $other '.git'
            $before = git -C $repo config self.test
            $null = Clear-GitEnvironment
            $after = git -C $repo config self.test
            $child = pwsh -NoProfile -WorkingDirectory $repo -Command 'git config self.test'
            Write-Host "    before: $before; after: $after; a process started after: $child"
            $before -ceq 'other' -and $after -ceq 'repo' -and $child -ceq 'repo' }
        'where git gives no list it throws, and clears nothing' = {
            & $set 'GIT_DIR'
            $why = & {
                function git { $global:LASTEXITCODE = 128 }
                try { $null = Clear-GitEnvironment; 'no throw' } catch { $_.Exception.Message }
            }
            Write-Host "    $why"
            $why -match '^git did not list the variables' -and $env:GIT_DIR -ceq 'value of GIT_DIR' }
    }
    $failures = 0; $n = 0
    try {
        foreach ($name in $cases.Keys) {
            $n++
            & $unset $listed
            # A case passes on one output, $true (#419).
            $ok = try { $got = @(& $cases[$name]); $got.Count -eq 1 -and $got[0] -is [bool] -and $got[0] }
            catch { Write-Host "    threw: $($_.Exception.Message)"; $false }
            Write-Host ("self-test {0}/{1}: {2} -- {3}" -f $n, $cases.Count, $name, $(if ($ok) { 'ok' } else { 'FAILED' }))
            if (-not $ok) { $failures++ }
        }
    }
    finally {
        & $unset $listed
        Restore-GitEnvironment $callers
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Host ''
    if ($failures) { Write-Host "FAILED - self-test: $failures of $($cases.Count) case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $($cases.Count) cases."
    exit 0
}
