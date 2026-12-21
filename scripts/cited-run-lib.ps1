#Requires -Version 7
<#
    Which runs of the check workflow a pull request body cites, and whether each ran on a given
    commit and passed, read one way for two checks: pr-body-check.ps1 -CheckRuns, on a body
    (grado-factorio-tools#455), and push-body-check.ps1, on the body of the pull request a push goes
    to (#487). pr-body-check.ps1's header says which words cite a run, and what is not read.
    Dot-source it:

        . "$PSScriptRoot/cited-run-lib.ps1"
        Get-RunCheck -Text $body -Head $commit -Top $top -Repo 'owner/name' -ReadRun { param($Id)
        ... }

    Its cases are in the two scripts' own -SelfTest.
#>

function Get-CitedRun {
    <#  Each run id $Text cites, once, in the order first cited: an address of $Repo's run,
        github.com/<owner>/<name>/actions/runs/<id>, in any case; or `run` or `run id` as a word,
        then nine digits or more.  #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text, [string] $Repo)
    $found = [System.Collections.Generic.List[object]]::new()
    if ($Repo) {
        foreach ($m in [regex]::Matches($Text, "github\.com/$([regex]::Escape($Repo))/actions/runs/(\d+)", 'IgnoreCase')) { $found.Add(@{ At = $m.Index; Id = $m.Groups[1].Value }) }
    }
    foreach ($m in [regex]::Matches($Text, '(?<![\w-])run(?:\s+id)?\s+(\d{9,})(?![\w-])', 'IgnoreCase')) { $found.Add(@{ At = $m.Index; Id = $m.Groups[1].Value }) }
    @($found | Sort-Object { $_.At } | ForEach-Object { $_.Id } | Select-Object -Unique)
}

function Get-CheckWorkflow {
    <#  The check workflow's name and the name of its step that runs scripts/check.ps1, read from
        the workflow's text, as @{ Workflow; Step }. Throws where either is not there.  #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text)
    $workflow = $null; $step = $null; $last = $null
    foreach ($line in $Text -split '\r?\n') {
        if ($null -eq $workflow -and $line -match '^name:\s*(.+?)\s*$') { $workflow = $Matches[1] }
        # Each step starts its name afresh, so an unnamed step does not take the one before's.
        if ($line -match '^\s*-\s') { $last = if ($line -match '^\s*-\s*name:\s*(.+?)\s*$') { $Matches[1] } else { $null } }
        if ($null -eq $step -and $line -match '^\s*run:\s*pwsh\b.*\sscripts/check\.ps1\s*$') { $step = $last }
    }
    if (-not $workflow) { throw 'the check workflow has no top-level name:, so a cited run cannot be told to be of it.' }
    if (-not $step) { throw 'the check workflow has no step that runs scripts/check.ps1 under a name:, so a cited run cannot be read for it.' }
    @{ Workflow = $workflow; Step = $step }
}

function Read-GhJson {
    <#  gh run with $Arguments: its stdout parsed as JSON where it exits 0, and where it does not, a
        string of what it wrote, stderr with stdout. What gh writes to stderr while exiting 0 is not
        parsed: gh 2.105.0 writes a hint: block there for a run tied to a pull request whose checks
        are in progress, and the parse of both streams failed on it (#511).  #>
    param([Parameter(Mandatory)] [string[]] $Arguments)
    $said = @(gh @Arguments 2>&1)
    if ($LASTEXITCODE -ne 0) { return (($said | ForEach-Object { "$_" }) -join ' ').Trim() }
    @($said | Where-Object { $_ -isnot [System.Management.Automation.ErrorRecord] } | ForEach-Object { "$_" }) -join "`n" | ConvertFrom-Json
}

function Get-RunCheck {
    <#  The runs $Text cites, and each problem with them, as @{ Ids; Problems; OffHead; Unread }:
        with $Head, each is read by $ReadRun, which gives gh's view of a run by its id, or a string
        of what went wrong, and held to the check workflow at $Top, to $Head, and to its check.ps1
        step's success on every job. With no $Head, none is read. Two of the problems are given
        apart too: OffHead, each run of the check workflow on another commit, as @{ Id; Commit },
        and Unread, each $ReadRun could not read or whose reading threw, as @{ Id; Why }.  #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text, [string] $Head, [Parameter(Mandatory)] [string] $Top,
        [string] $Repo, [Parameter(Mandatory)] [scriptblock] $ReadRun)
    $ids = @(Get-CitedRun -Text $Text -Repo $Repo)
    if (-not $Head -or -not $ids) { return @{ Ids = $ids; Problems = @(); OffHead = @(); Unread = @() } }
    $file = Join-Path $Top '.github/workflows/check.yml'
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "there is no $file, so a cited run cannot be told to be of the check workflow." }
    $wf = Get-CheckWorkflow -Text (Get-Content -LiteralPath $file -Raw)
    $offHead = @(); $unread = @()
    # A field gh left out is $null, not a throw under StrictMode, so a run without its jobs still
    # has its commit read (PR #612's review, finding B).
    $field = { param($Run, [string] $Name) $p = $Run.PSObject.Properties[$Name]; if ($p) { $p.Value } }
    # Each run is read in a try of its own: one whose reading throws, as on gh's JSON broken or a
    # job without its steps, is unread, and what was found of it before, as its commit, stays
    # (PR #612's review, turn 2, finding B).
    $problems = @(foreach ($id in $ids) {
            try {
                $r = & $ReadRun $id
                if ($r -isnot [string] -and -not (& $field $r 'headSha')) { $r = 'gh gave no commit for it' }
                # With no workflow name the run may be of any workflow, so it is unread, not taken
                # for another workflow's (PR #612's review, turn 2, Codex 5).
                if ($r -isnot [string] -and -not (& $field $r 'workflowName')) { $r = 'gh gave no workflow name for it' }
                if ($r -is [string]) { $unread += @{ Id = $id; Why = $r }; "run $id could not be read: $r"; continue }
                $workflow = & $field $r 'workflowName'
                if ($workflow -cne $wf.Workflow) { "run $id is of the workflow $workflow, not $($wf.Workflow)"; continue }
                if ($r.headSha -ne $Head) { $offHead += @{ Id = $id; Commit = $r.headSha }; "run $id ran on $($r.headSha), not on the head, $Head" }
                $jobs = @(& $field $r 'jobs')
                if (-not $jobs.Count) { "run $id has no job"; continue }
                foreach ($j in $jobs) {
                    $s = @($j.steps | Where-Object { $_.name -ceq $wf.Step })
                    $said = if ($s.Count) { $s[0].conclusion } else { 'nothing, having no such step,' }
                    if ($said -cne 'success') { "run $id's step `"$($wf.Step)`" concluded $(if ($said) { $said } else { 'nothing yet' }) on $($j.name)" }
                }
            }
            catch {
                $why = "reading it failed: $($_.Exception.Message)"
                $unread += @{ Id = $id; Why = $why }; "run $id could not be read: $why"
            }
        })
    @{ Ids = $ids; Problems = $problems; OffHead = $offHead; Unread = $unread }
}
