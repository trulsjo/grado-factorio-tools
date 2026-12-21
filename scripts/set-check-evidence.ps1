<#
.SYNOPSIS
    Rewrites the check.ps1 evidence item of a pull request body file: to cite the CI run given with
    -Run, or with none to say the check passed locally, on the platform this runs on. Exit 0 means
    the file's one item now says that and no other byte of it changed; exit 1 that the file was left
    as it was, and why.

.DESCRIPTION
    WHY (grado-factorio-tools#486). A body cites CI's run of scripts/check.ps1 once it has passed on
    the pull request's head, and until then says the check passed locally, so each push changes the
    line and each session edited it by hand. On PRs #477, #577 and #602 a push left the body citing
    the head before's run, and CI's body check failed on it.

    THE ITEM is docs/pr-body-convention.md's, *The check.ps1 evidence item*: one line under
    `## Evidence`, a list item or not, in one of two forms, with nothing after it on the line:

        **`check.ps1`:** CI's run 123456789 passed on every job.
        **`check.ps1`:** passed locally, on Windows, in the pre-push hook.

    The line is read in exact case. What may follow the item is ASCII whitespace, spaces and tabs: a
    no-break space there, as any other character, puts the line in neither form. The section runs
    from a line that is `## Evidence` to the next that begins `## `, and a line in a fenced block is
    not read, by the fence rule of pr-body-check.ps1: a line that opens with three backticks or
    three tildes opens or closes a block, whatever its length, and an indented code block is read as
    text, as that script reads them. The item may be a bullet or a numbered item of up to nine
    digits, `1.` or `1)`. What leads the item, as `- ` or `3. ` and its indent, is kept.

    WHAT IT REFUSES, exit 1 and the file unchanged, saying what it found: a body with no item, or
    with more than one; and one where a line opens **`check.ps1`:** there in neither form, which it
    will not guess at and names. A -Run given empty, as from a step that failed, or that is not nine
    ASCII digits or more: GitHub gives a run id so, and the file is written as Latin-1, where a
    digit of another script, which pr-body-check.ps1's \d would read, is written as `?`.

    THE FILE IS WRITTEN BACK BYTE FOR BYTE but for the item, its line endings, a byte-order mark and
    a last line with no line break included.

    HOW A CONSUMER RUNS IT: from its pin, `vendor/grado-factorio-tools/scripts/`, as it runs
    pr-body-check.ps1.

    WHAT IT CANNOT SEE. The run: one that failed, is still running, is on another commit or is of
    another repository is written as given, and is pr-body-check.ps1 -CheckRuns's to refuse. Whether
    the check passed locally at all. And the body on GitHub: it edits the file, and posts nothing.

.PARAMETER Path
    The body file, as handed to `gh pr edit --body-file`.

.PARAMETER Run
    The id of CI's run to cite. Left out, the item is given the local-run wording.

.PARAMETER SelfTest
    Run the cases that hold this header, on files in a temp directory, naming each as it runs. One
    hands a body this wrote to pr-body-check.ps1 -CheckRuns, with a gh of its own in gh's place, so
    it needs git and no network.

.EXAMPLE
    Before a push:

        pwsh -File scripts/set-check-evidence.ps1 ../scratch/body.md

.EXAMPLE
    Once CI's run has passed on the new head:

        pwsh -File scripts/set-check-evidence.ps1 ../scratch/body.md -Run 123456789
#>

#Requires -Version 7
[CmdletBinding(DefaultParameterSetName = 'Path')]
param(
    [Parameter(ParameterSetName = 'Path', Mandatory, Position = 0)] [string] $Path,
    [Parameter(ParameterSetName = 'Path')] [AllowEmptyString()] [string] $Run,
    [Parameter(ParameterSetName = 'SelfTest', Mandatory)] [switch] $SelfTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$LEAD = '**`check.ps1`:**'
# UTF-8's byte-order mark as Latin-1 reads it.
$BOM = -join [char[]] (0xEF, 0xBB, 0xBF)

# The item's text: citing CI's run $Id, or with none the local-run wording.
function Get-EvidenceItem {
    param([string] $Id)
    if ($Id) { return "$LEAD CI's run $Id passed on every job." }
    $platform = if ($IsWindows) { 'Windows' } elseif ($IsMacOS) { 'macOS' } else { 'Linux' }
    "$LEAD passed locally, on $platform, in the pre-push hook."
}

# The lines under `## Evidence` in $Text that open with the item's lead, after a list marker or not,
# as @{ Line; Index; Text; Ok }: the line's number, where in $Text the lead starts, the line's text
# from there, and whether that is one of the item's two forms.
function Find-EvidenceItem {
    param([AllowEmptyString()] [string] $Text)
    $line = 0; $fenced = $false; $inside = $false
    foreach ($m in [regex]::Matches($Text, '(?<text>[^\r\n]*)(?:\r\n|\r|\n|\z)')) {
        $line++
        $said = $m.Groups['text'].Value
        # A UTF-8 byte-order mark, three characters in Latin-1, is read past on the first line, so a
        # heading or a fence there is seen; its bytes are kept (PR #611's review, finding C).
        $skip = if ($m.Index -eq 0 -and $said.StartsWith($BOM)) { $BOM.Length } else { 0 }
        $said = $said.Substring($skip)
        if ($said -match '^\s*(```|~~~)') { $fenced = -not $fenced; continue }
        if ($fenced) { continue }
        if ($said -match '^## ') { $inside = $said.TrimEnd() -ceq '## Evidence'; continue }
        # A bullet, or a numbered item of up to nine digits, as Markdown reads one (PR #611's
        # review, finding B).
        if (-not $inside -or $said -cnotmatch "^(\s*(?:(?:[-*+]|[0-9]{1,9}[.)])\s+)?)($([regex]::Escape($LEAD)).*?)[ `t]*$") { continue }
        $item = $Matches[2]; $at = $m.Index + $skip + $Matches[1].Length
        $ok = $item -cmatch "^$([regex]::Escape($LEAD)) (?:CI's run [0-9]{9,} passed on every job|passed locally, on (?:Windows|Linux|macOS), in the pre-push hook)\.$"
        @{ Line = $line; Index = $at; Text = $item; Ok = $ok }
    }
}

# Rewrites the file's item to $Item, as @{ Before; After }, or @{ Problem } with the file unchanged.
function Set-EvidenceItem {
    param([string] $File, [string] $Item)
    # Read as Latin-1, where each byte is one character, so each byte not edited is written back as
    # it was; the item and the headings are ASCII.
    $latin = [Text.Encoding]::Latin1
    $text = $latin.GetString([IO.File]::ReadAllBytes($File))
    $found = @(Find-EvidenceItem $text)
    $items = @($found | Where-Object { $_.Ok })
    if ($found.Count -ne 1 -or $items.Count -ne 1) {
        $where = if ($items) { ", on lines $(($items | ForEach-Object { $_.Line }) -join ', ')" } else { '' }
        $others = @($found | Where-Object { -not $_.Ok } | ForEach-Object { "line $($_.Line) opens with $LEAD and is in neither form: $([Text.Encoding]::UTF8.GetString($latin.GetBytes($_.Text)))" })
        return @{ Problem = (@("$($items.Count) check.ps1 evidence item(s) under ## Evidence$where, where there must be one and no other line that opens so") + $others) -join '; ' }
    }
    $at = $items[0]
    [IO.File]::WriteAllBytes($File, $latin.GetBytes($text.Remove($at.Index, $at.Text.Length).Insert($at.Index, $Item)))
    @{ Before = $at.Text; After = $Item }
}

if ($SelfTest) {
    $temp = Join-Path ([IO.Path]::GetTempPath()) "set-check-evidence-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    New-Item -ItemType Directory -Path $temp | Out-Null
    $script:failures = 0; $script:n = 0
    $check = {
        param([string] $Name, [bool] $Ok, [string] $Said)
        $script:n++
        Write-Host ("self-test {0}: {1} -- {2}" -f $script:n, $Name, $(if ($Ok) { 'ok' } else { 'FAILED' }))
        if (-not $Ok) { $script:failures++; if ($Said) { Write-Host "    $Said" } }
    }
    $local = '**`check.ps1`:** passed locally, on {0}, in the pre-push hook.' -f $(if ($IsWindows) { 'Windows' } elseif ($IsMacOS) { 'macOS' } else { 'Linux' })
    $cites = '**`check.ps1`:** CI''s run 123456789 passed on every job.'
    # A body holding $Evidence, text outside ASCII, and the lead quoted in a fence and elsewhere.
    $body = {
        param([string] $Evidence)
        "Closes #1`n`n## Summary`n`n- $cites`n`n``````text`n$cites`n```````n`n## Evidence`n`n``````text`n$cites`n```````n`n**Before:** ø`n**After:** none`n$Evidence`n`n## Merge Danger`n`n- $cites`n**Door:** two-way`n`n**Blast Radius:** none`n"
    }
    $file = Join-Path $temp 'body.md'
    $utf8 = [Text.UTF8Encoding]::new($false)
    # The script run on a file of exactly $Text: its exit code, its output, and the file after it.
    $onFile = {
        param([string] $Text, [string[]] $Arguments = @())
        [IO.File]::WriteAllText($file, $Text, $utf8)
        $said = & pwsh -NoProfile -File $PSCommandPath $file @Arguments 2>&1 | Out-String
        @{ Code = $LASTEXITCODE; Said = $said; Text = [IO.File]::ReadAllText($file, $utf8) }
    }
    # The console in UTF-8 while the cases run, so a child writes a refusal's text outside ASCII as
    # it is, and this reads it so: under Windows' code page 437, `ø` is written as `o`.
    $encodingWas = [Console]::OutputEncoding
    [Console]::OutputEncoding = $utf8
    try {
        $got = & $onFile (& $body "- $local") @('-Run', '123456789')
        & $check 'given a run, a local-run item is rewritten to cite it, the rest of the body as it was, and both are printed' ($got.Code -eq 0 -and $got.Text -ceq (& $body "- $cites") -and $got.Said.Contains($local) -and $got.Said.Contains($cites)) "$($got.Code) $($got.Said)"
        $got = & $onFile (& $body "  * $($cites.Replace('123456789', '987654321012'))")
        & $check 'given none, an item citing a run is rewritten to the local-run wording with this platform' ($got.Code -eq 0 -and $got.Text -ceq (& $body "  * $local")) "$($got.Code) $($got.Said)"
        $got = & $onFile (& $body "3) $local") @('-Run', '123456789')
        & $check 'a numbered item is rewritten, its number kept' ($got.Code -eq 0 -and $got.Text -ceq (& $body "3) $cites")) "$($got.Code) $($got.Said)"
        $got = & $onFile (& $body $local)
        & $check 'an item that says it already, with no list marker, is left so, exit 0' ($got.Code -eq 0 -and $got.Text -ceq (& $body $local)) "$($got.Code) $($got.Said)"
        # CRLF, a byte-order mark, and no line break at the end: compared as bytes.
        $was = ([char] 0xFEFF + (& $body "- $local").TrimEnd("`n")).Replace("`n", "`r`n")
        $null = & $onFile $was @('-Run', '123456789')
        $bytes = [IO.File]::ReadAllBytes($file)
        $want = $utf8.GetBytes($was.Replace("- $local", "- $cites"))
        & $check 'a CRLF file keeps its line endings, its byte-order mark and each byte but the item''s' ([Convert]::ToHexString($bytes) -ceq [Convert]::ToHexString($want)) "$($bytes.Length) bytes, $($want.Length) wanted"
        # A byte-order mark before a heading, and before a fence, on the first line.
        $marked = [char] 0xFEFF + "## Evidence`n`n- $local`n"
        $got = & $onFile $marked @('-Run', '123456789')
        $headed = $got.Code -eq 0 -and [Convert]::ToHexString([IO.File]::ReadAllBytes($file)) -ceq [Convert]::ToHexString($utf8.GetBytes($marked.Replace($local, $cites)))
        $fencedFirst = [char] 0xFEFF + "``````text`n## Evidence`n`n- $cites`n```````n`n## Evidence`n`n- $local`n"
        $got = & $onFile $fencedFirst @('-Run', '123456789')
        & $check 'a byte-order mark on the first line hides neither a heading nor a fence there, and is kept' ($headed -and $got.Code -eq 0 -and
            $got.Text -ceq $fencedFirst.Replace("- $local", "- $cites")) "$headed | $($got.Code) $($got.Said)"
        foreach ($c in @(
                @('no item', '**After:** none', '0 check.ps1 evidence item(s)'),
                @('two items', "- $local`n- $cites", '2 check.ps1 evidence item(s) under ## Evidence, on lines 19, 20'),
                @('the lead in neither form', "- $LEAD passed, as run 123456789 shows ø.", 'line 19 opens with **`check.ps1`:** and is in neither form: **`check.ps1`:** passed, as run 123456789 shows ø.'),
                @('an item and the lead again in neither form', "- $local`n- $LEAD passed.", '1 check.ps1 evidence item(s) under ## Evidence, on lines 19, where there must be one and no other line that opens so; line 20 opens with'),
                @('a form with more after it on the line', "- $cites Locally too.", 'line 19 opens with'),
                # The three platforms of docs/pr-body-convention.md, in their case, and no other.
                @('the local form on a platform in other case', "- $LEAD passed locally, on windows, in the pre-push hook.", 'line 19 opens with'),
                @('the local form on another platform', "- $LEAD passed locally, on Solaris, in the pre-push hook.", 'line 19 opens with'),
                # Read in exact case: the words of a form.
                @('a form in other case', "- $($cites.Replace('CI''s run', 'ci''s run'))", 'line 19 opens with'),
                @('a bulleted item and a numbered one', "- $local`n1. $cites", '2 check.ps1 evidence item(s) under ## Evidence, on lines 19, 20'),
                # Ten digits are no list marker, so the line opens with no lead.
                @('an item after ten digits alone', "1234567890. $local", '0 check.ps1 evidence item(s)')
            )) {
            $before = & $body $c[1]
            $got = & $onFile $before @('-Run', '987654321')
            & $check "a body with $($c[0]) under ## Evidence is refused, exit 1, with what was found, and left as it was" ($got.Code -eq 1 -and $got.Text -ceq $before -and $got.Said.Contains($c[2])) "$($got.Code) $($got.Said)"
        }
        # A lead in other case opens no line: refused as holding no item, and naming no line.
        $before = & $body "- $($local.Replace('check.ps1', 'Check.ps1'))"
        $got = & $onFile $before @('-Run', '987654321')
        & $check 'a body whose lead is in other case, **`Check.ps1`:**, is refused as holding no item, naming no line, and left as it was' ($got.Code -eq 1 -and $got.Text -ceq $before -and
            $got.Said.Contains('0 check.ps1 evidence item(s)') -and -not $got.Said.Contains('opens with')) "$($got.Code) $($got.Said)"
        $before = (& $body "- $local").Replace('## Evidence', '## evidence')
        $got = & $onFile $before @('-Run', '987654321')
        & $check 'a body whose heading is `## evidence`, in other case, is refused as holding no item, and left as it was' ($got.Code -eq 1 -and $got.Text -ceq $before -and
            $got.Said.Contains('0 check.ps1 evidence item(s)')) "$($got.Code) $($got.Said)"
        # A path that is no file: none there, and a folder, each refused and nothing made.
        $missing = Join-Path $temp 'no-body.md'
        $said = & pwsh -NoProfile -File $PSCommandPath $missing -Run 987654321 2>&1 | Out-String
        & $check 'a path with no file is refused, exit 1, naming it, and no file is made' ($LASTEXITCODE -eq 1 -and $said.Contains("there is no file $missing") -and -not (Test-Path -LiteralPath $missing)) "$LASTEXITCODE $said"
        $folder = Join-Path $temp 'a-folder'; New-Item -ItemType Directory -Path $folder | Out-Null
        $said = & pwsh -NoProfile -File $PSCommandPath $folder -Run 987654321 2>&1 | Out-String
        & $check 'a folder is refused as no file, exit 1, and left empty' ($LASTEXITCODE -eq 1 -and $said.Contains("there is no file $folder") -and -not (Get-ChildItem -LiteralPath $folder -Force)) "$LASTEXITCODE $said"
        # After the item, a tab and a space are kept; a vertical tab puts the line in neither form.
        $got = & $onFile (& $body "- $local`t ") @('-Run', '123456789')
        & $check 'an item followed by a tab and a space is rewritten, both kept' ($got.Code -eq 0 -and $got.Text -ceq (& $body "- $cites`t ")) "$($got.Code) $($got.Said)"
        $before = & $body "- $local$([char] 0x0B)"
        $got = & $onFile $before @('-Run', '123456789')
        & $check 'an item followed by a vertical tab is refused as in neither form, and left as it was' ($got.Code -eq 1 -and $got.Text -ceq $before -and $got.Said.Contains('is in neither form')) "$($got.Code) $($got.Said)"
        $before = & $body "- $local"
        # Nine Arabic-Indic digits, which .NET's \d takes.
        foreach ($bad in '', ' ', '12345678', 'abc', (-join [char[]] (0x0661..0x0669))) {
            $got = & $onFile $before @('-Run', $bad)
            & $check "a -Run of '$bad' is refused, exit 1, and the file left as it was" ($got.Code -eq 1 -and $got.Text -ceq $before -and $got.Said.Contains('-Run')) "$($got.Code) $($got.Said)"
        }

        # The body this writes, read by pr-body-check.ps1 as citing the run, in a repository of one
        # commit, with a gh first on the path that gives the run as gh would.
        $repo = Join-Path $temp 'repo'; $bin = Join-Path $temp 'bin'
        New-Item -ItemType Directory -Path $bin, (Join-Path $repo '.github/workflows') | Out-Null
        Set-Content -LiteralPath (Join-Path $repo '.github/workflows/check.yml') -Value "name: check`njobs:`n  check:`n    steps:`n      - name: Self-tests`n        run: pwsh -NoProfile -File scripts/check.ps1"
        $kept = $env:PATH, $env:GIT_CONFIG_GLOBAL
        try {
            $env:GIT_CONFIG_GLOBAL = Join-Path $temp 'global.gitconfig'
            Set-Content -LiteralPath $env:GIT_CONFIG_GLOBAL -Value "[user]`n`tname = self-test`n`temail = self-test@example.invalid"
            git -C $repo init --quiet; git -C $repo add -A; git -C $repo commit --quiet -m one
            if ($LASTEXITCODE) { throw 'git commit failed; the self-test needs git.' }
            $head = git -C $repo rev-parse HEAD
            git -C $repo update-ref refs/remotes/origin/main $head
            $step = @{ name = 'Self-tests'; conclusion = 'success' }
            @{ headSha = $head; workflowName = 'check'; jobs = @(@{ name = 'windows-latest'; steps = @($step) }) } | ConvertTo-Json -Depth 5 -Compress | Set-Content -LiteralPath (Join-Path $bin 'run-123456789.json')
            if ($IsWindows) { Set-Content -LiteralPath (Join-Path $bin 'gh.cmd') -Value "@type `"%~dp0run-%3.json`"" }
            else { Set-Content -LiteralPath (Join-Path $bin 'gh') -Value "#!/bin/sh`ncat `"`$(dirname `"`$0`")/run-`$3.json`""; chmod +x (Join-Path $bin 'gh') }
            $env:PATH = "$bin$([IO.Path]::PathSeparator)$env:PATH"
            $null = & $onFile (& $body "- $local").Replace($cites, 'none') @('-Run', '123456789')
            Push-Location -LiteralPath $repo
            try {
                $read = & pwsh -NoProfile -File (Join-Path $PSScriptRoot 'pr-body-check.ps1') $file -CheckRuns -Head $head 2>&1 | Out-String
                $readCode = $LASTEXITCODE
            }
            finally { Pop-Location }
            & $check 'a body this wrote with a run is read by pr-body-check.ps1 -CheckRuns as citing that run, on the head and passed' ($readCode -eq 0 -and $read.Contains('1 cited run(s) of the check workflow, each on the head')) "$readCode $read"
        }
        finally { $env:PATH, $env:GIT_CONFIG_GLOBAL = $kept }
    }
    finally {
        [Console]::OutputEncoding = $encodingWas
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Host ''
    if ($script:failures) { Write-Host "FAILED - self-test: $($script:failures) of $($script:n) case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $($script:n) cases."
    exit 0
}

# Written whole and not thrown: the error view wraps a thrown message at the console's width.
$refuse = { param([string] $Why) [Console]::Error.WriteLine("FAILED - set-check-evidence: $Path was not changed: $Why"); exit 1 }
# ASCII digits alone: .NET's \d takes any script's, which Latin-1 writes as `?`.
if ($PSBoundParameters.ContainsKey('Run') -and $Run -notmatch '\A[0-9]{9,}\z') { & $refuse "-Run is '$Run', not a run id of nine digits or more" }
if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { & $refuse "there is no file $Path" }
$done = Set-EvidenceItem -File (Resolve-Path -LiteralPath $Path).ProviderPath -Item (Get-EvidenceItem $Run)
if ($done.ContainsKey('Problem')) { & $refuse $done.Problem }
Write-Host "before: $($done.Before)"
Write-Host "after:  $($done.After)"
Write-Host "OK - set-check-evidence: $Path$($done.Before -ceq $done.After ? ' said so already' : ', its check.ps1 evidence item rewritten'). Whether the run or the local check passed is not read here."
exit 0
