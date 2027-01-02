<#
.SYNOPSIS
    Runs a list of reverts, and with -Defaults and -Conditions the reverts it writes, on a copy of
    the repository, one at a time, or with -Parallel several at once, no two on one clone at once,
    and reports each as failing, passing, crashed or timed out its self-test, or as refused. Exit 0
    means every revert was run or refused; it says nothing of what they found, which the report
    does.

.DESCRIPTION
    WHY (grado-factorio-tools#284). A review's bug scan, and the session answering it, revert each
    claim of a script on a copy and run its -SelfTest, as docs/agents/review-brief.md's *The
    reverts* asks. Each wrote its own driver, and in one session (2026-10-27/28) three misread their
    runs: a sed revert that deleted the case along with the check, a self-test that threw before its
    summary line read as passing, and a slow self-test run by hand per revert.

    THE COPY is a git working tree the caller made, a clone at the commit under review. It is
    refused, exit 1 and nothing run, when it has uncommitted changes or untracked files, which are
    named. Where -Copy is left out, the run makes one (grado-factorio-tools#467): it clones the
    repository it is run from, at that repository's HEAD, into a new folder under the temp
    directory, says the folder and the commit by its full SHA before the first revert, and says what
    is uncommitted or untracked in the caller's tree, which is not in the clone. The clone is kept,
    passing or failing, and named again on the run's last line. Its origin is the caller's
    repository, so its origin/main is the caller's main branch, not GitHub's. Run from a directory
    in no repository, or a repository with no commit, with no -Copy, it fails, exit 1 and nothing
    run. What can be read without the copy is read before the clone is made, so a run that fails on
    it makes none: the list, which of -List, -Defaults and -Conditions is given, -Base with no
    -Conditions, and -Head, as THE COMMIT MEANT says. A -Defaults script, a -Conditions script or a
    -Base commit is read in the clone, so a run that fails on one fails after the clone is made, and
    the clone is kept.

    THE COMMIT MEANT (grado-factorio-tools#600). A script once ran `git commit`, then this run
    whatever the commit's exit; the commit-msg hook refused the commit, and the run cloned the
    commit before and reported as usual. With -Head <commit-ish>, the run resolves it to a full
    commit ID once, in the repository it is run from, before the list is read, and refuses, exit 1
    and no revert run, where the copy is not at it: without -Copy, where that repository's HEAD is
    another commit, before any clone is made; with -Copy, where the copy's HEAD is another commit,
    or no commit. Each refusal names -Head's full ID and the commit found at HEAD, by its full ID,
    or that there is none. A -Head that is no commit there, or a run from no repository, is refused
    too. Each clone, the first and under -Parallel each further one, is compared again once it is
    checked out, and refused so where its HEAD is another commit. Where they match, the run's first
    line says the repository's HEAD, without -Copy, or the copy's, is the commit -Head names, and a
    line says so of each clone's before the clone is said to be made. A clone refused, or whose
    checkout fails, with -Head or without, is named on the last line with the clones kept.
    Without -Head, nothing is checked. A -Head given empty or blank is refused, exit 1 and no revert
    run, as the step that was to name the commit may have failed. -Head cannot see what a caller
    did not name: after a commit a hook refused, HEAD is the commit before, so a -Head naming HEAD
    matches it, and so does one naming a pull request's head where the checkout was at that head;
    where the checkout held commits not yet pushed, that head is an earlier commit, and the run is
    refused.

    WHICH REPOSITORY (#655). The copy or the clones, and for what is cloned and for -Head the one
    the run is started from, whatever GIT_DIR or another of git's repository variables says:
    git-environment-lib.ps1 clears them for the run and puts them back after it. With one of them
    naming another repository, a run left reverts out, or detached that repository's HEAD. The
    self-tests it starts are not handed them.

    THE LIST is a PowerShell data file:

        @{ Reverts = @(
            @{ Name = 'F1'; File = 'scripts/x.ps1'; Find = 'if ($a) {'; Replace = 'if ($true) {'
               SelfTest = 'scripts/x.ps1'; Args = @('-NoGame'); Lines = 1 }
        ) }

    THE DEFAULT REVERTS (grado-factorio-tools#382). In PR #374 a self-test passed four times
    whatever a parameter's default was, because its runner carried a default of its own, and each
    was found only by a reviewer who thought to revert that default by hand. With -Defaults, for
    each script it names, a path from the copy's root, the run writes the reverts itself, after the
    list's, from the script's param() block as the parser reads it. A default revert is, for a list
    default, one per element, that element dropped from it: `$Path = @('a', 'b')` gives
    `$Path = @('b')` and `$Path = @('a')`, and a lone element dropped gives `@()`. A default is a
    list where it is written as one, `@()` of constants comma-separated or one to a line, or a
    parenthesised comma list of them, or where the parameter's type is a list, an array as
    [string[]] or [array] (#394), and its default one constant, in parentheses or not. Parentheses
    round a list, a hashtable or $null are read through, so (@('a')) and (('a', 'b')) are lists and
    ($null) is $null. A constant is a number or a string with nothing expanded in it. For a scalar
    default it is one revert, another value put in its place: a string gets -reverted after it, a
    number 1 added, $true or $false the other. Each is named `default -<Name> ...`, edits the text
    from the parameter's variable to the end of its default, its Find running from the script's
    param( so that a self-test's runner that repeats the default does not make it occur twice (as
    two did in the first run for #382's pull request), and runs the script's own -SelfTest with no
    Args, as a list's revert is run and in the same table. The run prints how many it wrote for each
    script, and a line for each default it wrote none for: one computed at run time, as
    `(Get-Date)`, `"$x"` or a list holding either, on any parameter; $null, on any parameter; an
    empty list; and a shape it does not read, with its text: a hashtable, in parentheses or not, or
    one written-out value in parentheses, a constant, $true or $false, on a parameter whose type is
    not a list (#391, #394). A script it writes no revert for, or that does not parse, fails the
    run, exit 1 and nothing run, as a step that read nothing.

    THE CONDITION REVERTS (grado-factorio-tools#400). On PR #395 the panel found 14 guards whose
    reverts passed the self-test after two hand-written lists of 40 and 101; 12 were of three shapes
    a parser can find. With -Conditions, for each script it names, a path from the copy's root, the
    run writes, after the default reverts, one revert per operand of an -and or -or chain, that
    operand dropped with the operator beside it, and one per element of a comma list on the right of
    -in or -notin, or of a comma list of type literals elsewhere, that element dropped with its
    comma. A chain is read whole: in `$a -and $b -and $c` each of the three is dropped once, and a
    chain inside an operand, in parentheses or of the other operator, is a chain of its own. Each
    Find is the whole lines the chain or list spans, and Lines is their count; each is named
    `condition <file>:<line> <operator> drops <text>`, or `type list` for the operator, with (1 of
    2), (2 of 2) after it where two would share a name, in their order there, and runs the script's
    own -SelfTest with no Args. A shape whose Find occurs other than once, or a list of one element,
    is named with its line, and no revert written for it. A self-test's verdict gets none either
    (#407): dropping an operand of a conjunction that holds leaves it holding, so no self-test can
    fail that revert. Inside the clause of an if whose condition is $SelfTest, or a function named
    Invoke-SelfTest, an -and chain is a verdict where it is the last statement of a script block
    that is a hashtable's value under a string key, as `Test = { }` or
    `'<what the case holds>' = { }` (#411); the whole of a parenthesised argument to a command
    invoked with & on a variable, as `& $check '<name>' (<chain>) $said` (#411); or the value
    assigned to a variable its script block reads only as an if's condition, the operand of -not or
    ! where that operator is no operand of an -and verdict, or an operand of an -and chain that is
    itself a verdict, as `$under` in `$code -eq 0 -and $under`. A read as `-not $v` in an -and
    verdict means $v is meant to be false, so its chain keeps its reverts, as does the chain of a
    variable read in it (grado-factorio-tools#488). Each is named,
    `revert-run: <file>, skipped as a verdict: line <n>, <k> operand(s)`. An -or verdict, a chain
    inside a verdict's operand, one not its block's last statement, one under a key that is not a
    string, as `$key`, one passed to a command named otherwise, as `& 'name'` or `Check`, or invoked
    other than with &, as `. $check`, and any other chain keep their reverts. With -Base <ref>, only
    an operand or element on a line `git -C <copy> diff -U0 <ref>` adds or changes is dropped. As
    with -Defaults, a script it writes no revert for, -Base or not, or that does not parse, fails
    the run, exit 1 and nothing run.

    File and SelfTest are paths from the copy's root. Args is optional, handed to the self-test
    after -SelfTest. Lines is optional, 1 unless given. Find and Replace are exact text, matched
    with case; a line break in either, LF or CRLF, is read as the file's own.

    EACH REVERT, IN ORDER. Refused, and not run, where Find is empty; where File is not a file git
    tracks in the copy under that very name, of those `git -C <copy> ls-files` gives once for the
    run, as one outside the copy, an untracked one, or one named in another case, which git's status
    could not check restored; where Find occurs in File other than exactly once, naming the count;
    where git reads File as binary; or where the edit changes no line or more than Lines, removed or
    added, by `git -C <copy> diff --numstat --stat -- <File>`. A refused revert leaves the file as
    it was. Otherwise that call's stat, of File alone, is printed and the self-test is run, as
    `pwsh -NoProfile -File <SelfTest> -SelfTest <Args>`, from the copy's root, for at most
    -TimeoutSeconds, 600 unless given (grado-factorio-tools#424). Its result is: *fails*, it exited
    other than 0 and its last summary line is `FAILED - self-test...`; *passes*, it exited 0 and
    that line is `OK - self-test...`, which code-review.md makes a finding; *crashed*, anything
    else, as no summary line, whatever the exit code, a summary line its exit code contradicts, or
    output still held open 5 s after it exited, by a process it left running, whose output is then
    not waited for; *timed out*, still running at the limit, when it is killed with its child
    processes and the seconds it ran are its summary, with no exit code. A self-test that loops
    under the revert and one merely slower than the limit look the same, so a timeout is a lead to
    check, as a crash is, not a verdict. The file is then restored by writing back the bytes read
    before the edit, as it stood, where git might write it with other line ends
    (grado-factorio-tools#422), and the copy checked clean again: one left dirty stops the run, exit
    1, naming what is left and reporting the reverts run so far. A restore that fails is printed,
    added to the revert's summary, its result kept, and stops the run the same way, exit 1,
    whatever git's status says of the copy.

    THE PARALLEL RUN (grado-factorio-tools#599). One self-test of refuse-git-discard.ps1 took 464 s,
    so a list of 15 ran for about two hours one at a time. With -Parallel, the run makes its clones
    as THE COPY says, all of the first clone's commit, one per revert running at once: at most
    -ThrottleLimit, 2 unless given, and no more than there are reverts. The reverts are written and
    read in the first clone, which is checked clean before any revert, as the one copy is; each
    further clone is new from git clone. Each revert then runs on whichever clone is free, no two on
    one clone at once, and the clone is checked clean after it, as the one copy is. A clone left
    dirty stops any further revert from starting, on any clone, but for one that read no stop a
    moment before and has yet to take a clone, which takes a clean one and runs: those running
    finish, and the run then fails, exit 1, naming each clone left dirty and what is left in it, and
    reporting the reverts run. A timed-out revert's summary says the other runs' load may have
    caused it, so it is rerun alone before it is read: each self-test still gets -TimeoutSeconds,
    and runs beside others that share the machine. -Parallel takes no -Copy, as it makes its own
    clones, and -ThrottleLimit is refused without -Parallel; each fails, exit 1, before any clone is
    made. Without -Parallel, nothing of this applies.

    THE REPORT is a line giving the time limit, and with -Parallel how many run at once, the cap or
    the reverts' count where that is fewer, before the first revert runs, a line per revert, and at
    the end a Markdown table of name, result, exit code and summary line, for a review comment. Each
    revert's line and row are in the order the reverts were listed and written, whichever finishes
    first: with -Parallel, a revert's line waits for those before it, and its diff --stat lines,
    which are printed as it starts, may come before theirs, each revert's heading and stat lines
    printed together, never between another's.

    WHAT IT CANNOT SEE. Whether a revert is the right one: a Find that matches once but in the wrong
    place is run. Whether a self-test that timed out loops under the revert or is only slower than
    -TimeoutSeconds, which it reports alike. With -Parallel, whether a timeout or a crash came from
    the other runs' load, or a self-test that reads or writes outside its clone, as a file under the
    temp directory, and meets another run there. A process a self-test left running, which is not
    ended: one that holds the output open makes the revert crashed, and one that does not is not
    seen. A self-test whose summary line is worded other than this repository's `OK - self-test` and
    `FAILED - self-test`, which reads as crashed; check.ps1 fails such a self-test among those it
    runs (grado-factorio-tools#297), not one that needs the game, nor one in a sibling. A revert
    across two files, or by a pattern. A self-test that changes a tracked file and puts it back. Of
    -Defaults: a default computed at run time, which it names and writes no revert for; a hashtable,
    in parentheses or not, and one constant, $true or $false in parentheses on a parameter whose
    type is not a list, shapes it does not read, which it names with their text and writes no revert
    for; a list type other than an array and [array], as a generic list, whose default, if one
    constant not in parentheses, is read as a scalar's; a parameter with no param() default, as one
    the script's body sets when it is not given, which it does not name; a function's parameters;
    which of a scalar's other values matter, as it tries one; and a default revert whose self-test
    needs Args, as -NoGame. Of -Conditions: a regex alternation, as `a|b`; how many times a loop
    runs; a condition built in more than one statement, as `$x = $a; if ($x -and $b)`, whose $a it
    does not drop; a list on the right of -in in parentheses or @(), or held in a variable; -cin and
    -cnotin, which match with case, though a list of type literals on their right is read as a type
    list; -contains, -xor, -not and the comparison operators; a type list that holds anything but
    type literals; a condition revert whose self-test needs Args; a verdict of another shape, as an
    -and chain a function a case calls returns, one under a key built at run time, as `"$name"`, one
    passed in $( ) or piped inside its parentheses, or a variable read once as a value, which keeps
    its reverts and passes; a skipped chain that is not a verdict, as one in a block under a string
    key that a case runs for its effect, or one passed to & $<variable> that the command reads other
    than as its verdict, whose reverts might have failed; a self-test that is neither an if
    ($SelfTest) clause nor Invoke-SelfTest, in which nothing is skipped; a verdict variable read
    outside the script block it is assigned in, as by a function through dynamic scope or after the
    pipeline whose ForEach-Object block assigned it, a read it does not see, so the chain may be
    skipped though such a read takes its value; a variable meant to be false and read in an if's
    condition, as `if ($stale) { $failures++ }`, or under -not or ! outside an -and verdict, as
    `$bad = -not $v`, whose skipped reverts would have failed (PR #408's review panel); and with
    -Base, a condition the diff deletes, which leaves nothing to drop, or one it changes by a line
    outside the operand, as the `if (` above it.
    A tag that has the name -Base is given, as origin/main typed there, which git reads before the
    branch, so reverts are left out: give refs/remotes/origin/main; or, with no such branch, a tag
    spelled that way in full, which git reads in its place.

.PARAMETER Copy
    The git working tree to revert in. Left out, a clone of the HEAD of the repository the run is
    started from, made in a new folder under the temp directory and kept, as THE COPY says.

.PARAMETER List
    The .psd1 file of reverts. None unless given; -List, -Defaults, -Conditions or more than one
    must be.

.PARAMETER Defaults
    The scripts, as paths from the copy's root, whose default reverts are written and run after the
    list's. None unless given.

.PARAMETER Conditions
    The scripts, as paths from the copy's root, whose condition reverts are written and run after
    the default reverts. None unless given.

.PARAMETER Base
    A ref of the copy: -Conditions then writes reverts only on the lines `git diff <ref>` changes.
    Handed to git as typed, so a remote-tracking branch is given by its full name, as
    refs/remotes/origin/main. Only with -Conditions.

.PARAMETER TimeoutSeconds
    How long each revert's self-test may run before it is killed and reported timed out, in seconds,
    from 1 to 2147483. 600 unless given.

.PARAMETER Head
    The commit the copy must hold at HEAD, any commit-ish the repository the run starts from
    resolves, as THE COMMIT MEANT says. Nothing is checked unless given; given empty or blank, the
    run is refused.

.PARAMETER Parallel
    Run several reverts at once, no two on one clone at once, as THE PARALLEL RUN says. Not with
    -Copy.

.PARAMETER ThrottleLimit
    How many reverts -Parallel runs at once, and so how many clones it makes at most, from 1 to 64.
    2 unless given. Only with -Parallel.

.PARAMETER SelfTest
    Run the cases that hold the runner to what this header says, on a scratch repository, naming
    each as it runs. Needs git.

.EXAMPLE
    pwsh -File scripts/revert-run.ps1 -Copy C:/scratch/copy -List C:/scratch/reverts.psd1

.EXAMPLE
    From the repository's root, on a clone of its HEAD that the run makes and names:

        pwsh -File scripts/revert-run.ps1 -List C:/scratch/reverts.psd1

.EXAMPLE
    On a clone of pull request 602's head commit, refused where the checkout is at any other, as
    one not yet pulled or left on another branch; where gh fails, $want is empty, and the run is
    refused too, as "$want" passes it on empty where a bare $want would leave -Head no argument:

        $want = gh pr view 602 --json headRefOid --jq .headRefOid
        pwsh -File scripts/revert-run.ps1 -List C:/scratch/reverts.psd1 -Head "$want"

.EXAMPLE
    pwsh -File scripts/revert-run.ps1 -Copy C:/scratch/copy -Defaults 'scripts/a.ps1,scripts/b.ps1'

.EXAMPLE
    pwsh -File scripts/revert-run.ps1 -Copy C:/scratch/copy -Conditions scripts/a.ps1 -Base refs/remotes/origin/main

.EXAMPLE
    From the repository's root, three reverts at once, on three clones of its HEAD:

        pwsh -File scripts/revert-run.ps1 -List C:/scratch/reverts.psd1 -Parallel -ThrottleLimit 3
#>

#Requires -Version 7
[CmdletBinding(DefaultParameterSetName = 'Run')]
param(
    [Parameter(ParameterSetName = 'Run')] [string] $Copy = '',
    [Parameter(ParameterSetName = 'Run')] [string] $List = '',
    [Parameter(ParameterSetName = 'Run')] [string[]] $Defaults = @(),
    [Parameter(ParameterSetName = 'Run')] [string[]] $Conditions = @(),
    [Parameter(ParameterSetName = 'Run')] [string] $Base = '',
    # At most int's milliseconds, which WaitForExit takes.
    [Parameter(ParameterSetName = 'Run')] [ValidateRange(1, 2147483)] [int] $TimeoutSeconds = 600,
    [Parameter(ParameterSetName = 'Run')] [string] $Head = '',
    [Parameter(ParameterSetName = 'Run')] [switch] $Parallel,
    # 0 is not given: 2 under -Parallel, and refused without it.
    [Parameter(ParameterSetName = 'Run')] [ValidateRange(1, 64)] [int] $ThrottleLimit = 0,
    [Parameter(ParameterSetName = 'SelfTest', Mandatory)] [switch] $SelfTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/git-environment-lib.ps1"
# A list handed through pwsh -File arrives as one string.
$Defaults = @($Defaults | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Conditions = @($Conditions | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

# The default reverts of the script at $Script, a path from $Root: for each parameter whose
# param() block gives a default, one revert per element of a list default, that element dropped,
# and one for a scalar default, another value put in its place. Each is a revert as a list's is,
# its self-test the script's own. Unwritten names each default it could not write one for, and why.
function Get-DefaultRevert {
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Script)
    $file = $Script -replace '\\', '/'
    $path = Join-Path $Root $file
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "-Defaults names $Script, which is not a file in the copy." }
    $tokens = $null; $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref] $tokens, [ref] $errors)
    if ($errors) { throw "$Script does not parse, so its defaults cannot be read: $($errors[0].Message)" }
    $text = $ast.Extent.Text
    $reverts = [System.Collections.Generic.List[hashtable]]::new()
    $unwritten = [System.Collections.Generic.List[string]]::new()
    $params = if ($ast.ParamBlock) { @($ast.ParamBlock.Parameters) } else { @() }
    # A value written out, not computed: a string with nothing expanded in it, or a number. The
    # parser makes the first a StringConstantExpressionAst, the one type derived from
    # ConstantExpressionAst, whatever its quotes, and an ExpandableStringExpressionAst only of a
    # string with something expanded in it; a ConstantExpressionAst of its own it makes only of a
    # number, or of an attribute's named argument given no value, which is no default (#415,
    # PowerShell 7.6.9's parser).
    $isConstant = { param($e) $e -is [System.Management.Automation.Language.ConstantExpressionAst] }
    foreach ($p in $params) {
        $default = $p.DefaultValue
        if (-not $default) { continue }
        $name = $p.Name.VariablePath.UserPath
        # From the script's param( to the end of this default, so the Find occurs once where a
        # self-test's runner repeats the default; only the text from the variable on is replaced,
        # and that is the lines the edit may change.
        $base = $ast.Extent.StartOffset
        $from = $ast.ParamBlock.Extent.StartOffset - $base
        $at = $p.Name.Extent.StartOffset - $base
        $prefix = $text.Substring($from, $at - $from)
        $own = $text.Substring($at, $default.Extent.EndOffset - $base - $at)
        $lines = @($own -split '\r?\n').Count
        $revert = { param([string] $label, [string] $value)
            $reverts.Add(@{ Name = "default -$name $label"; File = $file; Find = $prefix + $own; Replace = $prefix + "`$$name = $value"; SelfTest = $file; Lines = $lines }) }
        # A list default: @() of constants, one to a statement or comma-separated, a parenthesised
        # comma list of them, or a constant on an array-typed parameter. Anything else in it, a
        # command or a variable, is computed at run time, and no revert is written.
        # $null, on a typed parameter as on an untyped one, and a hashtable, named before the
        # list's reading, which would take either for computed (#391).
        # Parentheses round a list, a hashtable or $null are read through, so (@('a')) is a list
        # and ($null) is $null; a line names the default as written (#394).
        $shown = $default.Extent.Text
        while ($default -is [System.Management.Automation.Language.ParenExpressionAst]) {
            $pipe = $default.Pipeline
            $inner = if ($pipe -is [System.Management.Automation.Language.PipelineAst] -and @($pipe.PipelineElements).Count -eq 1 -and
                $pipe.PipelineElements[0] -is [System.Management.Automation.Language.CommandExpressionAst]) { $pipe.PipelineElements[0].Expression }
            $through = $inner -is [System.Management.Automation.Language.ParenExpressionAst] -or $inner -is [System.Management.Automation.Language.ArrayExpressionAst] -or
                $inner -is [System.Management.Automation.Language.HashtableAst] -or
                ($inner -is [System.Management.Automation.Language.VariableExpressionAst] -and $inner.VariablePath.UserPath -eq 'null')
            if (-not $through) { break }
            $default = $inner
        }
        # [array] is a list type too, though its IsArray is false (#394).
        $isList = $p.StaticType.IsArray -or $p.StaticType -eq [array]
        if ($default -is [System.Management.Automation.Language.VariableExpressionAst] -and $default.VariablePath.UserPath -eq 'null') {
            $unwritten.Add("-${name}: its default is `$null, which is no value"); continue
        }
        if ($default -is [System.Management.Automation.Language.HashtableAst]) {
            $unwritten.Add("-${name}: its default is a hashtable, $shown, a shape -Defaults does not read"); continue
        }
        $elements = $null
        $computed = $false
        $single = $false
        # Assigned in each branch: an if that yields an empty array, as @()'s, assigns $null.
        $statements = $null
        if ($default -is [System.Management.Automation.Language.ArrayExpressionAst]) { $statements = @($default.SubExpression.Statements) }
        elseif ($default -is [System.Management.Automation.Language.ParenExpressionAst]) { $statements = @($default.Pipeline) }
        if ($null -ne $statements) {
            $elements = @(foreach ($s in $statements) {
                    $x = if ($s -is [System.Management.Automation.Language.PipelineAst] -and @($s.PipelineElements).Count -eq 1 -and
                        $s.PipelineElements[0] -is [System.Management.Automation.Language.CommandExpressionAst]) { $s.PipelineElements[0].Expression }
                    if ($x -is [System.Management.Automation.Language.ArrayLiteralAst]) { $x.Elements } elseif ($x) { $x } else { $computed = $true }
                })
            # A parenthesised default is a list as a comma list, or as one element on an
            # array-typed parameter; one element on another is a value in parentheses.
            $single = $default -is [System.Management.Automation.Language.ParenExpressionAst] -and $elements.Count -lt 2 -and -not $isList
        }
        elseif ($isList) { $elements = @($default) }
        # One written-out value in parentheses, a constant, $true or $false, is named by its
        # shape before the computed test, which reads $true as a variable (#394).
        $isBool = { param($e) $e -is [System.Management.Automation.Language.VariableExpressionAst] -and $e.VariablePath.UserPath -in 'true', 'false' }
        # A parenthesised default has one statement, which gives its expression, the elements of a
        # comma list, at least one, or none and is computed: so one not computed, of fewer than
        # two elements, has one (#416).
        if ($single -and -not $computed -and ((& $isConstant $elements[0]) -or (& $isBool $elements[0]))) {
            $unwritten.Add("-${name}: its default is a value in parentheses, $shown, a shape -Defaults does not read"); continue
        }
        if ($null -ne $elements) {
            if ($computed -or @($elements | Where-Object { -not ((& $isConstant $_) -or (& $isBool $_)) })) {
                $unwritten.Add("-${name}: its default is computed at run time"); continue
            }
            if (-not $elements) { $unwritten.Add("-${name}: its default is an empty list, with no element to drop"); continue }
            for ($i = 0; $i -lt $elements.Count; $i++) {
                $rest = @(for ($j = 0; $j -lt $elements.Count; $j++) { if ($j -ne $i) { $elements[$j].Extent.Text } })
                & $revert "drops $($elements[$i].Extent.Text)" "@($($rest -join ', '))"
            }
            continue
        }
        $was = $default.Extent.Text
        # A string, then any other constant, a number, as $isConstant reads them (#417).
        if ($default -is [System.Management.Automation.Language.StringConstantExpressionAst]) {
            $other = "'$("$($default.Value)-reverted" -replace "'", "''")'"
            & $revert "$was -> $other" $other
        }
        elseif ($default -is [System.Management.Automation.Language.ConstantExpressionAst]) {
            $other = "$($default.Value + 1)"
            & $revert "$was -> $other" $other
        }
        elseif ($default -is [System.Management.Automation.Language.VariableExpressionAst] -and $default.VariablePath.UserPath -in 'true', 'false') {
            $other = if ($default.VariablePath.UserPath -eq 'true') { '$false' } else { '$true' }
            & $revert "$was -> $other" $other
        }
        else { $unwritten.Add("-${name}: its default is computed at run time") }
    }
    @{ Reverts = @($reverts); Unwritten = @($unwritten) }
}

# The shapes in the order their reverts are written (#400): by where each starts, and of two that
# start together, as a chain inside one of the other operator or a type list at a chain's start,
# the outer, which ends later, first. Sort-Object without -Stable keeps tied items in their order
# only while there are few of them, so the second key is what holds it.
function Get-ShapeOrder {
    param([object[]] $Shapes)
    @($Shapes | Sort-Object { $_.Node.Extent.StartOffset }, { -$_.Node.Extent.EndOffset })
}

# The condition reverts of the script at $Script, a path from $Root (#400): one per operand of an
# -and or -or chain, that operand dropped with its operator, and one per element of a comma list
# on the right of -in or -notin, or of a comma list of type literals, that element dropped with
# its comma. Each Find is the whole lines the chain or list spans. With $Since, only an operand or
# element on a line `git diff $Since` changes. Unwritten names each shape whose Find occurs other
# than once, and each list of one element.
function Get-ConditionRevert {
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Script, [string] $Since = '')
    $file = $Script -replace '\\', '/'
    $path = Join-Path $Root $file
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "-Conditions names $Script, which is not a file in the copy." }
    $tokens = $null; $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref] $tokens, [ref] $errors)
    if ($errors) { throw "$Script does not parse, so its conditions cannot be read: $($errors[0].Message)" }
    $text = $ast.Extent.Text
    $origin = $ast.Extent.StartOffset
    $changed = $null
    if ($Since) {
        $hunks = @(git -C $Root diff -U0 $Since -- $file 2>$null)
        if ($LASTEXITCODE) { throw "-Base $Since is not a ref git can diff in the copy." }
        $changed = [System.Collections.Generic.HashSet[int]]::new()
        foreach ($h in $hunks) {
            if ($h -match '^@@ -\S+ \+(\d+)(?:,(\d+))? @@') {
                $count = if ($Matches[2]) { [int] $Matches[2] } else { 1 }
                for ($l = [int] $Matches[1]; $l -lt [int] $Matches[1] + $count; $l++) { [void] $changed.Add($l) }
            }
        }
    }
    # Each shape: the node whose lines are the Find, the operator named, and the parts to drop.
    $shapes = [System.Collections.Generic.List[hashtable]]::new()
    $inLists = [System.Collections.Generic.HashSet[object]]::new()
    $isLink = { param($n, $op) $n -is [System.Management.Automation.Language.BinaryExpressionAst] -and $n.Operator -eq $op }
    foreach ($b in @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.BinaryExpressionAst] }, $true))) {
        $op = $b.Operator
        if ($op -eq 'And' -or $op -eq 'Or') {
            # A link inside a longer chain of the same operator is read with that chain.
            if (& $isLink $b.Parent $op) { continue }
            $parts = [System.Collections.Generic.List[object]]::new()
            $walk = { param($n) if (& $isLink $n $op) { & $walk $n.Left; & $walk $n.Right } else { $parts.Add($n) } }
            & $walk $b
            $shapes.Add(@{ Node = $b; Op = $b.ErrorPosition.Text; Parts = @($parts) })
        }
        elseif (($op -eq 'Iin' -or $op -eq 'Inotin') -and $b.Right -is [System.Management.Automation.Language.ArrayLiteralAst]) {
            [void] $inLists.Add($b.Right)
            $shapes.Add(@{ Node = $b.Right; Op = $b.ErrorPosition.Text; Parts = @($b.Right.Elements) })
        }
    }
    foreach ($l in @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.ArrayLiteralAst] }, $true))) {
        if ($inLists.Contains($l) -or @($l.Elements | Where-Object { $_ -isnot [System.Management.Automation.Language.TypeExpressionAst] })) { continue }
        $shapes.Add(@{ Node = $l; Op = 'type list'; Parts = @($l.Elements) })
    }
    $reverts = [System.Collections.Generic.List[hashtable]]::new()
    $unwritten = [System.Collections.Generic.List[string]]::new()
    $skipped = [System.Collections.Generic.List[string]]::new()
    foreach ($s in @(Get-ShapeOrder -Shapes @($shapes))) {
        $parts = $s.Parts
        $drops = @(for ($i = 0; $i -lt $parts.Count; $i++) {
                $lines = $parts[$i].Extent.StartLineNumber..$parts[$i].Extent.EndLineNumber
                if ($null -eq $changed -or @($lines | Where-Object { $changed.Contains($_) })) { $i }
            })
        # By its count: a lone index 0 reads false.
        if (-not $drops.Count) { continue }
        $line = $s.Node.Extent.StartLineNumber
        # A self-test's verdict holds with any of its operands dropped, so no self-test can fail
        # such a revert (#407).
        if ($s.Node -is [System.Management.Automation.Language.BinaryExpressionAst] -and $s.Node.Operator -eq 'And' -and
            (Test-SelfTestRegion -Node $s.Node) -and (Test-Verdict -Chain $s.Node)) {
            $skipped.Add("line $line, $($parts.Count) operand(s)"); continue
        }
        # A list of one element, as ,'a', has nothing left once that is dropped.
        if ($parts.Count -lt 2) { $unwritten.Add("line $line, a $($s.Op) of one element"); continue }
        # The whole lines the shape spans, so that the Find is more likely to occur once. \z, as $
        # also matches before a last line break, which a shape at a line's start follows.
        $start = $s.Node.Extent.StartOffset - $origin; $end = $s.Node.Extent.EndOffset - $origin
        $from = $start - [regex]::Match($text.Substring(0, $start), '[^\r\n]*\z').Length
        $to = $end + [regex]::Match($text.Substring($end), '^[^\r\n]*').Length
        $find = $text.Substring($from, $to - $from)
        $count = Get-OccurrenceCount -Text $text -Find $find
        if ($count -ne 1) { $unwritten.Add("line $line, a $($s.Op) whose Find occurs $count times"); continue }
        foreach ($i in $drops) {
            # The first part goes with the operator or comma after it; any other, with the one
            # before.
            $cut = if ($i -eq 0) { @($parts[0].Extent.StartOffset, $parts[1].Extent.StartOffset) } else { @($parts[$i - 1].Extent.EndOffset, $parts[$i].Extent.EndOffset) }
            $a = $cut[0] - $origin - $from; $z = $cut[1] - $origin - $from
            $shown = $parts[$i].Extent.Text -replace '\s+', ' '
            $reverts.Add(@{ Name = "condition ${file}:$($parts[$i].Extent.StartLineNumber) $($s.Op) drops $shown"; File = $file; Find = $find
                    Replace = $find.Substring(0, $a) + $find.Substring($z); SelfTest = $file; Lines = @($find -split '\r?\n').Count })
        }
    }
    # Two reverts that drop the same text on one line are told apart by their order there.
    foreach ($g in @($reverts | Group-Object -CaseSensitive { $_.Name } | Where-Object Count -gt 1)) {
        $n = 0
        foreach ($r in $g.Group) { $n++; $r.Name += " ($n of $($g.Count))" }
    }
    @{ Reverts = @($reverts); Unwritten = @($unwritten); Skipped = @($skipped) }
}

# Whether $Node is inside a script's self-test (#407): the clause of an if whose condition is
# $SelfTest, or a function named Invoke-SelfTest.
function Test-SelfTestRegion {
    param([Parameter(Mandatory)] [System.Management.Automation.Language.Ast] $Node)
    for ($p = $Node.Parent; $p; $p = $p.Parent) {
        if ($p -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $p.Name -eq 'Invoke-SelfTest') { return $true }
        # A clause's block is the Item2 its parent if names; no other node is.
        if ($p.Parent -is [System.Management.Automation.Language.IfStatementAst]) {
            foreach ($clause in $p.Parent.Clauses) {
                if ([object]::ReferenceEquals($clause.Item2, $p) -and $clause.Item1.Extent.Text -eq '$SelfTest') { return $true }
            }
        }
    }
    $false
}

# The statement $Expression is the whole of, as `$a -and $b` on a line of its own, or nothing.
function Get-ExpressionStatement {
    param([System.Management.Automation.Language.Ast] $Expression)
    $command = $Expression.Parent
    if ($command -isnot [System.Management.Automation.Language.CommandExpressionAst]) { return }
    $pipe = $command.Parent
    if ($pipe -is [System.Management.Automation.Language.PipelineAst] -and @($pipe.PipelineElements).Count -eq 1) { $pipe }
}

# Whether the -and chain $Chain is a self-test's verdict (#407, #411): the last statement of a
# script block that is a hashtable's value under a string key, as `Test = { }` or a case named by
# its key; the whole of a parenthesised argument to a command invoked with & on a variable, as
# `& $check '<name>' (<chain>)`; or the value assigned to a variable that its scope reads only as
# a truth value: an if's condition, the operand of -not or ! where that operator is no operand of
# an -and verdict (#488), as `if (-not $ok)`, or an operand of an -and chain that is itself a
# verdict, as `$under` in `$code -eq 0 -and $under`. A read as `-not $v` in an -and verdict means
# $v is meant to be false, so its chain keeps its reverts, and so does the chain of a variable
# read in that one. $Seen holds the chains being
# asked about on the way down, so a variable read in its own chain, or two each read in the
# other's, end the asking; a chain reached again by another path, as `$v -and $x -and $v`, is
# asked again.
function Test-Verdict {
    param([Parameter(Mandatory)] [System.Management.Automation.Language.Ast] $Chain,
        [System.Collections.Generic.HashSet[object]] $Seen = [System.Collections.Generic.HashSet[object]]::new())
    if (-not $Seen.Add($Chain)) { return $false }
    try { Test-VerdictOnce -Chain $Chain -Seen $Seen } finally { [void] $Seen.Remove($Chain) }
}

# Test-Verdict's asking of one chain, with $Chain in $Seen.
function Test-VerdictOnce {
    param([Parameter(Mandatory)] [System.Management.Automation.Language.Ast] $Chain,
        [Parameter(Mandatory)] [System.Collections.Generic.HashSet[object]] $Seen)
    # An assignment holds its value as an expression statement with no pipeline round it.
    $statement = if ($Chain.Parent.Parent -is [System.Management.Automation.Language.AssignmentStatementAst]) { $Chain.Parent } else { Get-ExpressionStatement $Chain }
    if (-not $statement) { return $false }
    $holder = $statement.Parent
    if ($holder -is [System.Management.Automation.Language.ParenExpressionAst]) {
        $command = $holder.Parent
        return $command -is [System.Management.Automation.Language.CommandAst] -and $command.InvocationOperator -eq 'Ampersand' -and
            $command.CommandElements[0] -is [System.Management.Automation.Language.VariableExpressionAst]
    }
    if ($holder -is [System.Management.Automation.Language.NamedBlockAst] -and [object]::ReferenceEquals(@($holder.Statements)[-1], $statement)) {
        $block = $holder.Parent.Parent
        $value = if ($block -is [System.Management.Automation.Language.ScriptBlockExpressionAst]) { Get-ExpressionStatement $block }
        # None where the block is assigned, as `$t = { ... }`, not a statement of its own.
        if ($value -and $value.Parent -is [System.Management.Automation.Language.HashtableAst]) {
            foreach ($pair in $value.Parent.KeyValuePairs) {
                if ([object]::ReferenceEquals($pair.Item2, $value) -and $pair.Item1 -is [System.Management.Automation.Language.StringConstantExpressionAst]) { return $true }
            }
        }
        return $false
    }
    # The chain is the assignment's Right, as its Left is never an -and chain.
    if ($holder -isnot [System.Management.Automation.Language.AssignmentStatementAst] -or $holder.Operator -ne 'Equals' -or
        $holder.Left -isnot [System.Management.Automation.Language.VariableExpressionAst]) { return $false }
    $name = $holder.Left.VariablePath.UserPath
    $scope = $holder.Parent
    while ($scope -isnot [System.Management.Automation.Language.ScriptBlockAst]) { $scope = $scope.Parent }
    # A variable whose parent is an assignment is its Left, as a Right is a statement: a write.
    $reads = @($scope.FindAll({ param($n)
                $n -is [System.Management.Automation.Language.VariableExpressionAst] -and $n.VariablePath.UserPath -eq $name -and
                $n.Parent -isnot [System.Management.Automation.Language.AssignmentStatementAst] }, $true))
    if (-not $reads) { return $false }
    foreach ($r in $reads) {
        $negated = $r.Parent -is [System.Management.Automation.Language.UnaryExpressionAst] -and $r.Parent.TokenKind -in 'Not', 'Exclaim'
        # Under -not that is itself an operand of an -and verdict, as `$code -eq 0 -and -not $v`,
        # the variable is meant to be false, and a revert of its chain can fail the verdict (#488).
        if ($negated) {
            $top = Get-AndChainTop $r.Parent
            if ($top -and (Test-Verdict -Chain $top -Seen $Seen)) { return $false }
        }
        # A pipeline whose parent is an if is one of its conditions; its bodies are blocks.
        $condition = Get-ExpressionStatement $r
        $tested = $condition -and $condition.Parent -is [System.Management.Automation.Language.IfStatementAst]
        # An operand of an -and chain, read whole from its top link, that is a verdict too: the
        # chain holds with the variable dropped to true, so its reverts are a verdict's.
        $top = Get-AndChainTop $r
        $operand = $top -and (Test-Verdict -Chain $top -Seen $Seen)
        if (-not ($negated -or $tested -or $operand)) { return $false }
    }
    $true
}

# The top link of the -and chain $Operand is an operand of, climbed through -and links only, or
# nothing where its parent is no -and link.
function Get-AndChainTop {
    param([Parameter(Mandatory)] [System.Management.Automation.Language.Ast] $Operand)
    $top = $null
    for ($p = $Operand.Parent; $p -is [System.Management.Automation.Language.BinaryExpressionAst] -and $p.Operator -eq 'And'; $p = $p.Parent) { $top = $p }
    $top
}

# git's standard output, its error output printed and kept off the error stream, its exit code left
# in $LASTEXITCODE as the verdict. In a -Parallel runspace a line on the error stream reaches the
# caller as an error, which ends the whole run, though git exited 0 (a warning, GIT_TRACE). The
# arguments come as one list, not by $args, which drops a function's first bare -- (#601).
function Invoke-GitOutput {
    param([Parameter(Mandatory)] [string[]] $GitArgs)
    $all = @(git @GitArgs 2>&1)
    foreach ($line in $all) {
        if ($line -is [System.Management.Automation.ErrorRecord]) { Write-Host "revert-run: git: $line" } else { $line }
    }
}

# What is uncommitted or untracked in the copy, one path to a line, or nothing.
function Get-DirtyPath {
    param([Parameter(Mandatory)] [string] $Root)
    $status = @(Invoke-GitOutput -GitArgs '-C', $Root, 'status', '--porcelain', '--untracked-files=all')
    if ($LASTEXITCODE) { throw "git status failed in $Root; is it a git working tree?" }
    $status | Where-Object { $_ } | ForEach-Object { $_.Substring(3) }
}

# How many times $Find stands in $Text, matched with case.
function Get-OccurrenceCount {
    param([string] $Text, [string] $Find)
    $count = 0; $at = 0
    while (($at = $Text.IndexOf($Find, $at, [StringComparison]::Ordinal)) -ge 0) { $count++; $at += $Find.Length }
    $count
}

# The self-test's result from its exit code and what it printed: fails, passes or crashed, and
# its last summary line.
function Get-RevertResult {
    param([int] $ExitCode, [string] $Said)
    $summary = @([regex]::Matches($Said, '(?m)^(OK|FAILED) - self-test.*$') | ForEach-Object { $_.Value.TrimEnd() })
    $last = if ($summary) { $summary[-1] } else { '' }
    $result = if ($last -like 'FAILED*' -and $ExitCode) { 'fails' } elseif ($last -like 'OK*' -and -not $ExitCode) { 'passes' } else { 'crashed' }
    @{ Result = $result; Summary = $last }
}

# A revert's self-test, `pwsh -NoProfile -File <SelfTest> -SelfTest <Arguments>` from $Root,
# killed with its child processes once it has run $TimeoutSeconds (#424): its exit code, its
# output, stdout then stderr, whether it timed out, whether a pipe was still held open
# $HELD_SECONDS after it ended, which leaves that pipe's output out, and the seconds it ran.
$HELD_SECONDS = 5
function Invoke-BoundedSelfTest {
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $SelfTest, [object[]] $Arguments = @(),
        [Parameter(Mandatory)] [int] $TimeoutSeconds)
    # The pwsh `& pwsh` would run, by the command lookup's PATH.
    $start = [Diagnostics.ProcessStartInfo]::new((Get-Command pwsh -CommandType Application | Select-Object -First 1).Source)
    foreach ($a in '-NoProfile', '-File', $SelfTest, '-SelfTest') { $start.ArgumentList.Add($a) }
    # Not @($Arguments): of $null, as an if that yields @() assigns, that is one element, handed
    # on as an empty string the self-test binds to its first positional parameter.
    foreach ($a in $Arguments) { $start.ArgumentList.Add([string] $a) }
    $start.WorkingDirectory = $Root
    $start.RedirectStandardOutput = $true; $start.RedirectStandardError = $true; $start.UseShellExecute = $false
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $process = [Diagnostics.Process]::Start($start)
    # Both read as they come, so that neither pipe fills and stalls the self-test.
    $out = $process.StandardOutput.ReadToEndAsync(); $err = $process.StandardError.ReadToEndAsync()
    $inTime = $process.WaitForExit($TimeoutSeconds * 1000)
    if (-not $inTime) { $process.Kill($true); $process.WaitForExit() }
    $clock.Stop()
    # A process the self-test started and left running holds its pipes open after it ends, and a
    # read to their end would wait as long: past a few seconds, a pipe still open is not waited for.
    $closed = [Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]] @($out, $err), $HELD_SECONDS * 1000)
    @{ Code = $(if ($inTime) { $process.ExitCode } else { $null }); Said = (@($out, $err) | Where-Object IsCompleted | ForEach-Object Result) -join ''
        TimedOut = -not $inTime; Held = -not $closed; Seconds = $clock.Elapsed.TotalSeconds.ToString('0.0', [cultureinfo]::InvariantCulture) }
}

# One revert applied, run and restored; returns its row, which names a restore that failed.
function Invoke-Revert {
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [hashtable] $Revert, [Parameter(Mandatory)] [int] $TimeoutSeconds,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [System.Collections.Generic.HashSet[string]] $Tracked)
    # Unrestored: why the file could not be written back, which stops the run whatever git sees.
    $row = @{ Name = $Revert.Name; Result = 'refused'; Exit = ''; Summary = ''; Unrestored = '' }
    $lines = if ($Revert.ContainsKey('Lines')) { [int] $Revert.Lines } else { 1 }
    $find = [string] $Revert.Find; $replace = [string] $Revert.Replace
    # An empty Find occurs everywhere, and counting it would never end.
    if (-not $find) { $row.Summary = 'Find is empty'; return $row }
    # Only a file git tracks under this very name, of the names `git ls-files` gave the run, can be
    # checked clean by git after its restore: not one outside the copy, an untracked one, or one
    # named in another case, which Windows would let be written (#422).
    $file = $Revert.File -replace '\\', '/'
    if (-not $Tracked.Contains($file)) { $row.Summary = "$($Revert.File) is not a file git tracks in the copy under that name"; return $row }
    $path = Join-Path $Root $file
    $bytes = [IO.File]::ReadAllBytes($path)
    $bom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
    $text = [Text.UTF8Encoding]::new($false).GetString($bytes, $(if ($bom) { 3 } else { 0 }), $bytes.Length - $(if ($bom) { 3 } else { 0 }))
    # A line break in the list, LF or CRLF, is read as the file's own.
    $find = $find -replace '\r\n', "`n"; $replace = $replace -replace '\r\n', "`n"
    if ($text.Contains("`r`n")) { $find = $find -replace '\n', "`r`n"; $replace = $replace -replace '\n', "`r`n" }
    $count = Get-OccurrenceCount -Text $text -Find $find
    if ($count -ne 1) { $row.Summary = "Find occurs $count times in $file, not once"; return $row }
    $at = $text.IndexOf($find, [StringComparison]::Ordinal)
    $edited = $text.Substring(0, $at) + $replace + $text.Substring($at + $find.Length)
    [IO.File]::WriteAllText($path, $edited, [Text.UTF8Encoding]::new($bom))
    try {
        # One call prints both, the numstat line first, then the stat's (#422). The stat is of the
        # file alone, which on a copy checked clean before each revert is the whole copy's.
        $diff = @(Invoke-GitOutput -GitArgs '-C', $Root, 'diff', '--numstat', '--stat', '--', $file)
        if ($LASTEXITCODE) { throw "git diff --numstat --stat -- $file failed in $Root." }
        $numstat = if ($diff) { "$($diff[0])".Trim() } else { '' }
        $counts = if ($numstat) { @($numstat -split '\s+')[0..1] } else { '0', '0' }
        # git counts no lines of a file it reads as binary, and prints - for each.
        if ($counts -contains '-') { $row.Summary = "git reads $file as binary, so its changed lines cannot be counted"; return $row }
        $added, $removed = $counts | ForEach-Object { [int] $_ }
        if (-not ($added -or $removed)) { $row.Summary = 'the edit changes no line'; return $row }
        if ($added -gt $lines -or $removed -gt $lines) { $row.Summary = "the edit changes $added added and $removed removed lines, more than Lines = $lines"; return $row }
        # One Write-Host, one record: under -Parallel another revert's lines cannot come between.
        Write-Host ((@("revert-run: $($Revert.Name), git -C <copy> diff --stat -- ${file}:") + @($diff | Select-Object -Skip 1 | ForEach-Object { "    $_" })) -join "`n")
        $extra = if ($Revert.ContainsKey('Args')) { @($Revert.Args) } else { @() }
        $ran = Invoke-BoundedSelfTest -Root $Root -SelfTest (Join-Path $Root $Revert.SelfTest) -Arguments $extra -TimeoutSeconds $TimeoutSeconds
        if ($ran.TimedOut) { $row.Result = 'timed out'; $row.Summary = "killed after $($ran.Seconds) s, at the limit of $TimeoutSeconds s" }
        elseif ($ran.Held) {
            $row.Result = 'crashed'; $row.Exit = "$($ran.Code)"
            $row.Summary = "its output was still held open $HELD_SECONDS s after it exited, by a process it left running"
        }
        else {
            $judged = Get-RevertResult -ExitCode $ran.Code -Said $ran.Said
            $row.Result = $judged.Result; $row.Exit = "$($ran.Code)"; $row.Summary = $judged.Summary
        }
        $row
    }
    # The bytes read before the edit, written back (#422): on a copy checked clean they are the file
    # as it stood, and the status the run reads after each revert catches one git holds otherwise.
    # A write that fails is noted on the row, the row given already, so the revert keeps it, and
    # the run stops after it on Unrestored, not on git's status, which a self-test can blind, as
    # by marking the file skip-worktree (#601).
    finally {
        try { [IO.File]::WriteAllBytes($path, $bytes) }
        catch {
            $row.Unrestored = $_.Exception.Message; $row.Summary = "$($row.Summary); $file could not be restored: $($row.Unrestored)"
            # Printed too: where the try threw before giving the row, no one reads the row.
            Write-Host "revert-run: $($Revert.Name), $file could not be restored: $($row.Unrestored)"
        }
    }
}

# The rows as a Markdown table, for a review comment.
function Format-RevertTable {
    param([object[]] $Rows)
    '| Revert | Result | Exit | Summary line |'
    '|---|---|---|---|'
    foreach ($r in $Rows) { "| $($r.Name) | $($r.Result) | $($r.Exit) | $(($r.Summary -replace '\|', '\|')) |" }
}

# A revert's line in the report, as it is printed when its self-test has run.
function Format-RevertLine {
    param([Parameter(Mandatory)] [hashtable] $Row)
    "revert-run: $($Row.Name) -- $($Row.Result)$(if ($Row.Exit) { " (exit $($Row.Exit))" }): $($Row.Summary)"
}

# The lines of the rows from index $From on, in their order, skipping each missing one: those
# after a revert that was not run, which waited on its row (#601).
function Write-RemainingRevertLine {
    param([Parameter(Mandatory)] [AllowEmptyCollection()] [AllowNull()] [object[]] $Rows, [Parameter(Mandatory)] [int] $From)
    for ($i = $From; $i -lt $Rows.Count; $i++) { if ($Rows[$i]) { Write-Host (Format-RevertLine -Row $Rows[$i]) } }
}

# The reverts to run in $Root, the list's then those -Defaults and -Conditions write, and the names
# git tracks there; throws where the copy is dirty or a script named yields no revert.
function Get-RevertSet {
    param([Parameter(Mandatory)] [string] $Root, [object[]] $Listed = @(), [string[]] $Defaults = @(), [string[]] $Conditions = @(), [string] $Since = '')
    $dirty = @(Get-DirtyPath -Root $Root)
    if ($dirty) { throw "the copy $Root has uncommitted changes, so no revert was run: $($dirty -join ', ')" }
    $all = [System.Collections.Generic.List[object]]::new()
    foreach ($r in $Listed) { $all.Add($r) }
    foreach ($script in $Defaults) {
        $written = Get-DefaultRevert -Root $Root -Script $script
        Write-Host "revert-run: $($written.Reverts.Count) default revert(s) written for $script."
        foreach ($u in $written.Unwritten) { Write-Host "revert-run: $script, not written: $u." }
        # A script named that yields no revert is a step that read nothing (#383).
        if (-not $written.Reverts) { throw "-Defaults names $script, for which no default revert could be written, so no revert was run." }
        foreach ($r in $written.Reverts) { $all.Add($r) }
    }
    foreach ($script in $Conditions) {
        $written = Get-ConditionRevert -Root $Root -Script $script -Since $Since
        Write-Host "revert-run: $($written.Reverts.Count) condition revert(s) written for $script$(if ($Since) { ", on lines changed since $Since" })."
        foreach ($u in $written.Unwritten) { Write-Host "revert-run: $script, not written: $u." }
        foreach ($v in $written.Skipped) { Write-Host "revert-run: $script, skipped as a verdict: $v" }
        # As for -Defaults, a script named that yields no revert read nothing.
        if (-not $written.Reverts) { throw "-Conditions names $script, for which no condition revert could be written$(if ($Since) { " on lines changed since $Since" }), so no revert was run." }
        foreach ($r in $written.Reverts) { $all.Add($r) }
    }
    # The names git tracks, read once for every revert (#422), matched with case as git gives them.
    $tracked = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $names = @(git -C $Root ls-files)
    if ($LASTEXITCODE) { throw "git ls-files failed in $Root." }
    foreach ($t in $names) { [void] $tracked.Add($t) }
    @{ All = $all; Tracked = $tracked }
}

# The reverts run one at a time in $Root: the rows, printed as they go and as a table; throws where
# the copy is left dirty.
function Invoke-SerialRevertSet {
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]] $All,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [System.Collections.Generic.HashSet[string]] $Tracked, [Parameter(Mandatory)] [int] $TimeoutSeconds)
    Write-Host "revert-run: each self-test run is limited to $TimeoutSeconds s, by -TimeoutSeconds."
    $rows = [System.Collections.Generic.List[object]]::new()
    try {
        foreach ($r in $All) {
            $row = Invoke-Revert -Root $Root -Revert $r -TimeoutSeconds $TimeoutSeconds -Tracked $Tracked # strict-lists: one
            $rows.Add($row)
            Write-Host (Format-RevertLine -Row $row)
            if ($row.Unrestored) { throw "after $($row.Name) the copy could not be restored, so no later revert was run: $($row.Unrestored)" }
            $left = @(Get-DirtyPath -Root $Root)
            if ($left) { throw "after $($row.Name) the copy is left dirty, so no later revert was run: $($left -join ', ')" }
        }
    }
    finally {
        Write-Host ''
        Format-RevertTable -Rows $rows | ForEach-Object { Write-Host $_ }
    }
    $rows
}

# The reverts run at once, each on whichever of the clones $Roots is free, as many at a time as
# there are clones (#599): the rows in $All's order, each line printed once those before it are, and
# a table. A clone left dirty, or a revert that could not be run, stops any further revert from
# starting on any clone, but for one already past the stop check, and the run then throws, naming
# each.
function Invoke-ParallelRevertSet {
    param([Parameter(Mandatory)] [string[]] $Roots, [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]] $All,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [System.Collections.Generic.HashSet[string]] $Tracked, [Parameter(Mandatory)] [int] $TimeoutSeconds)
    Write-Host "revert-run: each self-test run is limited to $TimeoutSeconds s, by -TimeoutSeconds; -Parallel runs up to $($Roots.Count) at once, on $($Roots.Count) clone(s), no two on one at once."
    $free = [System.Collections.Concurrent.ConcurrentQueue[string]]::new()
    foreach ($r in $Roots) { $free.Enqueue($r) }
    # Why the run stops, one entry per runspace that stopped it, so none overwrites another's.
    $stops = [System.Collections.Concurrent.ConcurrentQueue[string]]::new()
    # Every function this script defines, by its text, as a runspace starts with none of them: so a
    # helper Invoke-Revert comes to call needs no list kept by hand.
    $defs = @{}
    foreach ($f in @(Get-ChildItem -Path function: | Where-Object { $_.ScriptBlock.File -eq $PSCommandPath })) { $defs[$f.Name] = $f.ScriptBlock.ToString() }
    $held = $HELD_SECONDS
    $rows = [object[]]::new($All.Count)
    $printed = 0
    $items = for ($i = 0; $i -lt $All.Count; $i++) { @{ Index = $i; Revert = $All[$i] } }
    try {
        $items | ForEach-Object -ThrottleLimit $Roots.Count -Parallel {
            Set-StrictMode -Version Latest
            $ErrorActionPreference = 'Stop'
            foreach ($k in ($using:defs).Keys) { Set-Item -LiteralPath "function:$k" -Value ([scriptblock]::Create(($using:defs)[$k])) }
            $HELD_SECONDS = $using:held
            $stops = $using:stops
            $item = $_
            # A clone left dirty starts no further revert, on any clone. A stop recorded between
            # this check and the dequeue below is not seen: that revert takes a clean clone, runs.
            if ($stops.Count) { return }
            $root = $null
            # As many run at once as there are clones, and each puts its clone back before it ends.
            if (-not ($using:free).TryDequeue([ref] $root)) { $stops.Enqueue('no clone was free for a revert, so no later revert was run'); return }
            $row = $null
            try {
                $row = Invoke-Revert -Root $root -Revert $item.Revert -TimeoutSeconds $using:TimeoutSeconds -Tracked $using:Tracked # strict-lists: one
                # The row first, so a revert that ran keeps it where the check below throws.
                @{ Index = $item.Index; Row = $row }
                if ($row.Unrestored) { $stops.Enqueue("after $($row.Name) the clone $root could not be restored, so no further revert was admitted: $($row.Unrestored)"); return }
                $left = @(Get-DirtyPath -Root $root)
                if ($left) { $stops.Enqueue("after $($row.Name) the clone $root is left dirty, so no further revert was admitted: $($left -join ', ')") }
                else { ($using:free).Enqueue($root) }
            }
            catch {
                $why = if ($row) { "after $($row.Name) the clone $root could not be checked clean" } else { "$($item.Revert.Name) could not be run on the clone $root" }
                $stops.Enqueue("$why, so no further revert was admitted: $($_.Exception.Message)")
            }
        } | ForEach-Object {
            $row = $_.Row
            if ($row.Result -eq 'timed out') { $row.Summary += '; under -Parallel, so the other runs'' load may have caused it: rerun it alone' }
            $rows[$_.Index] = $row
            while ($printed -lt $rows.Count -and $rows[$printed]) { Write-Host (Format-RevertLine -Row $rows[$printed]); $printed++ }
        }
    }
    finally {
        Write-RemainingRevertLine -Rows $rows -From $printed
        Write-Host ''
        Format-RevertTable -Rows @($rows | Where-Object { $_ }) | ForEach-Object { Write-Host $_ }
    }
    if ($stops.Count) { throw (@($stops) -join '; ') }
    @($rows | Where-Object { $_ })
}

# The reverts of the list at $ListPath, each checked for the fields a revert needs; throws where
# the list cannot be read, holds none, or one lacks a field. Read before any clone is made, so a
# list that fails leaves none behind.
function Read-RevertList {
    param([Parameter(Mandatory)] [string] $ListPath)
    $data = try { Import-PowerShellDataFile -LiteralPath $ListPath } catch { throw "the list $ListPath cannot be read: $($_.Exception.Message)" }
    if (-not $data.ContainsKey('Reverts') -or -not @($data.Reverts)) { throw "the list $ListPath holds no Reverts." }
    foreach ($r in @($data.Reverts)) {
        $missing = @('Name', 'File', 'Find', 'Replace', 'SelfTest' | Where-Object { -not ($r -is [hashtable] -and $r.ContainsKey($_)) })
        if ($missing) { throw "a revert in $ListPath lacks $($missing -join ', ')." }
        $r
    }
}

# The copy made where -Copy is left out (#467): a clone of the HEAD of the repository $From is in,
# in a new folder under $Parent, detached at that commit. It says the clone's path and the commit,
# and what of the caller's tree is not in it; returns the clone's path, and throws where $From is
# in no repository or the clone fails. git rev-parse prints nothing where it fails, so an empty
# answer is the test of each. With $Commit, a further clone for -Parallel (#599): of that commit,
# not of HEAD, which may have moved since the first, and with the caller's tree not named again.
# With $Expect, -Head's full ID (#600): a HEAD at another commit is refused before the clone, and
# the clone, once checked out, is compared before it is said to be made. Each clone is added to
# $Clones as soon as git has made it, so one whose checkout fails, or that is refused, is named as
# kept.
function New-HeadClone {
    param([Parameter(Mandatory)] [string] $From, [Parameter(Mandatory)] [string] $Parent, [string] $Commit = '', [string] $Expect = '',
        [Parameter(Mandatory)] [AllowEmptyCollection()] [System.Collections.Generic.List[string]] $Clones)
    $top = "$(git -C $From rev-parse --show-toplevel 2>$null)".Trim()
    if (-not $top) { throw "no -Copy was given, and none could be made: $From is not in a git repository." }
    $head = if ($Commit) { $Commit } else { "$(git -C $top rev-parse --verify --quiet 'HEAD^{commit}' 2>$null)".Trim() }
    if ($Expect -and -not $head) { throw "-Head names $Expect, but HEAD of $top is no commit, so no clone was made and no revert was run." }
    if (-not $head) { throw "no -Copy was given, and none could be made: $top has no commit at HEAD." }
    # A further clone's $Commit is read from the first clone, which $Clones holds first.
    if ($Expect -and $head -cne $Expect -and $Commit) {
        throw "-Head names $Expect, but the first clone $($Clones[0]) holds $head at HEAD, so no further clone was made and no revert was run."
    }
    if ($Expect -and $head -cne $Expect) { throw "-Head names $Expect, but HEAD of $top is $head, so no clone was made and no revert was run." }
    # The run's first line, as #600's brief asks: the commit checked, before the clone is made.
    if ($Expect -and -not $Commit) { Write-Host "revert-run: HEAD of $top, $head, is the commit -Head names." }
    $clone = Join-Path $Parent "revert-run-copy-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    # A clone takes a detached HEAD's commit as well as the branches, so HEAD is checked out by SHA.
    foreach ($step in @(@('clone', '--quiet', '--no-checkout', $top, $clone),
            @('-C', $clone, '-c', 'advice.detachedHead=false', 'checkout', '--quiet', '--detach', $head))) {
        $said = & git @step 2>&1
        $made = $step[0] -ceq 'clone'
        if ($LASTEXITCODE) {
            $what = if ($made) { 'none could be made' } else { "the clone $clone could not be checked out" }
            throw "no -Copy was given, and ${what}: git $($step -join ' ') failed: $($said -join ' ')"
        }
        if ($made) { $Clones.Add($clone) }
    }
    if ($Expect) { Assert-HeadAt -Root $clone -Expect $Expect -Kind 'clone' }
    if ($Commit) { Write-Host "revert-run: -Parallel: cloned $head again, from $top, into $clone." }
    else { Write-Host "revert-run: no -Copy given: cloned HEAD of $top, $head, into $clone." }
    if ($Commit) { return $clone }
    $left = @(Get-DirtyPath -Root $top)
    if ($left) { Write-Host "revert-run: what is uncommitted or untracked in $top is not in the clone: $($left -join ', ')." }
    $clone
}

# The HEAD of $Root, the copy or a clone as $Kind says, once it is checked out, against -Head's
# full ID (#600): refused where it is another commit or none, else said.
function Assert-HeadAt {
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Expect, [Parameter(Mandatory)] [string] $Kind)
    $at = "$(git -C $Root rev-parse --verify --quiet 'HEAD^{commit}' 2>$null)".Trim()
    if ($at -cne $Expect) { throw "-Head names $Expect, but the $Kind $Root holds $(if ($at) { $at } else { 'no commit' }) at HEAD, so no revert was run." }
    Write-Host "revert-run: the $Kind's HEAD, $at, is the commit -Head names."
}

# The run as the command line gives it, its summary line printed: returns the exit code, 1 where
# the run throws, else 0. The self-test calls it in its own process (#422). With no $Copy, the run
# is on a clone of $From's HEAD under $CloneParent, kept and named again at the end (#467); with
# $Parallel, on as many clones of its commit as $ThrottleLimit runs at once (#599).
$DEFAULT_THROTTLE = 2
function Invoke-Main {
    param([string] $Copy = '', [string] $List = '', [string[]] $Defaults = @(), [string[]] $Conditions = @(), [string] $Base = '',
        [Parameter(Mandatory)] [int] $TimeoutSeconds, $Head = $null, [switch] $Parallel, [int] $ThrottleLimit = 0,
        [string] $From = (Get-Location).Path, [string] $CloneParent = [IO.Path]::GetTempPath())
    $clones = [System.Collections.Generic.List[string]]::new()
    # The clones made, named where the run ends, one or several.
    $kept = { if ($clones.Count -eq 1) { Write-Host "revert-run: the clone is kept at $($clones[0])." }
        elseif ($clones.Count) { Write-Host "revert-run: the clones are kept at $($clones -join ', ')." } }
    try {
        # What can be read without the copy is read first, so a run that fails on it makes no clone.
        if (-not $List -and -not $Defaults -and -not $Conditions) { throw 'give -List, -Defaults, -Conditions or more than one, so there is a revert to run.' }
        if ($Base -and -not $Conditions) { throw '-Base limits -Conditions, which is not given.' }
        if ($Parallel -and $Copy) { throw '-Parallel makes a clone of its own for each revert it runs at once, so it takes no -Copy: give one or the other.' }
        if ($ThrottleLimit -and -not $Parallel) { throw '-ThrottleLimit caps -Parallel, which is not given.' }
        # -Head resolved once, in the repository the run starts from (#600); --end-of-options, so a
        # -Head starting with - is read as a revision.
        # $null is not given; a [string] would make it '', which is given empty.
        $expect = ''
        if ($null -ne $Head -and -not "$Head".Trim()) { throw '-Head is given but empty, so it names no commit and no revert was run.' }
        if ($null -ne $Head) {
            $top = "$(git -C $From rev-parse --show-toplevel 2>$null)".Trim()
            if (-not $top) { throw "-Head $Head cannot be resolved: $From is not in a git repository, so no revert was run." }
            # Resolved alone, then peeled: a :/<text> reads to the end, so a suffix joins its text.
            # A set names no commit: --symbolic gives a name back as written, HEAD^@ as HEAD^1 and
            # HEAD^! as two; ^HEAD, given back, resolves to ^ and an ID, not one bare ID. Its lines
            # are joined with a newline, so a :/<text> holding a line break is given back whole.
            $alone = @(git -C $top rev-parse --symbolic --verify --quiet --end-of-options $Head 2>$null) -join "`n"
            $named = if ($alone -ceq "$Head") { "$(git -C $top rev-parse --verify --quiet --end-of-options $Head 2>$null)".Trim() } else { '' }
            if ($named -cmatch '^[0-9a-f]{40}([0-9a-f]{24})?$') { $expect = "$(git -C $top rev-parse --verify --quiet "$named^{commit}" 2>$null)".Trim() }
            if (-not $expect) { throw "-Head $Head is no commit in $top, so no revert was run." }
        }
        $listed = if ($List) { @(Read-RevertList -ListPath $List) } else { @() }
        if ($Copy) {
            $root = (Resolve-Path -LiteralPath $Copy).Path
            if ($expect) { Assert-HeadAt -Root $root -Expect $expect -Kind 'copy' }
        }
        else {
            $root = New-HeadClone -From $From -Parent $CloneParent -Expect $expect -Clones $clones
        }
        $set = Get-RevertSet -Root $root -Listed $listed -Defaults $Defaults -Conditions $Conditions -Since $Base
        if ($Parallel) {
            $cap = if ($ThrottleLimit) { $ThrottleLimit } else { $DEFAULT_THROTTLE }
            $commit = "$(git -C $root rev-parse HEAD)".Trim()
            while ($clones.Count -lt [Math]::Min($cap, $set.All.Count)) {
                $null = New-HeadClone -From $From -Parent $CloneParent -Commit $commit -Expect $expect -Clones $clones
            }
            $rows = @(Invoke-ParallelRevertSet -Roots $clones.ToArray() -All $set.All -Tracked $set.Tracked -TimeoutSeconds $TimeoutSeconds)
        }
        else { $rows = @(Invoke-SerialRevertSet -Root $root -All $set.All -Tracked $set.Tracked -TimeoutSeconds $TimeoutSeconds) }
    }
    catch {
        Write-Host "FAILED - revert-run: $($_.Exception.Message)"
        & $kept
        return 1
    }
    $counts = ($rows | ForEach-Object { $_.Result } | Group-Object | Sort-Object Name | ForEach-Object { "$($_.Count) $($_.Name)" }) -join ', '
    Write-Host "OK - revert-run: $($rows.Count) revert(s) run or refused: $counts."
    & $kept
    0
}

function Invoke-SelfTest {
    $temp = Join-Path ([IO.Path]::GetTempPath()) "revert-run-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    $repo = Join-Path $temp 'copy'
    New-Item -ItemType Directory -Path $repo -Force | Out-Null
    $git = { git -C $repo -c user.name=selftest -c user.email=selftest@example.invalid -c commit.gpgsign=false @args; if ($LASTEXITCODE) { throw "git $args failed; the self-test needs git." } }
    # A self-test stub: it fails when $a is reverted, passes whatever else changes, and with -Mode
    # throws before its summary line, leaves a file behind, runs past any time limit a case sets
    # waiting on a child of its own, or passes leaving a child running that holds its output open;
    # each child's process id and its start time, in UTC, go to -PidFile.
    $stub = @(
        'param([switch] $SelfTest, [string] $Mode, [string] $PidFile, [int] $Wait, [string] $Started, [string] $Await, [string] $AwaitToo, [string] $Ended, [string] $Name)'
        "`$a = 'alpha'"
        "`$b = 'beta'"
        "`$c = 'gamma'"
        # For -Parallel (#599): -Wait sleeps first; -Mode order writes -Name to -PidFile, in the
        # order the runs end, or, where its -Await file did not come, a file of its own beside it:
        # two that gave up at once and wrote to one file could lose a line (#656). -Mode one fails
        # where its copy holds neither the b line nor the c line as committed, as one would that
        # another revert had edited too.
        'if ($Wait) { Start-Sleep -Seconds $Wait }'
        # -Started writes a file as the self-test starts, -Ended one as its last step before the
        # verdict, after its line in the order file, and -Await waits up to 60 s for one, and for
        # -AwaitToo's with it: a revert goes on only once another has started (#601) or ended
        # (#656).
        # One that gave up writes no -Ended file, so no two go on at once and write the order file.
        "if (`$Started) { Set-Content -LiteralPath `$Started -Value x }"
        "function Test-Await { foreach (`$f in `$Await, `$AwaitToo) { if (`$f -and -not (Test-Path -LiteralPath `$f)) { return `$false } }; `$true }"
        "if (`$Await) { `$until = (Get-Date).AddSeconds(60); while (-not (Test-Await) -and (Get-Date) -lt `$until) { Start-Sleep -Milliseconds 100 } }"
        "`$came = -not `$Await -or (Test-Await)"
        "if (`$Mode -eq 'order') { if (`$came) { Add-Content -LiteralPath `$PidFile -Value `$Name } else { Set-Content -LiteralPath (`$PidFile + '.' + `$Name + '-gave-up') -Value x } }"
        "if (`$Mode -eq 'one') { `$t = [IO.File]::ReadAllText(`$PSCommandPath); `$q = [char] 39; if (-not (`$t.Contains('`$b = ' + `$q + 'beta' + `$q) -or `$t.Contains('`$c = ' + `$q + 'gamma' + `$q))) { Write-Host 'FAILED - self-test: another revert''s edit is in this copy.'; exit 1 } }"
        # Fails where a GIT_DIR of the caller's reached it (#655).
        "if (`$Mode -eq 'env' -and `$env:GIT_DIR) { Write-Host 'FAILED - self-test: handed a GIT_DIR.'; exit 1 }"
        "if (`$Mode -eq 'throw') { throw 'boom before the summary' }"
        "if (`$Mode -eq 'dirty') { Set-Content -LiteralPath (Join-Path `$PSScriptRoot 'left.txt') -Value x }"
        # A HEAD git cannot read, so the clean check after the run throws (#601).
        "if (`$Mode -eq 'unrepo') { Set-Content -LiteralPath (Join-Path `$PSScriptRoot '.git/HEAD') -Value 'no ref' }"
        # A folder in the stub's place: the run's restore of it throws after the self-test (#601).
        "if (`$Mode -eq 'block') { Remove-Item -LiteralPath `$PSCommandPath; New-Item -ItemType Directory -Path `$PSCommandPath | Out-Null }"
        # As block, the stub first marked skip-worktree, so git's status reads it clean (#601).
        "if (`$Mode -eq 'hide') { git -C `$PSScriptRoot update-index --skip-worktree stub.ps1; Remove-Item -LiteralPath `$PSCommandPath; New-Item -ItemType Directory -Path `$PSCommandPath | Out-Null }"
        # -NoNewWindow hands the child this pwsh's pipes, so it holds them as long as it runs.
        "if (`$Mode -in 'sleep', 'linger') { `$s = Start-Process ([Environment]::ProcessPath) -ArgumentList '-NoProfile', '-Command', 'Start-Sleep -Seconds 300' -NoNewWindow -PassThru; Set-Content -LiteralPath `$PidFile -Value ('{0} {1:o}' -f `$s.Id, `$s.StartTime.ToUniversalTime()) }"
        "if (`$Mode -eq 'sleep') { `$s.WaitForExit() }"
        "if (`$Mode -eq 'root' -and (Get-Location).Path -ne `$PSScriptRoot) { Write-Host 'FAILED - self-test: not run from the copy''s root.'; exit 1 }"
        "if (`$Ended -and `$came) { Set-Content -LiteralPath `$Ended -Value x }"
        "if (`$a -eq 'alpha') { Write-Host 'OK - self-test passed: all 1 cases.'; exit 0 }"
        "Write-Host 'FAILED - self-test: 1 of 1 case(s) did not hold.'"
        'exit 1'
    ) -join "`n"
    $stubPath = Join-Path $repo 'stub.ps1'
    & $git init --quiet
    & $git config core.autocrlf false
    [IO.File]::WriteAllText($stubPath, "$stub`n")
    # A file git reads as binary, and an ignored one, which leaves the copy clean.
    [IO.File]::WriteAllBytes((Join-Path $repo 'bin.dat'), [byte[]] @(0x61, 0x62, 0x00, 0x63, 0x0A))
    Set-Content -LiteralPath (Join-Path $repo '.gitignore') -Value 'ignored.txt'
    Set-Content -LiteralPath (Join-Path $repo 'ignored.txt') -Value 'ignored one'
    Set-Content -LiteralPath (Join-Path $temp 'outside.txt') -Value 'outside one'
    # A script whose param() block has a default of each kind: it passes unless 'a' is dropped
    # from -Kinds or -Main is not 'main'.
    $fixture = @(
        'param([switch] $SelfTest, [string[]] $Kinds = @(''a'', ''b''), [string] $Main = ''main'', [int] $Count = 3,'
        '    [bool] $On = $true, $When = (Get-Date), [string] $None, $Nil = $null, [string[]] $Empty = @(), [string[]] $One = ''x'','
        '    [string[]] $Single = @(''s''), $Piped = @(Get-ChildItem), [string] $Quoted = "main", $Paren = (''p'', ''q''),'
        '    [string[]] $Wrapped = @(''w1'','
        '        ''w2''),'
        '    [string[]] $Stacked = @('
        '        ''k1'''
        '        ''k2'''
        '    ),'
        '    [string[]] $Listed = (Get-ChildItem -Name), [string[]] $Expand = "$PSScriptRoot/x",'
        '    $Map = @{ k = 1 }, [string[]] $OneParen = (''o''), [string[]] $TypedNil = $null, $Bare = (''v''),'
        '    $Loose = @(''u''), $PT = ($true), $PN = ($null), $PH = (@{ k = 1 }), $PA = (@(''a'')), $PL = ((''a'', ''b'')),'
        '    [array] $PX = (''x''), $PP = (@(''a'') | Sort-Object), $PV = ($x), [array] $PY = ''y'', $PD = ((''v'')),'
        '    $PQ = ((@(''q''))), $PF = ($false), $PE = ("$x"), $PS = ($s = 1), [string[]] $PB = ($true),'
        '    [int[]] $Nums = @(1, 2), [bool] $Off = $false, [string] $Interp = "$x", $Var = $x, $PC = (''c'' | Sort-Object))'
        '# A runner that repeats two defaults, as a self-test''s does: the Find still occurs once.'
        '$run = { param([string[]] $Kinds = @(''a'', ''b''), [int] $Count = 3) }'
        "if (`$Kinds -contains 'a' -and `$Main -eq 'main') { Write-Host 'OK - self-test passed: all 1 cases.'; exit 0 }"
        "Write-Host 'FAILED - self-test: 1 of 1 case(s) did not hold.'"
        'exit 1'
    ) -join "`n"
    [IO.File]::WriteAllText((Join-Path $repo 'defaults.ps1'), "$fixture`n")
    # One whose param() block gives no default, and one that does not parse.
    [IO.File]::WriteAllText((Join-Path $repo 'nodefault.ps1'), "param([switch] `$SelfTest, [string] `$Name)`n")
    [IO.File]::WriteAllText((Join-Path $repo 'broken.ps1'), "param([string] `$Name = 'x'`n")
    # A script with a condition of each shape -Conditions reads, two of them on twin lines whose
    # Find occurs twice, and two shapes it must not read: it passes unless 'b' leaves -in, [int] a
    # type list, or either -or loses its first operand.
    $conditions = @(
        'param([switch] $SelfTest)'
        "`$x = 'b'"
        '$k = [int]'
        "`$ok = `$x -ne 'a' -and `$x -ne 'z'"
        "`$hit = `$x -in 'a', 'b'"
        "`$no = `$x -notin 'q', 'r'"
        '$types = [string], [int]'
        "`$or = `$x -eq 'b' -or `$x -eq 'y' -or `$x -eq 'w'"
        '$typed = $k -in [string], [int]'
        "`$d = `$x -eq 'd' -or `$x -eq 'b'"
        "`$d = `$x -eq 'd' -or `$x -eq 'b'"
        # Neither a comma list on the right of another operator, nor -in a lone value, is read.
        "`$eq = `$x -eq 'q', 'r'"
        "`$lone = `$x -in 'b'"
        # A chain over two lines: its Find and Lines span both.
        "`$two = `$x -eq 'b' -or"
        "    `$x -eq 'n'"
        # Two elements of one text: their reverts' names differ only by their order.
        "`$dup = `$x -in 'a', 'a'"
        # Two lists of one element, named and not written.
        "`$one = `$x -in ,'b'"
        '$single = ,[string]'
        # A chain inside a chain of the other operator, with no parentheses, is a chain of its own.
        "`$mix = `$k -and `$x -eq 'b' -or `$x -eq 'c'"
        # A chain at a line's start, with more after it on the line.
        "`$x -ne 'z' -and `$k | Out-Null"
        "if (@(`$ok, `$hit, `$no, `$or, `$typed, (`$types -contains `$k), `$two) -notcontains `$false) { Write-Host 'OK - self-test passed: all 1 cases.'; exit 0 }"
        "Write-Host 'FAILED - self-test: 1 of 1 case(s) did not hold.'"
        'exit 1'
    ) -join "`n"
    [IO.File]::WriteAllText((Join-Path $repo 'conditions.ps1'), "$conditions`n")
    # The few reverts each of -Defaults and -Conditions runs through the command line (#409): one
    # that fails, one that passes, and a default and a list it names and writes no revert for.
    $verdict = "{ Write-Host 'OK - self-test passed: all 1 cases.'; exit 0 }`nWrite-Host 'FAILED - self-test: 1 of 1 case(s) did not hold.'`nexit 1"
    [IO.File]::WriteAllText((Join-Path $repo 'few-defaults.ps1'),
        "param([switch] `$SelfTest, [string[]] `$Kinds = @('a', 'b'), `$When = (Get-Date))`nif (`$Kinds -contains 'a') $verdict`n")
    [IO.File]::WriteAllText((Join-Path $repo 'few-conditions.ps1'),
        "param([switch] `$SelfTest)`n`$x = 'b'`n`$one = `$x -in ,'b'`nif (`$x -in 'a', 'b') $verdict`n")
    # Two whose every shape is named and not written (#489): lists of one element, and a chain
    # whose Find occurs twice.
    [IO.File]::WriteAllText((Join-Path $repo 'singleton.ps1'), "`$one = `$x -in ,'a'`n`$types = ,[int]`n")
    [IO.File]::WriteAllText((Join-Path $repo 'duplicate.ps1'), "`$a -and `$b`n`$a -and `$b`n")
    & $git add stub.ps1 bin.dat .gitignore defaults.ps1 nodefault.ps1 broken.ps1 conditions.ps1 few-defaults.ps1 few-conditions.ps1 singleton.ps1 duplicate.ps1
    & $git commit --quiet -m stub
    $list = { param([string] $name, [string] $text) $p = Join-Path $temp "$name.psd1"; Set-Content -LiteralPath $p -Value $text; $p }
    $one = { param([string] $Find, [string] $Replace, [string] $More = '') "@{ Name = 'R'; File = 'stub.ps1'; Find = '$Find'; Replace = '$Replace'; SelfTest = 'stub.ps1'$More }" }
    # The run in this process, as the command line makes it, with what it printed and the exit
    # code it would end with (#422). The cases about the command line itself, a list that arrives
    # through pwsh -File as one string, each exit code pwsh ends with, and a run bounded from
    # outside, start a pwsh of their own. 600 s unless the case gives -TimeoutSeconds.
    $main = { param([hashtable] $given)
        $said = [System.Collections.Generic.List[string]]::new(); $code = $null
        $with = @{ TimeoutSeconds = 600 }
        foreach ($k in $given.Keys) { $with[$k] = $given[$k] }
        foreach ($o in @(Invoke-Main @with 6>&1)) {
            if ($o -is [System.Management.Automation.InformationRecord]) { $said.Add("$o") } else { $code = $o }
        }
        @{ Code = $code; Text = ($said -join "`n") + "`n" } }
    $run = { param([string] $listPath) & $main @{ Copy = $repo; List = $listPath } }
    $same = { [IO.File]::ReadAllText($stubPath) -ceq "$stub`n" -and -not @(Get-DirtyPath -Root $repo) }
    # The ID and start time a -PidFile holds; $null where the file is not there, or is empty or cut
    # short, as a stub killed while it writes the file can leave it.
    $savedRecord = { param([string] $f)
        if (-not (Test-Path -LiteralPath $f)) { return }
        $at = [datetime]::MinValue
        if ((Get-Content -LiteralPath $f -Raw) -match '^(\d{1,9}) (\S+)\s*$' -and
            [datetime]::TryParseExact($Matches[2], 'o', [cultureinfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind, [ref] $at)) {
            [pscustomobject] @{ ProcessId = [int] $Matches[1]; Began = $at } } }
    # The process a -PidFile names, while it runs, with its name, ID and start time in UTC, each
    # read once, as a process may end between two reads; $null where the file names none. The ID
    # alone does not tell: Windows gives a free one to another process, so the start time has to
    # match too, to a second, as two processes read one child's a few milliseconds apart on Linux
    # (#614). PowerShell gives $null for a handle or a start time the account may not read: not the
    # stub's child. The handle is opened before the start time is read, and kept: Windows gives no
    # ID to another process while a handle to its process is open, and .NET there reads the start
    # time and stops the process through the one it holds. Without it, each opens the ID again.
    $savedChild = { param([string] $f)
        $saved = & $savedRecord $f
        if (-not $saved) { return }
        $found = Get-Process -Id $saved.ProcessId -ErrorAction SilentlyContinue
        if (-not $found) { return }
        if ($null -eq $found.SafeHandle) { return }
        $began = $found.StartTime
        if ($null -eq $began) { return }
        $began = $began.ToUniversalTime()
        if (($began - $saved.Began).Duration() -le [timespan]::FromSeconds(1)) {
            [pscustomobject] @{ Process = $found; Name = $found.ProcessName; Id = $saved.ProcessId; Began = $began } } }
    # Stops that process where it still runs, and gives its name, ID and start time; else nothing.
    $endSavedChild = { param([string] $f)
        & $savedChild $f | ForEach-Object {
            '{0} ({1}), started {2:o}' -f $_.Name, $_.Id, $_.Began
            Stop-Process -InputObject $_.Process -Force } }
    # A repository of its own under $temp, for -Head (#600): the stub committed, then a second
    # commit on it; its folder and the two full IDs.
    $twoCommits = { param([string] $name)
        $d = Join-Path $temp $name
        New-Item -ItemType Directory -Path $d | Out-Null
        $g = { git -C $d -c user.name=s -c user.email=s@example.invalid -c commit.gpgsign=false @args; if ($LASTEXITCODE) { throw "git $args failed." } }
        & $g init --quiet
        & $g config core.autocrlf false
        [IO.File]::WriteAllText((Join-Path $d 'stub.ps1'), "$stub`n")
        & $g add stub.ps1
        & $g commit --quiet -m one
        $first = "$(& $g rev-parse HEAD)".Trim()
        [IO.File]::AppendAllText((Join-Path $d 'stub.ps1'), "# second`n")
        & $g commit --quiet -am two
        @{ Dir = $d; First = $first; Second = "$(& $g rev-parse HEAD)".Trim() } }
    # That repository as $twoCommits left it: at its second commit, its stub as committed, clean.
    $untouched = { param([hashtable] $t)
        "$(git -C $t.Dir rev-parse HEAD)".Trim() -ceq $t.Second -and
            [IO.File]::ReadAllText((Join-Path $t.Dir 'stub.ps1')) -ceq "$stub`n# second`n" -and -not @(Get-DirtyPath -Root $t.Dir) }
    # Each written revert that fails three of Invoke-Revert's refusals, or does not parse, named
    # with why (#409): its Find occurs once in its file, and the edit changes at least one line and
    # no more than Lines, counted as the run counts them, by git's numstat, here in one git process
    # for them all. The run does not refuse an edit that does not parse, but would read it as
    # crashed. The run's other refusals, an empty Find, an untracked File and a binary one, are not
    # checked: no written revert reaches them. None where each fits.
    $fits = { param([hashtable[]] $reverts)
        $dir = Join-Path $temp "fits-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
        New-Item -ItemType Directory -Path (Join-Path $dir 'a'), (Join-Path $dir 'b') | Out-Null
        $edits = @{}
        $misfits = @(for ($i = 0; $i -lt $reverts.Count; $i++) {
                $r = $reverts[$i]
                $text = [IO.File]::ReadAllText((Join-Path $repo $r.File))
                $count = Get-OccurrenceCount -Text $text -Find $r.Find
                if ($count -ne 1) { "$($r.Name): Find occurs $count times"; continue }
                $at = $text.IndexOf($r.Find, [StringComparison]::Ordinal)
                $edited = $text.Substring(0, $at) + $r.Replace + $text.Substring($at + $r.Find.Length)
                $tokens = $null; $errors = $null
                [void] [System.Management.Automation.Language.Parser]::ParseInput($edited, [ref] $tokens, [ref] $errors)
                if ($errors) { "$($r.Name): the edit does not parse"; continue }
                [IO.File]::WriteAllText((Join-Path $dir "a/$i"), $text); [IO.File]::WriteAllText((Join-Path $dir "b/$i"), $edited)
                $edits["$i"] = $r
            })
        $counted = @{}
        # Relative, as git quotes a path with a backslash in it.
        foreach ($line in @(git -C $dir diff --no-index --numstat -- a b)) {
            if ($line -match '^(\d+)\t(\d+)\t.*/(\d+)$') { $counted[$Matches[3]] = @([int] $Matches[1], [int] $Matches[2]) }
        }
        $misfits += @(foreach ($k in $edits.Keys | Sort-Object { [int] $_ }) {
                $c = $counted[$k]; $r = $edits[$k]
                if (-not $c) { "$($r.Name): the edit changes no line" }
                elseif ($c[0] -gt $r.Lines -or $c[1] -gt $r.Lines) { "$($r.Name): the edit changes $($c[0]) added and $($c[1]) removed lines, more than Lines = $($r.Lines)" }
            })
        if ($misfits) { Write-Host "    would not run as written: $($misfits -join '; ')" }
        $misfits }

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
        @{ Name = '-Defaults writes one revert per element of a list default and one per scalar default, names each default it cannot write, each revert one the run would run, and runs a few through the command line as a list''s are, one failing and one passing (#409), each given 600 s with -TimeoutSeconds left out (#424)'; Test = {
            $written = Get-DefaultRevert -Root $repo -Script 'defaults.ps1'
            # Each Replace is the Find's text up to the variable, then the new default: its tail.
            $said = @($written.Reverts | ForEach-Object { "$($_.Name) => $([regex]::Match($_.Replace, '\$\w+ = (?:(?!\$\w+ = ).)*$').Value)" })
            # And its head, up to the tail's variable, is the Find's own, so no revert changes an
            # earlier default on its way to its own.
            $heads = @($written.Reverts | Where-Object {
                    $tail = [regex]::Match($_.Replace, '\$\w+ = (?:(?!\$\w+ = ).)*$')
                    -not $_.Find.StartsWith($_.Replace.Substring(0, $tail.Index) + [regex]::Match($tail.Value, '^\$\w+ = ').Value, [StringComparison]::Ordinal) })
            $want = @(
                "default -Kinds drops 'a' => `$Kinds = @('b')", "default -Kinds drops 'b' => `$Kinds = @('a')",
                "default -Main 'main' -> 'main-reverted' => `$Main = 'main-reverted'", 'default -Count 3 -> 4 => $Count = 4',
                'default -On $true -> $false => $On = $false', "default -One drops 'x' => `$One = @()",
                "default -Single drops 's' => `$Single = @()", "default -Quoted `"main`" -> 'main-reverted' => `$Quoted = 'main-reverted'",
                "default -Paren drops 'p' => `$Paren = @('q')", "default -Paren drops 'q' => `$Paren = @('p')",
                "default -Wrapped drops 'w1' => `$Wrapped = @('w2')", "default -Wrapped drops 'w2' => `$Wrapped = @('w1')",
                "default -Stacked drops 'k1' => `$Stacked = @('k2')", "default -Stacked drops 'k2' => `$Stacked = @('k1')",
                "default -OneParen drops 'o' => `$OneParen = @()", "default -Loose drops 'u' => `$Loose = @()",
                "default -PA drops 'a' => `$PA = @()", "default -PL drops 'a' => `$PL = @('b')", "default -PL drops 'b' => `$PL = @('a')",
                "default -PX drops 'x' => `$PX = @()", "default -PY drops 'y' => `$PY = @()",
                "default -PQ drops 'q' => `$PQ = @()", 'default -PB drops $true => $PB = @()',
                'default -Nums drops 1 => $Nums = @(2)', 'default -Nums drops 2 => $Nums = @(1)', 'default -Off $false -> $true => $Off = $true')
            $unwritten = @('-When: its default is computed at run time', '-Nil: its default is $null, which is no value',
                '-Empty: its default is an empty list, with no element to drop', '-Piped: its default is computed at run time',
                '-Listed: its default is computed at run time', '-Expand: its default is computed at run time',
                '-Map: its default is a hashtable, @{ k = 1 }, a shape -Defaults does not read', '-TypedNil: its default is $null, which is no value',
                "-Bare: its default is a value in parentheses, ('v'), a shape -Defaults does not read",
                '-PT: its default is a value in parentheses, ($true), a shape -Defaults does not read', '-PN: its default is $null, which is no value',
                '-PH: its default is a hashtable, (@{ k = 1 }), a shape -Defaults does not read',
                '-PP: its default is computed at run time', '-PV: its default is computed at run time',
                "-PD: its default is a value in parentheses, (('v')), a shape -Defaults does not read",
                '-PF: its default is a value in parentheses, ($false), a shape -Defaults does not read',
                '-PE: its default is computed at run time', '-PS: its default is computed at run time',
                '-Interp: its default is computed at run time', '-Var: its default is computed at run time', '-PC: its default is computed at run time')
            # The lines each default spans, which its revert may change.
            $spans = @($written.Reverts | ForEach-Object { "$($_.Name.Split(' ')[1])=$($_.Lines)" } | Sort-Object -Unique)
            # The check of the list itself names each revert the run would refuse or could not
            # parse, and passes a deletion and an addition of one line.
            $r = { param($name, $find, $replace, $lines = 1) @{ Name = $name; File = 'stub.ps1'; Find = $find; Replace = $replace; Lines = $lines } }
            $misfit = @(& $fits @(
                    (& $r 'twice' "'alpha'" "'x'"), (& $r 'parse' "`$b = 'beta'" "`$b = ('beta'"), (& $r 'same' "`$b = 'beta'" "`$b = 'beta'"),
                    (& $r 'added' "`$b = 'beta'" "`$b = 1`n`$b2 = 2`n`$b3 = 3"), (& $r 'removed' "`$b = 'beta'`n`$c = 'gamma'" "`$b = 1"),
                    (& $r 'deleted' "`$b = 'beta'`n" ''), (& $r 'appended' "`$b = 'beta'" "`$b = 'beta'`n`$z = 1")))
            $wantMisfit = @('twice: Find occurs 2 times', 'parse: the edit does not parse', 'same: the edit changes no line',
                'added: the edit changes 3 added and 1 removed lines, more than Lines = 1', 'removed: the edit changes 1 added and 2 removed lines, more than Lines = 1')
            # Through the command line, a fixture of two reverts, one failing and one passing.
            $got = & pwsh -NoProfile -File $PSCommandPath -Copy $repo -Defaults 'few-defaults.ps1' 2>&1 | Out-String
            $code = $LASTEXITCODE
            Write-Host ($got.TrimEnd() -replace '(?m)^', '    ')
            $rows = @([regex]::Matches($got, '(?m)^\| (default [^|]+) \| (\w+) \|') | ForEach-Object { "$($_.Groups[1].Value.Trim()): $($_.Groups[2].Value)" })
            $printed = @([regex]::Matches($got, '(?m)^revert-run: few-defaults\.ps1, not written: (.+)\.\r?$') | ForEach-Object { $_.Groups[1].Value })
            ($said -join '|') -ceq ($want -join '|') -and -not $heads -and ($written.Unwritten -join '|') -ceq ($unwritten -join '|') -and
                ($spans -join ' ') -ceq '-Count=1 -Kinds=1 -Loose=1 -Main=1 -Nums=1 -Off=1 -On=1 -One=1 -OneParen=1 -PA=1 -Paren=1 -PB=1 -PL=1 -PQ=1 -PX=1 -PY=1 -Quoted=1 -Single=1 -Stacked=4 -Wrapped=2' -and
                @($written.Reverts | Where-Object { -not $_.Find.StartsWith('param([switch] $SelfTest, ') -or $_.SelfTest -ne 'defaults.ps1' }).Count -eq 0 -and
                (@($written.Reverts | ForEach-Object { $_.File } | Sort-Object -Unique) -join '|') -ceq 'defaults.ps1' -and
                -not (& $fits $written.Reverts) -and ($misfit -join '|') -ceq ($wantMisfit -join '|') -and
                $code -eq 0 -and $got -match '(?m)^revert-run: 2 default revert\(s\) written for few-defaults\.ps1\.' -and
                $got -match '(?m)^revert-run: each self-test run is limited to 600 s, by -TimeoutSeconds\.' -and
                ($printed -join '|') -ceq '-When: its default is computed at run time' -and
                ($rows -join '|') -ceq "default -Kinds drops 'a': fails|default -Kinds drops 'b': passes" -and (& $same) } }
        @{ Name = '-Defaults reads a comma list, and fails, exit 1 and nothing run, a script that yields no revert or does not parse (#389)'; Test = {
            $none = & pwsh -NoProfile -File $PSCommandPath -Copy $repo -Defaults 'defaults.ps1,nodefault.ps1' 2>&1 | Out-String; $noneCode = $LASTEXITCODE
            $b = & $main @{ Copy = $repo; Defaults = @('broken.ps1') }; $broken = $b.Text; $brokenCode = $b.Code
            Write-Host (($none + $broken).TrimEnd() -replace '(?m)^', '    ')
            $noneCode -eq 1 -and $none -match '(?m)^revert-run: 26 default revert\(s\) written for defaults\.ps1\.' -and
                $none -match '-Defaults names nodefault\.ps1, for which no default revert could be written, so no revert was run' -and
                $none -notmatch '(?m)^revert-run: default ' -and
                $brokenCode -eq 1 -and $broken -match 'broken\.ps1 does not parse, so its defaults cannot be read' -and (& $same) } }
        @{ Name = '-Conditions writes one revert per operand of an -and or -or chain and per element of an -in, -notin or type list, with a chain over two lines whose Find and Lines span both and two reverts of one text told apart by their order, a chain at a line''s start or inside one of the other operator, a list of one element named and not written, names a shape whose Find is not unique, each revert one the run would run, and runs a few through the command line as a list''s are, one failing and one passing (#400, #409)'; Test = {
            $written = Get-ConditionRevert -Root $repo -Script 'conditions.ps1'
            $said = @($written.Reverts | ForEach-Object { "$($_.Name) => $($_.Replace)" })
            $c = 'condition conditions.ps1'
            $want = @(
                "${c}:4 -and drops `$x -ne 'a' => `$ok = `$x -ne 'z'", "${c}:4 -and drops `$x -ne 'z' => `$ok = `$x -ne 'a'",
                "${c}:5 -in drops 'a' => `$hit = `$x -in 'b'", "${c}:5 -in drops 'b' => `$hit = `$x -in 'a'",
                "${c}:6 -notin drops 'q' => `$no = `$x -notin 'r'", "${c}:6 -notin drops 'r' => `$no = `$x -notin 'q'",
                "${c}:7 type list drops [string] => `$types = [int]", "${c}:7 type list drops [int] => `$types = [string]",
                "${c}:8 -or drops `$x -eq 'b' => `$or = `$x -eq 'y' -or `$x -eq 'w'",
                "${c}:8 -or drops `$x -eq 'y' => `$or = `$x -eq 'b' -or `$x -eq 'w'",
                "${c}:8 -or drops `$x -eq 'w' => `$or = `$x -eq 'b' -or `$x -eq 'y'",
                "${c}:9 -in drops [string] => `$typed = `$k -in [int]", "${c}:9 -in drops [int] => `$typed = `$k -in [string]",
                "${c}:14 -or drops `$x -eq 'b' => `$two = `$x -eq 'n'", "${c}:15 -or drops `$x -eq 'n' => `$two = `$x -eq 'b'",
                "${c}:16 -in drops 'a' (1 of 2) => `$dup = `$x -in 'a'", "${c}:16 -in drops 'a' (2 of 2) => `$dup = `$x -in 'a'",
                "${c}:19 -or drops `$k -and `$x -eq 'b' => `$mix = `$x -eq 'c'", "${c}:19 -or drops `$x -eq 'c' => `$mix = `$k -and `$x -eq 'b'",
                "${c}:19 -and drops `$k => `$mix = `$x -eq 'b' -or `$x -eq 'c'", "${c}:19 -and drops `$x -eq 'b' => `$mix = `$k -or `$x -eq 'c'",
                "${c}:20 -and drops `$x -ne 'z' => `$k | Out-Null", "${c}:20 -and drops `$k => `$x -ne 'z' | Out-Null")
            $unwritten = @('line 10, a -or whose Find occurs 2 times', 'line 11, a -or whose Find occurs 2 times', 'line 17, a -in of one element',
                'line 18, a type list of one element')
            # Through the command line, a fixture of two reverts, one failing and one passing.
            $got = & pwsh -NoProfile -File $PSCommandPath -Copy $repo -Conditions 'few-conditions.ps1' 2>&1 | Out-String
            $code = $LASTEXITCODE
            Write-Host ($got.TrimEnd() -replace '(?m)^', '    ')
            $rows = @([regex]::Matches($got, '(?m)^\| (condition [^|]+) \| (\w+) \|') | ForEach-Object { "$($_.Groups[1].Value.Trim()): $($_.Groups[2].Value)" })
            $printed = @([regex]::Matches($got, '(?m)^revert-run: few-conditions\.ps1, not written: (.+)\.\r?$') | ForEach-Object { $_.Groups[1].Value })
            $f = 'condition few-conditions.ps1:4 -in drops'
            ($said -join '|') -ceq ($want -join '|') -and ($written.Unwritten -join '|') -ceq ($unwritten -join '|') -and
                @($written.Reverts | Where-Object { $_.File -ne 'conditions.ps1' -or $_.SelfTest -ne 'conditions.ps1' -or $_.Lines -ne ($_.Name -match ':1[45] ' ? 2 : 1) }).Count -eq 0 -and
                -not (& $fits $written.Reverts) -and
                $code -eq 0 -and $got -match '(?m)^revert-run: 2 condition revert\(s\) written for few-conditions\.ps1\.' -and
                ($printed -join '|') -ceq 'line 3, a -in of one element' -and
                ($rows -join '|') -ceq "$f 'a': passes|$f 'b': fails" -and (& $same) } }
        @{ Name = '-Conditions fails, exit 1 and nothing run, a script that yields no revert, one whose only shapes are lists of one element or a chain whose Find occurs twice, each named not written, one that does not parse or is not in the copy (#400, #489)'; Test = {
            $r = & $main @{ Copy = $repo; Conditions = @('nodefault.ps1') }; $none = $r.Text; $noneCode = $r.Code
            $r = & $main @{ Copy = $repo; Conditions = @('conditions.ps1', 'broken.ps1') }; $broken = $r.Text; $brokenCode = $r.Code
            $r = & $main @{ Copy = $repo; Conditions = @('no-such.ps1') }; $missing = $r.Text; $missingCode = $r.Code
            $r = & $main @{ Copy = $repo; Conditions = @('singleton.ps1') }; $single = $r.Text; $singleCode = $r.Code
            $r = & $main @{ Copy = $repo; Conditions = @('duplicate.ps1') }; $twice = $r.Text; $twiceCode = $r.Code
            Write-Host (($none + $broken + $missing + $single + $twice).TrimEnd() -replace '(?m)^', '    ')
            $notWritten = { param([string] $said, [string] $file) @([regex]::Matches($said, "(?m)^revert-run: $file, not written: (.+)\.\r?$") | ForEach-Object { $_.Groups[1].Value }) -join '|' }
            $singleCode -eq 1 -and (& $notWritten $single 'singleton\.ps1') -ceq 'line 1, a -in of one element|line 2, a type list of one element' -and
                $single -match '-Conditions names singleton\.ps1, for which no condition revert could be written, so no revert was run' -and
                $single -notmatch '(?m)^revert-run: condition ' -and
                $twiceCode -eq 1 -and (& $notWritten $twice 'duplicate\.ps1') -ceq 'line 1, a -and whose Find occurs 2 times|line 2, a -and whose Find occurs 2 times' -and
                $twice -match '-Conditions names duplicate\.ps1, for which no condition revert could be written, so no revert was run' -and
                $twice -notmatch '(?m)^revert-run: condition ' -and
                $noneCode -eq 1 -and $none -match '-Conditions names nodefault\.ps1, for which no condition revert could be written, so no revert was run' -and
                $brokenCode -eq 1 -and $broken -match 'broken\.ps1 does not parse, so its conditions cannot be read' -and
                $broken -match '(?m)^revert-run: 23 condition revert\(s\) written for conditions\.ps1\.' -and $broken -notmatch '(?m)^revert-run: condition ' -and
                $missingCode -eq 1 -and $missing -match '-Conditions names no-such\.ps1, which is not a file in the copy' -and (& $same) } }
        @{ Name = '-Conditions writes no revert of an -and verdict in a self-test, the last statement of a block under a string key, a variable read only as a truth value or as an operand of a verdict chain, or a chain in parentheses passed to & $<variable>, and names each it skips; an -or verdict, a chain inside a verdict''s operand, one read as a value, one not last, one under a key not a string, one passed to a command not invoked with & on a variable, a variable read as -not $v in an -and verdict and one read in its chain, and each outside the self-test keep theirs, while a -not read in an if''s condition is still skipped (#407, #411, #488)'; Test = {
            $verdicts = @(
                'param([switch] $SelfTest)'
                "`$x = 'b'"
                'if ($SelfTest) {'
                "    `$cases = @(@{ Name = 'one'; Test = { `$x -ne 'a' -and `$x -ne 'c' } }"
                "        @{ Name = 'two'; Test = { `$x -eq 'b' -or `$x -eq 'd' } }"
                "        @{ Name = 'three'; Test = { `$x -ne 'e' -and (`$x -ne 'f' -and `$x -ne 'g') } }"
                "        @{ Name = 'four'; Test = { `$x -ne 'h' -and `$x -ne 'i'; 'last' } })"
                "    `$vOk = `$x -ne 'j' -and `$x -ne 'k'"
                "    if (-not `$vOk) { 'no' }"
                "    Write-Host `"`$(if (`$vOk) { 'ok' })`""
                "    `$both = !`$vOk"
                "    `$flag = `$x -ne 'l' -and `$x -ne 'm'"
                '    $flag | Out-Null'
                # A chain is a verdict only where the case's result is read from it whole. The
                # verdict is read from a block's last statement, and a chain piped on is not that
                # statement's value. A block is a case
                # only as a hashtable's value under a string key, any string, so not bare, assigned
                # or under a key that is no string. An assignment is followed only as a plain = to a
                # variable, and that variable's chain is a verdict only where each read tests its
                # truth, which -bnot, a copy or a value written out do not.
                "    @{ Test = { `$x -ne 'u1' -and `$x -ne 'u2' | Out-Null } }"
                "    { `$x -ne 'v1' -and `$x -ne 'v2' }"
                "    `$tb = { `$x -ne 't1' -and `$x -ne 't2' }"
                "    @{ Test = { 'x' }; Other = { `$x -ne 'w3' -and `$x -ne 'w4' } }"
                "    @{ `$key = { `$x -ne 'w1' -and `$x -ne 'w2' } }"
                "    `$plus += `$x -ne 'y1' -and `$x -ne 'y2'"
                '    if ($plus) { }'
                "    `$h.Ok = `$x -ne 'z1' -and `$x -ne 'z2'"
                "    `$bOk = `$x -ne 'b1' -and `$x -ne 'b2'"
                '    $bits = -bnot $bOk'
                "    `$cOk = `$x -ne 'c1' -and `$x -ne 'c2'"
                '    $copy = $cOk'
                "    `$dOk = `$x -ne 'd1' -and `$x -ne 'd2'"
                '    $dOk'
                # A quoted key names a case as a bare one does, and a check called as & on a
                # variable reads its parenthesised argument as the case's result (#411). Only that
                # call is known to be a check, and only its whole argument a verdict: an -or holds
                # where any one operand does, so a revert that drops one can fail it, a chain inside
                # an operand is not the result, and a command called by name, or an argument piped
                # on, is not read as one.
                "    @{ 'a case' = { `$x -ne 'k1' -and `$x -ne 'k2' } }"
                "    & `$check 'one' (`$x -ne 'g1' -and `$x -ne 'g2') `$x"
                "    & `$check 'two' (`$x -eq 'g3' -or `$x -eq 'g4')"
                "    & `$check 'three' ((`$x -ne 'g5' -and `$x -ne 'g6') -and `$x -ne 'g7')"
                "    & 'check' 'four' (`$x -ne 'g8' -and `$x -ne 'g9')"
                "    Check 'five' (`$x -ne 'g10' -and `$x -ne 'g11')"
                "    & `$check 'six' (`$x -ne 'g12' -and `$x -ne 'g13' | Out-Null)"
                # A check is known only by & on a variable, so a dot-sourced call is not one; and a
                # key that is a variable may name anything, so a string key beside it makes no case.
                "    . `$check 'seven' (`$x -ne 'g16' -and `$x -ne 'g17')"
                "    @{ 'name' = 1; `$key = { `$x -ne 'g18' -and `$x -ne 'g19' } }"
                # A variable read as an operand of an -and verdict is one too (PR #471's retro): the
                # case passes only where every operand holds, and a revert that drops an operand of
                # the variable's chain can only make it hold more often. So the chain is followed up
                # -and links only, from a top that is itself a verdict. Under an -or, an operand may
                # be false and the case still pass, so a read there, or in an -and chain under one,
                # makes no verdict, nor does a read in a chain that is none. A read in its own chain
                # ends the asking, which would otherwise never stop.
                "    @{ Test = { `$hOk = `$x -ne 'h1' -and `$x -ne 'h2'; `$x -ne 'h3' -and `$hOk -and `$x -ne 'h4' } }"
                "    `$qOk = `$x -ne 'q1' -and `$x -ne 'q2'"
                "    `$qAll = `$x -ne 'q3' -and `$qOk"
                '    $qAll | Out-Null'
                "    `$rOk = `$rOk -and `$x -ne 'r1'"
                '    if ($rOk) { }'
                "    @{ Test = { `$sOk = `$x -ne 's1' -and `$x -ne 's2'; `$x -eq 's3' -or `$sOk } }"
                "    @{ Test = { `$tOk = `$x -ne 't1' -and `$x -ne 't2'; `$tOk -and `$x -ne 't3' -or `$x -eq 't4' } }"
                # A chain is asked about once on each path down, not once in all: a second read in
                # one verdict is a path of its own and is asked again, while chains each read in the
                # other's are on one path, which ends the asking with no verdict.
                "    @{ Test = { `$aOk = `$x -ne 'a1' -and `$x -ne 'a2'; `$aOk -and `$x -ne 'a3' -and `$aOk } }"
                "    `$jOk = `$x -ne 'j1' -and `$kOk"
                "    `$kOk = `$x -ne 'j2' -and `$jOk"
                '    if ($jOk) { }'
                '    if ($kOk) { }'
                # Under -not in an -and verdict, a variable is meant to be false, and a revert that
                # makes its chain hold can fail the case, so that chain keeps its reverts, as does a
                # chain read in it (#488). An if's condition is no verdict: a self-test's if on -not
                # reports a failure, which a revert that makes the chain hold only silences, so
                # there, inside an -and chain too, the chain is still skipped.
                "    @{ Test = { `$nOk = `$x -ne 'n1' -and `$x -ne 'n2'; `$x -ne 'n3' -and -not `$nOk } }"
                "    @{ Test = { `$fOk = `$x -ne 'f1' -and `$x -ne 'f2'; `$gOk = `$x -ne 'f3' -and `$fOk; `$x -ne 'f4' -and -not `$gOk } }"
                "    `$iOk = `$x -ne 'i1' -and `$x -ne 'i2'"
                '    if (-not $iOk -and $x) { }'
                '}'
                'function Invoke-SelfTest {'
                "    @{ Test = { `$x -ne 'n' -and `$x -ne 'o' } }"
                '}'
                # Outside a self-test a chain is the script's own logic, which a revert can break,
                # so nothing is skipped; a self-test is an if ($SelfTest) clause or Invoke-SelfTest
                # alone, not another function or a clause beside one.
                'function Other {'
                "    @{ Test = { `$x -ne 'o1' -and `$x -ne 'o2' } }"
                '}'
                'if ($SelfTest) { } elseif ($x) {'
                "    @{ Test = { `$x -ne 'e1' -and `$x -ne 'e2' } }"
                '}'
                "`$out = @{ Test = { `$x -ne 'p' -and `$x -ne 'q' } }"
                "`$outOk = `$x -ne 'r' -and `$x -ne 's'"
                'if ($outOk) { }'
                "& `$check 'out' (`$x -ne 'g14' -and `$x -ne 'g15')"
            ) -join "`n"
            $verdictDir = Join-Path $temp 'verdicts'
            New-Item -ItemType Directory -Path $verdictDir -Force | Out-Null
            [IO.File]::WriteAllText((Join-Path $verdictDir 'verdicts.ps1'), "$verdicts`n")
            $written = Get-ConditionRevert -Root $verdictDir -Script 'verdicts.ps1'
            $dropped = @($written.Reverts | ForEach-Object { ($_.Name -split ' ', 3)[2] -replace '^.*drops ' })
            $want = @("`$x -eq 'b'", "`$x -eq 'd'", "`$x -ne 'f'", "`$x -ne 'g'", "`$x -ne 'h'", "`$x -ne 'i'", "`$x -ne 'l'", "`$x -ne 'm'") +
                @('u1', 'u2', 'v1', 'v2', 't1', 't2', 'w1', 'w2', 'y1', 'y2', 'z1', 'z2', 'b1', 'b2', 'c1', 'c2', 'd1', 'd2' | ForEach-Object { "`$x -ne '$_'" }) +
                @("`$x -eq 'g3'", "`$x -eq 'g4'") +
                @('g5', 'g6', 'g8', 'g9', 'g10', 'g11', 'g12', 'g13', 'g16', 'g17', 'g18', 'g19', 'q1', 'q2', 'q3' | ForEach-Object { "`$x -ne '$_'" }) +
                @('$qOk', '$rOk', "`$x -ne 'r1'", "`$x -ne 's1'", "`$x -ne 's2'", "`$x -eq 's3'", '$sOk', "`$x -ne 't1'", "`$x -ne 't2'",
                    "`$tOk -and `$x -ne 't3'", "`$x -eq 't4'", '$tOk', "`$x -ne 't3'", "`$x -ne 'j1'", '$kOk', "`$x -ne 'j2'", '$jOk') +
                @("`$x -ne 'n1'", "`$x -ne 'n2'", "`$x -ne 'f1'", "`$x -ne 'f2'", "`$x -ne 'f3'", '$fOk', '-not $iOk', '$x') +
                @('o1', 'o2', 'e1', 'e2', 'p', 'q', 'r', 's', 'g14', 'g15' | ForEach-Object { "`$x -ne '$_'" })
            $skips = @('4, 2', '6, 2', '8, 2', '17, 2', '28, 2', '29, 2', '31, 2', '37, 2', '37, 3', '45, 2', '45, 3', '50, 2', '51, 2', '52, 2', '56, 2' |
                    ForEach-Object { "line $_ operand(s)" }) -join '|'
            # In this process, on a script whose only chains are verdicts: each is named,
            # and with no revert left the run fails, having run nothing.
            [IO.File]::WriteAllText((Join-Path $repo 'verdicts.ps1'), (@(
                        "if (`$SelfTest) { `$ok = `$x -ne 'a' -and `$x -ne 'c'; if (`$ok) { }"
                        "    @{ 'one' = { `$x -ne 'a' -and `$x -ne 'c' -and `$x -ne 'd' } }"
                        "    & `$check 'two' (`$x -ne 'a' -and `$x -ne 'e') }") -join "`n") + "`n")
            & $git add verdicts.ps1; & $git commit --quiet -m 'verdicts'
            $r = & $main @{ Copy = $repo; Conditions = @('verdicts.ps1') }; $got = $r.Text; $code = $r.Code
            Write-Host ($got.TrimEnd() -replace '(?m)^', '    ')
            $printed = @([regex]::Matches($got, '(?m)^revert-run: verdicts\.ps1, skipped as a verdict: (.+?)\r?$') | ForEach-Object { $_.Groups[1].Value })
            ($dropped -join '|') -ceq ($want -join '|') -and ($written.Skipped -join '|') -ceq $skips -and
                $code -eq 1 -and ($printed -join '|') -ceq 'line 1, 2 operand(s)|line 2, 3 operand(s)|line 3, 2 operand(s)' -and
                $got -notmatch '(?m)^revert-run: condition ' -and (& $same) } }
        @{ Name = '-Base writes condition reverts only on the lines git diff <ref> changes, a hunk of one line or more, a list of one element on a changed line named and not written, the first operand of a chain over two lines when only its line changed, says the ref in the line it prints, drops nothing where no line changed, naming the ref when that fails the run, where a hunk only deletes, or where the lines changed hold no operand, failing the run, exit 1 and nothing run (#489), and fails with no -Conditions or a ref git cannot diff (#400)'; Test = {
            # Lines 5 and 6 changed in one hunk, line 9 in a hunk of its own, and line 17, a list of
            # one element, in another.
            $lines = [IO.File]::ReadAllText((Join-Path $repo 'conditions.ps1')) -split "`n"
            $lines[4] = "`$hit = `$x -in 'a', 'b', 'c'"; $lines[5] = "`$no = `$x -notin 'q', 'r', 's'"; $lines[8] = '$typed = $k -in [string], [int], [char]'; $lines[16] = "`$one = `$x -in ,'c'"
            [IO.File]::WriteAllText((Join-Path $repo 'conditions.ps1'), ($lines -join "`n"))
            & $git commit --quiet -am 'base'
            $written = Get-ConditionRevert -Root $repo -Script 'conditions.ps1' -Since 'HEAD~1'
            $said = @($written.Reverts | ForEach-Object { $_.Name -replace '^condition conditions\.ps1:' })
            $r = & $main @{ Copy = $repo; List = (& $list 'base' "@{ Reverts = @( $(& $one "`$b = ''beta''" "`$b = ''other''") ) }"); Base = 'HEAD~1' }
            $alone = $r.Text; $aloneCode = $r.Code
            $r = & $main @{ Copy = $repo; Conditions = @('conditions.ps1'); Base = 'no-such-ref' }; $badRef = $r.Text; $badRefCode = $r.Code
            Write-Host (($alone + $badRef).TrimEnd() -replace '(?m)^', '    ')
            # A chain over two lines, of which only the first operand's line changed.
            [IO.File]::WriteAllText((Join-Path $repo 'spans.ps1'), "`$ok = `$x -ne 'a' -and`n    `$x -ne 'z'`n")
            & $git add spans.ps1; & $git commit --quiet -m 'spans'
            [IO.File]::WriteAllText((Join-Path $repo 'spans.ps1'), "`$ok = `$x -ne 'b' -and`n    `$x -ne 'z'`n")
            & $git commit --quiet -am 'first'
            $spans = @((Get-ConditionRevert -Root $repo -Script 'spans.ps1' -Since 'HEAD~1').Reverts)
            # In this process, the written line names the ref.
            $r = & $main @{ Copy = $repo; Conditions = @('spans.ps1'); Base = 'HEAD~1' }; $since = $r.Text; $sinceCode = $r.Code
            Write-Host ($since.TrimEnd() -replace '(?m)^', '    ')
            # No line changed since the ref: nothing to drop.
            $nothing = @((Get-ConditionRevert -Root $repo -Script 'spans.ps1' -Since 'HEAD').Reverts)
            # In this process, the failure names the ref that left nothing.
            $r = & $main @{ Copy = $repo; Conditions = @('spans.ps1'); Base = 'HEAD' }; $noneSince = $r.Text; $noneSinceCode = $r.Code
            Write-Host ($noneSince.TrimEnd() -replace '(?m)^', '    ')
            # A line deleted after a condition, a hunk +1,0, changes no line of the condition.
            [IO.File]::WriteAllText((Join-Path $repo 'del.ps1'), "`$a = `$x -ne 'a' -and `$x -ne 'b'`n# gone`n")
            & $git add del.ps1; & $git commit --quiet -m 'del'
            [IO.File]::WriteAllText((Join-Path $repo 'del.ps1'), "`$a = `$x -ne 'a' -and `$x -ne 'b'`n")
            & $git commit --quiet -am 'deleted'
            $deleted = @((Get-ConditionRevert -Root $repo -Script 'del.ps1' -Since 'HEAD~1').Reverts)
            # A line changed, a comment, and the chain on the next line not: nothing to drop (#489).
            [IO.File]::WriteAllText((Join-Path $repo 'comment.ps1'), "# one`n`$a = `$x -ne 'a' -and `$x -ne 'b'`n")
            & $git add comment.ps1; & $git commit --quiet -m 'comment'
            [IO.File]::WriteAllText((Join-Path $repo 'comment.ps1'), "# two`n`$a = `$x -ne 'a' -and `$x -ne 'b'`n")
            & $git commit --quiet -am 'comment changed'
            $r = & $main @{ Copy = $repo; Conditions = @('comment.ps1'); Base = 'HEAD~1' }; $comment = $r.Text; $commentCode = $r.Code
            Write-Host ($comment.TrimEnd() -replace '(?m)^', '    ')
            $commentCode -eq 1 -and $comment -match 'comment\.ps1, for which no condition revert could be written on lines changed since HEAD~1, so no revert was run' -and
                $comment -notmatch '(?m)^revert-run: condition ' -and
                $nothing.Count -eq 0 -and $deleted.Count -eq 0 -and $noneSinceCode -eq 1 -and
                $noneSince -match 'spans\.ps1, for which no condition revert could be written on lines changed since HEAD, so no revert was run' -and
                $sinceCode -eq 0 -and $since -match '(?m)^revert-run: 1 condition revert\(s\) written for spans\.ps1, on lines changed since HEAD~1\.\r?$' -and
                $spans.Count -eq 1 -and $spans[0].Name -ceq "condition spans.ps1:1 -and drops `$x -ne 'b'" -and $spans[0].Lines -eq 2 -and
                $spans[0].Find -ceq "`$ok = `$x -ne 'b' -and`n    `$x -ne 'z'" -and $spans[0].Replace -ceq "`$ok = `$x -ne 'z'" -and
                ($said -join '|') -ceq "5 -in drops 'a'|5 -in drops 'b'|5 -in drops 'c'|6 -notin drops 'q'|6 -notin drops 'r'|6 -notin drops 's'|9 -in drops [string]|9 -in drops [int]|9 -in drops [char]" -and
                ($written.Unwritten -join '|') -ceq 'line 17, a -in of one element' -and $aloneCode -eq 1 -and $alone -match '-Base limits -Conditions, which is not given' -and
                $badRefCode -eq 1 -and $badRef -match '-Base no-such-ref is not a ref git can diff in the copy' -and (& $same) } }
        @{ Name = 'with GIT_DIR naming a clone whose origin/main is later, -Conditions with -Base and -Copy writes the reverts of the copy''s own diff (#655)'; Test = {
            $d = Join-Path $temp 'env-copy'; $later = Join-Path $temp 'env-later'
            git init --quiet $d
            $g = { git -C $d -c user.name=s -c user.email=s@example.invalid -c commit.gpgsign=false -c core.autocrlf=false @args; if ($LASTEXITCODE) { throw "git $args failed." } }
            $text = { param([string] $value) [IO.File]::WriteAllText((Join-Path $d 's.ps1'), "param([switch] `$SelfTest)`n`$x = 1`n`$ok = `$x -eq 1 -and `$x -ne $value`nWrite-Host 'OK - self-test passed: all 1 cases.'`nexit 0`n") }
            & $text '2'; & $g add s.ps1; & $g commit --quiet -m one; & $g update-ref refs/remotes/origin/main HEAD
            & $text '3'; & $g commit --quiet -am two
            git clone --quiet $d $later; git -C $later update-ref refs/remotes/origin/main HEAD
            $env:GIT_DIR = Join-Path $later '.git'
            try { $got = & pwsh -NoProfile -WorkingDirectory $d -File $PSCommandPath -Copy $d -Conditions 's.ps1' -Base 'refs/remotes/origin/main' 2>&1 | Out-String; $code = $LASTEXITCODE }
            finally { Remove-Item Env:GIT_DIR }
            Write-Host ($got.TrimEnd() -replace '(?m)^', '    ')
            $code -eq 0 -and $got -match '(?m)^OK - revert-run: 2 revert\(s\) run or refused: ' } }
        @{ Name = 'with GIT_DIR naming another repository and -Copy left out, the reverts run on clones of the repository it is run from, not handed the GIT_DIR, and the other''s HEAD still names its branch, serially and with -Parallel (#655)'; Test = {
            $t = & $twoCommits 'env-own'; $foreign = & $twoCommits 'env-foreign'
            $branch = "$(git -C $foreign.Dir symbolic-ref HEAD)".Trim()
            $r = & $one "`$b = ''beta''" "`$b = ''other''" "; Args = @('-Mode', 'env')"
            $p = & $list 'env-own' "@{ Reverts = @( $r, $($r -replace "Name = 'R'", "Name = 'S'") ) }"
            $results = foreach ($how in 'serially', 'with -Parallel') {
                # The clones go to the child's temp directory, a folder of the self-test's own.
                $clonesAt = Join-Path $temp "env-clones-$($how -replace '\W')"
                New-Item -ItemType Directory -Path $clonesAt | Out-Null
                $was = @($env:TEMP, $env:TMP, $env:TMPDIR); $env:TEMP = $env:TMP = $env:TMPDIR = $clonesAt
                $more = if ($how -ceq 'serially') { @() } else { @('-Parallel', '-ThrottleLimit', '2') }
                $env:GIT_DIR = Join-Path $foreign.Dir '.git'
                try { $got = & pwsh -NoProfile -WorkingDirectory $t.Dir -File $PSCommandPath -List $p @more 2>&1 | Out-String; $code = $LASTEXITCODE }
                finally { Remove-Item Env:GIT_DIR; $env:TEMP, $env:TMP, $env:TMPDIR = $was }
                $on = "$(git -C $foreign.Dir symbolic-ref --quiet HEAD)".Trim()
                Write-Host ("    ${how}: the other's HEAD is $(if ($on) { $on } else { 'detached' })`n" + ($got.TrimEnd() -replace '(?m)^', '    '))
                $code -eq 0 -and $got -match "(?m)^revert-run: no -Copy given: cloned HEAD of .+env-own, $($t.Second), into " -and
                    $got -match '(?m)^OK - revert-run: 2 revert\(s\) run or refused: 2 passes\.' -and $on -ceq $branch }
            $results[0] -and $results[1] -and (& $untouched $t) -and (& $untouched $foreign) } }
        @{ Name = 'of two shapes that start together, the outer comes first: Get-ShapeOrder given each inner first, and 30 chains each inside one of the other operator (#400)'; Test = {
            # Given inner first, a sort that keeps tied items in order leaves them so, and one that
            # does not turns some over; only the second key puts every outer first, on any runtime.
            $fake = { param($at, $to, $tag) @{ Tag = $tag; Node = [pscustomobject]@{ Extent = [pscustomobject]@{ StartOffset = $at; EndOffset = $to } } } }
            $given = @(for ($i = 0; $i -lt 30; $i++) { & $fake (10 * $i) (10 * $i + 3) "inner$i"; & $fake (10 * $i) (10 * $i + 8) "outer$i" })
            $sorted = @(Get-ShapeOrder -Shapes $given | ForEach-Object { $_.Tag })
            $wantSorted = @(for ($i = 0; $i -lt 30; $i++) { "outer$i"; "inner$i" })
            # Read from a script: with 60 tied shapes, Sort-Object on 7.6.9 turns some over too.
            $nests = Join-Path $temp 'nests'
            New-Item -ItemType Directory -Path $nests -Force | Out-Null
            $chains = for ($i = 1; $i -le 30; $i++) { "`$m$i = `$k -and `$x -eq 'b$i' -or `$x -eq 'c$i'" }
            [IO.File]::WriteAllText((Join-Path $nests 'nests.ps1'), (($chains -join "`n") + "`n"))
            $order = @((Get-ConditionRevert -Root $nests -Script 'nests.ps1').Reverts | ForEach-Object { ($_.Name -split ' ')[1, 2] -join ' ' })
            $want = @(for ($i = 1; $i -le 30; $i++) { "nests.ps1:$i -or"; "nests.ps1:$i -or"; "nests.ps1:$i -and"; "nests.ps1:$i -and" })
            ($sorted -join '|') -ceq ($wantSorted -join '|') -and ($order -join '|') -ceq ($want -join '|') -and (& $same) } }
        @{ Name = 'with neither -List, -Defaults nor -Conditions, with -Conditions or -Defaults given on the command line as commas only, and with -Defaults naming no file of the copy, the run fails, exit 1, and runs nothing (#489)'; Test = {
            $r = & $main @{ Copy = $repo }; $neither = $r.Text; $neitherCode = $r.Code
            $r = & $main @{ Copy = $repo; Defaults = @('no-such.ps1') }; $missing = $r.Text; $missingCode = $r.Code
            # Through the command line, as the comma split and the blank filter are the script's.
            $cond = & pwsh -NoProfile -File $PSCommandPath -Copy $repo -Conditions ' , ' 2>&1 | Out-String; $condCode = $LASTEXITCODE
            $def = & pwsh -NoProfile -File $PSCommandPath -Copy $repo -Defaults ' , ' 2>&1 | Out-String; $defCode = $LASTEXITCODE
            Write-Host (($cond + $def).TrimEnd() -replace '(?m)^', '    ')
            $neitherCode -eq 1 -and $neither -match 'give -List, -Defaults, -Conditions or more than one' -and
                $condCode -eq 1 -and $cond -match 'give -List, -Defaults, -Conditions or more than one' -and $cond -notmatch '(?m)^revert-run: ' -and
                $defCode -eq 1 -and $def -match 'give -List, -Defaults, -Conditions or more than one' -and $def -notmatch '(?m)^revert-run: ' -and
                $missingCode -eq 1 -and $missing -match '-Defaults names no-such\.ps1, which is not a file in the copy' -and (& $same) } }
        @{ Name = 'Find occurring 0 times, twice, or only ignoring case is refused with the count, and so is an edit that changes no line; the file is unchanged'; Test = {
            $p = & $list 'count' "@{ Reverts = @( $(& $one 'zzz' 'y'), $(& $one "''alpha''" "''other''"), $(& $one "`$A = ''ALPHA''" 'y'), $(& $one "`$b = ''beta''" "`$b = ''beta''") ) }"
            $got = & $run $p
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 0 -and @([regex]::Matches($got.Text, '(?m)^revert-run: R -- refused: Find occurs 0 times in stub\.ps1')).Count -eq 2 -and
                $got.Text -match '(?m)^revert-run: R -- refused: Find occurs 2 times in stub\.ps1' -and
                $got.Text -match '(?m)^revert-run: R -- refused: the edit changes no line' -and (& $same) } }
        @{ Name = 'an empty Find, a File outside the copy, ignored or named in another case, and a binary File are refused, and no file is changed'; Test = {
            $at = { param($file, $find) "@{ Name = 'R'; File = '$file'; Find = '$find'; Replace = 'zz'; SelfTest = 'stub.ps1' }" }
            $p = & $list 'refused' "@{ Reverts = @( $(& $at 'stub.ps1' ''), $(& $at '../outside.txt' 'outside'), $(& $at 'ignored.txt' 'ignored'), $(& $at 'STUB.PS1' 'alpha'), $(& $at 'bin.dat' 'ab') ) }"
            $got = & $run $p
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $untouched = (Get-Content -LiteralPath (Join-Path $temp 'outside.txt') -Raw).Trim() -eq 'outside one' -and
                (Get-Content -LiteralPath (Join-Path $repo 'ignored.txt') -Raw).Trim() -eq 'ignored one' -and
                "$([IO.File]::ReadAllBytes((Join-Path $repo 'bin.dat')))" -eq '97 98 0 99 10'
            $got.Code -eq 0 -and $got.Text -match '(?m)^revert-run: R -- refused: Find is empty' -and
                @([regex]::Matches($got.Text, '(?m)^revert-run: R -- refused: \S+ is not a file git tracks in the copy under that name')).Count -eq 3 -and
                $got.Text -match '(?m)^revert-run: R -- refused: git reads bin\.dat as binary' -and $untouched -and (& $same) } }
        @{ Name = 'an edit changing two lines is refused with Lines unset, and runs with Lines = 2'; Test = {
            $two = { param($more) & $one "`$b = ''beta''`n`$c = ''gamma''" "`$b = ''x''`n`$c = ''y''" $more }
            $refused = & $run (& $list 'two' "@{ Reverts = @( $(& $two '') ) }")
            $allowed = & $run (& $list 'two-allowed' "@{ Reverts = @( $(& $two '; Lines = 2') ) }")
            Write-Host ($refused.Text.TrimEnd() -replace '(?m)^', '    ')
            $refused.Code -eq 0 -and $refused.Text -match '(?m)^revert-run: R -- refused: the edit changes 2 added and 2 removed lines, more than Lines = 1' -and
                $allowed.Code -eq 0 -and $allowed.Text -match '(?m)^revert-run: R -- passes \(exit 0\)' -and (& $same) } }
        @{ Name = 'a self-test that fails is reported fails, with its summary line'; Test = {
            $got = & $run (& $list 'fails' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }")
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 0 -and $got.Text -match '(?m)^revert-run: R -- fails \(exit 1\): FAILED - self-test: 1 of 1 case\(s\) did not hold\.' -and
                $got.Text -match '(?m)^\| R \| fails \| 1 \| FAILED - self-test: 1 of 1' -and $got.Text -match 'stub\.ps1 \| 2 \+-' -and (& $same) } }
        @{ Name = 'a self-test that passes is reported passes, run from the copy''s root'; Test = {
            $got = & $run (& $list 'passes' "@{ Reverts = @( $(& $one "`$b = ''beta''" "`$b = ''other''" "; Args = @('-Mode', 'root')") ) }")
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 0 -and $got.Text -match '(?m)^revert-run: R -- passes \(exit 0\): OK - self-test passed' -and (& $same) } }
        @{ Name = 'a self-test that throws before its summary line is reported crashed, whatever its exit code'; Test = {
            $got = & $run (& $list 'crashed' "@{ Reverts = @( $(& $one "`$b = ''beta''" "`$b = ''other''" "; Args = @('-Mode', 'throw')") ) }")
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $judged = @((Get-RevertResult -ExitCode 0 -Said 'no summary').Result, (Get-RevertResult -ExitCode 1 -Said 'OK - self-test passed: all 1 cases.').Result,
                (Get-RevertResult -ExitCode 0 -Said 'FAILED - self-test: 1 of 1').Result)
            # The last summary line is judged: one that runs another's self-test prints two.
            $last = Get-RevertResult -ExitCode 1 -Said "OK - self-test passed: all 2 cases.`nFAILED - self-test: 1 of 3 case(s) did not hold."
            $got.Code -eq 0 -and $got.Text -match '(?m)^revert-run: R -- crashed \(exit 1\): \r?$' -and "$judged" -eq 'crashed crashed crashed' -and
                $last.Result -eq 'fails' -and $last.Summary -eq 'FAILED - self-test: 1 of 3 case(s) did not hold.' -and (& $same) } }
        @{ Name = 'a self-test still running at -TimeoutSeconds is killed with the child it waits on and reported timed out at the limit or after it and under 60 s, with the seconds it ran and no exit code; one that leaves a child holding its output open is reported crashed a few seconds after it exits; the copy is clean after each, and the next revert runs (#424)'; Test = {
            $sleepPid = Join-Path $temp 'sleep.pid'; $lingerPid = Join-Path $temp 'linger.pid'
            $p = & $list 'timeout' ("@{ Reverts = @( $(& $one "`$b = ''beta''" "`$b = ''other''" "; Args = @('-Mode', 'sleep', '-PidFile', '$sleepPid')"), " +
                "$(& $one "`$b = ''beta''" "`$b = ''held''" "; Args = @('-Mode', 'linger', '-PidFile', '$lingerPid')"), $(& $one "`$b = ''beta''" "`$b = ''next''") ) }")
            # The case's own bound on the run, not the run's code: with the run's limit reverted it
            # fails this case rather than hanging the self-test.
            $start = [Diagnostics.ProcessStartInfo]::new((Get-Command pwsh -CommandType Application | Select-Object -First 1).Source)
            foreach ($a in '-NoProfile', '-File', $PSCommandPath, '-Copy', $repo, '-List', $p, '-TimeoutSeconds', '20') { $start.ArgumentList.Add($a) }
            $start.RedirectStandardOutput = $true; $start.RedirectStandardError = $true; $start.UseShellExecute = $false
            $child = [Diagnostics.Process]::Start($start)
            $out = $child.StandardOutput.ReadToEndAsync(); $err = $child.StandardError.ReadToEndAsync()
            $bounded = $child.WaitForExit(120000)
            if (-not $bounded) { $child.Kill($true); $child.WaitForExit(); & $git checkout -q -- stub.ps1; Write-Host '    the run was still going after 120 s, and was killed' }
            # The sleep's child is ended only by a kill of the whole tree; the linger's is left on
            # purpose, and holds this run's output too, so it is ended before that is read.
            $orphan = & $endSavedChild $sleepPid
            $lingered = & $endSavedChild $lingerPid
            $recorded = & $savedRecord $sleepPid
            [void] [Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]] @($out, $err), 10000)
            $text = (@($out, $err) | Where-Object IsCompleted | ForEach-Object Result) -join ''
            Write-Host ($text.TrimEnd() -replace '(?m)^', '    ')
            if ($orphan) { Write-Host "    the sleeping self-test's child was still running after the kill: $orphan" }
            if (-not $recorded) { Write-Host "    the sleeping self-test's stub saved no whole ID and start time, so whether its child outlived the kill is not known" }
            if (-not $lingered) { Write-Host "    the lingering self-test's child was not found by the ID and start time its stub saved" }
            $after = if ($text -match '(?m)^revert-run: R -- timed out: killed after (\d+\.\d) s, at the limit of 20 s\r?$') { [double] $Matches[1] } else { -1 }
            # Under 60 s, not five past the limit: a loaded pre-push check.ps1 run killed it at
            # 26.8 s (#510).
            $bounded -and $child.ExitCode -eq 0 -and $after -ge 20 -and $after -lt 60 -and $recorded -and -not $orphan -and $lingered -and
                $text -match '(?m)^\| R \| timed out \|  \| killed after \d+\.\d s, at the limit of 20 s \|' -and
                $text -match '(?m)^revert-run: R -- crashed \(exit 0\): its output was still held open 5 s after it exited, by a process it left running\r?$' -and
                @([regex]::Matches($text, '(?m)^revert-run: R -- ')).Count -eq 3 -and $text -match '(?m)^revert-run: R -- passes \(exit 0\)' -and
                $text -match '(?m)^OK - revert-run: 3 revert\(s\) run or refused: 1 crashed, 1 passes, 1 timed out\.' -and (& $same) } }
        @{ Name = 'a process with the ID a stub saved is not taken for its child, nor stopped, where its start time is an hour or 1.1 seconds from the saved one either way, or cannot be read, or its handle cannot; nor is one where the file is not there, is empty or is cut short (#614)'; Test = {
            $f = Join-Path $temp 'reused.pid'
            $own = Start-Process ([Environment]::ProcessPath) -ArgumentList '-NoProfile', '-Command', 'Start-Sleep -Seconds 300' -NoNewWindow -PassThru # strict-lists: one
            try {
                $began = $own.StartTime.ToUniversalTime()
                $taken = @(foreach ($seconds in -3600, 3600, -1.1, 1.1) {
                        Set-Content -LiteralPath $f -Value ('{0} {1:o}' -f $own.Id, $began.AddSeconds($seconds))
                        if (& $savedChild $f) { "found at $seconds s" }
                        if (& $endSavedChild $f) { "ended at $seconds s" }
                    })
                Set-Content -LiteralPath $f -Value ('{0} {1:o}' -f $own.Id, $began)
                # One the account may not read, as PowerShell hands it over.
                $taken += @(& { function Get-Process { [pscustomobject] @{ Id = $own.Id; ProcessName = 'other'; SafeHandle = 'held'; StartTime = $null } }
                        if (& $savedChild $f) { 'found with no start time' } })
                $taken += @(& { function Get-Process { [pscustomobject] @{ Id = $own.Id; ProcessName = 'other'; SafeHandle = $null; StartTime = $began } }
                        if (& $savedChild $f) { 'found with no handle' } })
                if (& $savedChild (Join-Path $temp 'no-such.pid')) { $taken += 'found with no file' }
                $whole = '{0} {1:o}' -f $own.Id, $began
                $short = @(foreach ($cut in '', "$($own.Id)", "$($own.Id) ", $whole.Substring(0, $whole.Length - 9)) {
                        Set-Content -LiteralPath $f -Value $cut -NoNewline
                        if ((& $savedRecord $f) -or (& $endSavedChild $f)) { "found with '$cut'" } })
                $taken += $short
                $running = -not $own.WaitForExit(500)
                Write-Host "    taken for the child: $($taken -join ', '); still running: $running"
                $taken.Count -eq 0 -and $running }
            finally { $own.Kill(); $own.WaitForExit() } } }
        @{ Name = 'the process a stub saved is taken for its child by its ID and start time, 0.9 seconds off either way too, named with both, and stopped, its handle opened before its start time is read; one that ends once that is read is named too (#614)'; Test = {
            $f = Join-Path $temp 'own.pid'
            $own = Start-Process ([Environment]::ProcessPath) -ArgumentList '-NoProfile', '-Command', 'Start-Sleep -Seconds 300' -NoNewWindow -PassThru # strict-lists: one
            try {
                $began = $own.StartTime.ToUniversalTime()
                $found = @(foreach ($seconds in -0.9, 0.9, 0) {
                        Set-Content -LiteralPath $f -Value ('{0} {1:o}' -f $own.Id, $began.AddSeconds($seconds))
                        & $savedChild $f | ForEach-Object Id
                    })
                # One that ends once its start time is read: PowerShell gives $null for the
                # next read.
                $reads = @{ Left = 1; Order = @() }
                $gone = & {
                    function Get-Process {
                        # GetNewClosure takes this function's own variables alone.
                        $left, $at = $reads, $began
                        [pscustomobject] @{ Id = $own.Id; ProcessName = 'gone' } |
                            Add-Member -PassThru ScriptProperty SafeHandle { $left.Order += 'handle'; 'held' }.GetNewClosure() |
                            Add-Member -PassThru ScriptProperty StartTime {
                                $left.Order += 'start'; if ($left.Left-- -gt 0) { $at } }.GetNewClosure() }
                    function Stop-Process { param($InputObject, [switch] $Force) }
                    & $endSavedChild $f }
                $ended = & $endSavedChild $f
                $stopped = $own.WaitForExit(10000)
                Write-Host "    ended: $ended; stopped: $stopped; gone after one read: $gone; read in order: $($reads.Order)"
                $gone -ceq ('gone ({0}), started {1:o}' -f $own.Id, $began) -and "$($reads.Order)" -ceq 'handle start' -and
                    "$found" -ceq "$($own.Id) $($own.Id) $($own.Id)" -and $stopped -and $null -eq (& $savedChild $f) -and
                    $ended -match "^\S+ \($($own.Id)\), started $([regex]::Escape($began.ToString('s')))\.\d+Z$" }
            finally { $own.Kill(); $own.WaitForExit() } } }
        @{ Name = 'the file is restored after each revert, and a copy left dirty by one is caught before the next'; Test = {
            $both = "@{ Reverts = @( $(& $one "`$b = ''beta''" "`$b = ''other''" "; Args = @('-Mode', 'dirty')"), $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            $got = & $run (& $list 'dirty' $both)
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $restored = [IO.File]::ReadAllText($stubPath) -ceq "$stub`n"
            Remove-Item -LiteralPath (Join-Path $repo 'left.txt') -ErrorAction SilentlyContinue
            $got.Code -eq 1 -and $got.Text -match 'after R the copy is left dirty, so no later revert was run: left\.txt' -and
                @([regex]::Matches($got.Text, '(?m)^revert-run: R -- ')).Count -eq 1 -and $restored -and (& $same) } }
        @{ Name = 'a copy with uncommitted changes at the start is refused, exit 1, and no revert is run'; Test = {
            [IO.File]::AppendAllText($stubPath, "# edited`n")
            try { $got = & $run (& $list 'start' "@{ Reverts = @( $(& $one "`$b = ''beta''" "`$b = ''other''") ) }") }
            finally { & $git checkout -q -- stub.ps1 }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 1 -and $got.Text -match 'has uncommitted changes, so no revert was run: stub\.ps1' -and $got.Text -notmatch '(?m)^revert-run: R -- ' -and (& $same) } }
        @{ Name = 'with -Copy left out, the run clones HEAD of the repository it is run from into a new folder under the temp directory, names it and the commit by full SHA, runs there, and keeps it, naming it again at the end (#467)'; Test = {
            $head = "$(& $git rev-parse HEAD)".Trim()
            $p = & $list 'cloned' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            Push-Location -LiteralPath $repo
            try { $got = & $main @{ List = $p; CloneParent = $temp } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $clone = if ($got.Text -match "(?m)^revert-run: no -Copy given: cloned HEAD of .+, $head, into (.+)\.\r?$") { $Matches[1] } else { '' }
            $kept = $clone -and (Test-Path -LiteralPath (Join-Path $clone 'stub.ps1')) -and "$(git -C $clone rev-parse HEAD)".Trim() -ceq $head
            $got.Code -eq 0 -and $clone.StartsWith((Join-Path $temp 'revert-run-copy-'), [StringComparison]::OrdinalIgnoreCase) -and $kept -and
                $got.Text -match '(?m)^revert-run: R -- fails \(exit 1\): FAILED - self-test: 1 of 1' -and $got.Text -notmatch 'not in the clone' -and
                $got.Text.TrimEnd().EndsWith("revert-run: the clone is kept at $clone.") -and (& $same) } }
        @{ Name = 'with -Copy left out, an uncommitted change and an untracked file in the repository are named as not in the clone, and the revert runs against the committed text (#467)'; Test = {
            [IO.File]::WriteAllText($stubPath, ($stub -replace "'alpha'", "'edited'") + "`n")
            $untracked = Join-Path $repo 'untracked.txt'
            Set-Content -LiteralPath $untracked -Value 'not committed'
            $p = & $list 'cloned-dirty' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            Push-Location -LiteralPath $repo
            try { $got = & $main @{ List = $p; CloneParent = $temp } } finally { Pop-Location; & $git checkout -q -- stub.ps1; Remove-Item -LiteralPath $untracked }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 0 -and $got.Text -match '(?m)^revert-run: what is uncommitted or untracked in .+ is not in the clone: stub\.ps1, untracked\.txt\.\r?$' -and
                $got.Text -match '(?m)^revert-run: R -- fails \(exit 1\)' -and (& $same) } }
        @{ Name = 'with -Copy left out, a run that fails after the clone is made keeps the clone and names it after the failure (#467)'; Test = {
            Push-Location -LiteralPath $repo
            try { $got = & $main @{ Defaults = @('no-such.ps1'); CloneParent = $temp } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $clone = if ($got.Text -match '(?m)^revert-run: no -Copy given: cloned HEAD of .+, [0-9a-f]{40}, into (.+)\.\r?$') { $Matches[1] } else { '' }
            $got.Code -eq 1 -and $clone -and (Test-Path -LiteralPath (Join-Path $clone 'stub.ps1')) -and
                $got.Text -match '(?m)^FAILED - revert-run: -Defaults names no-such\.ps1, which is not a file in the copy' -and
                $got.Text.TrimEnd().EndsWith("revert-run: the clone is kept at $clone.") -and (& $same) } }
        @{ Name = 'with -Copy left out, a list that cannot be read, no revert asked for, and -Base without -Conditions each fail, exit 1, before any clone is made (#467)'; Test = {
            $parent = Join-Path $temp 'no-clone'
            New-Item -ItemType Directory -Path $parent | Out-Null
            $p = & $list 'before-clone' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            Push-Location -LiteralPath $repo
            try {
                $unread = & $main @{ List = (Join-Path $temp 'no-such-list.psd1'); CloneParent = $parent }
                $none = & $main @{ CloneParent = $parent }
                $base = & $main @{ List = $p; Base = 'HEAD'; CloneParent = $parent }
            }
            finally { Pop-Location }
            foreach ($r in $unread, $none, $base) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
            $unread.Code -eq 1 -and $unread.Text -match 'no-such-list\.psd1 cannot be read' -and $none.Code -eq 1 -and $none.Text -match 'give -List, -Defaults, -Conditions' -and
                $base.Code -eq 1 -and $base.Text -match '-Base limits -Conditions, which is not given' -and
                "$($unread.Text)$($none.Text)$($base.Text)" -notmatch 'cloned HEAD' -and -not @(Get-ChildItem -LiteralPath $parent -Force) -and (& $same) } }
        @{ Name = 'with -Copy left out, run from a repository with no commit, the run fails, exit 1, and makes no clone (#467)'; Test = {
            $unborn = Join-Path $temp 'unborn'
            New-Item -ItemType Directory -Path $unborn | Out-Null
            git -C $unborn init --quiet
            $p = & $list 'unborn' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            Push-Location -LiteralPath $unborn
            try { $got = & $main @{ List = $p; CloneParent = $unborn } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 1 -and $got.Text -match '(?m)^FAILED - revert-run: no -Copy was given, and none could be made: .*unborn has no commit at HEAD\.' -and
                (@(Get-ChildItem -LiteralPath $unborn -Force | ForEach-Object Name) -join '|') -ceq '.git' -and (& $same) } }
        @{ Name = 'with -Copy left out, run on a detached HEAD at a commit on no branch, the clone is at that commit (#467)'; Test = {
            $branch = "$(& $git symbolic-ref --short HEAD)".Trim()
            $p = & $list 'detached' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            & $git checkout -q --detach
            try {
                Set-Content -LiteralPath (Join-Path $repo 'detached.txt') -Value 'on no branch'
                & $git add detached.txt
                & $git commit --quiet -m detached
                $head = "$(& $git rev-parse HEAD)".Trim()
                Push-Location -LiteralPath $repo
                try { $got = & $main @{ List = $p; CloneParent = $temp } } finally { Pop-Location }
            }
            finally { & $git checkout -q $branch }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $clone = if ($got.Text -match "(?m)^revert-run: no -Copy given: cloned HEAD of .+, $head, into (.+)\.\r?$") { $Matches[1] } else { '' }
            $got.Code -eq 0 -and $clone -and "$(git -C $clone rev-parse HEAD)".Trim() -ceq $head -and (Test-Path -LiteralPath (Join-Path $clone 'detached.txt')) -and
                $got.Text -match '(?m)^revert-run: R -- fails \(exit 1\)' -and (& $same) } }
        @{ Name = 'with -Copy left out, run from a subdirectory of the repository, the clone is of the repository, named by its top folder (#467)'; Test = {
            $sub = Join-Path $repo 'sub'
            New-Item -ItemType Directory -Path $sub | Out-Null
            $top = "$(& $git rev-parse --show-toplevel)".Trim()
            $p = & $list 'subdir' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            Push-Location -LiteralPath $sub
            try { $got = & $main @{ List = $p; CloneParent = $temp } } finally { Pop-Location; Remove-Item -LiteralPath $sub }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 0 -and $got.Text -match "(?m)^revert-run: no -Copy given: cloned HEAD of $([regex]::Escape($top)), [0-9a-f]{40}, into " -and
                $got.Text -match '(?m)^revert-run: R -- fails \(exit 1\)' -and (& $same) } }
        @{ Name = 'with -Copy left out, a git step that fails ends the run, exit 1, naming the step, with no clone named (#467)'; Test = {
            # A file as the parent: git cannot make the clone's folder inside it.
            $file = Join-Path $temp 'a-file'
            Set-Content -LiteralPath $file -Value 'not a folder'
            $p = & $list 'git-fails' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            Push-Location -LiteralPath $repo
            try { $got = & $main @{ List = $p; CloneParent = $file } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 1 -and $got.Text -match '(?m)^FAILED - revert-run: no -Copy was given, and none could be made: git clone --quiet --no-checkout .+ failed' -and
                $got.Text -notmatch 'cloned HEAD' -and $got.Text -notmatch 'the clone is kept' -and $got.Text -notmatch '(?m)^revert-run: R -- ' -and (& $same) } }
        @{ Name = 'run as a command with -Copy left out, from the repository, the clone is made in a new folder directly under the temp directory, of the repository run from (#467)'; Test = {
            # The real defaults of -Copy, -From and -CloneParent, which the cases above inject; the
            # clone is removed after.
            $head = "$(& $git rev-parse HEAD)".Trim()
            $top = "$(& $git rev-parse --show-toplevel)".Trim()
            $p = & $list 'command' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            $got = & pwsh -NoProfile -WorkingDirectory $repo -File $PSCommandPath -List $p 2>&1 | Out-String; $code = $LASTEXITCODE
            Write-Host ($got.TrimEnd() -replace '(?m)^', '    ')
            $clone = if ($got -match "(?m)^revert-run: no -Copy given: cloned HEAD of $([regex]::Escape($top)), $head, into (.+)\.\r?$") { $Matches[1] } else { '' }
            try {
                $under = $clone -and (Split-Path -Parent $clone) -eq [IO.Path]::GetTempPath().TrimEnd('\', '/') -and
                    (Split-Path -Leaf $clone) -match '^revert-run-copy-[0-9a-f]{8}$' -and (Test-Path -LiteralPath (Join-Path $clone 'stub.ps1'))
            }
            finally { if ($clone -and (Test-Path -LiteralPath $clone)) { Remove-Item -LiteralPath $clone -Recurse -Force } }
            # The removal is held too, so a self-test run leaves no clone in the temp directory.
            $code -eq 0 -and $under -and -not (Test-Path -LiteralPath $clone) -and $got -match '(?m)^revert-run: R -- fails \(exit 1\)' -and
                $got.TrimEnd().EndsWith("revert-run: the clone is kept at $clone.") -and (& $same) } }
        @{ Name = 'with -Copy left out, run from a directory in no repository, the run fails, exit 1, makes no clone and runs no revert (#467)'; Test = {
            $nowhere = Join-Path $temp 'nowhere'
            New-Item -ItemType Directory -Path $nowhere | Out-Null
            $p = & $list 'nowhere' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            # git looks no higher than $temp, so a repository above the temp directory is not found.
            $was = $env:GIT_CEILING_DIRECTORIES; $env:GIT_CEILING_DIRECTORIES = $temp
            Push-Location -LiteralPath $nowhere
            try { $got = & $main @{ List = $p; CloneParent = $nowhere } } finally { Pop-Location; $env:GIT_CEILING_DIRECTORIES = $was }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 1 -and $got.Text -match '(?m)^FAILED - revert-run: no -Copy was given, and none could be made: .*nowhere is not in a git repository' -and
                $got.Text -notmatch '(?m)^revert-run: R -- ' -and -not @(Get-ChildItem -LiteralPath $nowhere -Force) -and (& $same) } }
        @{ Name = 'with -Parallel, reverts that end out of order run at once, each on a clone of the same commit, and their lines and table are in the list''s order (#599)'; Test = {
            $order = Join-Path $temp 'order.txt'
            # Each waits up to 60 s for another's file, so a start slower than the others by less
            # changes nothing: P2 goes on once P1 and P3 have started, P3 once P2 has ended, and P1
            # once P3 has ended (#656). So none ends before all three have started, whichever the
            # runner starts first. A start later than 60 s, or a stall as long, reads as two at once
            # do: a stub gave up.
            $entry = { param([string] $name, [string[]] $await, [string] $find, [string] $replace)
                $more = "; Args = @('-Mode', 'order', '-Name', '$name', '-PidFile', '$order', '-Started', '$order.$name-started', '-Ended', '$order.$name-ended', '-Await', '$order.$($await[0])'$(if ($await.Count -gt 1) { ", '-AwaitToo', '$order.$($await[1])'" }))"
                (& $one $find $replace $more) -replace "Name = 'R'", "Name = '$name'" }
            $p = & $list 'parallel-order' ("@{ Reverts = @( $(& $entry 'P1' 'P3-ended' "`$a = ''alpha''" "`$a = ''other''"), " +
                "$(& $entry 'P2' 'P1-started', 'P3-started' "`$b = ''beta''" "`$b = ''other''"), $(& $entry 'P3' 'P2-ended' "`$c = ''gamma''" "`$c = ''other''") ) }")
            $head = "$(& $git rev-parse HEAD)".Trim()
            Push-Location -LiteralPath $repo
            try { $got = & $main @{ List = $p; CloneParent = $temp; Parallel = $true; ThrottleLimit = 3 } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            # The order they ended in, and whether the repository is as it was: printed on every
            # run, as check.ps1 shows this output only where the self-test fails. A run refused
            # before any stub ran leaves no file.
            $ended = if (Test-Path -LiteralPath $order) { @(Get-Content -LiteralPath $order) -join ',' } else { 'none' }
            $gaveUp = @('P1', 'P2', 'P3' | Where-Object { Test-Path -LiteralPath "$order.$_-gave-up" }) -join ','
            $unchanged = & $same
            Write-Host "    ended in the order: $ended; gave up: $(if ($gaveUp) { "$gaveUp (no file came in 60 s, as where fewer than three ran at once or one started late)" } else { 'none' }); the repository is $(if ($unchanged) { 'as it was' } else { 'CHANGED' })"
            $lines = @([regex]::Matches($got.Text, '(?m)^revert-run: (P\d) -- ') | ForEach-Object { $_.Groups[1].Value }) -join ','
            $table = @([regex]::Matches($got.Text, '(?m)^\| (P\d) \| ') | ForEach-Object { $_.Groups[1].Value }) -join ','
            $got.Code -eq 0 -and $ended -ceq 'P2,P3,P1' -and -not $gaveUp -and $lines -ceq 'P1,P2,P3' -and $table -ceq 'P1,P2,P3' -and
                $got.Text -match '(?m)^revert-run: each self-test run is limited to 600 s, by -TimeoutSeconds; -Parallel runs up to 3 at once, on 3 clone\(s\), no two on one at once\.' -and
                $got.Text -match "(?m)^revert-run: no -Copy given: cloned HEAD of .+, $head, into " -and
                @([regex]::Matches($got.Text, "(?m)^revert-run: -Parallel: cloned $head again, from .+, into ")).Count -eq 2 -and
                $got.Text -match '(?m)^revert-run: P1 -- fails \(exit 1\)' -and $got.Text -match '(?m)^revert-run: P3 -- passes \(exit 0\)' -and
                $got.Text -match '(?m)^OK - revert-run: 3 revert\(s\) run or refused: 1 fails, 2 passes\.' -and
                $got.Text -match '(?m)^revert-run: the clones are kept at [^,]+, [^,]+, [^,]+\.\r?$' -and $unchanged } }
        @{ Name = 'with -Parallel and no -ThrottleLimit, the cap is 2, below the reverts'' count it makes 2 clones, and a revert run on a clone another left sees only its own edit (#599)'; Test = {
            $entry = { param([string] $name, [string] $find, [string] $replace, [string] $more)
                (& $one $find $replace $more) -replace "Name = 'R'", "Name = '$name'" }
            $p = & $list 'parallel-own' ("@{ Reverts = @( $(& $entry 'Q1' "`$b = ''beta''" "`$b = ''other''" "; Args = @('-Mode', 'one', '-Wait', '5')"), " +
                "$(& $entry 'Q2' "`$c = ''gamma''" "`$c = ''other''" "; Args = @('-Mode', 'one', '-Wait', '5')"), $(& $entry 'Q3' "`$b = ''beta''" "`$b = ''again''" "; Args = @('-Mode', 'one')") ) }")
            Push-Location -LiteralPath $repo
            try { $got = & $main @{ List = $p; CloneParent = $temp; Parallel = $true } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 0 -and @([regex]::Matches($got.Text, '(?m)^revert-run: -Parallel: cloned [0-9a-f]{40} again')).Count -eq 1 -and
                $got.Text -match 'runs up to 2 at once' -and $got.Text -match '(?m)^OK - revert-run: 3 revert\(s\) run or refused: 3 passes\.' -and
                $got.Text -match '(?m)^revert-run: the clones are kept at [^,]+, [^,]+\.\r?$' -and (& $same) } }
        @{ Name = 'with -Parallel, a timed-out revert says the other runs'' load may have caused it, and a cap above the reverts'' count makes a clone per revert only (#599)'; Test = {
            $p = & $list 'parallel-timeout' "@{ Reverts = @( $(& $one "`$b = ''beta''" "`$b = ''other''" "; Args = @('-Wait', '60')"), $((& $one "`$a = ''alpha''" "`$a = ''other''") -replace "Name = 'R'", "Name = 'S'") ) }"
            Push-Location -LiteralPath $repo
            # The limit bounds S too, which must start pwsh and fail within it on a loaded machine:
            # 20 s, as #474 gave the serial timeout case, still well under R's 60.
            try { $got = & $main @{ List = $p; CloneParent = $temp; Parallel = $true; ThrottleLimit = 4; TimeoutSeconds = 20 } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 0 -and $got.Text -match '(?m)^revert-run: R -- timed out: killed after \d+\.\d s, at the limit of 20 s; under -Parallel, so the other runs'' load may have caused it: rerun it alone\r?$' -and
                $got.Text -match '(?m)^\| R \| timed out \|  \| killed after .+; under -Parallel' -and $got.Text -match '(?m)^revert-run: S -- fails \(exit 1\)' -and
                $got.Text -match 'runs up to 2 at once' -and @([regex]::Matches($got.Text, '(?m)^revert-run: -Parallel: cloned [0-9a-f]{40} again')).Count -eq 1 -and (& $same) } }
        @{ Name = 'with -Parallel, a clone left dirty starts no further revert, which does not even look for a clone, and the run fails, exit 1, naming it alone, with the reverts run in its table (#599)'; Test = {
            $p = & $list 'parallel-dirty' ("@{ Reverts = @( $(& $one "`$b = ''beta''" "`$b = ''other''" "; Args = @('-Mode', 'dirty')"), " +
                "$((& $one "`$a = ''alpha''" "`$a = ''other''") -replace "Name = 'R'", "Name = 'T'") ) }")
            Push-Location -LiteralPath $repo
            try { $got = & $main @{ List = $p; CloneParent = $temp; Parallel = $true; ThrottleLimit = 1 } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            # The failure ends at what R left: a T that sought a clone would add that none was free.
            $got.Code -eq 1 -and $got.Text -match '(?m)^FAILED - revert-run: after R the clone .+ is left dirty, so no further revert was admitted: left\.txt\r?$' -and
                $got.Text -match '(?m)^\| R \| passes \|' -and $got.Text -notmatch '(?m)^revert-run: T -- ' -and $got.Text -notmatch '(?m)^\| T \|' -and
                $got.Text -match '(?m)^revert-run: the clone is kept at ' -and (& $same) } }
        @{ Name = 'with -Parallel, two clones left dirty at once are each named (#599)'; Test = {
            $p = & $list 'parallel-two-dirty' ("@{ Reverts = @( $(& $one "`$b = ''beta''" "`$b = ''other''" "; Args = @('-Mode', 'dirty', '-Wait', '2')"), " +
                "$((& $one "`$c = ''gamma''" "`$c = ''other''" "; Args = @('-Mode', 'dirty', '-Wait', '2')") -replace "Name = 'R'", "Name = 'U'") ) }")
            Push-Location -LiteralPath $repo
            try { $got = & $main @{ List = $p; CloneParent = $temp; Parallel = $true } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 1 -and $got.Text -match '(?m)^FAILED - revert-run: .*after R the clone .+ is left dirty, so no further revert was admitted: left\.txt' -and
                $got.Text -match '(?m)^FAILED - revert-run: .*after U the clone .+ is left dirty, so no further revert was admitted: left\.txt' -and (& $same) } }
        @{ Name = 'with -Parallel, a revert whose file cannot be restored after its self-test ran keeps its line and row, naming the restore, and its clone left dirty stops the run, exit 1, while the revert after it, already running, still has its line and row (#601)'; Test = {
            # W waits for X's self-test to start, so X has read no stop and taken the other clone
            # before W's restore fails.
            $mark = Join-Path $temp 'x-started.txt'
            $p = & $list 'parallel-throw' ("@{ Reverts = @( $((& $one "`$b = ''beta''" "`$b = ''other''" "; Args = @('-Mode', 'block', '-Await', '$mark')") -replace "Name = 'R'", "Name = 'W'"), " +
                "$((& $one "`$a = ''alpha''" "`$a = ''other''" "; Args = @('-Started', '$mark')") -replace "Name = 'R'", "Name = 'X'") ) }")
            Push-Location -LiteralPath $repo
            try { $got = & $main @{ List = $p; CloneParent = $temp; Parallel = $true } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 1 -and $got.Text -match '(?m)^FAILED - revert-run: after W the clone .+ could not be restored, so no further revert was admitted: ' -and
                $got.Text -match '(?m)^revert-run: W -- passes \(exit 0\): OK - self-test passed: all 1 cases\.; stub\.ps1 could not be restored: ' -and
                $got.Text -match '(?m)^\| W \| passes \| 0 \| .*stub\.ps1 could not be restored: ' -and
                $got.Text -match '(?m)^revert-run: X -- fails \(exit 1\)' -and $got.Text -match '(?m)^\| X \| fails \|' -and (& $same) } }
        @{ Name = 'one at a time, a revert whose file cannot be restored keeps its line and row, naming the restore, and the copy left dirty stops the run, exit 1 (#601)'; Test = {
            $p = & $list 'serial-block' ("@{ Reverts = @( $((& $one "`$b = ''beta''" "`$b = ''other''" "; Args = @('-Mode', 'block')") -replace "Name = 'R'", "Name = 'W'"), " +
                "$((& $one "`$a = ''alpha''" "`$a = ''other''") -replace "Name = 'R'", "Name = 'X'") ) }")
            Push-Location -LiteralPath $repo
            try { $got = & $main @{ List = $p; CloneParent = $temp } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 1 -and $got.Text -match '(?m)^FAILED - revert-run: after W the copy could not be restored, so no later revert was run: ' -and
                $got.Text -match '(?m)^revert-run: W -- passes \(exit 0\): .*; stub\.ps1 could not be restored: ' -and
                $got.Text -match '(?m)^\| W \| passes \| 0 \| .*stub\.ps1 could not be restored: ' -and $got.Text -notmatch '(?m)^revert-run: X -- ' -and (& $same) } }
        @{ Name = 'a restore that fails stops the run, exit 1, though git''s status reads the copy clean, as with the file marked skip-worktree, one at a time and with -Parallel on one clone (#601)'; Test = {
            $p = & $list 'hide-restore' ("@{ Reverts = @( $((& $one "`$b = ''beta''" "`$b = ''other''" "; Args = @('-Mode', 'hide')") -replace "Name = 'R'", "Name = 'W'"), " +
                "$((& $one "`$a = ''alpha''" "`$a = ''other''") -replace "Name = 'R'", "Name = 'X'") ) }")
            Push-Location -LiteralPath $repo
            try {
                $serial = & $main @{ List = $p; CloneParent = $temp }
                $parallel = & $main @{ List = $p; CloneParent = $temp; Parallel = $true; ThrottleLimit = 1 }
            }
            finally { Pop-Location }
            foreach ($r in $serial, $parallel) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
            # Each kept clone reads clean to git, so the stop came from the failed restore alone.
            $clean = foreach ($r in $serial, $parallel) {
                $kept = if ($r.Text -match '(?m)^revert-run: the clone is kept at (.+)\.\r?$') { $Matches[1] } else { '' }
                $kept -and (Test-Path -LiteralPath $kept) -and -not @(Get-DirtyPath -Root $kept)
            }
            @($clean) -notcontains $false -and @($clean).Count -eq 2 -and
                $serial.Code -eq 1 -and $serial.Text -match '(?m)^FAILED - revert-run: after W the copy could not be restored, so no later revert was run: ' -and
                $parallel.Code -eq 1 -and $parallel.Text -match '(?m)^FAILED - revert-run: after W the clone .+ could not be restored, so no further revert was admitted: ' -and
                "$($serial.Text)$($parallel.Text)" -notmatch '(?m)^revert-run: X -- ' -and (& $same) } }
        @{ Name = 'with -Parallel, a revert that throws before its self-test runs, as one whose Lines is no number, stops the run, exit 1, naming it and its clone, with no line for it (#601)'; Test = {
            $p = & $list 'parallel-no-number' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''" "; Lines = 'many'") ) }"
            Push-Location -LiteralPath $repo
            try { $got = & $main @{ List = $p; CloneParent = $temp; Parallel = $true } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 1 -and $got.Text -match '(?m)^FAILED - revert-run: R could not be run on the clone .+, so no further revert was admitted: ' -and
                $got.Text -notmatch '(?m)^revert-run: R -- ' -and (& $same) } }
        @{ Name = 'with -Parallel, a clone that cannot be checked clean after its revert ran stops the run, exit 1, naming the clone, and the revert keeps its line and row (#601)'; Test = {
            $p = & $list 'parallel-unrepo' "@{ Reverts = @( $((& $one "`$b = ''beta''" "`$b = ''other''" "; Args = @('-Mode', 'unrepo')") -replace "Name = 'R'", "Name = 'Y'") ) }"
            # git looks no higher than $temp, so a repository above the temp directory is not
            # checked in the broken clone's place.
            $was = $env:GIT_CEILING_DIRECTORIES; $env:GIT_CEILING_DIRECTORIES = $temp
            Push-Location -LiteralPath $repo
            try { $got = & $main @{ List = $p; CloneParent = $temp; Parallel = $true } } finally { Pop-Location; $env:GIT_CEILING_DIRECTORIES = $was }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 1 -and $got.Text -match '(?m)^FAILED - revert-run: after Y the clone .+ could not be checked clean, so no further revert was admitted: ' -and
                $got.Text -match '(?m)^revert-run: Y -- passes \(exit 0\)' -and $got.Text -match '(?m)^\| Y \| passes \|' -and (& $same) } }
        @{ Name = 'a revert''s diff --stat heading and its stat lines are one record, so under -Parallel another revert''s lines cannot come between them (#601)'; Test = {
            # Invoke-Revert's own records are read: the interleaving they prevent hangs on timing.
            $tracked = [System.Collections.Generic.HashSet[string]]::new([string[]] @('stub.ps1'))
            $z = @{ Name = 'Z'; File = 'stub.ps1'; Find = "`$b = 'beta'"; Replace = "`$b = 'other'"; SelfTest = 'stub.ps1' }
            $recs = @(Invoke-Revert -Root $repo -Revert $z -TimeoutSeconds 600 -Tracked $tracked 6>&1 |
                Where-Object { $_ -is [System.Management.Automation.InformationRecord] } | ForEach-Object { "$_" })
            foreach ($r in $recs) { Write-Host ($r -replace '(?m)^', '    ') }
            $block = @($recs | Where-Object { $_ -like 'revert-run: Z, git -C <copy> diff --stat -- stub.ps1:*' })
            $block.Count -eq 1 -and $block[0] -match '\n\s+stub\.ps1 \| 2 \+-' -and (& $same) } }
        @{ Name = 'a branch named as the reverted file leaves git diff reading the name as a path, by its --, so the revert runs (#601)'; Test = {
            $tracked = [System.Collections.Generic.HashSet[string]]::new([string[]] @('stub.ps1'))
            $z = @{ Name = 'Z'; File = 'stub.ps1'; Find = "`$b = 'beta'"; Replace = "`$b = 'other'"; SelfTest = 'stub.ps1' }
            & $git branch stub.ps1
            try {
                $row = Invoke-Revert -Root $repo -Revert $z -TimeoutSeconds 600 -Tracked $tracked # strict-lists: one
            }
            finally { & $git branch -D stub.ps1 | Out-Null }
            Write-Host "    $($row.Name): $($row.Result), $($row.Summary)"
            $row.Result -eq 'passes' -and (& $same) } }
        @{ Name = 'with -Parallel, the lines after a revert that was not run are printed at the end, in their order, the missing row skipped, from where the printing stopped (#601)'; Test = {
            # Held in-process: in a run, which revert misses its row before another finishes hangs
            # on timing.
            $r = { param($n) @{ Name = $n; Result = 'fails'; Exit = '1'; Summary = 'FAILED - self-test' } }
            $rows = [object[]] @((& $r 'A'), $null, (& $r 'C'), (& $r 'D'))
            $said = @(Write-RemainingRevertLine -Rows $rows -From 1 6>&1 | ForEach-Object { "$_" })
            $none = @(Write-RemainingRevertLine -Rows ([object[]] @($null)) -From 0 6>&1)
            foreach ($l in $said) { Write-Host "    $l" }
            $said.Count -eq 2 -and $said[0] -ceq 'revert-run: C -- fails (exit 1): FAILED - self-test' -and
                $said[1] -ceq 'revert-run: D -- fails (exit 1): FAILED - self-test' -and $none.Count -eq 0 -and (& $same) } }
        @{ Name = 'a revert that throws before its row, as where git diff fails, and whose restore then fails too still prints the restore''s failure (#601)'; Test = {
            $tracked = [System.Collections.Generic.HashSet[string]]::new([string[]] @('stub.ps1'))
            $z = @{ Name = 'Z'; File = 'stub.ps1'; Find = "`$b = 'beta'"; Replace = "`$b = 'other'"; SelfTest = 'stub.ps1' }
            # A git function, seen by Invoke-Revert in this scope alone: it makes the file read-only
            # and fails, so the diff throws and the restore cannot write.
            $out = @(& {
                    function git { (Get-Item -LiteralPath $stubPath).IsReadOnly = $true; $global:LASTEXITCODE = 1 }
                    try { Invoke-Revert -Root $repo -Revert $z -TimeoutSeconds 600 -Tracked $tracked 6>&1 } catch { "threw: $($_.Exception.Message)" }
                })
            (Get-Item -LiteralPath $stubPath).IsReadOnly = $false
            & $git checkout -q -- stub.ps1
            $recs = @($out | Where-Object { $_ -is [System.Management.Automation.InformationRecord] } | ForEach-Object { "$_" })
            $threw = @($out | Where-Object { $_ -is [string] -and $_ -like 'threw: *' })
            foreach ($r in $recs + $threw) { Write-Host "    $r" }
            $threw.Count -eq 1 -and $threw[0] -like 'threw: git diff --numstat --stat -- stub.ps1 failed*' -and
                @($recs | Where-Object { $_ -like 'revert-run: Z, stub.ps1 could not be restored: *' }).Count -eq 1 -and (& $same) } }
        @{ Name = 'with -Parallel, git writing to its error output, as GIT_TRACE makes it on every call, and exiting 0 is no failure: the run reports the revert (#601)'; Test = {
            $p = & $list 'parallel-git-stderr' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            $was = $env:GIT_TRACE
            Push-Location -LiteralPath $repo
            try { $env:GIT_TRACE = '1'; $got = & $main @{ List = $p; CloneParent = $temp; Parallel = $true } } finally { Pop-Location; $env:GIT_TRACE = $was }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 0 -and $got.Text -match '(?m)^revert-run: R -- fails \(exit 1\)' -and $got.Text -match '(?m)^revert-run: git: ' -and
                $got.Text -match '(?m)^OK - revert-run: 1 revert\(s\) run or refused: 1 fails\.' -and (& $same) } }
        @{ Name = 'run as a command, -Parallel -ThrottleLimit 1, a cap other than the default, reaches the run, two reverts on one clone, and -ThrottleLimit 0 and 65 are refused before any clone is made (#601)'; Test = {
            # The clone goes to the temp directory, as -CloneParent is no parameter: removed after.
            $p = & $list 'command-parallel' ("@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''"), " +
                "$((& $one "`$c = ''gamma''" "`$c = ''other''") -replace "Name = 'R'", "Name = 'V'") ) }")
            $got = & pwsh -NoProfile -WorkingDirectory $repo -File $PSCommandPath -List $p -Parallel -ThrottleLimit 1 2>&1 | Out-String; $code = $LASTEXITCODE
            Write-Host ($got.TrimEnd() -replace '(?m)^', '    ')
            # One clone, its path read whole, whatever it holds, as a ', ' (#601).
            $made = @(if ($got -match '(?m)^revert-run: the clone is kept at (.+)\.\r?$') { $Matches[1] })
            # A path read from output is removed only where it is a clone's: a folder named as
            # New-HeadClone names one, directly in the temp directory.
            $tempDir = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\', '/')
            $ours = @($made | Where-Object {
                    (Split-Path -Leaf $_) -match '^revert-run-copy-[0-9a-f]{8}$' -and
                    [IO.Path]::GetFullPath((Split-Path -Parent $_)).TrimEnd('\', '/') -eq $tempDir -and (Test-Path -LiteralPath $_ -PathType Container) })
            foreach ($c in $ours) { Remove-Item -LiteralPath $c -Recurse -Force }
            $refused = foreach ($cap in '0', '65') {
                $said = & pwsh -NoProfile -WorkingDirectory $repo -File $PSCommandPath -List $p -Parallel -ThrottleLimit $cap 2>&1 | Out-String
                Write-Host ($said.TrimEnd() -replace '(?m)^', '    ')
                $LASTEXITCODE -ne 0 -and $said -match 'ThrottleLimit' -and $said -notmatch 'cloned'
            }
            $code -eq 0 -and $made.Count -eq 1 -and $ours.Count -eq 1 -and
                $got -match '(?m)^revert-run: each self-test run is limited to 600 s, by -TimeoutSeconds; -Parallel runs up to 1 at once, on 1 clone\(s\), no two on one at once\.' -and
                $got -match '(?m)^revert-run: R -- fails \(exit 1\)' -and $got -match '(?m)^revert-run: V -- passes \(exit 0\)' -and
                @($refused) -notcontains $false -and @($refused).Count -eq 2 -and (& $same) } }
        @{ Name = '-Parallel with -Copy, and -ThrottleLimit without -Parallel, each fail, exit 1, before any clone is made or revert run (#599)'; Test = {
            $parent = Join-Path $temp 'no-parallel-clone'
            New-Item -ItemType Directory -Path $parent | Out-Null
            $p = & $list 'parallel-refused' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            Push-Location -LiteralPath $repo
            try {
                $copy = & $main @{ Copy = $repo; List = $p; Parallel = $true; CloneParent = $parent }
                $cap = & $main @{ List = $p; ThrottleLimit = 2; CloneParent = $parent }
            }
            finally { Pop-Location }
            foreach ($r in $copy, $cap) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
            $copy.Code -eq 1 -and $copy.Text -match '(?m)^FAILED - revert-run: -Parallel makes a clone of its own for each revert it runs at once, so it takes no -Copy' -and
                $cap.Code -eq 1 -and $cap.Text -match '(?m)^FAILED - revert-run: -ThrottleLimit caps -Parallel, which is not given\.' -and
                "$($copy.Text)$($cap.Text)" -notmatch '(?m)^revert-run: R -- ' -and -not @(Get-ChildItem -LiteralPath $parent -Force) -and (& $same) } }
        @{ Name = '-Head naming a commit other than HEAD, with -Copy left out, fails, exit 1, naming both IDs, before any git clone is started; and so does a -Head that is no commit (#600)'; Test = {
            $t = & $twoCommits 'head-other'
            $parent = Join-Path $temp 'head-no-clone'
            New-Item -ItemType Directory -Path $parent | Out-Null
            $p = & $list 'head-other' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            $real = @(Get-Command git -CommandType Application)[0].Source
            $cloned = @{ Count = 0 }
            Push-Location -LiteralPath $t.Dir
            try {
                # A git function, seen by the runs in this scope alone, counting each git clone they
                # start, one that fails or leaves no folder behind included.
                $other, $none = & {
                    function git {
                        if ($args.Count -and $args[0] -ceq 'clone') { $cloned.Count++ }
                        & $real @args
                    }
                    & $main @{ List = $p; Head = 'HEAD~1'; CloneParent = $parent }
                    & $main @{ List = $p; Head = 'no-such-ref'; CloneParent = $parent }
                }
            }
            finally { Pop-Location }
            foreach ($r in $other, $none) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
            $cloned.Count -eq 0 -and $other.Code -eq 1 -and $other.Text -match "(?m)^FAILED - revert-run: -Head names $($t.First), but HEAD of .+ is $($t.Second), so no clone was made and no revert was run\." -and
                $none.Code -eq 1 -and $none.Text -match '(?m)^FAILED - revert-run: -Head no-such-ref is no commit in .+, so no revert was run\.' -and
                "$($other.Text)$($none.Text)" -notmatch '(?m)^revert-run: R -- ' -and -not @(Get-ChildItem -LiteralPath $parent -Force) -and (& $same) -and (& $untouched $t) } }
        @{ Name = '-Head naming a commit other than -Copy''s HEAD fails, exit 1, naming both IDs, and runs no revert (#600)'; Test = {
            $t = & $twoCommits 'head-copy'
            $p = & $list 'head-copy' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            Push-Location -LiteralPath $t.Dir
            try { $got = & $main @{ Copy = $t.Dir; List = $p; Head = $t.First } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 1 -and $got.Text -match "(?m)^FAILED - revert-run: -Head names $($t.First), but the copy .+ holds $($t.Second) at HEAD, so no revert was run\." -and
                $got.Text -notmatch '(?m)^revert-run: R -- ' -and (& $same) -and (& $untouched $t) } }
        @{ Name = '-Head through the command line: naming a commit other than -Copy''s HEAD fails, exit 1, naming both IDs; naming the copy''s HEAD lets the run go on; with -Parallel and -Copy left out, each of two clones is compared (#600)'; Test = {
            $t = & $twoCommits 'head-cli'
            $r = & $one "`$a = ''alpha''" "`$a = ''other''"
            $p = & $list 'head-cli' "@{ Reverts = @( $r ) }"
            $two = & $list 'head-cli-two' "@{ Reverts = @( $r, $($r -replace "Name = 'R'", "Name = 'S'") ) }"
            $other = & pwsh -NoProfile -WorkingDirectory $t.Dir -File $PSCommandPath -Copy $t.Dir -List $p -Head $t.First 2>&1 | Out-String; $otherCode = $LASTEXITCODE
            $match = & pwsh -NoProfile -WorkingDirectory $t.Dir -File $PSCommandPath -Copy $t.Dir -List $p -Head $t.Second 2>&1 | Out-String; $matchCode = $LASTEXITCODE
            # The clones go to the child's temp directory, a folder of the self-test's own.
            $clonesAt = Join-Path $temp 'head-cli-clones'
            New-Item -ItemType Directory -Path $clonesAt | Out-Null
            $was = @($env:TEMP, $env:TMP, $env:TMPDIR); $env:TEMP = $env:TMP = $env:TMPDIR = $clonesAt
            try { $both = & pwsh -NoProfile -WorkingDirectory $t.Dir -File $PSCommandPath -List $two -Head $t.Second -Parallel -ThrottleLimit 2 2>&1 | Out-String; $bothCode = $LASTEXITCODE }
            finally { $env:TEMP, $env:TMP, $env:TMPDIR = $was }
            Write-Host (($other + $match + $both).TrimEnd() -replace '(?m)^', '    ')
            $otherCode -eq 1 -and $other -match "(?m)^FAILED - revert-run: -Head names $($t.First), but the copy .+ holds $($t.Second) at HEAD, so no revert was run\." -and
                $other -notmatch '(?m)^revert-run: R -- ' -and
                $matchCode -eq 0 -and $match -match "(?m)^revert-run: the copy's HEAD, $($t.Second), is the commit -Head names\." -and
                $match -match '(?m)^revert-run: R -- fails \(exit 1\)' -and
                $bothCode -eq 0 -and @([regex]::Matches($both, "(?m)^revert-run: the clone's HEAD, $($t.Second), is the commit -Head names\.\r?$")).Count -eq 2 -and
                @(Get-ChildItem -LiteralPath $clonesAt -Directory -Filter 'revert-run-copy-*').Count -eq 2 -and
                @([regex]::Matches($both, '(?m)^revert-run: [RS] -- fails \(exit 1\)')).Count -eq 2 -and (& $same) -and (& $untouched $t) } }
        @{ Name = '-Head naming a commit, with -Copy left out and HEAD on a branch with no commit, fails, exit 1, naming -Head''s ID and that HEAD is none, before any clone is made (#600)'; Test = {
            $t = & $twoCommits 'head-orphan'
            git -C $t.Dir checkout --quiet --orphan unborn
            $parent = Join-Path $temp 'head-orphan-clones'
            New-Item -ItemType Directory -Path $parent | Out-Null
            $p = & $list 'head-orphan' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            Push-Location -LiteralPath $t.Dir
            try { $got = & $main @{ List = $p; Head = $t.First; CloneParent = $parent } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 1 -and $got.Text -match "(?m)^FAILED - revert-run: -Head names $($t.First), but HEAD of .+ is no commit, so no clone was made and no revert was run\." -and
                $got.Text -notmatch '(?m)^revert-run: R -- ' -and -not @(Get-ChildItem -LiteralPath $parent -Force) -and (& $same) } }
        @{ Name = '-Head with a -Copy that has no commit fails, exit 1, naming -Head''s ID and that the copy holds none; and -Head run from no repository fails, exit 1; neither runs a revert (#600)'; Test = {
            $t = & $twoCommits 'head-none'
            $unborn = Join-Path $temp 'head-unborn'
            New-Item -ItemType Directory -Path $unborn | Out-Null
            git -C $unborn init --quiet
            $nowhere = Join-Path $temp 'head-nowhere'
            New-Item -ItemType Directory -Path $nowhere | Out-Null
            $p = & $list 'head-none' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            Push-Location -LiteralPath $t.Dir
            try { $empty = & $main @{ Copy = $unborn; List = $p; Head = 'HEAD' } } finally { Pop-Location }
            # git looks no higher than $temp, so a repository above the temp directory is not found.
            $was = $env:GIT_CEILING_DIRECTORIES; $env:GIT_CEILING_DIRECTORIES = $temp
            Push-Location -LiteralPath $nowhere
            try { $outside = & $main @{ Copy = $t.Dir; List = $p; Head = 'HEAD' } } finally { Pop-Location; $env:GIT_CEILING_DIRECTORIES = $was }
            foreach ($r in $empty, $outside) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
            $empty.Code -eq 1 -and $empty.Text -match "(?m)^FAILED - revert-run: -Head names $($t.Second), but the copy .+ holds no commit at HEAD, so no revert was run\." -and
                $outside.Code -eq 1 -and $outside.Text -match '(?m)^FAILED - revert-run: -Head HEAD cannot be resolved: .*head-nowhere is not in a git repository, so no revert was run\.' -and
                "$($empty.Text)$($outside.Text)" -notmatch '(?m)^revert-run: R -- ' -and (& $same) -and (& $untouched $t) } }
        @{ Name = '-Head HEAD, and a short ID of it, let the run go on, saying the commit was checked, with -Copy left out and with it (#600)'; Test = {
            $t = & $twoCommits 'head-same'
            $p = & $list 'head-same' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            Push-Location -LiteralPath $t.Dir
            try {
                $cloned = & $main @{ List = $p; Head = 'HEAD'; CloneParent = $temp }
                $copied = & $main @{ Copy = $t.Dir; List = $p; Head = $t.Second.Substring(0, 7) }
            }
            finally { Pop-Location }
            foreach ($r in $cloned, $copied) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
            # The run's first line names the commit checked, before the clone's (#600's brief).
            $cloned.Code -eq 0 -and $cloned.Text -match "\Arevert-run: HEAD of .+, $($t.Second), is the commit -Head names\.\n" -and
                $cloned.Text -match "(?m)^revert-run: no -Copy given: cloned HEAD of .+, $($t.Second), into " -and
                $cloned.Text -match "(?m)^revert-run: the clone's HEAD, $($t.Second), is the commit -Head names\." -and
                $cloned.Text -match '(?m)^revert-run: R -- fails \(exit 1\)' -and
                $copied.Code -eq 0 -and $copied.Text -match "\Arevert-run: the copy's HEAD, $($t.Second), is the commit -Head names\.\n" -and
                $copied.Text -match '(?m)^revert-run: R -- fails \(exit 1\)' -and (& $same) -and (& $untouched $t) } }
        @{ Name = '-Head with -Parallel says the commit checked once, on the first line, compares each clone once it is checked out, saying so for each, and a clone whose HEAD is another commit is refused, never said to be cloned, and named on the last line with the clones kept (#600)'; Test = {
            $t = & $twoCommits 'head-parallel'
            $parent = Join-Path $temp 'head-parallel-clones'
            New-Item -ItemType Directory -Path $parent | Out-Null
            $r = & $one "`$a = ''alpha''" "`$a = ''other''"
            $p = & $list 'head-parallel' "@{ Reverts = @( $r, $($r -replace "Name = 'R'", "Name = 'S'") ) }"
            Push-Location -LiteralPath $t.Dir
            try { $got = & $main @{ List = $p; Head = 'HEAD'; Parallel = $true; ThrottleLimit = 2; CloneParent = $parent } } finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $said = @([regex]::Matches($got.Text, "(?m)^revert-run: the clone's HEAD, $($t.Second), is the commit -Head names\.$"))
            # A git function, seen by the run in this scope alone, that reads the second clone's
            # HEAD, as the run compares it, as a commit it does not hold; the first's as it is.
            $lie = Join-Path $temp 'head-parallel-lie'
            New-Item -ItemType Directory -Path $lie | Out-Null
            $real = @(Get-Command git -CommandType Application)[0].Source
            $asked = @{ Count = 0 }
            Push-Location -LiteralPath $t.Dir
            try {
                $refused = & {
                    function git {
                        if ("$args" -match 'revert-run-copy-.* rev-parse .*HEAD\^\{commit\}' -and ++$asked.Count -ge 2) { '0' * 40; $global:LASTEXITCODE = 0; return }
                        & $real @args
                    }
                    & $main @{ List = $p; Head = 'HEAD'; Parallel = $true; ThrottleLimit = 2; CloneParent = $lie }
                }
            }
            finally { Pop-Location }
            Write-Host ($refused.Text.TrimEnd() -replace '(?m)^', '    ')
            $made = @(Get-ChildItem -LiteralPath $lie -Directory | ForEach-Object FullName)
            $bad = [regex]::Match($refused.Text, "(?m)^FAILED - revert-run: -Head names $($t.Second), but the clone (.+) holds 0{40} at HEAD, so no revert was run\.\r?$")
            # The output's last line names two clones, the first one made first, then the refused.
            $first = [regex]::Match($refused.Text, '(?m)^revert-run: no -Copy given: cloned HEAD of .+, [0-9a-f]{40}, into (.+)\.\r?$')
            $last = [regex]::Match(@($refused.Text.TrimEnd() -split '\r?\n')[-1], '\Arevert-run: the clones are kept at ([^,]+), ([^,]+)\.\z')
            # The run's first line, on the repository's HEAD, is said once, not for each clone.
            $checked = @([regex]::Matches($got.Text, "(?m)^revert-run: HEAD of .+, $($t.Second), is the commit -Head names\.\r?$"))
            $got.Code -eq 0 -and $said.Count -eq 2 -and @([regex]::Matches($got.Text, '(?m)^revert-run: [RS] -- fails \(exit 1\)')).Count -eq 2 -and
                $checked.Count -eq 1 -and $got.Text -match "\Arevert-run: HEAD of .+, $($t.Second), is the commit -Head names\.\r?\n" -and
                $refused.Code -eq 1 -and $bad.Success -and $first.Success -and $last.Success -and $made.Count -eq 2 -and
                $last.Groups[1].Value -ceq $first.Groups[1].Value -and $last.Groups[2].Value -ceq $bad.Groups[1].Value -and
                $last.Groups[1].Value -cne $last.Groups[2].Value -and $made -contains $last.Groups[1].Value -and $made -contains $last.Groups[2].Value -and
                $refused.Text -notmatch "(?m)^revert-run: -Parallel: cloned .+ into $([regex]::Escape($bad.Groups[1].Value))\." -and
                $refused.Text -notmatch '(?m)^revert-run: [RS] -- ' -and (& $same) } }
        @{ Name = '-Head with -Parallel, where the first clone''s HEAD reads as another commit once it was compared, refuses before a further clone is made, exit 1 (#600)'; Test = {
            $t = & $twoCommits 'head-moved'
            $parent = Join-Path $temp 'head-moved-clones'
            New-Item -ItemType Directory -Path $parent | Out-Null
            $r = & $one "`$a = ''alpha''" "`$a = ''other''"
            $p = & $list 'head-moved' "@{ Reverts = @( $r, $($r -replace "Name = 'R'", "Name = 'S'") ) }"
            $real = @(Get-Command git -CommandType Application)[0].Source
            Push-Location -LiteralPath $t.Dir
            try {
                # A git function, seen by the run in this scope alone, that reads the first clone's
                # HEAD, as the run reads it again for the further clones, as a commit it does not
                # hold, as if it had moved since it was compared.
                $got = & {
                    function git {
                        if ("$args" -match 'revert-run-copy-\S+ rev-parse HEAD$') { '0' * 40; $global:LASTEXITCODE = 0; return }
                        & $real @args
                    }
                    & $main @{ List = $p; Head = 'HEAD'; Parallel = $true; ThrottleLimit = 2; CloneParent = $parent }
                }
            }
            finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $made = @(Get-ChildItem -LiteralPath $parent -Directory | ForEach-Object FullName)
            $got.Code -eq 1 -and $made.Count -eq 1 -and
                $got.Text -match "(?m)^FAILED - revert-run: -Head names $($t.Second), but the first clone $([regex]::Escape($made[0])) holds 0{40} at HEAD, so no further clone was made and no revert was run\.\r?$" -and
                $got.Text -notmatch '(?m)^revert-run: -Parallel: cloned ' -and $got.Text.TrimEnd().EndsWith("revert-run: the clone is kept at $($made[0]).") -and
                $got.Text -notmatch '(?m)^revert-run: [RS] -- ' -and (& $same) -and (& $untouched $t) } }
        @{ Name = 'with -Copy left out, a clone whose checkout fails fails the run, exit 1, and is named as kept, not as cloned (#600)'; Test = {
            $parent = Join-Path $temp 'checkout-fails'
            New-Item -ItemType Directory -Path $parent | Out-Null
            $p = & $list 'checkout-fails' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            $real = @(Get-Command git -CommandType Application)[0].Source
            Push-Location -LiteralPath $repo
            try {
                # A git function, seen by the run in this scope alone, failing the checkout.
                $got = & {
                    function git {
                        if ("$args" -match 'revert-run-copy-\S+ .*checkout') { 'checkout refused by the self-test'; $global:LASTEXITCODE = 1; return }
                        & $real @args
                    }
                    & $main @{ List = $p; CloneParent = $parent }
                }
            }
            finally { Pop-Location }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $made = @(Get-ChildItem -LiteralPath $parent -Directory | ForEach-Object FullName)
            $bad = [regex]::Match($got.Text, '(?m)^FAILED - revert-run: no -Copy was given, and the clone (.+) could not be checked out: git -C \1 .*checkout .+ failed: checkout refused by the self-test\r?$')
            $got.Code -eq 1 -and $bad.Success -and $made.Count -eq 1 -and $made[0] -ceq $bad.Groups[1].Value -and
                $got.Text.TrimEnd().EndsWith("revert-run: the clone is kept at $($made[0]).") -and
                $got.Text -notmatch '(?m)^revert-run: no -Copy given: cloned ' -and $got.Text -notmatch '(?m)^revert-run: R -- ' -and (& $same) } }
        @{ Name = '-Head naming a ref that starts with -, -x at the first commit, is read as a revision, not an option, and refused against a copy at the second; -nosuch, which names nothing, is no commit (#600)'; Test = {
            $t = & $twoCommits 'head-dash'
            git -C $t.Dir update-ref refs/heads/-x $t.First
            $p = & $list 'head-dash' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            Push-Location -LiteralPath $t.Dir
            try {
                $got = & $main @{ Copy = $t.Dir; List = $p; Head = '-x' }
                $none = & $main @{ Copy = $t.Dir; List = $p; Head = '-nosuch' }
            }
            finally { Pop-Location }
            foreach ($r in $got, $none) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
            $got.Code -eq 1 -and $got.Text -match "(?m)^FAILED - revert-run: -Head names $($t.First), but the copy .+ holds $($t.Second) at HEAD, so no revert was run\." -and
                $none.Code -eq 1 -and $none.Text -match '(?m)^FAILED - revert-run: -Head -nosuch is no commit in .+, so no revert was run\.' -and
                "$($got.Text)$($none.Text)" -notmatch '(?m)^revert-run: R -- ' -and (& $same) -and (& $untouched $t) } }
        @{ Name = '-Head :/<text> naming the copy''s HEAD by its message lets the run go on, and so does one ending in a line break; a :/<text> no message holds, a tree, and the sets HEAD^@, ^HEAD and HEAD^!, are no commit (#600)'; Test = {
            $t = & $twoCommits 'head-search'
            $p = & $list 'head-search' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            Push-Location -LiteralPath $t.Dir
            try {
                $found = & $main @{ Copy = $t.Dir; List = $p; Head = ':/two' }
                # A text ending in a line break: git gives it back as two lines, the second empty.
                $broken = & $main @{ Copy = $t.Dir; List = $p; Head = ":/two`n" }
                $lost = & $main @{ Copy = $t.Dir; List = $p; Head = ':/no such message' }
                $tree = & $main @{ Copy = $t.Dir; List = $p; Head = 'HEAD^{tree}' }
                # git resolves HEAD^@ to the second commit's parent, and ^HEAD to ^ and its ID.
                $parents = & $main @{ Copy = $t.Dir; List = $p; Head = 'HEAD^@' }
                $not = & $main @{ Copy = $t.Dir; List = $p; Head = '^HEAD' }
                $only = & $main @{ Copy = $t.Dir; List = $p; Head = 'HEAD^!' }
            }
            finally { Pop-Location }
            foreach ($r in $found, $broken, $lost, $tree, $parents, $not, $only) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
            $found.Code -eq 0 -and $found.Text -match "(?m)^revert-run: the copy's HEAD, $($t.Second), is the commit -Head names\." -and
                $broken.Code -eq 0 -and $broken.Text -match "(?m)^revert-run: the copy's HEAD, $($t.Second), is the commit -Head names\." -and
                $lost.Code -eq 1 -and $lost.Text -match '(?m)^FAILED - revert-run: -Head :/no such message is no commit in .+, so no revert was run\.' -and
                $tree.Code -eq 1 -and $tree.Text -match '(?m)^FAILED - revert-run: -Head HEAD\^\{tree\} is no commit in .+, so no revert was run\.' -and
                $parents.Code -eq 1 -and $parents.Text -match '(?m)^FAILED - revert-run: -Head HEAD\^@ is no commit in .+, so no revert was run\.' -and
                $not.Code -eq 1 -and $not.Text -match '(?m)^FAILED - revert-run: -Head \^HEAD is no commit in .+, so no revert was run\.' -and
                $only.Code -eq 1 -and $only.Text -match '(?m)^FAILED - revert-run: -Head HEAD\^! is no commit in .+, so no revert was run\.' -and
                "$($lost.Text)$($tree.Text)$($parents.Text)$($not.Text)$($only.Text)" -notmatch '(?m)^revert-run: R -- ' -and (& $same) -and (& $untouched $t) } }
        @{ Name = '-Head given empty or blank, on the command line or in the call, fails, exit 1, and runs no revert, where a step meant to name the commit failed (#600)'; Test = {
            $p = & $list 'head-blank' "@{ Reverts = @( $(& $one "`$a = ''alpha''" "`$a = ''other''") ) }"
            $empty = & pwsh -NoProfile -WorkingDirectory $repo -File $PSCommandPath -Copy $repo -List $p -Head '' 2>&1 | Out-String; $emptyCode = $LASTEXITCODE
            $blank = & pwsh -NoProfile -WorkingDirectory $repo -File $PSCommandPath -Copy $repo -List $p -Head ' ' 2>&1 | Out-String; $blankCode = $LASTEXITCODE
            $called = & $main @{ Copy = $repo; List = $p; Head = '' }
            Write-Host (($empty + $blank + $called.Text).TrimEnd() -replace '(?m)^', '    ')
            $refused = '(?m)^FAILED - revert-run: -Head is given but empty, so it names no commit and no revert was run\.'
            $emptyCode -eq 1 -and $empty -match $refused -and $blankCode -eq 1 -and $blank -match $refused -and
                $called.Code -eq 1 -and $called.Text -match $refused -and
                "$empty$blank$($called.Text)" -notmatch '(?m)^revert-run: R -- ' -and (& $same) } }
        @{ Name = 'a Find with a line break matches a CRLF file, and one from a CRLF list an LF file, a file with a byte-order mark keeps it, a file git would write back with other line ends is restored as it stood (#422), and a list it cannot read, or one with no Reverts, an empty Reverts, a revert that is not a hashtable or a field missing, fails'; Test = {
            $crlf = Join-Path $temp 'crlf'
            New-Item -ItemType Directory -Path $crlf | Out-Null
            git -C $crlf init --quiet; git -C $crlf config core.autocrlf false
            [IO.File]::WriteAllText((Join-Path $crlf 'stub.ps1'), ($stub -replace "`n", "`r`n") + "`r`n")
            # With a byte-order mark: an edit that dropped it would change line 1 too.
            [IO.File]::WriteAllText((Join-Path $crlf 'bom.ps1'), "$stub`n", [Text.UTF8Encoding]::new($true))
            # LF on disk, which git reads as clean but would write back with CRLF, by its eol.
            [IO.File]::WriteAllText((Join-Path $crlf 'lf.ps1'), "$stub`n")
            [IO.File]::WriteAllText((Join-Path $crlf '.gitattributes'), "lf.ps1 text eol=crlf`n")
            git -C $crlf add stub.ps1 bom.ps1 lf.ps1 .gitattributes; git -C $crlf -c user.name=s -c user.email=s@example.invalid -c commit.gpgsign=false commit --quiet -m stub
            $lfBytes = "$([IO.File]::ReadAllBytes((Join-Path $crlf 'lf.ps1')))"
            $bom = "@{ Name = 'B'; File = 'bom.ps1'; Find = '`$c = ''gamma'''; Replace = '`$c = ''other'''; SelfTest = 'bom.ps1' }"
            $lf = "@{ Name = 'L'; File = 'lf.ps1'; Find = '`$c = ''gamma'''; Replace = '`$c = ''other'''; SelfTest = 'lf.ps1' }"
            $p = & $list 'crlf' "@{ Reverts = @( $(& $one "`$a = ''alpha''`n`$b = ''beta''" "`$a = ''other''`n`$b = ''beta''"), $bom, $lf ) }"
            $matched = (& $main @{ Copy = $crlf; List = $p }).Text
            $restored = "$([IO.File]::ReadAllBytes((Join-Path $crlf 'lf.ps1')))" -ceq $lfBytes -and -not @(Get-DirtyPath -Root $crlf)
            Write-Host ($matched.TrimEnd() -replace '(?m)^', '    ')
            # A list saved with CRLF, its Find spanning two lines of the LF stub.
            $crlfList = & $list 'crlf-list' "@{ Reverts = @( $(& $one "`$a = ''alpha''`n`$b = ''beta''" "`$a = ''other''`n`$b = ''beta''") ) }"
            [IO.File]::WriteAllText($crlfList, ([IO.File]::ReadAllText($crlfList) -replace '\r?\n', "`r`n"))
            $fromCrlf = & $run $crlfList
            $broken = & $run (& $list 'broken' '@{ Reverts = ')
            $empty = & $run (& $list 'empty' '@{ Other = 1 }')
            $field = & $run (& $list 'field' "@{ Reverts = @( @{ Name = 'R'; File = 'stub.ps1' } ) }")
            # Reverts there but empty, and a revert that is not a hashtable, which has no field.
            $none = & $run (& $list 'none' '@{ Reverts = @() }')
            $text = & $run (& $list 'text' "@{ Reverts = @( 'R' ) }")
            $matched -match '(?m)^revert-run: R -- fails \(exit 1\)' -and $matched -match '(?m)^revert-run: B -- passes \(exit 0\)' -and
                $matched -match '(?m)^revert-run: L -- passes \(exit 0\)' -and $restored -and
                $fromCrlf.Text -match '(?m)^revert-run: R -- fails \(exit 1\)' -and (& $same) -and
                $broken.Code -eq 1 -and $broken.Text -match 'cannot be read' -and $empty.Code -eq 1 -and $empty.Text -match 'holds no Reverts' -and
                $field.Code -eq 1 -and $field.Text -match 'lacks Find, Replace, SelfTest' -and $none.Code -eq 1 -and $none.Text -match 'holds no Reverts' -and
                $text.Code -eq 1 -and $text.Text -match 'lacks Name, File, Find, Replace, SelfTest' } }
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

# An empty global git config for the self-test, for each git call from here on and in a process
# started from here, so that no hook or setting of the user's global config reaches a fixture
# (#698). Clear-GitEnvironment calls git, so it comes after.
$callerGlobal = $env:GIT_CONFIG_GLOBAL
$configFolder = Join-Path ([IO.Path]::GetTempPath()) "revert-run-config-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
try {
    if ($SelfTest) {
        $env:GIT_CONFIG_GLOBAL = Join-Path $configFolder 'global.gitconfig'
        New-Item -ItemType File -Path $env:GIT_CONFIG_GLOBAL -Force | Out-Null
    }
    $cleared = Clear-GitEnvironment
    try {
        if ($SelfTest) { Invoke-SelfTest }
        exit (Invoke-Main -Copy $Copy -List $List -Defaults $Defaults -Conditions $Conditions -Base $Base -TimeoutSeconds $TimeoutSeconds -Head $(if ($PSBoundParameters.ContainsKey('Head')) { $Head } else { $null }) -Parallel:$Parallel -ThrottleLimit $ThrottleLimit)
    }
    finally { Restore-GitEnvironment $cleared }
}
finally {
    if ($SelfTest) {
        $env:GIT_CONFIG_GLOBAL = $callerGlobal
        Remove-Item -LiteralPath $configFolder -Recurse -Force -ErrorAction SilentlyContinue
    }
}
