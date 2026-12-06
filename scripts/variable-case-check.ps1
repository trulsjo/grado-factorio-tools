<#
.SYNOPSIS
    Reads each script in the directories and files it is given and fails on a scope that spells one
    variable two ways that differ only in case. Exit 0 means that in every *.ps1 read, each scope
    spells each of its variables one way.

.DESCRIPTION
    WHY (grado-factorio-tools#285). PowerShell variable names ignore case, so $KEYWORD and $keyword
    are one variable. In one session, by its account (2026-10-27/28), a scriptblock in
    markdown-rewrap.ps1 set $keyword = '' and emptied the pattern held in $KEYWORD, and a foreach
    ($b in ...) in follow-pin.ps1's self-test replaced the commit held in $B. Neither showed an
    error where it went wrong.

    THE RULE. Within one scope, every variable is spelt one way. A scope is the script itself, a
    function, a scriptblock or a trap's body, each with its own parameters, a function's written
    after its name as much as in a param block. A scope holds only the variables written in it, not
    those of one nested in it, with one exception: a scriptblock handed to ForEach-Object or
    Where-Object, or an alias of either ($CALLER_SCOPE_COMMANDS), module-qualified or not, bare, in
    parentheses or after -Process:, is read as part of the scope it stands in, as PowerShell runs it
    there (Truls, 2026-10-28, on #285); but not with -Parallel, which runs it in a runspace of its
    own. A name with a scope or drive qualifier, as $script:x, $env:x, $global:x or $using:x, is
    outside the rule. Two spellings in one scope fail, naming the script, each spelling and the
    first line it stands on. A script that does not parse fails, named as such, and so does each
    -Path that holds no *.ps1, beside others that do. Only the scripts -Path names are read: those
    in a directory, not in its subdirectories, and a file that is one, read alone, as check.ps1
    gives it a push's changed scripts (#550).

    WHAT IT CANNOT SEE. A variable reached through Get-Variable, Set-Variable or a string. A
    dot-sourced file's variables, which join the caller's scope. Any other scriptblock that runs in
    its parent's scope, read here as its own, among them one run with `.` rather than `&`, one held
    in a variable and then handed to ForEach-Object, one handed to a .ForEach() or .Where() method,
    and one handed to Measure-Command. A child scope that reads its parent's variable under another
    spelling, as & { $X } inside a scope that sets $x, which is one variable read across scopes. An
    automatic variable spelt two ways, as $True and $true, fails like any other.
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
    pwsh -File scripts/variable-case-check.ps1 scripts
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

# The commands, and their aliases, whose scriptblock runs in the caller's scope (Truls, on #285).
$CALLER_SCOPE_COMMANDS = @('ForEach-Object', '%', 'foreach', 'Where-Object', '?', 'where')

function Get-CallerScopeCommand {
    <#  The command that hands the scriptblock $Block to be run in its caller's scope, or nothing:
        one of $CALLER_SCOPE_COMMANDS, module-qualified or not, the block given bare, in parentheses
        or after -Process:, and without -Parallel, which runs it in a runspace of its own.  #>
    param([Parameter(Mandatory)] [System.Management.Automation.Language.ScriptBlockAst] $Block)
    $at = $Block.Parent
    if ($at -isnot [System.Management.Automation.Language.ScriptBlockExpressionAst]) { return }
    $at = $at.Parent
    while ($at -is [System.Management.Automation.Language.CommandExpressionAst] -or $at -is [System.Management.Automation.Language.PipelineAst] -or
        $at -is [System.Management.Automation.Language.ParenExpressionAst] -or $at -is [System.Management.Automation.Language.CommandParameterAst]) { $at = $at.Parent }
    if ($at -isnot [System.Management.Automation.Language.CommandAst]) { return }
    if (("$($at.GetCommandName())" -replace '^.*\\') -notin $CALLER_SCOPE_COMMANDS) { return }
    $parallel = $at.CommandElements | Where-Object {
        $_ -is [System.Management.Automation.Language.CommandParameterAst] -and $_.ParameterName.Length -ge 2 -and 'parallel'.StartsWith($_.ParameterName.ToLowerInvariant()) }
    if (-not $parallel) { $at }
}

function Get-VariableScope {
    <#  The scope $Variable is written in: the nearest scriptblock, or the function whose parameters
        are written after its name, or a trap's body, which runs in a scope of its own; past a block
        handed to a command that runs it in its caller's scope.  #>
    param([Parameter(Mandatory)] [System.Management.Automation.Language.VariableExpressionAst] $Variable)
    $at = $Variable.Parent
    while ($true) {
        while ($at -isnot [System.Management.Automation.Language.ScriptBlockAst] -and $at -isnot [System.Management.Automation.Language.FunctionDefinitionAst] -and
            $at -isnot [System.Management.Automation.Language.TrapStatementAst]) { $at = $at.Parent }
        if ($at -is [System.Management.Automation.Language.FunctionDefinitionAst]) { return $at.Body }
        if ($at -is [System.Management.Automation.Language.TrapStatementAst]) { return $at }
        $command = Get-CallerScopeCommand -Block $at
        if (-not $command) { return $at }
        $at = $command
    }
}

function Get-CaseClash {
    <#  Each variable that a scope of the script at $File spells more than one way, as @{ Spellings
        = @(@{ Name; Line }) }, one entry per spelling at its first line, in order of those
        lines.  #>
    param([Parameter(Mandatory)] [string] $File)
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($File, [ref] $null, [ref] $errors)
    if ($errors) { throw "$(Split-Path $File -Leaf) does not parse: line $($errors[0].Extent.StartLineNumber), $($errors[0].Message)" }
    # Keyed by each scope's node, which no variable's name equals: so $scopes.Values below reads
    # the property, where a dictionary keyed by a name could read a key named Values (#517).
    $scopes = [System.Collections.Generic.Dictionary[object, object]]::new()
    foreach ($v in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.VariableExpressionAst] }, $true)) {
        $name = $v.VariablePath.UserPath
        # $script:x, $env:x and the like name a scope or a drive, not this one; $using:x keeps its
        # qualifier on the expression around it.
        if ($name.Contains(':') -or $v.Parent -is [System.Management.Automation.Language.UsingExpressionAst]) { continue }
        $at = Get-VariableScope -Variable $v
        if (-not $scopes.ContainsKey($at)) { $scopes[$at] = [System.Collections.Generic.Dictionary[string, object]]::new([StringComparer]::OrdinalIgnoreCase) }
        $variable = $scopes[$at]
        if (-not $variable.ContainsKey($name)) { $variable[$name] = [System.Collections.Generic.Dictionary[string, int]]::new([StringComparer]::Ordinal) }
        # The smallest line, as the walk does not go in the order of the source: a loop's
        # condition comes before its body.
        $spellings = $variable[$name]
        $line = $v.Extent.StartLineNumber
        if (-not $spellings.ContainsKey($name) -or $line -lt $spellings[$name]) { $spellings[$name] = $line }
    }
    # $variable is keyed by a variable's name and $spellings by a spelling, and member access on
    # a dictionary reads a key before a property: so their Values and Count are read through the
    # getters, or a variable named Values hides its scope's clashes, and the spelling Count,
    # exactly, reads as its first line: alone past line 1 it fails, and on line 1 beside another
    # spelling of it the clash passes (#517).
    foreach ($variable in $scopes.Values) {
        foreach ($spellings in $variable.get_Values()) {
            if ($spellings.get_Count() -gt 1) { @{ Spellings = @($spellings.GetEnumerator() | Sort-Object Value, Key | ForEach-Object { @{ Name = $_.Key; Line = $_.Value } }) } }
        }
    }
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
    $temp = Join-Path ([IO.Path]::GetTempPath()) "variable-case-check-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    New-Item -ItemType Directory -Path $temp -Force | Out-Null
    $script = { param([string] $text) $f = Join-Path $temp "case-$([guid]::NewGuid().ToString('N').Substring(0, 8)).ps1"; Set-Content -LiteralPath $f -Value $text; $f }
    # Each clash as "name@line,name@line", joined by "|".
    $read = { param([string] $text) (@(Get-CaseClash (& $script $text)) | ForEach-Object { ($_.Spellings | ForEach-Object { "$($_.Name)@$($_.Line)" }) -join ',' }) -join '|' }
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
        @{ Name = 'a scriptblock that assigns $keyword while reading $KEYWORD fails, naming both at their first lines'; Test = {
            $got = & $read "function f {`n    `$KEYWORD = '^x'`n    & {`n        `$m = 'a' -cmatch `$KEYWORD`n        `$keyword = ''`n    }`n}"
            $got -eq 'KEYWORD@4,keyword@5' } }
        @{ Name = 'a foreach ($b in ...) in a scope that holds $B fails'; Test = {
            $got = & $read "`$B = 'abc123'`nforeach (`$b in @(@{ x = 1 })) { `$b.x }`n`$B.Substring(0, 3)"
            $got -eq 'B@1,b@2' } }
        @{ Name = 'a block handed to ForEach-Object, Where-Object or an alias of either is read in the scope around it; a block run with & is not'; Test = {
            $foreach = & $read "`$KEYWORD = '^x'`n1 | ForEach-Object { `$keyword = '' }"
            $aliases = & $read "`$Out = 1`n1 | % { 2 | ? { `$out } }"
            $called = & $read "`$KEYWORD = '^x'`n& { `$keyword = '' }"
            # Each name of the ruling, and the forms a block is handed in.
            $named = & $read "`$A = 1`n1 | Where-Object { `$a }`n`$B = 1`n1 | foreach { `$b }`n`$C = 1`n1 | where { `$c }"
            $forms = & $read "`$D = 1`n1 | Microsoft.PowerShell.Core\ForEach-Object { `$d }`n`$E = 1`n1 | ForEach-Object ({ `$e })`n`$F = 1`n1 | ForEach-Object -Process:{ `$f }"
            # -Parallel runs the block in a runspace of its own, and -Pa is -Parallel too.
            $parallel = & $read "`$G = 1`n1 | ForEach-Object -Parallel { `$g = 2 }`n1 | % -Pa { `$g }"
            $foreach -eq 'KEYWORD@1,keyword@2' -and $aliases -eq 'Out@1,out@2' -and $called -eq '' -and
                $named -eq 'A@1,a@2|B@3,b@4|C@5,c@6' -and $forms -eq 'D@1,d@2|E@3,e@4|F@5,f@6' -and $parallel -eq '' } }
        @{ Name = 'a trap''s body is a scope of its own, and each spelling is named at its first line though the walk reads a loop''s condition first'; Test = {
            $trap = & $read "`$X = 1`ntrap { `$x = 2; continue }"
            $loop = & $read "`$A = 0`ndo {`n    `$a++`n} while (`$a -lt 3)"
            # The walk meets the condition's $b before the body's $B; the report is in line order.
            $order = & $read "do {`n    `$B++`n} while (`$b -lt 3)"
            $trapFirst = & $read "`$x = 1`n& { trap { `$y; continue }; `$Y }"
            $trap -eq '' -and $loop -eq 'A@1,a@3' -and $order -eq 'B@2,b@3' -and $trapFirst -eq '' } }
        @{ Name = 'a nested scriptblock''s own $Name parameter, in a function that uses $name, passes, and so does a nested function''s'; Test = {
            $block = & $read "function f {`n    `$name = 'a'`n    `$g = { param(`$Name) `$Name }`n    & `$g `$name`n}"
            $nested = & $read "function f {`n    `$name = 'a'`n    function g([string] `$Name) { `$Name }`n    g `$name`n}"
            $block -eq '' -and $nested -eq '' } }
        @{ Name = 'a function''s parameter belongs to the function: param($Out) with $out = ... in its body fails, and so does one written after the name'; Test = {
            $block = & $read "function f {`n    param(`$Out)`n    `$out = 'x'`n}"
            $after = & $read "function f([string] `$Out) {`n    `$out = 'x'`n}"
            $block -eq 'Out@2,out@3' -and $after -eq 'Out@1,out@2' } }
        @{ Name = '$script:X beside $x passes, and so do $env:Path beside $path and $env:PATH, $global:N beside $n and $global:n, and $using:k beside $K'; Test = {
            $got = & $read "`$x = 1`n`$script:X = 2`n`$path = `$env:Path`n`$p = `$env:PATH`n`$n = `$global:N`n`$global:n = 1"
            $using = & $read "function f {`n    `$K = 1`n    `$using:k`n}"
            $got -eq '' -and $using -eq '' } }
        @{ Name = 'a variable named Count, Keys or Values spelt one way passes, first used past line 1; each spelt two ways in one scope fails (#517)'; Test = {
            $one = @('Count', 'Keys', 'Values' | ForEach-Object { & $read "`n`n`$$_ = 1`n`$$_" })
            $two = @('Count', 'Keys', 'Values' | ForEach-Object { & $read "`$$_ = 1`n`$$($_.ToLower()) = 2" })
            -not ($one | Where-Object { $_ -ne '' }) -and ($two -join '|') -ceq 'Count@1,count@2|Keys@1,keys@2|Values@1,values@2' } }
        @{ Name = 'a clash in a scope that also holds a variable named Count, Keys or Values is found (#517)'; Test = {
            $beside = @('Count', 'Keys', 'Values' | ForEach-Object { & $read "`$$_ = 1`n`$$_`n`$Out = 1`n`$out" })
            ($beside -join '|') -ceq 'Out@3,out@4|Out@3,out@4|Out@3,out@4' } }
        @{ Name = 'one spelling used many times passes, and three spellings are named each at its first line'; Test = {
            $one = & $read "`$a = 1`n`$a++`n`$a"
            $three = & $read "`$Abc = 1`n`$abc = 2`n`$Abc`n`$ABC = 3"
            $one -eq '' -and $three -eq 'Abc@1,abc@2,ABC@4' } }
        @{ Name = 'run on a directory it exits 1 naming the script and each spelling, and 0 when each is spelt one way; a subdirectory is not read'; Test = {
            $bad = Join-Path $temp 'bad'; $good = Join-Path $temp 'good'
            New-Item -ItemType Directory -Path $bad, (Join-Path $good 'sub') -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $bad 'clash.ps1') -Value "`$Out = 1`n`$out = 2"
            Set-Content -LiteralPath (Join-Path $good 'ok.ps1') -Value "`$out = 1`n`$out"
            Set-Content -LiteralPath (Join-Path $good 'sub/deep.ps1') -Value "`$Out = 1`n`$out = 2"
            $refused = & $run $bad
            $passed = & $run $good
            Write-Host ($refused.Text.TrimEnd() -replace '(?m)^', '    ')
            Write-Host ($passed.Text.TrimEnd() -replace '(?m)^', '    ')
            $refused.Code -eq 1 -and $refused.Text -match '(?m)^variable-case-check: clash\.ps1 spells one variable 2 ways: \$Out at line 1, \$out at line 2' -and
                $refused.Text -match '(?m)^FAILED - variable-case-check: 1 ' -and $passed.Code -eq 0 -and $passed.Text -match '(?m)^OK - variable-case-check: 1 script\(s\)' } }
        @{ Name = 'given two paths as pwsh -File hands them, a file and then a folder, it reads both, and a path with no *.ps1 beside one that has fails, named (#550)'; Test = {
            $file = Join-Path $temp 'first.ps1'; $folder = Join-Path $temp 'second'
            New-Item -ItemType Directory -Path $folder -Force | Out-Null
            Set-Content -LiteralPath $file -Value "`$out = 1`n`$out"
            Set-Content -LiteralPath (Join-Path $folder 'clash.ps1') -Value "`$Out = 1`n`$out = 2"
            $both = & $run "$file,$folder"
            $beside = & $run "$file,$(Join-Path $temp 'no-such')"
            Write-Host ($both.Text.TrimEnd() -replace '(?m)^', '    ')
            Write-Host ($beside.Text.TrimEnd() -replace '(?m)^', '    ')
            $both.Code -eq 1 -and $both.Text -match '(?m)^variable-case-check: clash\.ps1 spells one variable 2 ways' -and
                $both.Text -match '(?m)^FAILED - variable-case-check: 1 variable\(s\) in 2 script\(s\)' -and
                $beside.Code -eq 1 -and $beside.Text -match '(?m)^FAILED - variable-case-check: no \*\.ps1 in .*no-such\.' } }
        @{ Name = 'a file named that is not a *.ps1 is not read, and fails as holding none; a script named twice, by its folder and by itself, is read once (PR #556''s review)'; Test = {
            $plain = Join-Path $temp 'plain.ps1'; $notes = Join-Path $temp 'notes.txt'; $once = Join-Path $temp 'once'
            New-Item -ItemType Directory -Path $once -Force | Out-Null
            Set-Content -LiteralPath $plain -Value '$x = 1'
            Set-Content -LiteralPath $notes -Value '$x = 1'
            Set-Content -LiteralPath (Join-Path $once 'clash.ps1') -Value "`$Out = 1`n`$out = 2"
            $text = & $run "$plain,$notes"
            $twice = & $run "$once,$(Join-Path $once 'clash.ps1')"
            Write-Host ($text.Text.TrimEnd() -replace '(?m)^', '    ')
            Write-Host ($twice.Text.TrimEnd() -replace '(?m)^', '    ')
            $text.Code -eq 1 -and $text.Text -match '(?m)^FAILED - variable-case-check: no \*\.ps1 in .*notes\.txt\.' -and
                $twice.Code -eq 1 -and $twice.Text -match '(?m)^FAILED - variable-case-check: 1 variable\(s\) in 1 script\(s\)' } }
        @{ Name = 'two names that differ in case alone are one script on Windows, where the folder holds one file, and two elsewhere, where the case writes under both names and expects two reads (PR #556''s review)'; Test = {
            $cased = Join-Path $temp 'cased'
            New-Item -ItemType Directory -Path $cased -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $cased 'clash.ps1') -Value "`$Out = 1`n`$out = 2"
            if (-not $IsWindows) { Set-Content -LiteralPath (Join-Path $cased 'CLASH.PS1') -Value "`$Out = 1`n`$out = 2" }
            $got = & $run "$(Join-Path $cased 'clash.ps1'),$(Join-Path $cased 'CLASH.PS1')"
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $n = if ($IsWindows) { 1 } else { 2 }
            $got.Code -eq 1 -and $got.Text -match "(?m)^FAILED - variable-case-check: $n variable\(s\) in $n script\(s\)" } }
        @{ Name = 'a script that does not parse fails, named as such, and so does a directory with no script in it'; Test = {
            $broken = Join-Path $temp 'broken'; $empty = Join-Path $temp 'empty'
            New-Item -ItemType Directory -Path $broken, $empty -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $broken 'half.ps1') -Value 'param([string[]] $L'
            $unparsed = & $run $broken
            $none = & $run $empty
            Write-Host ($unparsed.Text.TrimEnd() -replace '(?m)^', '    ')
            Write-Host ($none.Text.TrimEnd() -replace '(?m)^', '    ')
            $unparsed.Code -eq 1 -and $unparsed.Text -match 'half\.ps1 does not parse' -and
                $none.Code -eq 1 -and $none.Text -match '(?m)^FAILED - variable-case-check: no \*\.ps1 in ' } }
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
    foreach ($p in $holdsNone) { Write-Host "FAILED - variable-case-check: no *.ps1 in $p." }
    exit 1
}
$clashes = 0
foreach ($s in $scripts) {
    foreach ($clash in @(Get-CaseClash $s.FullName)) {
        $clashes++
        $named = ($clash.Spellings | ForEach-Object { "`$$($_.Name) at line $($_.Line)" }) -join ', '
        Write-Host "variable-case-check: $($s.Name) spells one variable $($clash.Spellings.Count) ways: $named. PowerShell reads them as one variable: spell it one way."
    }
}
if ($clashes) {
    Write-Host ''
    Write-Host "FAILED - variable-case-check: $clashes variable(s) in $($scripts.Count) script(s) are spelt more than one way in one scope."
    exit 1
}
Write-Host "OK - variable-case-check: $($scripts.Count) script(s), each scope spelling each variable one way."
exit 0
