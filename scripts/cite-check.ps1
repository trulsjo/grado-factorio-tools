<#
.SYNOPSIS
    Reads the lines a commit range adds to tracked Markdown and fails on each sentence holding one
    that is a statement about a sibling repository with no commit or no ISO date, by the rule
    pr-body-check.ps1 -CiteSiblings holds a pull request's body to. Exit 0 means no sentence that
    holds an added line of a *.md file is such a statement; exit 1 names each that is, by file and
    line, and what it lacks.

.DESCRIPTION
    WHY (grado-factorio-tools#583). pr-body-check.ps1 -CiteSiblings failed a body's statement about
    a sibling with no commit and no date, and nothing held a tracked page to the same rule. On PR
    #577 (2026-12-11) a README sentence about a sibling's CI, with neither, passed the hooks and CI
    at its first head, and only the review panel raised it; the same sentence in the body's edit was
    refused at once. Truls ruled at triage (#583, 2026-12-11): added *.md lines only, failing in CI,
    run by CI alone.

    WHAT RUNS IT. .github/workflows/check.yml's step on a pull request, from the pull request's
    base: origin/<base>...HEAD, so a pull request stacked on another reads its own lines alone.
    check.ps1 and the pre-push hook do not run it, by that ruling; check.ps1 runs its -SelfTest.

    WHAT IT READS AS WHAT. The rule is cite-lib.ps1's Get-SiblingProblem, which pr-body-check.ps1
    loads too: what a statement is, and what a commit and a date are, is pr-body-check.ps1's header,
    A STATEMENT ABOUT A SIBLING CARRIES ITS COMMIT AND ITS DATE. Each *.md file the range adds or
    changes lines in is read whole, as it is at the range's end, so a paragraph, a list item or a
    fence is read as it stands; a sentence is reported only where one of the lines it spans is one
    the range adds. A line is what git counts as one, ended by LF: a bare CR inside it cuts no line
    (finding Y). So a sentence already on the base, with no line added, never fails, though it lacks
    both; and an old sentence in a paragraph whose other line is added is not reported. The other
    way, a sentence on the base fails once any line it spans is added, as by a rewrap or a corrected
    word, though the range did not write it: at main's 017d115 (2026-12-13), Get-SiblingProblem
    finds 481 such sentences in 27 of the 36 tracked *.md files, 89 in docs/extraction-plan.md and
    52 in README.md (PR #592's review, finding H).

    WHAT FAILS WITH NOTHING READ. An end of -Range git cannot resolve, as an origin/main never
    fetched, or any end where the run is outside a repository: exit 1, naming the first end and
    saying to fetch it or run where it is. A -Range without two ends, as ...HEAD, HEAD... or HEAD:
    throws, exit 1, saying so. A git diff or git show that fails once both ends are resolved:
    throws, exit 1, naming what it could not read. A hunk git lists before any file header read as
    +++ b/<name>: throws, exit 1, quoting it. A *.md file the range adds lines to whose text at its
    end holds a NUL byte, as ASCII text saved as UTF-16 does: exit 1, naming it, its lines unread. A
    UTF-16 file with no NUL holds no ASCII, so names no sibling in UTF-16 (finding AA), but it is
    read as UTF-8 as any other file, and two of its bytes can read as ASCII: a sibling's name found
    so is a match by chance, a failure the file's text does not make (finding AC). git diffs each
    file as text, so attributes such as *.md -diff or binary list its hunks all the same. A range
    that adds no line to a *.md file, as one that only deletes one, passes, and says it read none:
    that run had nothing to check.

    WHAT IT CANNOT SEE. A *.ps1 file's help block or comments, or any file but *.md (the ruling). A
    line that was moved and not changed is read as added. A sentence whose only added line is a
    blank one, or a fence's, which is no line of it. Markdown's structure but a fence: front matter,
    an HTML comment, a table row, a link's URL and a reference definition are each read as prose, so
    a sibling's name in any of them is a statement (finding H). What pr-body-check.ps1's WHAT IT
    CANNOT SEE names of statements about a sibling: whether the commit and the date are the
    sibling's, or true.

.PARAMETER Range
    Read the lines a commit range adds: -Range origin/main...HEAD. Three dots over a branch: two
    would compare the two tips, and judge a branch behind `main` on what `main` changed since.

.PARAMETER SelfTest
    Run the cases that hold the check to what this header says, naming each as it runs. Needs git,
    for a scratch repository in a temp directory, whose git reads an empty global config of its own.

.EXAMPLE
    pwsh -File scripts/cite-check.ps1 -Range origin/main...HEAD
#>

#Requires -Version 7
[CmdletBinding(DefaultParameterSetName = 'Range')]
param(
    [Parameter(ParameterSetName = 'Range', Mandatory)] [string] $Range,
    [Parameter(ParameterSetName = 'SelfTest', Mandatory)] [switch] $SelfTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

# The rule, pr-body-check.ps1's -CiteSiblings, read from its one home (#583).
. "$PSScriptRoot/cite-lib.ps1"

function Find-AddedProblem {
    <#  Each problem Get-SiblingProblem finds in $Text, a file's lines, whose sentence spans a line
        in $Added, as @{ Line; Missing; Sentence }: the first such line it spans.  #>
    param(
        [Parameter(Mandatory)] [AllowEmptyString()] [string] $Text,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [int[]] $Added
    )
    foreach ($p in Get-SiblingProblem -Text $Text) {
        $hit = @($p.Lines | Where-Object { $_ -in $Added })
        if ($hit) { @{ Line = $hit[0]; Missing = $p.Missing; Sentence = $p.Sentence } }
    }
}

function Get-GitText {
    <#  As @{ Text; Code }: git's standard output with $Arguments, whole, as UTF-8, and its exit
        code. Read raw: PowerShell splits a native command's output at a bare CR as well as at LF,
        where git counts a line by LF alone (PR #592's review, finding Y). The bytes are decoded as
        UTF-8 with no byte order mark read, as a reader would decode a UTF-16 file by its mark, and
        its NUL bytes would no longer fail it (finding X).  #>
    param([Parameter(Mandatory)] [string[]] $Arguments)
    $start = [Diagnostics.ProcessStartInfo]::new('git')
    foreach ($a in $Arguments) { $start.ArgumentList.Add($a) }
    $start.WorkingDirectory = (Get-Location).ProviderPath
    $start.RedirectStandardOutput = $true
    $start.UseShellExecute = $false
    $process = [Diagnostics.Process]::Start($start)
    $bytes = [IO.MemoryStream]::new()
    $process.StandardOutput.BaseStream.CopyTo($bytes)
    $process.WaitForExit()
    @{ Text = [Text.UTF8Encoding]::new($false).GetString($bytes.ToArray()); Code = $process.ExitCode }
}

if ($SelfTest) {
    # A case passes on one output, $true (#419). Any other output fails it, saying why: [bool] of
    # two values or more is true whatever they are, so a case that leaked a line passed on a false
    # verdict.
    $judgeCase = {
        param([scriptblock] $CaseBlock)
        $caseOutput = @(& $CaseBlock)
        if ($caseOutput.Count -ne 1) { Write-Host "    gave $($caseOutput.Count) values, not one [bool]"; return $false }
        if ($caseOutput[0] -isnot [bool]) { Write-Host "    gave $($null -eq $caseOutput[0] ? '$null' : $caseOutput[0].GetType().Name), not a [bool]"; return $false }
        $caseOutput[0]
    }
    # A case that leaks a value, judged by the loop's own line, which must fail it: so a loop put
    # back to [bool] of the whole output fails the run (#419).
    $leakCase = 'the loop fails a case giving $null and then $false (#419); ok here means it was failed'
    $temp = Join-Path ([IO.Path]::GetTempPath()) "cite-check-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    New-Item -ItemType Directory -Path $temp -Force | Out-Null
    # The scratch repository's git, and each process it starts, reads an empty global config of
    # its own: a global core.hooksPath would run the machine's own hooks on each commit (#544).
    $callerGlobal = $env:GIT_CONFIG_GLOBAL
    $env:GIT_CONFIG_GLOBAL = Join-Path $temp 'global.gitconfig'
    New-Item -ItemType File -Path $env:GIT_CONFIG_GLOBAL | Out-Null
    $repo = Join-Path $temp 'repo'
    $git = { git -C $repo -c user.name=selftest -c user.email=selftest@example.invalid -c core.autocrlf=false -c commit.gpgsign=false @args | Out-Null; if ($LASTEXITCODE -ne 0) { throw "git $args failed; the self-test needs git." } }
    # Writes each file, path to lines, commits them, and gives the commit's hash.
    $commit = {
        param([hashtable] $Files)
        foreach ($f in $Files.Keys) { Set-Content -LiteralPath (Join-Path $repo $f) -Value $Files[$f] }
        & $git add -A; & $git commit --quiet --allow-empty -m x
        (git -C $repo rev-parse HEAD).Trim()
    }
    $run = { param([string] $range, [string] $where = $repo) Push-Location $where; try { $text = (& pwsh -NoProfile -File $PSCommandPath -Range $range 2>&1 | Out-String) } finally { Pop-Location }; @{ Code = $LASTEXITCODE; Text = $text } }
    $bare = 'The modpack runs this check too.'
    $cited = 'The modpack runs this check too, at 3e86514, read 2026-12-11.'
    try {
        New-Item -ItemType Directory -Path $repo | Out-Null
        & $git init --quiet
        $base = & $commit @{ 'README.md' = '# Readme', '', 'An old line.', '', $bare, 'Its second line.' }
        $cases = @(
            @{ Name = $leakCase; Test = { $null; $false } }
            @{ Name = 'a case passes on one $true; two values, a string or none fail it, and say so (#419)'; Test = {
                (& $judgeCase { $true }) -eq $true -and (& $judgeCase { $false }) -eq $false -and
                    "$(& $judgeCase { $null; $true } 6>&1)" -ceq '    gave 2 values, not one [bool] False' -and
                    "$(& $judgeCase { 'x' } 6>&1)" -ceq '    gave String, not a [bool] False' -and "$(& $judgeCase { } 6>&1)" -ceq '    gave 0 values, not one [bool] False' } }
            @{ Name = 'an added *.md line naming a sibling with no commit and no date fails, naming the file, the line and what it lacks'; Test = {
                & $git checkout --quiet -B added $base
                $null = & $commit @{ 'docs.md' = 'Intro.', '', 'A new paragraph.', $bare }
                $r = & $run "$base...HEAD"
                Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ')
                $r.Code -eq 1 -and $r.Text -match '(?m)^docs\.md:4: says "The modpack runs this check too\.", a statement about a sibling with no commit and no ISO date\.' -and
                    $r.Text -match 'FAILED - cite-check: 1 statement\(s\) about a sibling' } }
            @{ Name = 'the same sentence with a commit and an ISO date passes'; Test = {
                & $git checkout --quiet -B cited $base
                $null = & $commit @{ 'docs.md' = 'Intro.', '', $cited }
                $r = & $run "$base...HEAD"
                if ($r.Code -ne 0) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 0 -and $r.Text -match 'OK - cite-check: 1 Markdown file\(s\) read' } }
            @{ Name = 'a sentence already on the base passes though it lacks both: a line added elsewhere in its file, and one added to its paragraph past it'; Test = {
                & $git checkout --quiet -B old $base
                $null = & $commit @{ 'README.md' = '# Readme', '', 'An old line, changed.', '', $bare, 'Its second line. A new sentence here.' }
                $r = & $run "$base...HEAD"
                if ($r.Code -ne 0) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 0 } }
            @{ Name = 'a sentence on the base whose line the range changes is read, and fails'; Test = {
                & $git checkout --quiet -B touched $base
                $null = & $commit @{ 'README.md' = '# Readme', '', 'An old line.', '', 'The modpack runs this check, too.', 'Its second line.' }
                $r = & $run "$base...HEAD"
                if ($r.Code -ne 1) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 1 -and $r.Text -match '(?m)^README\.md:5: ' } }
            @{ Name = 'a *.ps1 file''s added lines are not read'; Test = {
                & $git checkout --quiet -B script $base
                $null = & $commit @{ 'tool.ps1' = '<#', '.SYNOPSIS', "    $bare", '#>' }
                $r = & $run "$base...HEAD"
                if ($r.Code -ne 0) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 0 -and $r.Text -match 'OK - cite-check: .* adds no line to a Markdown file, so none was read' } }
            @{ Name = 'a range that deletes a *.md file holding a statement passes, and reads none (PR #592''s review, finding S)'; Test = {
                & $git checkout --quiet -B deleted $base
                & $git rm --quiet README.md
                & $git commit --quiet -m x
                $r = & $run "$base...HEAD"
                if ($r.Code -ne 0) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 0 -and $r.Text -match 'OK - cite-check: .* adds no line to a Markdown file, so none was read' } }
            @{ Name = 'an end of the range not there fails, naming it'; Test = {
                $r = & $run 'not-there...HEAD'
                if ($r.Code -ne 1) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 1 -and $r.Text -match 'FAILED - cite-check: not-there is not there, so no line of not-there\.\.\.HEAD was read' } }
            @{ Name = 'a -Range without two ends, ...HEAD, ..HEAD, HEAD... or HEAD, throws; two ends of two dots are read (PR #592''s review, finding A)'; Test = {
                $one = foreach ($range in '...HEAD', 'HEAD...', 'HEAD', '..HEAD') { & $run $range }
                $two = & $run "$base..$base"
                $wrong = @($one | Where-Object { $_.Code -ne 1 -or $_.Text -notmatch '-Range needs both ends' })
                foreach ($w in $wrong) { Write-Host ($w.Text.TrimEnd() -replace '(?m)^', '    ') }
                $wrong.Count -eq 0 -and $two.Code -eq 0 -and $two.Text -match 'adds no line' } }
            @{ Name = 'an added line that begins "++ b/" is a line, not a file header, and the sentence after it fails (PR #592''s review, finding C)'; Test = {
                & $git checkout --quiet -B header $base
                # LF, as the diff is read raw: a CRLF line reaches the parser as `+++ b/docs.md`
                # and a CR, another file's name, and the case would hold no guard (finding AB).
                [IO.File]::WriteAllText((Join-Path $repo 'docs.md'), "Intro.`n++ b/docs.md`n`n$bare`n")
                $null = & $commit @{}
                $r = & $run "$base...HEAD"
                if ($r.Code -ne 1) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 1 -and $r.Text -match '(?m)^docs\.md:4: ' } }
            @{ Name = 'a repository whose config sets diff.noprefix is read as any other (PR #592''s review, finding C)'; Test = {
                & $git checkout --quiet -B noprefix $base
                $null = & $commit @{ 'docs.md' = 'Intro.', $bare }
                & $git config diff.noprefix true
                try { $r = & $run "$base...HEAD" } finally { & $git config --unset diff.noprefix }
                if ($r.Code -ne 1) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 1 -and $r.Text -match '(?m)^docs\.md:2: ' } }
            @{ Name = 'a repository whose config sets color.ui=always is read as any other (PR #592''s review, finding Q)'; Test = {
                & $git checkout --quiet -B colour $base
                $null = & $commit @{ 'docs.md' = 'Intro.', $bare }
                & $git config color.ui always
                try { $r = & $run "$base...HEAD" } finally { & $git config --unset color.ui }
                if ($r.Code -ne 1) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 1 -and $r.Text -match '(?m)^docs\.md:2: ' } }
            @{ Name = 'a repository whose config sets diff.dstPrefix is read as any other (PR #592''s review, finding Q)'; Test = {
                & $git checkout --quiet -B dstprefix $base
                $null = & $commit @{ 'docs.md' = 'Intro.', $bare }
                & $git config diff.dstPrefix x/
                try { $r = & $run "$base...HEAD" } finally { & $git config --unset diff.dstPrefix }
                if ($r.Code -ne 1) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 1 -and $r.Text -match '(?m)^docs\.md:2: ' } }
            # On git 2.56.1 a diff with no prefix flag gives `+++ b/` under each setting, so no
            # revert of the code turns this red there: it holds a later git that changes that.
            @{ Name = 'a repository whose config sets diff.mnemonicPrefix, or diff.srcPrefix, is read as any other; a guard only, which no revert turns red on git 2.56.1 (PR #592''s review, findings R and V)'; Test = {
                & $git checkout --quiet -B otherprefix $base
                $null = & $commit @{ 'docs.md' = 'Intro.', $bare }
                $wrong = @(foreach ($setting in @('diff.mnemonicPrefix', 'true'), @('diff.srcPrefix', 's/')) {
                    & $git config $setting[0] $setting[1]
                    try { $r = & $run "$base...HEAD" } finally { & $git config --unset $setting[0] }
                    if ($r.Code -ne 1 -or $r.Text -notmatch '(?m)^docs\.md:2: ') { Write-Host "    under $($setting -join '='):"; Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    '); $setting[0] }
                })
                $wrong.Count -eq 0 } }
            @{ Name = 'a repository whose config sets diff.external to a tool that prints nothing is read as any other (PR #592''s review, finding W)'; Test = {
                & $git checkout --quiet -B external $base
                $null = & $commit @{ 'docs.md' = 'Intro.', $bare }
                & $git config diff.external true
                try { $r = & $run "$base...HEAD" } finally { & $git config --unset diff.external }
                if ($r.Code -ne 1) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 1 -and $r.Text -match '(?m)^docs\.md:2: ' } }
            @{ Name = 'a repository whose *.md files have a diff driver with a textconv that prints nothing is read as any other (PR #592''s review, finding W)'; Test = {
                & $git checkout --quiet -B textconv $base
                $null = & $commit @{ 'docs.md' = 'Intro.', $bare }
                $attributes = Join-Path $temp 'attributes'
                Set-Content -LiteralPath $attributes -Value '*.md diff=blank'
                & $git config core.attributesFile $attributes
                & $git config diff.blank.textconv true
                try { $r = & $run "$base...HEAD" } finally { & $git config --unset core.attributesFile; & $git config --unset diff.blank.textconv }
                if ($r.Code -ne 1) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 1 -and $r.Text -match '(?m)^docs\.md:2: ' } }
            @{ Name = 'a range that adds *.md -diff, or *.md binary, to .gitattributes beside a statement, and a config driver with binary=true, are each read as any other (PR #592''s review, finding X)'; Test = {
                $wrong = @(foreach ($attribute in '*.md -diff', '*.md binary') {
                    & $git checkout --quiet -B attributes $base
                    $null = & $commit @{ '.gitattributes' = $attribute; 'docs.md' = 'Intro.', $bare }
                    $r = & $run "$base...HEAD"
                    if ($r.Code -ne 1 -or $r.Text -notmatch '(?m)^docs\.md:2: ') { Write-Host "    under $($attribute):"; Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    '); $attribute }
                })
                # A driver git diffs as binary, whose textconv --no-textconv turns off (Codex 15).
                & $git checkout --quiet -B attributes $base
                $null = & $commit @{ 'docs.md' = 'Intro.', $bare }
                $attributes = Join-Path $temp 'attributes'
                Set-Content -LiteralPath $attributes -Value '*.md diff=plain'
                & $git config core.attributesFile $attributes; & $git config diff.plain.binary true; & $git config diff.plain.textconv cat
                try { $r = & $run "$base...HEAD" } finally { & $git config --unset core.attributesFile; & $git config --remove-section diff.plain }
                if ($r.Code -ne 1 -or $r.Text -notmatch '(?m)^docs\.md:2: ') { Write-Host '    under diff.plain.binary=true:'; Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    '); $wrong += 'binary driver' }
                $wrong.Count -eq 0 } }
            @{ Name = 'a *.md file holding a NUL byte, and one saved as UTF-16, each fail by name, unread, the statement each holds neither reported nor counted (PR #592''s review, findings X and Z)'; Test = {
                $wrong = @(foreach ($encoding in 'NUL', 'UTF-16') {
                    & $git checkout --quiet -B encoded $base
                    $path = Join-Path $repo 'docs.md'
                    if ($encoding -eq 'NUL') { [IO.File]::WriteAllText($path, "Intro.`0`n$bare`n") } else { [IO.File]::WriteAllText($path, "Intro.`n$bare`n", [Text.Encoding]::Unicode) }
                    $null = & $commit @{}
                    $r = & $run "$base...HEAD"
                    # Unread: the statement it holds is neither reported nor counted (finding Z).
                    if ($r.Code -ne 1 -or $r.Text -notmatch '(?m)^docs\.md: holds a NUL byte' -or $r.Text -notmatch 'FAILED - cite-check: 1 of the 1 Markdown file.*; 0 statement\(s\) about a sibling in the others' -or $r.Text -match '(?m)^docs\.md:\d+: ') { Write-Host "    as $($encoding):"; Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    '); $encoding }
                })
                $wrong.Count -eq 0 } }
            @{ Name = 'a bare CR in an added line cuts no line: one before a header-like text, and one before the statement''s paragraph, each fail on git''s line (PR #592''s review, finding Y)'; Test = {
                $wrong = @(foreach ($first in "Intro.`rdiff --git bogus`r+++ b/docs.md", "Intro.`rMore.") {
                    & $git checkout --quiet -B carriage $base
                    [IO.File]::WriteAllText((Join-Path $repo 'docs.md'), "$first`n`n$bare`n")
                    $null = & $commit @{ 'other.md' = 'Fine.' }
                    $r = & $run "$base...HEAD"
                    if ($r.Code -ne 1 -or $r.Text -notmatch '(?m)^docs\.md:3: ') { Write-Host "    after $($first -replace "`r", '<CR>'):"; Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    '); $first }
                })
                $wrong.Count -eq 0 } }
            @{ Name = 'run from a subdirectory, the Markdown files of the whole tree are read (PR #592''s review, finding D)'; Test = {
                & $git checkout --quiet -B below $base
                New-Item -ItemType Directory -Path (Join-Path $repo 'sub') -Force | Out-Null
                $null = & $commit @{ 'docs.md' = 'Intro.', $bare; 'sub/note.md' = 'A note.' }
                $r = & $run "$base...HEAD" (Join-Path $repo 'sub')
                if ($r.Code -ne 1) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 1 -and $r.Text -match '(?m)^docs\.md:2: ' -and $r.Text -match '2 Markdown file\(s\)' } }
            @{ Name = 'a sentence on the base wrapped over two lines, only its second line changed, fails on that line (PR #592''s review, finding E)'; Test = {
                & $git checkout --quiet -B wrapped $base
                $null = & $commit @{ 'wrap.md' = 'Intro.', '', 'The modpack runs', 'this check too.' }
                $wrapBase = (git -C $repo rev-parse HEAD).Trim()
                $null = & $commit @{ 'wrap.md' = 'Intro.', '', 'The modpack runs', 'this check, too.' }
                $r = & $run "$wrapBase...HEAD"
                if ($r.Code -ne 1) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 1 -and $r.Text -match '(?m)^wrap\.md:4: ' } }
            @{ Name = 'a sentence wrapped over two lines, only its first line changed, passes on the cite its unchanged second line holds (PR #592''s review, finding E)'; Test = {
                & $git checkout --quiet -B wrappedcited $base
                $null = & $commit @{ 'wrap.md' = 'Intro.', '', 'The modpack runs this check', 'too, at 3e86514, read 2026-12-11.' }
                $wrapBase = (git -C $repo rev-parse HEAD).Trim()
                $null = & $commit @{ 'wrap.md' = 'Intro.', '', 'The modpack runs the check', 'too, at 3e86514, read 2026-12-11.' }
                $r = & $run "$wrapBase...HEAD"
                if ($r.Code -ne 0) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 0 -and $r.Text -match 'OK - cite-check: 1 Markdown file\(s\) read' } }
            @{ Name = 'a sentence on the base wrapped over two lines, only its first line changed, fails on that line (PR #592''s review, finding L)'; Test = {
                & $git checkout --quiet -B wrappedfirst $base
                $null = & $commit @{ 'wrap.md' = 'Intro.', '', 'The modpack runs', 'this check too.' }
                $wrapBase = (git -C $repo rev-parse HEAD).Trim()
                $null = & $commit @{ 'wrap.md' = 'Intro.', '', 'The modpack runs all', 'this check too.' }
                $r = & $run "$wrapBase...HEAD"
                if ($r.Code -ne 1) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 1 -and $r.Text -match '(?m)^wrap\.md:3: ' } }
            @{ Name = 'a file whose name holds a space, and one whose name holds a non-ASCII letter, are read and named as they are (PR #592''s review, finding F)'; Test = {
                & $git checkout --quiet -B names $base
                $null = & $commit @{ 'my notes.md' = $bare; "bl$([char] 0xE5).md" = $bare }
                $r = & $run "$base...HEAD"
                if ($r.Code -ne 1) { Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ') }
                $r.Code -eq 1 -and $r.Text -match '(?m)^my notes\.md:1: ' -and $r.Text -match "(?m)^bl$([char] 0xE5)\.md:1: " } }
        )
        $failures = 0
        $n = 0
        foreach ($c in $cases) {
            $n++
            $ok = try { & $judgeCase $c.Test } catch { Write-Host "    threw: $($_.Exception.Message)"; $false }
            if ($c.Name -ceq $leakCase) { $ok = -not $ok }
            Write-Host ("self-test {0}/{1}: {2} -- {3}" -f $n, $cases.Count, $c.Name, $(if ($ok) { 'ok' } else { 'FAILED' }))
            if (-not $ok) { $failures++ }
        }
    }
    finally {
        $env:GIT_CONFIG_GLOBAL = $callerGlobal
        Remove-Item -LiteralPath $temp -Recurse -Force
    }
    Write-Host ''
    if ($failures) { Write-Host "FAILED - self-test: $failures of $($cases.Count) case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $($cases.Count) cases."
    exit 0
}

$ends = @($Range -split '(?<!\.)\.{2,3}(?!\.)')
if ($ends.Count -ne 2 -or -not $ends[0] -or -not $ends[1]) { throw '-Range needs both ends, as origin/main...HEAD: the files are read at its end.' }
$revision = $ends[1]
# Both ends there before a line is read: a range git cannot resolve is no range read.
foreach ($end in $ends) {
    git rev-parse --verify --quiet "$end^{commit}" *> $null
    if ($LASTEXITCODE -ne 0) { Write-Host "FAILED - cite-check: $end is not there, so no line of $Range was read. Fetch it, or run where it is."; exit 1 }
}

# The added lines of each Markdown file, from the range's diff with no context.
$added = [ordered] @{}
$file = $null
$inHunk = $false
# The prefixes given and colour off, as a user's diff.noprefix or diff.dstPrefix renames b/ and
# color.ui=always wraps each line in escapes (PR #592's review, finding Q). No external diff and
# no textconv, as a user's diff.external or a driver's textconv replaces the lines git lists
# (finding W). As text, as a tracked `*.md -diff` or a NUL byte makes git list no hunk (finding X).
# Read raw and split at LF alone, as git counts lines, so a CR inside an added line cuts no line
# (finding Y).
$diff = Get-GitText @('-c', 'core.quotepath=off', 'diff', '--no-color', '--no-ext-diff', '--no-textconv', '--text', '--src-prefix=a/', '--dst-prefix=b/', '--unified=0', '--diff-filter=ACMR', $Range, '--', ':(top)*.md')
if ($diff.Code -ne 0) { throw "git could not list the lines $Range adds. Run it inside the repository." }
foreach ($d in $diff.Text.Split("`n")) {
    # A header only before a file's first hunk: an added line that begins `++ b/` reaches here as
    # `+++ b/` (PR #592's review, finding C). git ends the name with a tab where it holds a space.
    if ($d.StartsWith('diff --git ')) { $file = $null; $inHunk = $false }
    elseif (-not $inHunk -and $d -match '^\+\+\+ b/(.+?)\t?$') { $file = $Matches[1]; $added[$file] = [System.Collections.Generic.List[int]]::new() }
    elseif ($d -match '^@@ -\S+ \+(\d+)(?:,(\d+))? @@') {
        $inHunk = $true
        if ($null -eq $file) { throw "git listed a hunk of $Range under no file header read as +++ b/<name>, so its lines could not be placed: $d" }
        $count = if ($Matches[2]) { [int] $Matches[2] } else { 1 }
        for ($k = 0; $k -lt $count; $k++) { $added[$file].Add([int] $Matches[1] + $k) }
    }
}

$read = @($added.Keys | Where-Object { $added[$_].Count })
if (-not $read) { Write-Host "OK - cite-check: $Range adds no line to a Markdown file, so none was read."; exit 0 }
$found = 0
$unread = 0
foreach ($f in $read) {
    # Raw too, so the sentence's line numbers are git's past a CR inside a line (finding Y).
    $shown = Get-GitText @('show', "${revision}:$f")
    if ($shown.Code -ne 0) { throw "git could not read ${revision}:$f." }
    $text = $shown.Text
    # The test is for a NUL byte. ASCII text saved as UTF-16 holds one in every other byte, and read
    # as UTF-8 no sentence in it is found; a sibling's name is ASCII, so no UTF-16 file can name one
    # without a NUL. So a NUL byte fails the file, unread (PR #592's review, findings X and AA). One
    # with no NUL is read on as UTF-8, where a sibling's name may be met by chance (finding AC).
    if ($text.Contains([char] 0)) {
        Write-Host "${f}: holds a NUL byte, as ASCII text saved as UTF-16 or a binary file does, so its lines were not read as text. Save it as UTF-8."
        $unread++
        continue
    }
    foreach ($p in Find-AddedProblem -Text $text -Added $added[$f]) {
        Write-Host "${f}:$($p.Line): says `"$($p.Sentence)`", a statement about a sibling with no $($p.Missing -replace '^an? ' -replace ' and an? ', ' and no '). Give it the commit and the date it was read at."
        $found++
    }
}
Write-Host ''
if ($unread) { Write-Host "FAILED - cite-check: $unread of the $($read.Count) Markdown file(s) $Range adds lines to hold a NUL byte, so were not read as text; $found statement(s) about a sibling in the others lack a commit or an ISO date."; exit 1 }
if ($found) { Write-Host "FAILED - cite-check: $found statement(s) about a sibling, in the lines $Range adds to $($read.Count) Markdown file(s), lack a commit or an ISO date."; exit 1 }
Write-Host "OK - cite-check: $($read.Count) Markdown file(s) read; no sentence holding a line $Range adds is a statement about a sibling that lacks a commit or an ISO date."
exit 0
