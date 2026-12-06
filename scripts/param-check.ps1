<#
.SYNOPSIS
    Reads the param block of each script in the directories and files it is given and fails on a
    list parameter that is never split on commas. Exit 0 means every top-level [string[]] parameter
    of every *.ps1 read takes the remaining arguments or is split on a comma by a statement of its
    script.

.DESCRIPTION
    WHY (grado-factorio-tools#163). Under `pwsh -File`, a [string[]] parameter gets `-With a,b` as
    one string, "a,b"; called from PowerShell it gets two. Other scripts here split their lists in
    the body, each on its own, and count-resources.ps1, merged in PR #162, split neither of its two:
    `-With space-age,quality` reached Resolve-BundledSelection as one name and threw. A parameter
    that takes the remaining arguments binds each argument by itself, and is passed.

    WHAT IT READS. With PowerShell's parser, the param block at the top of each *.ps1 -Path names:
    each in a directory, not in its subdirectories, and a file that is one, read alone, as check.ps1
    gives it a push's changed scripts (#550). A parameter typed [string[]] is reported unless its
    [Parameter()] names ValueFromRemainingArguments, or one of the script's top-level statements
    holds both a reference to its variable and a -split whose right side is a string with a comma in
    it. So `$With = @($With -split ',')` passes, and so does a foreach over several lists that
    splits each. A function's param block is not read: a function is called from PowerShell, where a
    comma list binds as an array. Nor is a split inside a function's body counted. A script that
    does not parse fails, named as such, and so does each -Path that holds no *.ps1, beside others
    that do.

    WHAT IT CANNOT SEE. Whether the split runs before the parameter's first use, or on every path: a
    statement that names the variable and splits something else on a comma passes it.
    ValueFromRemainingArguments = $false is read as taking the remaining arguments. A list parameter
    typed other than [string[]], such as [object[]] or [int[]].
    Which file system a script sits on: two names that differ in case alone are one script on
    Windows and two elsewhere, by platform, not by folder. So a Windows folder set case-sensitive
    that holds count.ps1 and COUNT.PS1, both named or their folder, has the second left unread with
    no line saying so, and on macOS's default volume, where GOOD.PS1 and good.ps1 are one file, it
    is read twice.

.PARAMETER Path
    The directories whose scripts are read, and scripts read alone; a comma list.

.PARAMETER SelfTest
    Run the cases that hold the check to what this header says, naming each as it runs.

.EXAMPLE
    pwsh -File scripts/param-check.ps1 scripts
#>

#Requires -Version 7
[CmdletBinding(DefaultParameterSetName = 'Path')]
param(
    [Parameter(ParameterSetName = 'Path', Mandatory, Position = 0)] [string[]] $Path,
    [Parameter(ParameterSetName = 'SelfTest', Mandatory)] [switch] $SelfTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
# A list handed through pwsh -File arrives as one string.
if ($Path) { $Path = @($Path | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }

function Get-UnsplitParameter {
    <#  The name of each top-level [string[]] parameter of the script at $File that neither takes
        the remaining arguments nor is split on a comma by a top-level statement, and how many such
        list parameters it has, as @{ Lists; Unsplit }.  #>
    param([Parameter(Mandatory)] [string] $File)
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($File, [ref] $null, [ref] $errors)
    if ($errors) { throw "$(Split-Path $File -Leaf) does not parse: line $($errors[0].Extent.StartLineNumber), $($errors[0].Message)" }
    $result = @{ Lists = 0; Unsplit = @() }
    if (-not $ast.ParamBlock) { return $result }
    # A function's body is not the script's: a split there may never run.
    $statements = @($ast.BeginBlock, $ast.ProcessBlock, $ast.EndBlock | Where-Object { $_ } | ForEach-Object Statements |
        Where-Object { $_ -isnot [System.Management.Automation.Language.FunctionDefinitionAst] })
    foreach ($p in $ast.ParamBlock.Parameters) {
        if ($p.StaticType -ne [string[]]) { continue }
        $result.Lists++
        $rest = $p.Attributes | Where-Object { $_ -is [System.Management.Automation.Language.AttributeAst] -and $_.TypeName.Name -eq 'Parameter' } |
            ForEach-Object NamedArguments | Where-Object ArgumentName -eq 'ValueFromRemainingArguments'
        if ($rest) { continue }
        $name = $p.Name.VariablePath.UserPath
        $split = $statements | Where-Object {
            $_.Find({ param($n) $n -is [System.Management.Automation.Language.VariableExpressionAst] -and ($n.VariablePath.UserPath -replace '^(script|local):') -eq $name }, $true) -and
            # Binary -split parses as Isplit.
            $_.Find({ param($n) $n -is [System.Management.Automation.Language.BinaryExpressionAst] -and $n.Operator -in 'Isplit', 'Csplit' -and
                $n.Right -is [System.Management.Automation.Language.StringConstantExpressionAst] -and $n.Right.Value.Contains(',') }, $true)
        }
        if (-not $split) { $result.Unsplit += $name }
    }
    $result
}

function Get-PathScript {
    <#  The scripts each of $Path names, in the order given, each once, two names that differ in
        case alone read as one on Windows and as two elsewhere (WHAT IT CANNOT SEE): of a folder,
        its *.ps1 by name, not its subdirectories'; a file, where it is a *.ps1.  #>
    param([Parameter(Mandatory)] [string[]] $Path)
    $seen = [System.Collections.Generic.HashSet[string]]::new($(if ($IsWindows) { [StringComparer]::OrdinalIgnoreCase } else { [StringComparer]::Ordinal }))
    foreach ($p in $Path) {
        $these = @(if (Test-Path -LiteralPath $p -PathType Container) { Get-ChildItem -LiteralPath $p -Filter *.ps1 -File | Sort-Object Name }
            elseif (Test-Path -LiteralPath $p -PathType Leaf) { Get-Item -LiteralPath $p | Where-Object Extension -eq '.ps1' })
        foreach ($f in $these) { if ($seen.Add($f.FullName)) { $f } }
    }
}

function Invoke-SelfTest {
    $temp = Join-Path ([IO.Path]::GetTempPath()) "param-check-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    New-Item -ItemType Directory -Path $temp -Force | Out-Null
    $script = { param([string] $text) $f = Join-Path $temp "case-$([guid]::NewGuid().ToString('N').Substring(0, 8)).ps1"; Set-Content -LiteralPath $f -Value $text; $f }
    $read = { param([string] $text) Get-UnsplitParameter (& $script $text) }
    $run = {
        param([string] $dir)
        $text = & pwsh -NoProfile -File $PSCommandPath $dir 2>&1 | Out-String
        @{ Code = $LASTEXITCODE; Text = $text }
    }

    # A case passes on one output, $true (#419). Any other output fails it, saying
    # why: [bool] of two values or more is true whatever they are, so a case that
    # leaked a line passed on a false verdict.
    $judgeCase = {
        param([scriptblock] $CaseBlock)
        $caseOutput = @(& $CaseBlock)
        if ($caseOutput.Count -ne 1) { Write-Host "    gave $($caseOutput.Count) values, not one [bool]"; return $false }
        if ($caseOutput[0] -isnot [bool]) { Write-Host "    gave $($null -eq $caseOutput[0] ? '$null' : $caseOutput[0].GetType().Name), not a [bool]"; return $false }
        $caseOutput[0]
    }
    # A case that leaks a value, judged by the loop's own line, which must fail it:
    # so a loop put back to [bool] of the whole output fails the run (#419).
    $leakCase = 'the loop fails a case giving $null and then $false (#419); ok here means it was failed'
    $cases = @(
        @{ Name = $leakCase; Test = { $null; $false } }
        @{ Name = 'a case passes on one $true; two values, a string or none fail it, and say so (#419)'; Test = {
            (& $judgeCase { $true }) -eq $true -and (& $judgeCase { $false }) -eq $false -and
                "$(& $judgeCase { $null; $true } 6>&1)" -ceq '    gave 2 values, not one [bool] False' -and
                "$(& $judgeCase { 'x' } 6>&1)" -ceq '    gave String, not a [bool] False' -and "$(& $judgeCase { } 6>&1)" -ceq '    gave 0 values, not one [bool] False' }}
        @{ Name = 'a [string[]] parameter never split is reported, and one of two is named alone when only the other is split'; Test = {
            $one = & $read 'param([string[]] $L) $L'
            $two = & $read "param([string[]] `$A, [string[]] `$B)`n`$B = @(`$B -split ',')`n`$A + `$B"
            $one.Lists -eq 1 -and "$($one.Unsplit)" -eq 'L' -and $two.Lists -eq 2 -and "$($two.Unsplit)" -eq 'A' } }
        @{ Name = 'a split on a comma passes: the parameter split itself, through ForEach-Object, inside a foreach over several lists, with -csplit, in a begin block, and as $script:'; Test = {
            $self = & $read "param([string[]] `$L)`n`$L = @(`$L -split ',' | Where-Object { `$_ })"
            $each = & $read "param([string[]] `$L)`n`$L = @(`$L | ForEach-Object { `$_ -split ',' })"
            $loop = & $read "param([string[]] `$A, [string[]] `$B)`n`$A, `$B = foreach (`$x in `$A, `$B) { , @(`$x | ForEach-Object { `$_ -split ',' }) }"
            $case = & $read "param([string[]] `$L)`nif (`$L) { `$L = `$L -csplit '\s*,\s*' }"
            $begin = & $read "param([string[]] `$L)`nbegin { `$L = @(`$L -split ',') }`nprocess { `$L }"
            $scoped = & $read "param([string[]] `$L)`n`$script:L = @(`$script:L -split ',')"
            -not ($self, $each, $loop, $case, $begin, $scoped | Where-Object { $_.Unsplit }) -and $loop.Lists -eq 2 -and $begin.Lists -eq 1 } }
        @{ Name = 'a split on something other than a comma, of another variable alone, or inside a function''s body does not pass it'; Test = {
            $space = & $read "param([string[]] `$L)`n`$L = `$L -split ' '"
            $other = & $read "param([string[]] `$L, [string] `$S)`n`$parts = `$S -split ','`n`$L"
            $inFunction = & $read "param([string[]] `$L)`nfunction f { param(`$L) `$L -split ',' }`n`$L"
            "$($space.Unsplit)" -eq 'L' -and "$($other.Unsplit)" -eq 'L' -and "$($inFunction.Unsplit)" -eq 'L' } }
        @{ Name = 'a parameter taking the remaining arguments passes, and so does one typed [string]'; Test = {
            $rest = & $read 'param([Parameter(ValueFromRemainingArguments)] [string[]] $L, [string] $S) $L'
            $rest.Lists -eq 1 -and -not $rest.Unsplit } }
        @{ Name = 'a function''s [string[]] parameter is not read, and neither is a script with no param block'; Test = {
            $fn = & $read "function f { param([string[]] `$L) `$L }`nf a b"
            $none = & $read 'Write-Host hello'
            $fn.Lists -eq 0 -and $none.Lists -eq 0 } }
        @{ Name = 'run on a directory it exits 1 naming the script and each parameter, and 0 when every list is split; a subdirectory is not read'; Test = {
            $bad = Join-Path $temp 'bad'; $good = Join-Path $temp 'good'
            New-Item -ItemType Directory -Path $bad, (Join-Path $good 'sub') -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $bad 'count.ps1') -Value 'param([string[]] $Mods, [string[]] $With) $Mods + $With'
            Set-Content -LiteralPath (Join-Path $good 'ok.ps1') -Value "param([string[]] `$With)`n`$With = @(`$With -split ',')"
            Set-Content -LiteralPath (Join-Path $good 'sub/deep.ps1') -Value 'param([string[]] $L) $L'
            $refused = & $run $bad
            $passed = & $run $good
            Write-Host ($refused.Text.TrimEnd() -replace '(?m)^', '    ')
            Write-Host ($passed.Text.TrimEnd() -replace '(?m)^', '    ')
            $refused.Code -eq 1 -and $refused.Text -match '(?m)^param-check: count\.ps1 -Mods ' -and $refused.Text -match '(?m)^param-check: count\.ps1 -With ' -and
                $refused.Text -match '(?m)^FAILED - param-check: 2 ' -and $passed.Code -eq 0 -and $passed.Text -match '(?m)^OK - param-check: 1 list parameter\(s\) in 1 script' } }
        @{ Name = 'given two paths as pwsh -File hands them, a file and then a folder, it reads both, and a path with no *.ps1 beside one that has fails, named (#550)'; Test = {
            $file = Join-Path $temp 'first.ps1'; $folder = Join-Path $temp 'second'
            New-Item -ItemType Directory -Path $folder -Force | Out-Null
            Set-Content -LiteralPath $file -Value "param([string[]] `$With)`n`$With = @(`$With -split ',')"
            Set-Content -LiteralPath (Join-Path $folder 'count.ps1') -Value 'param([string[]] $Mods) $Mods'
            $both = & $run "$file,$folder"
            $beside = & $run "$file,$(Join-Path $temp 'no-such')"
            Write-Host ($both.Text.TrimEnd() -replace '(?m)^', '    ')
            Write-Host ($beside.Text.TrimEnd() -replace '(?m)^', '    ')
            $both.Code -eq 1 -and $both.Text -match '(?m)^param-check: count\.ps1 -Mods ' -and
                $both.Text -match '(?m)^FAILED - param-check: 1 of 2 list parameter\(s\) in 2 script\(s\)' -and
                $beside.Code -eq 1 -and $beside.Text -match '(?m)^FAILED - param-check: no \*\.ps1 in .*no-such\.' } }
        @{ Name = 'a file named that is not a *.ps1 is not read, and fails as holding none; a script named twice, by its folder and by itself, is read once (PR #556''s review)'; Test = {
            $plain = Join-Path $temp 'plain.ps1'; $notes = Join-Path $temp 'notes.txt'; $once = Join-Path $temp 'once'
            New-Item -ItemType Directory -Path $once -Force | Out-Null
            Set-Content -LiteralPath $plain -Value 'Write-Output 1'
            Set-Content -LiteralPath $notes -Value 'Write-Output 1'
            Set-Content -LiteralPath (Join-Path $once 'count.ps1') -Value 'param([string[]] $Mods) $Mods'
            $text = & $run "$plain,$notes"
            $twice = & $run "$once,$(Join-Path $once 'count.ps1')"
            Write-Host ($text.Text.TrimEnd() -replace '(?m)^', '    ')
            Write-Host ($twice.Text.TrimEnd() -replace '(?m)^', '    ')
            $text.Code -eq 1 -and $text.Text -match '(?m)^FAILED - param-check: no \*\.ps1 in .*notes\.txt\.' -and
                $twice.Code -eq 1 -and $twice.Text -match '(?m)^FAILED - param-check: 1 of 1 list parameter\(s\) in 1 script\(s\)' } }
        @{ Name = 'two names that differ in case alone are one script on Windows, where the folder holds one file, and two elsewhere, where the case writes under both names and expects two reads (PR #556''s review)'; Test = {
            $cased = Join-Path $temp 'cased'
            New-Item -ItemType Directory -Path $cased -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $cased 'count.ps1') -Value 'param([string[]] $Mods) $Mods'
            if (-not $IsWindows) { Set-Content -LiteralPath (Join-Path $cased 'COUNT.PS1') -Value 'param([string[]] $Mods) $Mods' }
            $got = & $run "$(Join-Path $cased 'count.ps1'),$(Join-Path $cased 'COUNT.PS1')"
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $n = if ($IsWindows) { 1 } else { 2 }
            $got.Code -eq 1 -and $got.Text -match "(?m)^FAILED - param-check: $n of $n list parameter\(s\) in $n script\(s\)" } }
        @{ Name = 'a script that does not parse fails, named as such, and so does a directory with no script in it'; Test = {
            $broken = Join-Path $temp 'broken'; $empty = Join-Path $temp 'empty'
            New-Item -ItemType Directory -Path $broken, $empty -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $broken 'half.ps1') -Value 'param([string[]] $L'
            $unparsed = & $run $broken
            $none = & $run $empty
            Write-Host ($unparsed.Text.TrimEnd() -replace '(?m)^', '    ')
            Write-Host ($none.Text.TrimEnd() -replace '(?m)^', '    ')
            $unparsed.Code -eq 1 -and $unparsed.Text -match 'half\.ps1 does not parse' -and $unparsed.Text -notmatch 'never split' -and
                $none.Code -eq 1 -and $none.Text -match '(?m)^FAILED - param-check: no \*\.ps1 in ' } }
    )

    $failures = 0
    $n = 0
    try {
        foreach ($c in $cases) {
            $n++
            $ok = try { & $judgeCase $c.Test } catch { Write-Host "    threw: $($_.Exception.Message)"; $false }
            if ($c.Name -ceq $leakCase) { $ok = -not $ok }
            Write-Host ("self-test {0}/{1}: {2} -- {3}" -f $n, $cases.Count, $c.Name, $(if ($ok) { 'ok' } else { 'FAILED' }))
            if (-not $ok) { $failures++ }
        }
    }
    finally { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
    Write-Host ''
    if ($failures) { Write-Host "FAILED - self-test: $failures of $($cases.Count) case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $($cases.Count) cases."
    exit 0
}

if ($SelfTest) { Invoke-SelfTest }

$scripts = @(Get-PathScript -Path $Path)
# A path that holds no script must not pass for having had nothing to read, beside one that does
# (#550).
$holdsNone = @($Path | Where-Object { -not @(Get-PathScript -Path $_).Count })
if ($holdsNone.Count) {
    foreach ($p in $holdsNone) { Write-Host "FAILED - param-check: no *.ps1 in $p." }
    exit 1
}
$lists = 0
$unsplit = 0
foreach ($s in $scripts) {
    $r = Get-UnsplitParameter $s.FullName
    $lists += $r.Lists
    foreach ($name in $r.Unsplit) {
        $unsplit++
        Write-Host "param-check: $($s.Name) -$name is a [string[]] parameter that is never split on a comma. Under pwsh -File, -$name a,b arrives as one string: split it, as `$$name = @(`$$name -split ',' | Where-Object { `$_ }), or take the remaining arguments."
    }
}
if ($unsplit) {
    Write-Host ''
    Write-Host "FAILED - param-check: $unsplit of $lists list parameter(s) in $($scripts.Count) script(s) are never split on a comma."
    exit 1
}
Write-Host "OK - param-check: $lists list parameter(s) in $($scripts.Count) script(s), each split on a comma or taking the remaining arguments."
exit 0
