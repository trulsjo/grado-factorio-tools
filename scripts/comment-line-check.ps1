<#
.SYNOPSIS
    Holds the comment lines of the files it is given to a width: in a PowerShell script each line of
    a block comment and each # line, and in any other file, a hook or a workflow, each line that
    begins with #, a shebang aside. Exit 0 means no line it read is over the limit, or, with no
    -All, that nothing -Path names is staged, which it says.

.DESCRIPTION
    WHY (grado-factorio-tools#344, #316 ruling 4). Two checks held comment lines to 100 characters:
    this repository's pre-commit hook, through comment-line-lib.ps1, on the staged scripts, and
    grado-factorio-modpack's header-length-check.ps1, on its scripts, hooks and workflows. This is
    one check, the rule the library's and the scope a call: the modpack's is the second example
    below.

    WHAT IT READS. The files git lists for each pathspec in -Path, a glob from the repository root,
    as staged: with no -All the staged ones, added, copied, modified or renamed, which is what the
    commit will hold; with -All every tracked one. check-input-lib.ps1's Get-CheckInput lists them,
    and names what a run that read nothing failed at. They are written out of the index by
    checkout-index into a scratch directory, so the rule reads no working-tree copy. With -All, git
    diff then compares the files read with the working tree, to name each that differs: that reads
    the working tree, and changes nothing in it (PR #593's review, finding F). Nothing it runs
    writes to the working tree. It may be run from anywhere in the repository.

    THE RULE is comment-line-lib.ps1's. A .ps1 file is read by Get-LongCommentLine, from the
    parser's comment tokens, a help block's .EXAMPLE section exempt; any other file by
    Get-LongHashLine. A line of one word after its marker is exempt in both, as an address is.

    WHAT FAILS WITH NOTHING READ. -All that lists no file, as from a pathspec that matches none or
    in a clone whose checkout failed: exit 1. With no -All, nothing staged passes and says so, since
    that commit has nothing to check.

    WHAT A REFUSAL NAMES. Each refused file with its lines, and the markdown-rewrap.ps1 -Comment
    command that rewraps it at the limit, by its path from the repository root, each path in single
    quotes so the command runs as printed in PowerShell from the root (#378). The rewrap reads the
    working tree, not what this read, so the refusal warns that staging the file again stages any
    edit to it that was not staged.

    WHAT IT REPORTS AND DOES NOT FAIL (grado-factorio-tools#442). In a script's help, each line of a
    paragraph, not its last, that the next line's first word would fit on within the limit, by
    comment-line-lib.ps1's Get-ShortHelpLine, a short help line, with the markdown-rewrap.ps1
    -Comment -Fill command that fills them, on the line after. With no -All, as the pre-commit hook
    runs it, only those on a line the staged diff adds or changes, a renamed file read against the
    one it was: a file's line gives their count, the command their numbers as -Line, so it fills the
    paragraphs that hold them, and a file with none gets no line (#505). Where git cannot say which
    lines those are, a line says so. Where the file on disk holds other lines than the staged copy,
    by an edit not staged or a smudge filter, is gone or cannot be read, the line gives the staged
    copy's numbers and no command follows, since the rewrap reads the disk, where a number may be
    another line's; a file that differs in line endings alone keeps its command (PR #691's review,
    findings A and B). These lines stand before a refusal, whose rewrap would move the lines -Line
    numbers. With -All, each short line's number is given, for a session that fills or reviews them
    (#457), and the command fills the script. The command stays on a line of its own: with the
    rewrap's path and the file's, it runs past the limit on any path. The run exits as it would
    without them, as Truls ruled at triage: on PR #438 such lines were found by a reviewer alone. A
    # line is not read for it, being wrapped by sense more often than by width, nor a file that is
    not PowerShell. On 2026-11-13, `-All` over scripts/*.ps1 named 1120 lines in 49 scripts, and
    1064 in 49 once the report read words as the fill does, after PR #452's review. With -All, each
    file read whose working-tree copy differs from the staged one is named, with "stage it to read
    your edit" (grado-factorio-tools#584, Truls's route (b) at triage); where git cannot compare the
    copies, a line says so, with what git said, and the run exits as it would without it (PR #593's
    review, finding C). The line that ends a run which read a file says ", as staged", with -All or
    without; with -All, so does each line that names a refused file or its short help lines.

    WHAT IT CANNOT SEE. An edit not staged, which -All names the file of, and a file deleted on disk
    too, as git compares them, following no rename: a file added with git add -N, its staged copy
    empty, is named as added so, empty on disk or not, and a file moved on disk and its new name
    added so, as its old name deleted and its new one added (PR #593's review, findings L and Q). So
    an edit to a file marked --assume-unchanged, which git does not compare, is not named; nor is an
    executable bit changed alone, which changes nothing read (finding E). A file git does not track,
    which -Path names, is neither read nor named, with -All or without (finding H). Staged, a short
    help line the commit made short without changing it, by an edit to the line after. Staged, a
    rename where a new file stands under the old name: git calls the new name a new file, so each of
    its short help lines is named. Staged, the right line below a lone carriage return, which this
    check counts as a line's end and git does not: a changed short line can go unnamed there, and an
    unchanged one be named. In a file that is not PowerShell, whether a # line is a comment, and a
    block comment of another language. What the PowerShell rule cannot see is in check.ps1's header,
    under A COMMENT OR HEADER LINE. -SelfTest runs the reading and the rule on a scratch repository,
    and the script through pwsh, once with a comma list from a folder whose name is not ASCII.

.PARAMETER Path
    The git pathspecs to read, as globs from the repository root. scripts/*.ps1 unless given.

.PARAMETER Limit
    The characters a comment line may run to. 100 unless given.

.PARAMETER All
    Read every tracked file -Path names, as staged, not only the staged ones.

.PARAMETER SelfTest
    Run the cases, on a scratch repository and on strings, and nothing else. Needs git.

.EXAMPLE
    pwsh -File scripts/comment-line-check.ps1 -All

.EXAMPLE
    pwsh -File vendor/grado-factorio-tools/scripts/comment-line-check.ps1 -Path 'scripts/*.ps1,.githooks/*,.github/workflows/*.yml,.github/workflows/*.yaml'
#>

#Requires -Version 7
param(
    [string[]] $Path = @('scripts/*.ps1'),
    [int] $Limit = 100,
    [switch] $All,
    [switch] $SelfTest
)

$ErrorActionPreference = 'Stop'
# A list handed through pwsh -File arrives as one string, as the hook and a sibling hand it.
$Path = @($Path | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
. "$PSScriptRoot/comment-line-lib.ps1"
. "$PSScriptRoot/check-input-lib.ps1"

# The blobs of $File, staged in the repository at $Root: Now, the staged one, and Was, the one the
# commit changes, which of a renamed file is the one it was, and of a new file is empty. -l0, as
# under a diff.renameLimit the commit's renames pass, git calls each a new file. --relative, as
# Get-CheckInput lists the files read.
function Get-StagedBlob {
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $File)
    $parts = "$(git -C $Root diff --cached --raw --relative -M -l0 --no-abbrev -z)".Split("`0")
    if ($LASTEXITCODE) { throw "git could not list the files staged in $Root." }
    # Each file is `:<mode> <mode> <blob> <blob> <status>` and its name, a renamed one's two names.
    for ($i = 0; $i + 1 -lt $parts.Count; $i += 2) {
        $null, $null, $was, $now, $status = $parts[$i] -split ' '
        if ($status -clike 'R*') { $i++ }
        if ($parts[$i + 1] -ceq $File) { return @{ Was = $(if ($status -cne 'A') { $was }); Now = $now } }
    }
    throw "git does not list $File as staged."
}

# The numbers of the lines of $File that differ between the two blobs $Blob names, read by their
# IDs, so no other file's lines come with them: a pathspec takes a folder of that name whole. Each
# line of the diff is counted, not its headers alone, as GIT_DIFF_OPTS can ask for context that -U0
# does not take away. --no-textconv, as an attribute on every path is read for a blob's ID too.
function Get-StagedLine {
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $File, [Parameter(Mandatory)] [hashtable] $Blob)
    $diff = @(git -C $Root diff -U0 --text --no-color --no-ext-diff --no-textconv $Blob.Was $Blob.Now)
    if ($LASTEXITCODE) { throw "git could not read which lines of $File are staged as changed." }
    $at = 0
    foreach ($l in $diff) {
        if ($l -match '^@@ -\S+ \+(\d+)') { $at = [int] $Matches[1] }
        elseif ($at -and $l -notmatch '^[-\\]') { if ($l -match '^\+') { $at }; $at++ }
    }
}

# The check over the repository at $Root, or with none the one the current location is in, as
# its exit code and the lines it prints.
function Invoke-CommentLineCheck {
    param([string] $Root = '', [Parameter(Mandatory)] [string[]] $Path,
        [Parameter(Mandatory)] [int] $Limit, [switch] $All)
    # Each git call's exit code is read here, so a caller's setting that throws on one is off in
    # this scope: a comparison git cannot make stays a line (PR #593's review, finding M).
    $PSNativeCommandUseErrorActionPreference = $false
    # The index is read, not the disk, so no -OnDisk.
    $in = Get-CheckInput -Name 'comment-line check' -Root $Root -Path $Path -Staged:(-not $All)
    if ($in.Failure) { return @{ Code = 1; Lines = @($in.Failure) } }
    $Root = $in.Root
    $files = $in.Files
    if (-not $files) { return @{ Code = 0; Lines = @("OK - comment-line check: no file for $($Path -join ', ') is staged, so none was read.") } }
    $scratch = Join-Path ([IO.Path]::GetTempPath()) "comment-lines-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    try {
        # The names go on stdin, each C-quoted as git reads a line there, not as arguments: pwsh
        # on Linux expands a [ or * in an argument against the current folder (finding O).
        $OutputEncoding = [Text.UTF8Encoding]::new($false)
        $files | ForEach-Object { '"' + ($_ -replace '[\\"]', '\$0' -replace "`n", '\n') + '"' } |
            git -C $Root checkout-index --stdin "--prefix=$scratch/"
        if ($LASTEXITCODE) { throw "git could not write the files of $Root out." }
        $refused = @(foreach ($f in $files) {
                $copy = Join-Path $scratch $f
                $long = @(if ($f -like '*.ps1') { Get-LongCommentLine -Path $copy -Limit $Limit }
                    else { Get-LongHashLine -Lines ([IO.File]::ReadAllLines($copy)) -Limit $Limit })
                if ($long) { @{ File = $f; Lines = $long } }
            })
        # Reported, never failed (Truls, triage of #442): a help line the next line's first
        # word would fit on. A script's help only, not its # lines or another file's.
        $short = @(foreach ($f in $files | Where-Object { $_ -like '*.ps1' }) {
                # In a commit, only the lines it changes: the rest is older text (#505). Where git
                # cannot read them, as with HEAD's copy gone, that is reported and fails nothing.
                if (-not $All) {
                    try {
                        # The blob's own lines, which the diff numbers: a smudge filter can give
                        # the copy written out others. U+FEFF is a byte-order mark's.
                        $text = @(git -C $Root cat-file blob ":0:./$f")
                        if ($LASTEXITCODE) { throw "git could not read the staged copy of $f." }
                        if ($text) { $text[0] = $text[0].TrimStart([char] 0xFEFF) }
                        $under = @(if ($text) { Get-ShortHelpLine -Lines $text -Limit $Limit })
                        if (-not $under) { continue }
                        $blob = Get-StagedBlob -Root $Root -File $f
                        # Each line of a new file is the commit's.
                        if ($blob.Was) {
                            $staged = @(Get-StagedLine -Root $Root -File $f -Blob $blob)
                            $under = @($under | Where-Object { $_ -in $staged })
                        }
                    }
                    catch { @{ File = $f; Unread = $_.Exception.Message }; continue }
                    # The rewrap reads the disk, so its -Line numbers hold where the lines there are
                    # the staged ones, whatever ends them (PR #691's review, findings A and B).
                    if ($under.Count -eq 0) { continue }
                    $disk = Join-Path $Root $f
                    $moved = 'differs from the staged copy'
                    # One held by another program, or gone since git listed it, stops no commit.
                    try {
                        if ((Test-Path -LiteralPath $disk -PathType Leaf) -and
                            [string]::Equals(([IO.File]::ReadAllLines($disk) -join "`n"), ($text -join "`n"), 'Ordinal')) { $moved = '' }
                    }
                    catch { $moved = 'could not be read' }
                    @{ File = $f; Lines = $under; Moved = $moved }
                    continue
                }
                $under = @(Get-ShortHelpLine -Lines ([IO.File]::ReadAllLines((Join-Path $scratch $f))) -Limit $Limit)
                if ($under) { @{ File = $f; Lines = $under } }
            })
    }
    finally { Remove-Item -LiteralPath $scratch -Recurse -Force -ErrorAction SilentlyContinue }
    # The staged copy is what is read, -All's included (#584); with -All a file's own lines say so
    # too, as they list every file tracked, not only those staged.
    $asStaged = ', as staged'
    $fileAsStaged = if ($All) { $asStaged } else { '' }
    # With -All, a file read whose working-tree copy is not the staged one is named: a run after an
    # edit not staged did not read the edit. Never a failure: where git cannot compare, as with a
    # diff.orderFile it cannot read, a line says so and the staged copies' verdict stands (PR
    # #593's review, finding C). What git says on stderr is kept, and printed with the lines.
    # core.safecrlf off: under core.autocrlf, git warns of a file on disk whose line endings a
    # checkout would change, which says nothing of what was read here (finding D). Content only:
    # core.fileMode off, as an executable bit changed alone changes nothing read (finding E).
    # D, a file deleted on disk, and A, one added with git add -N, its staged copy empty, each get a
    # line of their own, empty or not on disk (finding Q); M and T the stage-it line. U, a merge
    # conflict, never comes: checkout-index refuses an unmerged file, so the run stops (finding R).
    # --no-renames, so a file moved on disk comes as D and A, two names (finding L).
    # --relative, as Get-CheckInput lists the files read (finding G).
    $differs = @(if ($All) {
            $compared = @(git -C $Root -c core.safecrlf=false -c core.fileMode=false diff --name-status --relative --no-renames -z -- @($files | ForEach-Object { ":(literal)$_" }) 2>&1)
            $failed = $LASTEXITCODE
            $said = @($compared | Where-Object { $_ -is [Management.Automation.ErrorRecord] } | ForEach-Object { "$_" })
            $out = @($compared | Where-Object { $_ -isnot [Management.Automation.ErrorRecord] }) -join "`n"
            if ($failed) { "git could not compare the files read with the working tree, so none is named for an edit not staged; not a failure. git said: $($said -join ' ')" }
            else {
                $said
                # Under -z, --name-status gives each file as its status and its name, in turn.
                $parts = @($out.Split("`0") | Where-Object { $_ })
                for ($i = 0; $i + 1 -lt $parts.Count; $i += 2) {
                    if ($parts[$i] -ceq 'D') { "$($parts[$i + 1]): deleted from the working tree, not from the index; the staged copy was read here." }
                    elseif ($parts[$i] -ceq 'A') { "$($parts[$i + 1]): added with git add -N, so its staged copy, read here, is empty; stage it to read it." }
                    else { "$($parts[$i + 1]): the working tree's copy differs from the staged one read here; stage it to read your edit." }
                }
            }
        })
    $rewrap = [IO.Path]::GetRelativePath($Root, (Join-Path $PSScriptRoot 'markdown-rewrap.ps1')) -replace '\\', '/'
    # Each path quoted for PowerShell, each kind of single quote it reads doubled, the curly
    # ones too, so the command runs as printed for any path git lists (#378).
    $quote = { param([string] $s) "'$([System.Management.Automation.Language.CodeGeneration]::EscapeSingleQuotedStringContent($s))'" }
    # Staged, a count, so a commit's hook prints one short line per file (#457), and the numbers in
    # the command, which fills those paragraphs alone (#505); with -All, every line by number, for a
    # session that fills or reviews them.
    $report = @(foreach ($s in $short) {
            if ($s.Unread) { "$($s.File): $($s.Unread) So no short help line of it is named; not a failure."; continue }
            $n = @($s.Lines).Count
            if ($s.Moved) {
                $at = "line $($s.Lines -join ', ')"
                "$($s.File): $n short help line$(if ($n -ne 1) { 's' }), $at as staged, not a failure. No command is given, as the file on disk $($s.Moved) and $at may be another line there."
                continue
            }
            if ($All) { "$($s.File)$($fileAsStaged): help lines the next line's first word would fit on, line $($s.Lines -join ', '); not a failure. Fill them:" }
            else { "$($s.File): $n short help line$(if ($n -ne 1) { 's' }), not a failure. Fill $(if ($n -ne 1) { 'them' } else { 'it' }):" }
            "    pwsh -NoProfile -File $(& $quote $rewrap) -Comment -Fill -MaxLineLength $Limit -Path $(& $quote $s.File)$(if (-not $All) { " -Line '$($s.Lines -join ',')'" })"
        })
    if (-not $refused) {
        return @{ Code = 0; Lines = $report + $differs + @("OK - comment-line check$($asStaged): $($files.Count) file(s) read, no comment line over $Limit.") }
    }
    # Staged, the fills first: a refused file's rewrap moves the lines their -Line numbers.
    $lines = @(if (-not $All) { $report })
    $lines += @($refused | ForEach-Object { "$($_.File)$($fileAsStaged): comment lines over $Limit characters, line $($_.Lines -join ', ')." })
    $lines += 'Rewrap each with its command, then stage it again. The rewrap reads the file on disk, so staging it again stages with it any edit that was not staged:'
    $lines += @($refused | ForEach-Object { "    pwsh -NoProfile -File $(& $quote $rewrap) -Comment -MaxLineLength $Limit -Path $(& $quote $_.File)" })
    if ($All) { $lines += $report }
    $lines += $differs
    $lines += "FAILED - comment-line check$($asStaged): $($refused.Count) of $($files.Count) file(s) read have a comment line over $Limit."
    @{ Code = 1; Lines = $lines }
}

if ($SelfTest) {
    $temp = Join-Path ([IO.Path]::GetTempPath()) "comment-line-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    # Not ASCII, so the run through pwsh holds the root read in UTF-8.
    $repo = Join-Path $temp 'repø'
    New-Item -ItemType Directory -Path (Join-Path $repo 'scripts'), (Join-Path $repo '.githooks'), (Join-Path $repo '.github/workflows') -Force | Out-Null
    $long = 'word ' * 20 + 'x'
    # Its directory made first: git rm takes an emptied one away.
    $file = { param($name, [string[]] $text)
        $at = Join-Path $repo $name; New-Item -ItemType Directory -Path (Split-Path $at) -Force | Out-Null
        Set-Content -LiteralPath $at -Value $text }
    $git = { git -C $repo -c user.name=selftest -c user.email=selftest@example.invalid -c core.autocrlf=false -c commit.gpgsign=false @args | Out-Null
        if ($LASTEXITCODE) { throw "git $args failed; the self-test needs git." } }
    # The script's own default -Path, which a caller that gives none gets, so a case holds it.
    $defaultPath = $Path
    $run = { param([string[]] $Path = $defaultPath, [switch] $All, [int] $Limit = 100)
        Invoke-CommentLineCheck -Root $repo -Path $Path -Limit $Limit -All:$All }
    # The script as a user runs it, through pwsh from the root, so its own param() and the line
    # that hands them on are run too (PR #593's review, finding A). Started from a list, not by
    # &: pwsh on Linux expands a [ in an argument it hands a program, as a shell would not.
    # Lines is what the script printed, and Err what reached stderr, a git warning from the
    # machine's settings among it, kept apart so it is never the last line (finding P).
    $cli = {
        $start = [Diagnostics.ProcessStartInfo]::new([Environment]::ProcessPath)
        foreach ($a in @('-NoProfile', '-File', $PSCommandPath) + $args) { $start.ArgumentList.Add($a) }
        $start.WorkingDirectory = $repo; $start.RedirectStandardOutput = $true; $start.RedirectStandardError = $true
        $start.StandardOutputEncoding = $start.StandardErrorEncoding = [Text.UTF8Encoding]::new($false)
        $p = [Diagnostics.Process]::Start($start)
        $err = $p.StandardError.ReadToEndAsync(); $out = $p.StandardOutput.ReadToEnd(); $p.WaitForExit()
        $split = { param($text) $text -split '\r?\n' | Where-Object { $_ } }
        @{ Code = $p.ExitCode; Lines = @(& $split $out); Err = @(& $split $err.Result) } }
    # $cli with GIT_TRACE on, which writes a line to stderr at each git call, as a warning from
    # a user's own settings may (finding P). The session's GIT_TRACE, set or not, is put back
    # after (finding T).
    $tracedCli = {
        $had = $env:GIT_TRACE
        $env:GIT_TRACE = '1'
        try { & $cli @args }
        finally { if ($null -eq $had) { Remove-Item Env:GIT_TRACE } else { $env:GIT_TRACE = $had } } }
    $rewrap = [IO.Path]::GetRelativePath($repo, (Join-Path $PSScriptRoot 'markdown-rewrap.ps1')) -replace '\\', '/'
    # An empty global git config, for each git call here and in a process started from here, so that
    # no hook or setting of the user's global config reaches a fixture (#698).
    $callerGlobal = $env:GIT_CONFIG_GLOBAL
    $env:GIT_CONFIG_GLOBAL = Join-Path $temp 'global.gitconfig'
    try {
        New-Item -ItemType File -Path $env:GIT_CONFIG_GLOBAL | Out-Null
        & $git init --quiet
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
        # A case that throws with a file committed, for the one after it to find gone.
        $throwCase = 'the loop fails a case that throws (#505); ok here means it was failed'
        $cases = [ordered]@{
            $leakCase = { $null; $false }
            'a case passes on one $true; two values, a string or none fail it, and say so (#419)' = {
                (& $judgeCase { $true }) -eq $true -and (& $judgeCase { $false }) -eq $false -and
                    "$(& $judgeCase { $null; $true } 6>&1)" -ceq '    gave 2 values, not one [bool] False' -and
                    "$(& $judgeCase { 'x' } 6>&1)" -ceq '    gave String, not a [bool] False' -and "$(& $judgeCase { } 6>&1)" -ceq '    gave 0 values, not one [bool] False' }
            'with nothing tracked, -All fails and says it read nothing; with nothing staged, the run passes and says so' = {
                $all = & $run -All; $none = & $run
                $all.Code -eq 1 -and $all.Lines[-1] -eq 'FAILED - comment-line check: no tracked file for scripts/*.ps1, so nothing was read.' -and
                    $none.Code -eq 0 -and $none.Lines[-1] -eq 'OK - comment-line check: no file for scripts/*.ps1 is staged, so none was read.' }
            $throwCase = { & $file 'scripts/thrown.ps1' "# $long"; & $git add -A; & $git commit --quiet -m thrown; throw 'on purpose, for the case after' }
            'the case after one that throws finds the scratch repository empty (#505)' = {
                $got = & $run -All
                $got.Lines | ForEach-Object { Write-Host "    $_" }
                $got.Lines[-1] -ceq 'FAILED - comment-line check: no tracked file for scripts/*.ps1, so nothing was read.' -and
                    -not (Test-Path -LiteralPath (Join-Path $repo 'scripts/thrown.ps1')) }
            'a hook''s or a workflow''s # line over the limit is named; a shebang, code, an address and a line at the limit are not' = {
                $got = @(Get-LongHashLine -Limit 100 -Lines @(
                        "#!/bin/sh $long", "# $long", "echo $long", "      # $long", "        run: pwsh $long",
                        "# https://example.com/$('x' * 101)", ('# ' + ('ab ' * 33).Substring(0, 98)), ''))
                "$got" -eq '2 4' }
            'the staged scripts are read as staged: a fix not staged still fails, by file and line, and a long line not staged passes' = {
                & $file 'scripts/b.ps1' '$b = 1', "# $long"; & $git add scripts/b.ps1
                & $file 'scripts/b.ps1' '$b = 1', '# short'; $fixedUnstaged = & $run
                & $git add scripts/b.ps1; & $file 'scripts/b.ps1' '$b = 1', "# $long"; $longUnstaged = & $run
                & $git rm --cached --quiet -f scripts/b.ps1; Remove-Item -LiteralPath (Join-Path $repo 'scripts/b.ps1')
                $fixedUnstaged.Code -eq 1 -and $fixedUnstaged.Lines[0] -eq 'scripts/b.ps1: comment lines over 100 characters, line 2.' -and
                    $fixedUnstaged.Lines[-1] -eq 'FAILED - comment-line check, as staged: 1 of 1 file(s) read have a comment line over 100.' -and
                    $longUnstaged.Code -eq 0 -and $longUnstaged.Lines[-1] -eq 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 100.' -and
                    # Without -All, no file is named for an edit not staged (PR #593, finding A).
                    -not ($fixedUnstaged.Lines -match 'stage it to read your edit') -and -not ($longUnstaged.Lines -match 'stage it to read your edit') }
            'a help line the next line''s first word would fit on is reported, staged, as a count with the fill command, and does not change the exit code; a full one, a paragraph''s last and a # comment are not reported (#442, #457)' = {
                & $file 'scripts/h.ps1' '<#', '.SYNOPSIS', '    One two', '    three four five six seven eight ten', '    nine', '#>', '# a code comment', '# short', '$x = 1'
                & $git add scripts/h.ps1
                $got = & $run -Limit 40
                # A comment line over the limit beside it: the run fails for that alone.
                & $file 'scripts/l.ps1' "# $long"; & $git add scripts/l.ps1
                $failed = & $run -Limit 40
                & $git rm --cached --quiet -f scripts/h.ps1 scripts/l.ps1
                Remove-Item -LiteralPath (Join-Path $repo 'scripts/h.ps1'), (Join-Path $repo 'scripts/l.ps1')
                $got.Lines | ForEach-Object { Write-Host "    $_" }
                $got.Code -eq 0 -and @($got.Lines).Count -eq 3 -and
                    $got.Lines[0] -ceq 'scripts/h.ps1: 1 short help line, not a failure. Fill it:' -and
                    $got.Lines[1] -ceq "    pwsh -NoProfile -File '$rewrap' -Comment -Fill -MaxLineLength 40 -Path 'scripts/h.ps1' -Line '3'" -and
                    $got.Lines[2] -ceq 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 40.' -and
                    $failed.Code -eq 1 -and $failed.Lines -ccontains 'scripts/h.ps1: 1 short help line, not a failure. Fill it:' }
            '-All lists each short help line by number, and counts them in the plural (#457); its lines say ", as staged" (#584)' = {
                & $file 'scripts/h.ps1' '<#', '.SYNOPSIS', '    One two', '    three four five six seven eight ten', '    nine',
                    '', '.DESCRIPTION', '    Ten', '    eleven twelve thirteen fourteen', '    sixteen', '#>'
                & $git add scripts/h.ps1
                $all = & $run -Limit 40 -All; $staged = & $run -Limit 40
                & $git rm --cached --quiet -f scripts/h.ps1; Remove-Item -LiteralPath (Join-Path $repo 'scripts/h.ps1')
                $all.Lines | ForEach-Object { Write-Host "    $_" }
                $all.Code -eq 0 -and
                    $all.Lines[0] -ceq "scripts/h.ps1, as staged: help lines the next line's first word would fit on, line 3, 8; not a failure. Fill them:" -and
                    $all.Lines[1] -ceq "    pwsh -NoProfile -File '$rewrap' -Comment -Fill -MaxLineLength 40 -Path 'scripts/h.ps1'" -and
                    $all.Lines[-1] -ceq 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 40.' -and
                    $staged.Code -eq 0 -and $staged.Lines[0] -ceq 'scripts/h.ps1: 2 short help lines, not a failure. Fill them:' -and
                    $staged.Lines[1] -ceq "    pwsh -NoProfile -File '$rewrap' -Comment -Fill -MaxLineLength 40 -Path 'scripts/h.ps1' -Line '3,8'" }
            'staged, a short help line is named only on a line the staged diff adds or changes, its number given to -Line; a file with none there gets no hint; a renamed file''s unchanged lines are not named (#505)' = {
                $two = { param([string] $last = '    sixteen', [string] $code = '$x = 1')
                    '<#', '.SYNOPSIS', '    One two', '    three four five six seven eight ten', '    nine',
                    '', '.DESCRIPTION', '    Ten', '    eleven twelve thirteen fourteen', $last, '#>', $code }
                & $file 'scripts/h.ps1' (& $two); & $git add -A; & $git commit --quiet -m two
                # Paragraph 2 alone rewritten, its line 8 short as it was: the diff holds line 8.
                $edited = @(& $two); $edited[7] = '    Tin'
                & $file 'scripts/h.ps1' $edited; & $git add -A; $one = & $run -Limit 40
                $listed = & $run -Limit 40 -All
                # Code alone, and a help line beside a short one: each short line is unchanged.
                & $file 'scripts/h.ps1' (& $two '    sixteen' '$x = 2'); & $git add -A; $code = & $run -Limit 40
                & $file 'scripts/h.ps1' (& $two '    seventeen'); & $git add -A; $beside = & $run -Limit 40
                # A new file before it, so a rename is not the only change git lists.
                & $git mv scripts/h.ps1 scripts/moved.ps1; & $file 'scripts/moved.ps1' $edited; & $file 'scripts/a.ps1' '# new'
                & $git add -A; $moved = & $run -Limit 40
                & $git rm --quiet -f scripts/moved.ps1 scripts/a.ps1; & $git commit --quiet -m gone
                $one.Lines + $code.Lines + $beside.Lines + $moved.Lines | ForEach-Object { Write-Host "    $_" }
                $command = "    pwsh -NoProfile -File '$rewrap' -Comment -Fill -MaxLineLength 40 -Path"
                $ok = 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 40.'
                ($one.Lines -join '|') -ceq "scripts/h.ps1: 1 short help line, not a failure. Fill it:|$command 'scripts/h.ps1' -Line '8'|$ok" -and
                    $listed.Lines[0] -match ', line 3, 8; not a failure' -and
                    ($code.Lines -join '|') -ceq $ok -and ($beside.Lines -join '|') -ceq $ok -and
                    ($moved.Lines -join '|') -ceq "scripts/moved.ps1: 1 short help line, not a failure. Fill it:|$command 'scripts/moved.ps1' -Line '8'|$($ok.Replace('1 file', '2 file'))" }
            'a file renamed into a folder of its old name is read against that file alone: a second file''s lines in the folder are not taken for its own (#505)' = {
                $help = '<#', '.SYNOPSIS', '    One two', '    three four five six seven eight ten', '    nine', '#>'
                & $file 'scripts/h.ps1' ($help + '$x = 1'); & $git add -A; & $git commit --quiet -m one
                Remove-Item -LiteralPath (Join-Path $repo 'scripts/h.ps1')
                & $file 'scripts/h.ps1/b.ps1' ($help + '$x = 1'); & $file 'scripts/h.ps1/a.ps1' (@('# new') * 9); & $git add -A
                $got = & $run -Limit 40 -Path 'scripts/**/*.ps1'
                & $git rm --quiet -r -f scripts/h.ps1; & $git commit --quiet -m gone
                $got.Lines | ForEach-Object { Write-Host "    $_" }
                ($got.Lines -join '|') -ceq 'OK - comment-line check, as staged: 2 file(s) read, no comment line over 40.' }
            'two renamed files, each edited, are each read against the file it was under a diff.renameLimit of 1 (#505)' = {
                $help = '<#', '.SYNOPSIS', '    One two', '    three four five six seven eight ten', '    nine', '#>'
                foreach ($f in 'h', 'i') { & $file "scripts/$f.ps1" ($help + "`$$f = 1" + "# the file $f") }; & $git add -A; & $git commit --quiet -m two
                foreach ($f in 'h', 'i') { & $git mv "scripts/$f.ps1" "scripts/new-$f.ps1"; & $file "scripts/new-$f.ps1" ($help + "`$$f = 2" + "# the file $f") }
                & $git add -A; & $git config diff.renameLimit 1
                try { $got = & $run -Limit 40 } finally { & $git config --unset diff.renameLimit }
                & $git rm --quiet -f scripts/new-h.ps1 scripts/new-i.ps1; & $git commit --quiet -m gone
                $got.Lines | ForEach-Object { Write-Host "    $_" }
                ($got.Lines -join '|') -ceq 'OK - comment-line check, as staged: 2 file(s) read, no comment line over 40.' }
            'staged, a file whose copy on disk holds other lines, or is gone, has its short line named and no command; one that differs in line endings alone has the command (#505)' = {
                $help = '<#', '.SYNOPSIS', '    One two', '    three four five six seven eight ten', '    nine', '#>', '$x = 1'
                & $file 'scripts/h.ps1' $help; & $git add -A
                & $file 'scripts/h.ps1' (@('# new') * 5 + $help); $above = & $run -Limit 40
                Remove-Item -LiteralPath (Join-Path $repo 'scripts/h.ps1'); $deleted = & $run -Limit 40
                # LF staged and CR LF on disk, as a checkout under core.autocrlf leaves them.
                $at = Join-Path $repo 'scripts/h.ps1'
                [IO.File]::WriteAllText($at, ($help -join "`n")); & $git add -A
                [IO.File]::WriteAllText($at, ($help -join "`r`n")); $ending = & $run -Limit 40
                & $git rm --quiet -f scripts/h.ps1
                $above.Lines + $deleted.Lines + $ending.Lines | ForEach-Object { Write-Host "    $_" }
                $none = 'scripts/h.ps1: 1 short help line, line 3 as staged, not a failure. No command is given, as the file on disk differs from the staged copy and line 3 may be another line there.'
                $ok = 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 40.'
                ($above.Lines -join '|') -ceq "$none|$ok" -and ($deleted.Lines -join '|') -ceq "$none|$ok" -and
                    $ending.Lines.Count -eq 3 -and $ending.Lines[1] -clike "* -Line '3'" }
            'staged, a file whose copy on disk another program holds has its short line named, the reason and no command, and the run passes; one with no short line has no such line (#505)' = {
                $at = Join-Path $repo 'scripts/h.ps1'
                $held = { $hold = [IO.File]::Open($at, 'Open', 'Read', 'None'); try { & $run -Limit 40 } finally { $hold.Dispose() } }
                & $file 'scripts/h.ps1' '<#', '.SYNOPSIS', '    One two', '    three four five six seven eight ten', '    nine', '#>'; & $git add -A
                $got = & $held
                & $file 'scripts/h.ps1' '<#', '.SYNOPSIS', '    One', '#>'; & $git add -A; $full = & $held
                & $git rm --quiet -f scripts/h.ps1
                $got.Lines + $full.Lines | ForEach-Object { Write-Host "    $_" }
                $ok = 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 40.'
                $got.Code -eq 0 -and ($got.Lines -join '|') -ceq ('scripts/h.ps1: 1 short help line, line 3 as staged, not a failure. ' +
                    "No command is given, as the file on disk could not be read and line 3 may be another line there.|$ok") -and
                    ($full.Lines -join '|') -ceq $ok }
            'staged, a file a smudge filter adds lines to on disk has its short line named by its number in the index, and no command (#505)' = {
                $help = '<#', '.SYNOPSIS', '    One two', '    three four five six seven eight ten', '    nine', '#>', '$x = 1'
                $attributes = Join-Path $repo '.git/info/attributes'
                New-Item -ItemType Directory -Path (Split-Path $attributes) -Force | Out-Null
                Set-Content -LiteralPath $attributes -Value '*.ps1 filter=top'
                & $git config filter.top.clean 'tail -n +3'; & $git config filter.top.smudge 'echo; echo; cat -'
                try { & $file 'scripts/h.ps1' ('', '' + $help); & $git add -A; $got = & $run -Limit 40 }
                finally {
                    Remove-Item -LiteralPath $attributes; & $git config --remove-section filter.top
                    & $git rm --quiet -f scripts/h.ps1 }
                $got.Lines | ForEach-Object { Write-Host "    $_" }
                $got.Code -eq 0 -and $got.Lines.Count -eq 2 -and $got.Lines[0] -clike 'scripts/h.ps1: 1 short help line, line 3 as staged, *No command is given*' }
            'staged, a short line a smudge filter takes out of the copy written out is named, and one it puts there is not (#505)' = {
                $attributes = Join-Path $repo '.git/info/attributes'
                New-Item -ItemType Directory -Path (Split-Path $attributes) -Force | Out-Null
                Set-Content -LiteralPath $attributes -Value '*.ps1 filter=word'
                & $git config filter.word.clean 'cat -'; & $git config filter.word.smudge 'sed -e s/One/Seventeen/ -e s/Eighteen/Two/'
                try {
                    & $file 'scripts/h.ps1' '<#', '.SYNOPSIS', '    One two three four five six', '    seven eight', '#>'
                    & $git add -A; $out = & $run -Limit 40
                    & $file 'scripts/h.ps1' '<#', '.SYNOPSIS', '    Eighteen two three four five six', '    seven eight', '#>'
                    & $git add -A; $in = & $run -Limit 40; $read = & $run -Limit 40 -All
                }
                finally {
                    Remove-Item -LiteralPath $attributes; & $git config --remove-section filter.word
                    & $git rm --quiet -f scripts/h.ps1 }
                $out.Lines + $in.Lines + $read.Lines | ForEach-Object { Write-Host "    $_" }
                # -All reads the copy written out, so its line shows that the filter did run.
                $out.Lines.Count -eq 3 -and $out.Lines[1] -clike "* -Path 'scripts/h.ps1' -Line '3'" -and
                    ($in.Lines -join '|') -ceq 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 40.' -and
                    $read.Lines[0] -clike '*line 3; not a failure*' }
            'git''s line that a file has no newline at its end is not counted: the lines after it keep their numbers (#505)' = {
                # Git prints it before the new lines, the short one the first of them. $file makes
                # the folder.
                $at = Join-Path $repo 'scripts/h.ps1'
                $nl = [Environment]::NewLine; & $file 'scripts/h.ps1' ''
                [IO.File]::WriteAllText($at, "<#$nl.SYNOPSIS$nl    Two"); & $git add -A; & $git commit --quiet -m bare
                & $file 'scripts/h.ps1' '<#', '.SYNOPSIS', '    One two', '    three four five six seven eight ten', '    nine', '#>'
                & $git add -A; $got = & $run -Limit 40
                & $git rm --quiet -f scripts/h.ps1; & $git commit --quiet -m gone
                $got.Lines | ForEach-Object { Write-Host "    $_" }
                $got.Lines.Count -eq 3 -and $got.Lines[1] -clike "* -Path 'scripts/h.ps1' -Line '3'" }
            'a file saved with a byte-order mark has its short help line named, with the command (#505)' = {
                & $file 'scripts/h.ps1' ''
                [IO.File]::WriteAllText((Join-Path $repo 'scripts/h.ps1'), "<#`n.SYNOPSIS`n    One two`n    three four five six seven eight ten`n    nine`n#>`n", [Text.UTF8Encoding]::new($true))
                & $git add -A; $got = & $run -Limit 40
                & $git rm --quiet -f scripts/h.ps1
                $got.Lines | ForEach-Object { Write-Host "    $_" }
                $got.Lines.Count -eq 3 -and $got.Lines[1] -clike "* -Path 'scripts/h.ps1' -Line '3'" }
            'the lines a commit changes are read so whatever the user''s git settings say: color.ui always, an external diff, wider context, and an attribute whose driver calls a script binary and converts it; and a NUL in the file (#505)' = {
                $help = '<#', '.SYNOPSIS', '    One two', '    three four five six seven eight ten', "    nine `0", '#>'
                & $file 'scripts/h.ps1' ($help + '$x = 1' + ($help -replace 'One', 'Two')); & $git add -A; & $git commit --quiet -m set
                & $file 'scripts/h.ps1' ($help + '$x = 1' + ($help -replace 'One', 'Ten')); & $git add -A
                $attributes = Join-Path $repo '.git/info/attributes'
                $had = $env:GIT_DIFF_OPTS
                try {
                    $env:GIT_DIFF_OPTS = '-u9'
                    New-Item -ItemType Directory -Path (Split-Path $attributes) -Force | Out-Null
                    Set-Content -LiteralPath $attributes -Value '* diff=odd'
                    & $git config color.ui always; & $git config diff.external false
                    & $git config diff.odd.binary true; & $git config diff.odd.textconv 'echo same #'
                    $got = & $run -Limit 40
                }
                finally {
                    if ($null -eq $had) { Remove-Item Env:GIT_DIFF_OPTS } else { $env:GIT_DIFF_OPTS = $had }
                    Remove-Item -LiteralPath $attributes
                    & $git config --unset color.ui; & $git config --unset diff.external; & $git config --remove-section diff.odd
                }
                & $git rm --quiet -f scripts/h.ps1; & $git commit --quiet -m gone
                $got.Lines | ForEach-Object { Write-Host "    $_" }
                $got.Code -eq 0 -and $got.Lines[1] -clike "* -Path 'scripts/h.ps1' -Line '10'" }
            'an unchanged short line is not named where it stands low in the file, as line 2 (#505)' = {
                $help = '<#', '    One two', '    three four five six seven eight ten', '    nine', '#>'
                & $file 'scripts/h.ps1' ($help + '$x = 1'); & $git add -A; $new = & $run -Limit 40; & $git commit --quiet -m low
                & $file 'scripts/h.ps1' ($help + '$x = 2'); & $git add -A; $got = & $run -Limit 40
                & $git rm --quiet -f scripts/h.ps1; & $git commit --quiet -m gone
                $new.Lines + $got.Lines | ForEach-Object { Write-Host "    $_" }
                $new.Lines[1] -clike "* -Line '2'" -and
                    ($got.Lines -join '|') -ceq 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 40.' }
            'through pwsh, where git cannot read which lines a commit changes, a line says so and the run passes, or fails for a long line alone; a file with no short help line gets no such line (#505)' = {
                $help = '<#', '.SYNOPSIS', '    One two', '    three four five six seven eight ten', '    nine', '#>'
                & $file 'scripts/h.ps1' ($help + '$x = 1'); & $git add -A; & $git commit --quiet -m held
                $blob = "$(git -C $repo rev-parse HEAD:scripts/h.ps1)"
                $object = Join-Path $repo ".git/objects/$($blob.Substring(0, 2))/$($blob.Substring(2))"
                Move-Item -LiteralPath $object -Destination "$object.away" -Force
                try {
                    & $file 'scripts/h.ps1' ($help -replace 'One', 'Ten'); & $git add -A; $got = & $cli -Limit 40
                    & $file 'scripts/h.ps1' ($help + "# $long"); & $git add -A; $beside = & $cli -Limit 40
                    & $file 'scripts/h.ps1' '<#', '.SYNOPSIS', '    One', '#>'; & $git add -A; $full = & $cli -Limit 40
                }
                finally { Move-Item -LiteralPath "$object.away" -Destination $object -Force }
                & $git rm --quiet -f scripts/h.ps1; & $git commit --quiet -m gone
                $got.Lines + $beside.Lines + $full.Lines | ForEach-Object { Write-Host "    $_" }
                $unread = 'scripts/h.ps1: git could not read which lines of scripts/h.ps1 are staged as changed. So no short help line of it is named; not a failure.'
                $ok = 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 40.'
                $got.Code -eq 0 -and ($got.Lines -join '|') -ceq "$unread|$ok" -and
                    $beside.Code -eq 1 -and $beside.Lines[0] -ceq $unread -and $beside.Lines[-1] -clike 'FAILED - *1 of 1 file(s) read have a comment line over 40.' -and
                    $full.Code -eq 0 -and ($full.Lines -join '|') -ceq $ok }
            'staged, a file both refused and short has its fill command first, so its -Line numbers hold when the commands are run in turn (#505)' = {
                & $file 'scripts/h.ps1' "# $long", '<#', '.SYNOPSIS', '    One two', '    three four five six seven eight ten', '    nine', '#>'
                & $git add -A; $got = & $run -Limit 40
                $commands = @($got.Lines | Where-Object { $_ -match 'markdown-rewrap\.ps1' } | ForEach-Object { $_.Trim() })
                Push-Location $repo
                try { foreach ($c in $commands) { & pwsh -NoProfile -Command $c 2>&1 | Out-Null } } finally { Pop-Location }
                & $git add -A; $after = & $run -Limit 40
                & $git rm --quiet -f scripts/h.ps1
                $got.Lines + $after.Lines | ForEach-Object { Write-Host "    $_" }
                $got.Code -eq 1 -and $commands.Count -eq 2 -and $commands[0] -clike "* -Line '4'" -and
                    ($after.Lines -join '|') -ceq 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 40.' }
            '-All reads a tracked file that is not staged, which the run with no switch does not; its refused file''s line says ", as staged" (#584)' = {
                & $file 'scripts/old.ps1' '<#', "    $long", '#>'; & $git add scripts/old.ps1; & $git commit --quiet -m old
                $all = & $run -All; $staged = & $run
                & $git rm --quiet -f scripts/old.ps1; & $git commit --quiet -m gone
                $all.Code -eq 1 -and $all.Lines[0] -ceq 'scripts/old.ps1, as staged: comment lines over 100 characters, line 2.' -and
                    $all.Lines[-1] -ceq 'FAILED - comment-line check, as staged: 1 of 1 file(s) read have a comment line over 100.' -and
                    $staged.Code -eq 0 }
            '-All names a file whose working-tree copy differs from the staged one it read, and no file whose copies match, and the line changes no exit code (#584)' = {
                $stageIt = "scripts/e.ps1: the working tree's copy differs from the staged one read here; stage it to read your edit."
                & $file 'scripts/e.ps1' '# short'; & $file 'scripts/m.ps1' '# short'; & $git add -A; & $git commit --quiet -m two
                $matched = & $run -All
                # An edit not staged: the staged copy, read, still passes.
                & $file 'scripts/e.ps1' "# $long"; $edited = & $run -All
                # A long line staged, then fixed on disk and not staged: the staged copy fails.
                & $git add scripts/e.ps1; $longMatched = & $run -All
                & $file 'scripts/e.ps1' '# short'; $longEdited = & $run -All
                & $git rm --quiet -f scripts/e.ps1 scripts/m.ps1; & $git commit --quiet -m gone
                $edited.Lines | ForEach-Object { Write-Host "    $_" }
                $matched.Code -eq 0 -and -not ($matched.Lines -match 'stage it to read your edit') -and
                    $edited.Code -eq 0 -and @($edited.Lines -match 'stage it to read your edit').Count -eq 1 -and $edited.Lines -ccontains $stageIt -and
                    $edited.Lines[-1] -ceq 'OK - comment-line check, as staged: 2 file(s) read, no comment line over 100.' -and
                    $longMatched.Code -eq 1 -and -not ($longMatched.Lines -match 'stage it to read your edit') -and
                    $longEdited.Code -eq 1 -and $longEdited.Lines -ccontains $stageIt }
            '-All through pwsh names by its exact name each file it read whose copy differs, a space, a non-ASCII letter or a [ in it, and no file -Path leaves out; a run without -All names none (PR #593''s review, finding A)' = {
                $names = 'scripts/a[b].ps1', 'scripts/ab.ps1', 'scripts/my file.ps1', 'scripts/sær ø.ps1'
                foreach ($f in $names) { & $file $f '# short' }; & $git add -A; & $git commit --quiet -m four
                foreach ($f in $names) { & $file $f '# short', '# more' }
                # A glob naming a[b].ps1 alone: ab.ps1 differs too, and a glob pathspec takes it.
                $one = & $cli -All -Path 'scripts/a[[]b].ps1'
                $two = & $cli -All -Path 'scripts/my file.ps1,scripts/sær ø.ps1'
                # Without -All: a[b].ps1 staged, then edited again; ab.ps1 differs, not staged.
                & $git add ':(literal)scripts/a[b].ps1'; & $file 'scripts/a[b].ps1' '# short', '# more', '# again'
                $staged = & $cli -Path 'scripts/a[[]b].ps1'
                & $git rm --quiet -f @($names | ForEach-Object { ":(literal)$_" }); & $git commit --quiet -m gone
                $two.Lines | ForEach-Object { Write-Host "    $_" }
                $named = { param($end) @($end.Lines | Where-Object { $_ -match 'stage it to read your edit' } | ForEach-Object { $_.Substring(0, $_.IndexOf(': the working tree')) }) }
                "$(& $named $one)" -ceq 'scripts/a[b].ps1' -and $one.Code -eq 0 -and
                    "$(& $named $two | Sort-Object)" -ceq 'scripts/my file.ps1 scripts/sær ø.ps1' -and $two.Code -eq 0 -and
                    $staged.Code -eq 0 -and -not (& $named $staged) -and
                    $staged.Lines[-1] -ceq 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 100.' }
            'where git cannot compare the copies, -All through pwsh says so and the staged copies'' verdict stands: exit 0 on a short line, 1 on a long one (PR #593''s review, finding C)' = {
                & $file 'scripts/o.ps1' '# short'; & $git add -A; & $git commit --quiet -m order
                & $git config diff.orderFile missing-order-file
                try {
                    & $file 'scripts/o.ps1' '# short', '# more'; $short = & $cli -All
                    & $file 'scripts/o.ps1' "# $long"; & $git add scripts/o.ps1; & $file 'scripts/o.ps1' '# short'; $longOne = & $cli -All
                }
                finally { & $git config --unset diff.orderFile }
                & $git rm --quiet -f scripts/o.ps1; & $git commit --quiet -m gone
                $short.Lines | ForEach-Object { Write-Host "    $_" }
                $cannot = 'git could not compare the files read with the working tree, so none is named for an edit not staged; not a failure. git said: *orderfile*'
                $short.Code -eq 0 -and @($short.Lines -like $cannot).Count -eq 1 -and
                    $short.Lines[-1] -ceq 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 100.' -and
                    $longOne.Code -eq 1 -and @($longOne.Lines -like $cannot).Count -eq 1 -and
                    $longOne.Lines[-1] -ceq 'FAILED - comment-line check, as staged: 1 of 1 file(s) read have a comment line over 100.' }
            'run with & from a session where $PSNativeCommandUseErrorActionPreference is on, -All where git cannot compare still says so, and exits by the staged copies (PR #593''s review, finding M)' = {
                & $file 'scripts/o.ps1' '# short'; & $git add -A; & $git commit --quiet -m order
                & $git config diff.orderFile missing-order-file
                $inCaller = {
                    Push-Location $repo
                    try {
                        $said = @(& pwsh -NoProfile -Command "`$PSNativeCommandUseErrorActionPreference = `$true; & '$PSCommandPath' -All; exit `$LASTEXITCODE" 2>&1 | ForEach-Object { "$_" })
                        @{ Code = $LASTEXITCODE; Lines = $said }
                    }
                    finally { Pop-Location } }
                try {
                    & $file 'scripts/o.ps1' '# short', '# more'; $short = & $inCaller
                    & $file 'scripts/o.ps1' "# $long"; & $git add scripts/o.ps1; & $file 'scripts/o.ps1' '# short'; $longOne = & $inCaller
                }
                finally { & $git config --unset diff.orderFile }
                & $git rm --quiet -f scripts/o.ps1; & $git commit --quiet -m gone
                $short.Lines | ForEach-Object { Write-Host "    $_" }
                $cannot = 'git could not compare the files read with the working tree, so none is named for an edit not staged; not a failure. git said: *orderfile*'
                $short.Code -eq 0 -and @($short.Lines -like $cannot).Count -eq 1 -and
                    $short.Lines[-1] -ceq 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 100.' -and
                    $longOne.Code -eq 1 -and @($longOne.Lines -like $cannot).Count -eq 1 -and
                    $longOne.Lines[-1] -ceq 'FAILED - comment-line check, as staged: 1 of 1 file(s) read have a comment line over 100.' }
            'under core.autocrlf, a file on disk saved with LF is named with no warning of git''s about its line endings (PR #593''s review, finding D)' = {
                & $file 'scripts/lf.ps1' '# short'; & $git add -A; & $git commit --quiet -m lf
                & $git config core.autocrlf true
                try { [IO.File]::WriteAllText((Join-Path $repo 'scripts/lf.ps1'), "# short`n# more`n"); $got = & $run -All }
                finally { & $git config --unset core.autocrlf }
                & $git rm --quiet -f scripts/lf.ps1; & $git commit --quiet -m gone
                $got.Lines | ForEach-Object { Write-Host "    $_" }
                $got.Code -eq 0 -and -not ($got.Lines -match 'LF will be replaced') -and
                    $got.Lines -ccontains "scripts/lf.ps1: the working tree's copy differs from the staged one read here; stage it to read your edit." }
            '-All names a file deleted on disk as deleted, not as one to stage, and no file whose executable bit alone changed, under core.fileMode (PR #593''s review, finding E)' = {
                & $file 'scripts/gone.ps1' '# short'; & $file 'scripts/x.ps1' '# short'; & $git add -A; & $git commit --quiet -m two
                Remove-Item -LiteralPath (Join-Path $repo 'scripts/gone.ps1')
                & $git config core.fileMode true; & $git update-index --chmod=+x scripts/x.ps1
                try { $got = & $run -All }
                finally { & $git config --unset core.fileMode }
                & $git rm --quiet -f scripts/gone.ps1 scripts/x.ps1; & $git commit --quiet -m gone
                $got.Lines | ForEach-Object { Write-Host "    $_" }
                $got.Code -eq 0 -and @($got.Lines).Count -eq 2 -and
                    $got.Lines[0] -ceq 'scripts/gone.ps1: deleted from the working tree, not from the index; the staged copy was read here.' -and
                    $got.Lines[-1] -ceq 'OK - comment-line check, as staged: 2 file(s) read, no comment line over 100.' }
            '-All names a file added with git add -N as added so, an empty one too, whose copies do not differ, and a file moved on disk, its new name added so, as its old name deleted and its new one added (PR #593''s review, findings L and Q)' = {
                & $file 'scripts/old.ps1' '# short'; & $git add -A; & $git commit --quiet -m old
                & $file 'scripts/intent.ps1' "# $long"; & $git add -N scripts/intent.ps1
                [IO.File]::WriteAllText((Join-Path $repo 'scripts/empty.ps1'), ''); & $git add -N scripts/empty.ps1
                Move-Item -LiteralPath (Join-Path $repo 'scripts/old.ps1') -Destination (Join-Path $repo 'scripts/new.ps1')
                & $git add -N scripts/new.ps1
                $got = & $run -All
                & $git add -A; & $git rm --quiet -f scripts/intent.ps1 scripts/empty.ps1 scripts/new.ps1; & $git commit --quiet -m gone
                $got.Lines | ForEach-Object { Write-Host "    $_" }
                $added = 'added with git add -N, so its staged copy, read here, is empty; stage it to read it.'
                $got.Code -eq 0 -and @($got.Lines).Count -eq 5 -and -not ($got.Lines -match 'differs') -and
                    $got.Lines -ccontains "scripts/intent.ps1: $added" -and $got.Lines -ccontains "scripts/empty.ps1: $added" -and
                    $got.Lines -ccontains "scripts/new.ps1: $added" -and
                    $got.Lines -ccontains 'scripts/old.ps1: deleted from the working tree, not from the index; the staged copy was read here.' -and
                    $got.Lines[-1] -ceq 'OK - comment-line check, as staged: 4 file(s) read, no comment line over 100.' }
            'a file git does not track, which -Path names, is neither read nor named, with -All or without (PR #593''s review, finding H)' = {
                & $file 'scripts/t.ps1' '# short'; & $git add -A; & $git commit --quiet -m t
                & $file 'scripts/new.ps1' "# $long"
                $all = & $run -All; & $git add scripts/t.ps1; $staged = & $run
                Remove-Item -LiteralPath (Join-Path $repo 'scripts/new.ps1'); & $git rm --quiet -f scripts/t.ps1; & $git commit --quiet -m gone
                $all.Code -eq 0 -and -not ($all.Lines -match 'new\.ps1') -and $all.Lines[-1] -match '1 file\(s\) read' -and
                    $staged.Code -eq 0 -and -not ($staged.Lines -match 'new\.ps1') }
            '-All given to the script through pwsh reads every tracked file and names one whose copy differs, exit 0 (PR #593''s review, finding B)' = {
                & $file 'scripts/cli.ps1' '# short'; & $git add -A; & $git commit --quiet -m cli
                & $file 'scripts/cli.ps1' '# short', '# more'
                Push-Location $repo
                try { $said = @(& pwsh -NoProfile -File $PSCommandPath -All 2>&1 | ForEach-Object { "$_" }); $code = $LASTEXITCODE }
                finally { Pop-Location }
                & $git rm --quiet -f scripts/cli.ps1; & $git commit --quiet -m gone
                $said | ForEach-Object { Write-Host "    $_" }
                $code -eq 0 -and
                    $said -ccontains "scripts/cli.ps1: the working tree's copy differs from the staged one read here; stage it to read your edit." -and
                    $said[-1] -ceq 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 100.' }
            'the pwsh runner keeps what git writes to stderr apart, so a run ends on its own summary line (PR #593''s review, finding P)' = {
                & $file 'scripts/t.ps1' '# short'; & $git add -A; & $git commit --quiet -m trace
                $traced = & $tracedCli -All
                & $git rm --quiet -f scripts/t.ps1; & $git commit --quiet -m gone
                # The comparison's own stderr is printed among the lines, by design (finding C);
                # the others' reach stderr, which the summary line must still end after.
                $traced.Code -eq 0 -and
                    $traced.Lines[-1] -ceq 'OK - comment-line check, as staged: 1 file(s) read, no comment line over 100.' -and
                    @($traced.Err -match 'trace').Count -gt 0 }
            'the traced run leaves GIT_TRACE as the session had it: unset stays unset, and 0 stays 0 (PR #593''s review, finding T)' = {
                & $file 'scripts/t.ps1' '# short'; & $git add -A; & $git commit --quiet -m trace
                $had = $env:GIT_TRACE
                try {
                    Remove-Item Env:GIT_TRACE -ErrorAction SilentlyContinue
                    $null = & $tracedCli -All; $unset = $null -eq $env:GIT_TRACE
                    $env:GIT_TRACE = '0'
                    $null = & $tracedCli -All; $kept = $env:GIT_TRACE
                }
                finally { $env:GIT_TRACE = $had }
                & $git rm --quiet -f scripts/t.ps1; & $git commit --quiet -m gone
                $unset -and $kept -ceq '0' }
            '-Path widens the scope to hooks and workflows, read by the # rule, and without it they are not read' = {
                & $file '.githooks/pre-commit' '#!/bin/sh', "# $long", "echo $long"
                & $file '.github/workflows/check.yml' 'jobs:', "        run: pwsh -File $long", "      # $long"
                & $file 'scripts/c.ps1' '# short'; & $git add -A
                $wide = & $run -Path 'scripts/*.ps1', '.githooks/*', '.github/workflows/*.yml'
                $narrow = & $run
                & $git rm --cached --quiet -r -f .githooks .github scripts/c.ps1
                Remove-Item -LiteralPath (Join-Path $repo '.githooks/pre-commit'), (Join-Path $repo '.github/workflows/check.yml'), (Join-Path $repo 'scripts/c.ps1')
                $wide.Code -eq 1 -and $wide.Lines -contains '.githooks/pre-commit: comment lines over 100 characters, line 2.' -and
                    $wide.Lines -contains '.github/workflows/check.yml: comment lines over 100 characters, line 3.' -and
                    $wide.Lines[-1] -eq 'FAILED - comment-line check, as staged: 2 of 3 file(s) read have a comment line over 100.' -and
                    $narrow.Code -eq 0 -and $narrow.Lines[-1] -match '1 file\(s\) read' }
            'a refusal names the rewrap command at the limit for each refused file and no other, and warns that staging again takes unstaged edits' = {
                & $file 'scripts/a.ps1' "# $long"; & $file 'scripts/b.ps1' "# $long"; & $file 'scripts/c.ps1' '# short'; & $git add -A
                $end = & $run
                & $git rm --cached --quiet -f scripts/a.ps1 scripts/b.ps1 scripts/c.ps1
                Remove-Item -LiteralPath (Join-Path $repo 'scripts/a.ps1'), (Join-Path $repo 'scripts/b.ps1'), (Join-Path $repo 'scripts/c.ps1')
                $commands = @($end.Lines | Where-Object { $_ -match 'markdown-rewrap\.ps1' } | ForEach-Object { $_.Trim() })
                $end.Code -eq 1 -and $commands.Count -eq 2 -and
                    $commands -contains "pwsh -NoProfile -File '$rewrap' -Comment -MaxLineLength 100 -Path 'scripts/a.ps1'" -and
                    $commands -contains "pwsh -NoProfile -File '$rewrap' -Comment -MaxLineLength 100 -Path 'scripts/b.ps1'" -and
                    ($end.Lines -join ' ') -match 'stages with it any edit that was not staged' }
            'a refusal''s command, run as printed from the root, rewraps a file whose path holds a space, an apostrophe or a curly one (#378)' = {
                $curly = "scripts/it$([char] 0x2019)s smart.ps1"
                & $file 'scripts/my file.ps1' "# $long"; & $file "scripts/it's.ps1" "# $long"; & $file $curly "# $long"; & $git add -A
                $end = & $run
                $commands = @($end.Lines | Where-Object { $_ -match 'markdown-rewrap\.ps1' } | ForEach-Object { $_.Trim() })
                Push-Location $repo
                try { foreach ($c in $commands) { & pwsh -NoProfile -Command $c 2>&1 | Out-Null } } finally { Pop-Location }
                $wrapped = @('scripts/my file.ps1', "scripts/it's.ps1", $curly | Where-Object {
                        $l = [IO.File]::ReadAllLines((Join-Path $repo $_)); $l.Count -eq 2 -and -not @($l | Where-Object { $_.Length -gt 100 }) })
                & $git rm --cached --quiet -f 'scripts/my file.ps1' "scripts/it's.ps1" $curly
                Remove-Item -LiteralPath (Join-Path $repo 'scripts/my file.ps1'), (Join-Path $repo "scripts/it's.ps1"), (Join-Path $repo $curly)
                $end.Code -eq 1 -and $commands.Count -eq 3 -and $wrapped.Count -eq 3 }
            'a staged deletion is not read, a non-ASCII name is, and -Path handed through pwsh as one comma list reads each, from a folder whose name is not ASCII in a code page that reads git''s UTF-8 wrong (#374)' = {
                & $file 'scripts/gone.ps1' '# short'; & $git add -A; & $git commit --quiet -m gone
                & $git rm --quiet scripts/gone.ps1
                & $file 'scripts/sær ø.ps1' "# $long"; & $file '.githooks/pre-commit' "# $long"; & $git add -A
                Push-Location $repo
                try { $said = @(& pwsh -NoProfile -Command "[Console]::OutputEncoding = [Text.Encoding]::Latin1; & '$PSCommandPath' -Path 'scripts/*.ps1, .githooks/*'; exit `$LASTEXITCODE" 2>&1 | ForEach-Object { "$_" }); $code = $LASTEXITCODE }
                finally { Pop-Location }
                $end = @{ Code = $code; Lines = $said }
                # In-process, in a code page that reads git's UTF-8 wrong, as Windows' can.
                $was = [Console]::OutputEncoding; [Console]::OutputEncoding = [Text.Encoding]::Latin1
                try { $latin = & $run } finally { [Console]::OutputEncoding = $was }
                & $git rm --cached --quiet -f 'scripts/sær ø.ps1' .githooks/pre-commit; & $git commit --quiet -m clean
                Remove-Item -LiteralPath (Join-Path $repo 'scripts/sær ø.ps1'), (Join-Path $repo '.githooks/pre-commit')
                $end.Code -eq 1 -and $end.Lines -contains 'scripts/sær ø.ps1: comment lines over 100 characters, line 1.' -and
                    $end.Lines -contains '.githooks/pre-commit: comment lines over 100 characters, line 1.' -and
                    $end.Lines[-1] -eq 'FAILED - comment-line check, as staged: 2 of 2 file(s) read have a comment line over 100.' -and
                    $latin.Code -eq 1 -and $latin.Lines[0] -eq 'scripts/sær ø.ps1: comment lines over 100 characters, line 1.' }
            '-Limit sets the width: a 103-character line fails at 100 and passes at 110' = {
                & $file 'scripts/d.ps1' "# $long"; & $git add -A
                $at100 = & $run; $at110 = & $run -Limit 110
                & $git rm --cached --quiet -f scripts/d.ps1; Remove-Item -LiteralPath (Join-Path $repo 'scripts/d.ps1')
                $at100.Code -eq 1 -and $at110.Code -eq 0 -and $at110.Lines[-1] -match 'no comment line over 110' }
        }
        $failures = 0; $n = 0
        foreach ($name in $cases.Keys) {
            $n++
            $ok = try { & $judgeCase $cases[$name] }
            catch {
                Write-Host "    threw: $($_.Exception.Message)"
                # What the case left would fail the next one too (PR #691's review, finding I).
                & $git rm -r -f --quiet --ignore-unmatch .; & $git clean -ffdxq; & $git commit --quiet --allow-empty -m emptied
                $false
            }
            if ($name -cin $leakCase, $throwCase) { $ok = -not $ok }
            Write-Host ("self-test {0}/{1}: {2} -- {3}" -f $n, $cases.Count, $name, $(if ($ok) { 'ok' } else { 'FAILED' }))
            if (-not $ok) { $failures++ }
        }
    }
    finally {
        $env:GIT_CONFIG_GLOBAL = $callerGlobal
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Host ''
    if ($failures) { Write-Host "FAILED - self-test: $failures of $($cases.Count) case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $($cases.Count) cases."
    exit 0
}

$end = Invoke-CommentLineCheck -Path $Path -Limit $Limit -All:$All
$end.Lines | ForEach-Object { Write-Host $_ }
exit $end.Code
