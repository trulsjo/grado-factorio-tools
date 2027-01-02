<#
.SYNOPSIS
    Lists each line of each consumer beside this repository that names a changed script, or where
    the path of the tools' scripts/ ends, as a Markdown list for a pull request's Blast Radius. Exit
    0 means every consumer was fetched and read, whatever was found; exit 1 names each that was not,
    or says why none was read.

.DESCRIPTION
    WHY (grado-factorio-tools#503). docs/agents/issue-tracker.md, Blast Radius, asks a pull request
    body to name each place a consumer uses a changed script, found by two greps, each with its
    commit and date. Each session wrote the list by hand, and PR #223, PR #250 and PR #499 each
    missed hits that a review then found.

    WHICH SCRIPTS. Those named, by their path under scripts/, with or without that folder in front;
    each must be tracked there at HEAD, or at origin/main, as one the branch deletes. With -Base,
    also each file under scripts/ that HEAD changes, adds or deletes since it left <ref>, a renamed
    one by both its names. An edit not committed is not seen.

    WHICH REPOSITORY, AND WHICH origin/main (#655). The one this script sits in, and each consumer's
    own clone, whatever GIT_DIR or another of git's repository variables says:
    git-environment-lib.ps1 clears them for the run and puts them back after it. The lookup at
    origin/main reads the remote-tracking branch, never a tag of that name.

    WHICH CONSUMERS. Each folder straight under -Siblings that holds a .git, as a clone or a linked
    worktree does, and whose .gitmodules holds a submodule at vendor/grado-factorio-tools, as that
    checkout holds the file. No consumer is named here, and any other folder is skipped, so one that
    is not cloned there, or is on a commit without the submodule, is not read, and no line says so:
    the last line counts those read.

    WHAT IT READS. In each, not in its submodules, `git fetch --porcelain origin refs/heads/main`,
    then at the commit it prints for main, documents included, not at what its checkout holds, nor
    at FETCH_HEAD, which another fetch in that checkout may have replaced (#697). The option needs
    git 2.41 (its release notes); an older git, not run, would fail the fetch:
    - each line holding vendor/grado-factorio-tools/scripts/<script>;
    - each line that ends in vendor/grado-factorio-tools/scripts, with at most a slash, a quote and
      a closing parenthesis after it, as a path held to name a script apart from it does.

    WHAT IT PRINTS. A list item for each such line: the consumer's repository, from its origin's
    address, the commit, the date it was read, the commit of this repository it pins, the line as
    <path>:<line>, and what is there. A consumer with neither has one item saying so. Each item
    passes pr-body-check.ps1 -CiteSiblings, unless its pin is a commit here that is not on
    origin/main, which that check refuses. A line that is both kinds has an item for each. The pin
    is the submodule's commit in the tree of the commit read (#520), or "with no pin" where that
    tree holds no submodule at vendor/grado-factorio-tools: a plain folder or a file there is not
    one. What each hit means, and whether the change breaks it, is not said: that is the session's.

    WHAT FAILS, exit 1. No script given and none changed since -Base; a named one that is not there;
    a -Base git cannot compare; a -Siblings that is no folder, or holds no consumer. Nothing is read
    then. A folder whose .gitmodules git cannot read, or a consumer that git does not take for a
    checkout, as one with a broken .git, or whose fetch fails, as one whose origin has no branch
    main, or whose fetch prints no commit for main, or whose pin or lines git cannot read, is named,
    and the others are still read and listed.

    WHAT IT CANNOT SEE. A script run through the second kind of line, which names none: each such
    line is read by hand for the scripts it reaches. A script named by a variable after the path, as
    vendor/grado-factorio-tools/scripts/$hook.ps1 in a loop, or a tools path followed on its line by
    anything more, as `scripts; y`: `git grep vendor/grado-factorio-tools/scripts` there lists both.
    A tools path built in more than one step, as 'vendor/grado-factorio-tools' and then 'scripts',
    or written with backslashes. A script here that loads a changed one, which a consumer may run:
    name it too. A tag that has the name -Base is given, as origin/main typed there, which git reads
    before the branch: give refs/remotes/origin/main. With no such branch, a tag spelled
    refs/remotes/origin/main, which git reads in its place, for that -Base and for a script named
    without -Base. A binary file's lines. Whether a consumer's pin holds the script at all.

.PARAMETER Script
    The changed scripts, comma-separated, each by its path under scripts/.

.PARAMETER Base
    A ref of this repository: also list each script changed since HEAD left it. Handed to git as
    typed, so a remote-tracking branch is given by its full name, as refs/remotes/origin/main.

.PARAMETER Siblings
    The folder that holds the consumers' clones. The folder this repository is in unless given.

.PARAMETER SelfTest
    Run the cases that hold the script to what this header says, on fixture consumers in a temp
    directory whose origins are local, naming each as it runs. Needs git, and no network.

.EXAMPLE
    pwsh -File scripts/blast-radius.ps1 -Base refs/remotes/origin/main

.EXAMPLE
    pwsh -File scripts/blast-radius.ps1 markdown-check.ps1,markdown-lib.ps1 -Siblings C:/src/mods
#>

#Requires -Version 7
[CmdletBinding()]
param(
    [Parameter(Position = 0)] [string[]] $Script = @(),
    [string] $Base = '',
    [string] $Siblings = (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent),
    [switch] $SelfTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
# git's paths are UTF-8; read in the console's code page, a non-ASCII one would be mangled.
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

. "$PSScriptRoot/git-environment-lib.ps1"

$SUBMODULE = 'vendor/grado-factorio-tools'

# git with $Arguments in $Folder: @{ Code; Out; Err }, what it printed, and what it wrote to stderr
# as one line.
function Read-Git {
    param([Parameter(Mandatory)] [string] $Folder, [Parameter(Mandatory)] [string[]] $Arguments)
    $said = @(git -C $Folder @Arguments 2>&1)
    $code = $LASTEXITCODE
    @{
        Code = $code
        Out = @($said | Where-Object { $_ -isnot [Management.Automation.ErrorRecord] } | ForEach-Object { "$_" })
        Err = (@($said | Where-Object { $_ -is [Management.Automation.ErrorRecord] } | ForEach-Object { "$_".Trim() }) -join ' ').Trim()
    }
}

# The paths under scripts/ of the changed scripts: $Named, each checked to be there, and with $Base
# those HEAD changes since it left it. Throws where one is not there, or where there is none.
function Get-ChangedScript {
    param([Parameter(Mandatory)] [string] $Repo, [AllowEmptyCollection()] [string[]] $Named, [string] $Base)
    $names = [System.Collections.Generic.List[string]]::new()
    foreach ($n in $Named) {
        $name = $n.Replace('\', '/') -replace '^(\./)?(scripts/)?'
        $there = foreach ($ref in 'HEAD', 'refs/remotes/origin/main') { if ((Read-Git $Repo @('cat-file', '-t', "${ref}:scripts/$name")).Out -contains 'blob') { $ref } }
        if (-not $there) { throw "scripts/$name is tracked neither at HEAD nor at origin/main" }
        $names.Add($name)
    }
    if ($Base) {
        $diff = Read-Git $Repo @('-c', 'core.quotePath=false', 'diff', '--name-only', '--no-renames', '--no-relative', "$Base...HEAD", '--', 'scripts')
        if ($diff.Code) { throw "git could not compare HEAD with ${Base}: $($diff.Err)" }
        foreach ($path in $diff.Out) { $names.Add($path -replace '^scripts/') }
        if (-not $names.Count) { throw "HEAD changes no file under scripts/ since $Base" }
    }
    if (-not $names.Count) { throw 'no script was given; name the changed ones, or give -Base <ref>' }
    @($names | Select-Object -Unique)
}

# The path of each submodule $Folder's .gitmodules holds, as Read-Git gives it.
function Read-Submodule {
    param([Parameter(Mandatory)] [string] $Folder)
    Read-Git $Folder @('config', '-f', '.gitmodules', '--get-regexp', '^submodule\..*\.path$')
}

# The folders straight under $Siblings that hold a consumer's clone, or a clone that git cannot
# read, or whose .gitmodules it cannot, which Get-ConsumerItem then says. Throws where there is
# none.
function Get-Consumer {
    param([Parameter(Mandatory)] [string] $Siblings)
    if (-not (Test-Path -LiteralPath $Siblings -PathType Container)) { throw "-Siblings $Siblings is no folder" }
    $found = @(Get-ChildItem -LiteralPath $Siblings -Directory | Where-Object {
            # A bare repository holds no .git, and a linked worktree a file of that name.
            (Test-Path -LiteralPath (Join-Path $_.FullName '.git')) -and
            $(
                $paths = Read-Submodule $_.FullName
                # 1 is git's answer for no such setting, and for no such file.
                $paths.Code -notin 0, 1 -or $paths.Out -match " $SUBMODULE$"
            ) } |
            Sort-Object Name | ForEach-Object FullName)
    if (-not $found) { throw "-Siblings $Siblings holds no folder with a submodule at $SUBMODULE" }
    $found
}

# One grep of $Folder at $Commit, each hit as '<path>:<line>'. Throws on an exit other than 0 and 1,
# and where git wrote to stderr: it exits 1 both for no hit and for a file it could not read, and
# says the second there alone.
function Find-Line {
    param([Parameter(Mandatory)] [string] $Folder, [Parameter(Mandatory)] [string] $Commit, [Parameter(Mandatory)] [string[]] $Pattern)
    $grep = Read-Git $Folder (@('--no-replace-objects', 'grep', '-n', '-z', '-I', '--no-color', '--no-recurse-submodules') + $Pattern + $Commit)
    if ($grep.Err -or $grep.Code -notin 0, 1) { throw "its grep failed: git exited $($grep.Code). $($grep.Err)".TrimEnd() }
    foreach ($hit in $grep.Out) {
        $path, $number, $null = $hit -split "`0", 3
        "$($path.Substring($Commit.Length + 1)):$number"
    }
}

# The list items of the consumer in $Folder. Throws where it could not be read.
function Get-ConsumerItem {
    param([Parameter(Mandatory)] [string] $Folder, [Parameter(Mandatory)] [string[]] $Names, [Parameter(Mandatory)] [string] $Date)
    # Past a .git it cannot read, git goes on to the folders above, and would fetch in the
    # repository it finds there.
    $top = Read-Git $Folder @('rev-parse', '--show-prefix')
    if ($top.Code) { throw "git does not take it for a checkout: $($top.Err)" }
    if ("$($top.Out)") { throw 'git takes it for a folder of the repository around it' }
    $paths = Read-Submodule $Folder
    if ($paths.Code) { throw "its .gitmodules could not be read: $($paths.Err)" }
    $fetch = Read-Git $Folder @('fetch', '--porcelain', '--no-recurse-submodules', 'origin', 'refs/heads/main')
    if ($fetch.Code) {
        # With --porcelain git prints an update it refuses on stdout, as "! <old> <new> <ref>".
        $why = @($fetch.Err) + @($fetch.Out -cmatch '^! ') -ne '' -join ' '
        throw "its fetch failed: git exited $($fetch.Code). $why".TrimEnd()
    }
    # The fetch's own answer: origin/main may be one an earlier fetch left, and another fetch in
    # the same checkout may replace the file FETCH_HEAD. Git 2.56.1 printed this line, with *, its
    # flag for a new ref; its manual, which lists the flags, names no such line.
    $commit = if (($fetch.Out -join "`n") -cmatch '(?m)^\* [0-9a-f]+ ([0-9a-f]+) FETCH_HEAD$') { $Matches[1] } else { throw 'its fetch printed no commit for refs/heads/main' }
    $repository = (Read-Git $Folder @('remote', 'get-url', 'origin')).Out[0] -replace '[\\/]+$' -replace '\.git$' -replace '^.*[\\/:]'
    # In the fetched commit's tree: the clone's checkout and its submodule's folder may hold
    # another. The whole tree, as ls-tree fails on a path under GIT_ICASE_PATHSPECS. Here and in
    # Find-Line, the commit as its origin has it, not one a git replace there puts in its place.
    $tree = Read-Git $Folder @('--no-replace-objects', 'ls-tree', '-r', '--full-tree', $commit)
    if ($tree.Code) { throw "its pin could not be read: git exited $($tree.Code). $($tree.Err)".TrimEnd() }
    # Mode 160000 is a submodule; a plain folder or a file there has another.
    $pinned = if (($tree.Out -join "`n") -cmatch "(?m)^160000 commit ([0-9a-f]+)\t$([regex]::Escape($SUBMODULE))$") { "pinned at ``$($Matches[1].Substring(0, 12))``" } else { 'with no pin' }
    # Twelve characters: -CiteSiblings reads no commit in one that holds no digit, as seven may.
    $lead = "- $repository at ``$($commit.Substring(0, 12))`` (read $Date), $pinned"
    $items = @(
        foreach ($name in $Names) {
            foreach ($at in Find-Line $Folder $commit @('-F', '-e', "$SUBMODULE/scripts/$name")) { "${lead}:"; "  ``$at`` names ``$name``." }
        }
        foreach ($at in Find-Line $Folder $commit @('-E', '-e', "$SUBMODULE/scripts/?['`"]?\)?[[:space:]]*$")) { "${lead}:"; "  ``$at`` ends at ``$SUBMODULE/scripts``." }
    )
    if ($items) { $items } else { "${lead}:"; "  no line names a changed script or ends at the tools' path." }
}

# The run, for the repository at $Repo, as its exit code and the lines it prints.
function Invoke-BlastRadius {
    param([Parameter(Mandatory)] [string] $Repo, [AllowEmptyCollection()] [string[]] $Named = @(), [string] $Base = '',
        [Parameter(Mandatory)] [string] $Siblings)
    try {
        $names = @(Get-ChangedScript -Repo $Repo -Named $Named -Base $Base)
        $consumers = @(Get-Consumer -Siblings $Siblings)
    }
    catch { return @{ Code = 1; Lines = @("FAILED - blast-radius: $($_.Exception.Message), so no consumer was read.") } }
    $date = [datetime]::Now.ToString('yyyy-MM-dd', [cultureinfo]::InvariantCulture)
    $lines = [System.Collections.Generic.List[string]]::new()
    $unread = [System.Collections.Generic.List[string]]::new()
    foreach ($folder in $consumers) {
        try { foreach ($l in Get-ConsumerItem -Folder $folder -Names $names -Date $date) { $lines.Add($l) } }
        catch { $unread.Add("$folder was not read, as $($_.Exception.Message)") }
    }
    if ($lines.Count) { $lines.Add('') }
    foreach ($u in $unread) { $lines.Add("blast-radius: $u") }
    $of = "$($consumers.Count) consumer(s) under $Siblings, for $($names -join ', ')"
    if ($unread.Count) { $lines.Add("FAILED - blast-radius: $($unread.Count) of $of, could not be read.") }
    else { $lines.Add("OK - blast-radius: read $of.") }
    @{ Code = [int] [bool] $unread.Count; Lines = $lines.ToArray() }
}

function Invoke-SelfTest {
    $temp = Join-Path ([IO.Path]::GetTempPath()) "blast-radius-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    New-Item -ItemType Directory -Path $temp -Force | Out-Null
    # A global config of the fixtures' own, which would break a fetch or a grep run without its
    # options, and holds none of the machine's, as a core.hooksPath.
    $config = Join-Path $temp 'global.gitconfig'
    Set-Content -LiteralPath $config -Value '[user]', 'name = self-test', 'email = self-test@example.invalid', '[init]', 'defaultBranch = main',
    '[color]', 'ui = always', '[grep]', 'column = true', '[core]', 'autocrlf = false',
    '[submodule]', 'recurse = true', '[protocol "file"]', 'allow = always'
    $env:GIT_CONFIG_GLOBAL = $config
    $script:n = 0; $script:failures = 0
    $check = {
        param([string] $Name, [bool] $Ok, [string] $Said)
        $script:n++
        Write-Host ("self-test {0}: {1} -- {2}" -f $script:n, $Name, $(if ($Ok) { 'ok' } else { 'FAILED' }))
        if (-not $Ok) { $script:failures++; if ($Said) { Write-Host ($Said -replace '(?m)^', '    ') } }
    }
    $write = { param([string] $path, [string] $text) New-Item -ItemType Directory -Path (Split-Path $path) -Force | Out-Null; [IO.File]::WriteAllText($path, $text) }
    $commit = {
        param([string] $repo, [string] $message)
        git -C $repo add -A; git -C $repo commit --quiet -m $message
        if ($LASTEXITCODE) { throw "git could not commit in $repo; the self-test needs git." }
        "$(git -C $repo rev-parse HEAD)"
    }
    $modules = "[submodule `"tools`"]`n`tpath = $SUBMODULE`n`turl = https://example.invalid/tools.git`n"
    # An origin holding $files, and its clone as $folder under $beside.
    $consumer = {
        param([string] $beside, [string] $folder, [string] $name, [hashtable] $files)
        $origin = Join-Path $temp "origins/$folder/$name"
        New-Item -ItemType Directory -Path $origin -Force | Out-Null
        git -C $origin init --quiet
        foreach ($f in $files.Keys) { & $write (Join-Path $origin $f) $files[$f] }
        $null = & $commit $origin 'one'
        git clone --quiet $origin (Join-Path $beside $folder)
        $origin
    }
    $today = [datetime]::Now.ToString('yyyy-MM-dd', [cultureinfo]::InvariantCulture)
    try {
        # The tools repository: a.ps1 changed, new.ps1 added, gone.ps1 deleted and old.ps1 renamed
        # on the branch, and same.ps1 as it was.
        $beside = Join-Path $temp 'beside'
        $tools = Join-Path $beside 'tools'
        New-Item -ItemType Directory -Path $tools -Force | Out-Null
        git -C $tools init --quiet
        foreach ($f in 'a.ps1', 'gone.ps1', 'old.ps1', 'same.ps1') { & $write (Join-Path $tools "scripts/$f") "# $f, as it was, long enough to be found again under a new name`n" }
        & $write (Join-Path $tools 'README.md') 'one'
        $mainAt = & $commit $tools 'main'
        git -C $tools update-ref refs/remotes/origin/main $mainAt
        git -C $tools switch --quiet -c branch
        & $write (Join-Path $tools 'README.md') 'two'
        $null = & $commit $tools 'no script'
        $noScript = "$(git -C $tools rev-parse HEAD)"
        & $write (Join-Path $tools 'scripts/a.ps1') "# changed`n"
        & $write (Join-Path $tools 'scripts/sub/new.ps1') "# added`n"
        git -C $tools rm --quiet scripts/gone.ps1
        git -C $tools mv scripts/old.ps1 scripts/renamed.ps1
        $null = & $commit $tools 'scripts'
        # And main moved on since, with a script the branch did not change.
        git -C $tools switch --quiet --detach origin/main
        & $write (Join-Path $tools 'scripts/same.ps1') "# changed on main`n"
        git -C $tools update-ref refs/remotes/origin/main (& $commit $tools 'main moves on')
        git -C $tools switch --quiet branch
        $changed = {
            param([string[]] $named, [string] $base)
            try { @(Get-ChangedScript -Repo $tools -Named $named -Base $base) -join ' ' } catch { "threw: $($_.Exception.Message)" }
        }

        $names = & $changed @() 'origin/main'
        & $check '-Base takes each file under scripts/ the branch changes, adds, deletes or renames, the last by both names, and none that only main changed' (
            $names -ceq 'a.ps1 gone.ps1 old.ps1 renamed.ps1 sub/new.ps1') $names
        $names = & $changed @('a.ps1', 'scripts/same.ps1', './scripts/gone.ps1', 'scripts\sub\new.ps1', 'a.ps1') ''
        & $check 'a script is named with or without scripts/, once however often it is given, and one only origin/main holds is taken' (
            $names -ceq 'a.ps1 same.ps1 gone.ps1 sub/new.ps1') $names
        # A tag named origin/main, first where gone.ps1 is not, then on a commit that alone holds
        # early.ps1, with the branch of that name there and without it (#655).
        $mainNow = "$(git -C $tools rev-parse refs/remotes/origin/main)"
        git -C $tools tag origin/main branch
        $atLater = & $changed @('gone.ps1') ''
        git -C $tools tag -d origin/main | Out-Null
        git -C $tools switch --quiet --detach $mainAt
        & $write (Join-Path $tools 'scripts/early.ps1') "# early`n"
        git -C $tools tag origin/main (& $commit $tools 'early')
        git -C $tools switch --quiet branch
        $tagBeside = & $changed @('early.ps1') ''
        git -C $tools update-ref -d refs/remotes/origin/main
        $tagAlone = & $changed @('early.ps1') ''
        git -C $tools update-ref refs/remotes/origin/main $mainNow
        git -C $tools tag -d origin/main | Out-Null
        & $check 'a tag named origin/main on a commit without it hides no script the branch origin/main holds' ($atLater -ceq 'gone.ps1') $atLater
        $at = 'threw: scripts/early.ps1 is tracked neither at HEAD nor at origin/main'
        & $check 'a script at that tag alone is refused, the branch origin/main there or not' ($tagBeside -ceq $at -and $tagAlone -ceq $at) "beside: $tagBeside | alone: $tagAlone"
        $names = & $changed @('same.ps1') 'origin/main'
        & $check 'a named script and -Base are both taken' ($names -ceq 'same.ps1 a.ps1 gone.ps1 old.ps1 renamed.ps1 sub/new.ps1') $names

        # The consumers: one with a hit of each grep, one with none, and a folder of each kind that
        # is no consumer: no .gitmodules, another submodule, and a file.
        $hits = @{
            '.gitmodules'        = $modules
            'docs/use.md'        = "One.`nRun ``vendor/grado-factorio-tools/scripts/a.ps1``, or`nvendor/grado-factorio-tools/scripts/same.ps1 and vendor/grado-factorio-tools/scripts/axps1`n"
            'scripts/crlf.ps1'   = "`$T = Join-Path `$R 'vendor/grado-factorio-tools/scripts'`r`n(Join-Path `$R `"vendor/grado-factorio-tools/scripts/`")`r`n"
            'scripts/plain.sh'   = "tools=vendor/grado-factorio-tools/scripts`nother=vendor/grado-factorio-tools`nx=vendor/grado-factorio-tools/scripts; y`n"
            "docs/$([char]0xE5).md" = "vendor/grado-factorio-tools/scripts/a.ps1`n"
            'data.bin'           = "`0`nvendor/grado-factorio-tools/scripts/a.ps1`n"
        }
        $origin = & $consumer $beside 'first' 'grado-factorio-modpack' $hits
        $null = & $consumer $beside 'second' 'quiet-mod' @{ '.gitmodules' = $modules; 'docs/use.md' = "vendor/grado-factorio-tools/scripts/same.ps1`n" }
        $null = & $consumer $beside 'no-modules' 'no-modules' @{ 'docs/use.md' = "vendor/grado-factorio-tools/scripts/a.ps1`n" }
        $null = & $consumer $beside 'other-module' 'other-module' @{ '.gitmodules' = $modules.Replace($SUBMODULE, "$SUBMODULE-old"); 'docs/use.md' = "vendor/grado-factorio-tools/scripts/a.ps1`n" }
        & $write (Join-Path $beside 'a-file.txt') 'x'
        # After the clone, so only a fetch sees it; and an edit in the clone's working tree, unread.
        & $write (Join-Path $origin 'docs/later.md') "vendor/grado-factorio-tools/scripts/a.ps1`n"
        # Its pin is a commit on the tools repository's origin/main, as the body check below asks of
        # a commit it can look up. The folder is there and empty, or add -A would stage it as gone.
        New-Item -ItemType Directory -Path (Join-Path $origin $SUBMODULE) -Force | Out-Null
        git -C $origin update-index --add --cacheinfo "160000,$mainAt,$SUBMODULE"
        $later = & $commit $origin 'two'
        & $write (Join-Path $beside 'first/docs/use.md') "vendor/grado-factorio-tools/scripts/a.ps1`n"
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $beside
        $text = $r.Lines -join "`n"
        $lead = "- grado-factorio-modpack at ``$($later.Substring(0, 12))`` (read $today), pinned at ``$($mainAt.Substring(0, 12))``:"
        $quietAt = "$(git -C (Join-Path $beside 'second') rev-parse origin/main)".Substring(0, 12)
        $wanted = @(
            $lead, '  `docs/later.md:1` names `a.ps1`.', $lead, '  `docs/use.md:2` names `a.ps1`.', $lead, "  ``docs/$([char]0xE5).md:1`` names ``a.ps1``."
            $lead, "  ``scripts/crlf.ps1:1`` ends at ``$SUBMODULE/scripts``.", $lead, "  ``scripts/crlf.ps1:2`` ends at ``$SUBMODULE/scripts``.", $lead, "  ``scripts/plain.sh:1`` ends at ``$SUBMODULE/scripts``."
            "- quiet-mod at ``$quietAt`` (read $today), with no pin:", "  no line names a changed script or ends at the tools' path.", ''
            "OK - blast-radius: read 2 consumer(s) under $beside, for a.ps1.") -join "`n"
        & $check 'each line of either grep is listed with its repository, commit, date and pin, as origin/main has it once fetched; a consumer with no hit says so, and one whose main holds no submodule there is with no pin; a folder that is no consumer is skipped; exit 0' (
            $r.Code -eq 0 -and $text -ceq $wanted) "got:`n$text`nwanted:`n$wanted"

        # The list in a body, held by the check it is worded for, in the tools repository, and the
        # same list with no date, which that check refuses.
        $list = @($r.Lines | Select-Object -SkipLast 2) -join "`n"
        $body = "## Summary`n`nA change.`n`n## Evidence`n`n**Before:** none`n**After:** none`n`n## Merge Danger`n`n**Door:** two-way`n`n**Blast Radius:** small`n`n$list`n"
        $file = Join-Path $temp 'body.md'; [IO.File]::WriteAllText($file, $body)
        $undated = Join-Path $temp 'undated.md'; [IO.File]::WriteAllText($undated, $body.Replace(" (read $today)", ''))
        # And with a pin that is a commit here, on the branch and not on origin/main.
        $offMain = Join-Path $temp 'off-main.md'; [IO.File]::WriteAllText($offMain, $body.Replace("pinned at ``$($mainAt.Substring(0, 12))``", "pinned at ``$($noScript.Substring(0, 12))``"))
        Push-Location -LiteralPath $tools
        try {
            $off = & pwsh -NoProfile -File (Join-Path $PSScriptRoot 'pr-body-check.ps1') $offMain -CiteSiblings 2>&1 | Out-String; $offCode = $LASTEXITCODE
            $passed = & pwsh -NoProfile -File (Join-Path $PSScriptRoot 'pr-body-check.ps1') $file -CiteSiblings -MaxLineLength 100 2>&1 | Out-String; $passedCode = $LASTEXITCODE
            $refused = & pwsh -NoProfile -File (Join-Path $PSScriptRoot 'pr-body-check.ps1') $undated -CiteSiblings 2>&1 | Out-String; $refusedCode = $LASTEXITCODE
        }
        finally { Pop-Location }
        & $check 'the printed list, put in a body, passes pr-body-check.ps1 -CiteSiblings, and with its dates taken out does not' (
            $passedCode -eq 0 -and $refusedCode -eq 1 -and $refused -match 'a statement about a sibling with no ISO date') "$passedCode $passed $refusedCode $refused"

        & $check 'the printed list with a pin that is a commit here off origin/main is refused by pr-body-check.ps1 -CiteSiblings, naming it' (
            $offCode -eq 1 -and $off -match "$($noScript.Substring(0, 12)).*origin/main") "$offCode $off"

        # A plain folder and a linked worktree, both inside another repository, whose origin/main is
        # a commit behind, so that a fetch there would move it.
        $outer = Join-Path $temp 'outer'
        git clone --quiet $origin $outer
        git -C $outer update-ref refs/remotes/origin/main 'HEAD~1'
        $behind = "$(git -C $outer rev-parse origin/main)"
        & $write (Join-Path $outer 'in/plain/.gitmodules') $modules
        git -C (Join-Path $beside 'second') worktree add --quiet --detach (Join-Path $outer 'in/linked')
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings (Join-Path $outer 'in')
        & $check 'a plain folder inside another repository is no consumer, and that repository is not fetched; a linked worktree is one' (
            $r.Code -eq 0 -and $r.Lines[0] -match '^- quiet-mod at ' -and $r.Lines[-1] -match '^OK - blast-radius: read 1 consumer\(s\) under ' -and
            "$(git -C $outer rev-parse origin/main)" -ceq $behind) ($r.Lines -join "`n")

        # A bare repository, with a .gitmodules put in its folder, beside a clone.
        $mixed = Join-Path $temp 'mixed'
        New-Item -ItemType Directory -Path $mixed -Force | Out-Null
        $null = & $consumer $mixed 'cloned' 'cloned' @{ '.gitmodules' = $modules }
        git clone --quiet --bare $origin (Join-Path $mixed 'bare')
        & $write (Join-Path $mixed 'bare/.gitmodules') $modules
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $mixed
        & $check 'a bare repository is no consumer, whatever its folder holds' (
            $r.Code -eq 0 -and $r.Lines[0] -match '^- cloned at ' -and $r.Lines[-1] -match '^OK - blast-radius: read 1 consumer\(s\) under ') ($r.Lines -join "`n")

        # A consumer that cannot be read, beside one that can.
        $some = Join-Path $temp 'some'
        New-Item -ItemType Directory -Path $some -Force | Out-Null
        $null = & $consumer $some 'cut-off' 'cut-off' @{ '.gitmodules' = $modules }
        $null = & $consumer $some 'reached' 'reached' @{ '.gitmodules' = $modules; 'use.md' = "vendor/grado-factorio-tools/scripts/a.ps1`n" }
        $cut = Join-Path $some 'cut-off'
        git -C $cut remote set-url origin (Join-Path $temp 'not-there')
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $some
        $text = $r.Lines -join "`n"
        & $check 'a consumer whose fetch fails exits 1, naming it, and the others are listed' (
            $r.Code -eq 1 -and $text -match "(?m)^blast-radius: $([regex]::Escape($cut)) was not read, as its fetch failed: .*not-there" -and
            $text -match '(?m)^  `use\.md:1` names `a\.ps1`\.$' -and $r.Lines[-1] -ceq "FAILED - blast-radius: 1 of 2 consumer(s) under $some, for a.ps1, could not be read.") $text

        $odd = Join-Path $temp 'odd'
        New-Item -ItemType Directory -Path $odd -Force | Out-Null
        $null = & $consumer $odd 'odd-one' 'odd-one' @{ '.gitmodules' = $modules }
        $null = & $consumer $odd 'plain-one' 'plain-one' @{ '.gitmodules' = $modules; 'use.md' = "vendor/grado-factorio-tools/scripts/a.ps1`n" }
        & $write (Join-Path $odd 'odd-one/.gitmodules') "[submodule `"tools`"`n`tpath = $SUBMODULE`n"
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $odd
        $text = $r.Lines -join "`n"
        & $check 'a folder whose .gitmodules git cannot read exits 1, naming it, and the others are listed' (
            $r.Code -eq 1 -and $text -match 'odd-one was not read, as its \.gitmodules could not be read: .*bad config' -and
            $text -match '(?m)^  `use\.md:1` names `a\.ps1`\.$' -and $r.Lines[-1] -match '^FAILED - blast-radius: 1 of 2 consumer') $text

        # A clone whose .git holds no HEAD, which git reads as none: beside a good one, and inside
        # another repository, whose origin/main is a commit behind.
        Remove-Item -LiteralPath (Join-Path $odd 'odd-one/.git/HEAD') -Force
        & $write (Join-Path $odd 'odd-one/.gitmodules') $modules
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $odd
        $text = $r.Lines -join "`n"
        & $check 'a clone with a broken .git exits 1, naming it, and the others are listed' (
            $r.Code -eq 1 -and $text -match 'odd-one was not read, as git does not take it for a checkout: .*not a git repository' -and
            $text -match '(?m)^  `use\.md:1` names `a\.ps1`\.$' -and $r.Lines[-1] -match '^FAILED - blast-radius: 1 of 2 consumer') $text
        Copy-Item -LiteralPath (Join-Path $odd 'odd-one') -Destination (Join-Path $outer 'broken/odd-one') -Recurse -Force
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings (Join-Path $outer 'broken')
        & $check 'and inside another repository that one is not fetched' (
            $r.Code -eq 1 -and $r.Lines[0] -match 'odd-one was not read, as git takes it for a folder of the repository around it$' -and
            "$(git -C $outer rev-parse origin/main)" -ceq $behind) ($r.Lines -join "`n")

        $noMain = Join-Path $temp 'no-main'
        New-Item -ItemType Directory -Path $noMain -Force | Out-Null
        $origin = & $consumer $noMain 'trunk' 'trunk' @{ '.gitmodules' = $modules }
        git -C $origin branch --quiet -m main trunk
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $noMain
        & $check 'a consumer whose origin has no main any more exits 1, naming it, not read at the origin/main an earlier fetch left' (
            $r.Code -eq 1 -and $r.Lines[0] -match 'trunk was not read, as its fetch failed: .*main') ($r.Lines -join "`n")
        git -C $origin tag main
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $noMain
        & $check 'a consumer whose origin has a tag main and no branch main is not read at the tag' (
            $r.Code -eq 1 -and $r.Lines[0] -match 'trunk was not read, as its fetch failed: .*refs/heads/main') ($r.Lines -join "`n")

        # A main its origin rewrote, in a clone whose refspec has no leading +, so git refuses to
        # move origin/main: it exits 1 with the reason on stdout, among its other lines there.
        $rewritten = Join-Path $temp 'rewritten'
        New-Item -ItemType Directory -Path $rewritten -Force | Out-Null
        $origin = & $consumer $rewritten 'rewritten' 'rewritten' @{ '.gitmodules' = $modules }
        $clone = Join-Path $rewritten 'rewritten'
        git -C $clone config remote.origin.fetch 'refs/heads/*:refs/remotes/origin/*'
        $was = "$(git -C $clone rev-parse origin/main)"
        git -C $origin commit --quiet --amend -m 'rewritten'
        $now = "$(git -C $origin rev-parse HEAD)"
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $rewritten
        & $check 'a consumer whose main git refuses to move is named with git''s exit code and the line that refuses it, and no other line of git''s' (
            $was -cne $now -and $r.Code -eq 1 -and $r.Lines[0] -cmatch "rewritten was not read, as its fetch failed: git exited 1\. ! $was $now refs/remotes/origin/main$") "was $was, now $now`n$($r.Lines -join "`n")"

        # Another fetch in the clone, of a branch whose lines differ, once the script's own is done.
        $clash = Join-Path $temp 'clash'
        New-Item -ItemType Directory -Path $clash -Force | Out-Null
        $origin = & $consumer $clash 'clash' 'clash' @{ '.gitmodules' = $modules; 'use.md' = "vendor/grado-factorio-tools/scripts/a.ps1`n" }
        $mainsOwn = "$(git -C $origin rev-parse HEAD)"
        git -C $origin switch --quiet -c other
        & $write (Join-Path $origin 'use.md') "moved`nvendor/grado-factorio-tools/scripts/a.ps1`n"
        $others = & $commit $origin 'other'
        $r = & {
            $real = @(Get-Command git -CommandType Application)[0].Source
            function git {
                & $real @args
                if ($args -contains 'fetch') { $code = $LASTEXITCODE; & $real -C $args[1] fetch --quiet origin refs/heads/other; $global:LASTEXITCODE = $code }
            }
            Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $clash
        }
        $left = "$(git -C (Join-Path $clash 'clash') rev-parse FETCH_HEAD)"
        & $check 'a fetch of another branch in the clone, right after the script''s own, changes nothing: the commit and the lines are main''s' (
            $left -ceq $others -and $r.Code -eq 0 -and $r.Lines[0].StartsWith("- clash at ``$($mainsOwn.Substring(0, 12))`` ") -and
            $r.Lines[1] -ceq '  `use.md:1` names `a.ps1`.') "FETCH_HEAD $left, other $others, main $mainsOwn`n$($r.Lines -join "`n")"

        # A fetch that ends well and prints no line for the ref asked for, though one for
        # origin/main, which moved.
        $silent = Join-Path $temp 'silent'
        New-Item -ItemType Directory -Path $silent -Force | Out-Null
        $origin = & $consumer $silent 'silent' 'silent' @{ '.gitmodules' = $modules }
        $null = & $consumer $silent 'spoken' 'spoken' @{ '.gitmodules' = $modules; 'use.md' = "vendor/grado-factorio-tools/scripts/a.ps1`n" }
        & $write (Join-Path $origin 'later.md') "later`n"
        $moved = & $commit $origin 'later'
        $r = & {
            $real = @(Get-Command git -CommandType Application)[0].Source
            function git { if ($args -contains 'fetch' -and $args[1] -like '*silent') { & $real @args --no-write-fetch-head } else { & $real @args } }
            Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $silent
        }
        $text = $r.Lines -join "`n"
        & $check 'a fetch that exits 0 and prints no commit for main is a consumer not read: exit 1, naming it, and the others are listed' (
            "$(git -C (Join-Path $silent 'silent') rev-parse origin/main)" -ceq $moved -and $r.Code -eq 1 -and
            $text -match '(?m)silent was not read, as its fetch printed no commit for refs/heads/main$' -and
            $text -match '(?m)^  `use\.md:1` names `a\.ps1`\.$' -and $r.Lines[-1] -match '^FAILED - blast-radius: 1 of 2 consumer') $text

        # The same line with each other status flag git's manual lists, put there by a stand-in, as
        # no run of git printed one.
        $taken = foreach ($flag in ' ', '+', '-', 't', '!', '=') {
            $r = & {
                $real = @(Get-Command git -CommandType Application)[0].Source
                function git { if ($args -contains 'fetch') { @(& $real @args) -creplace '^\*(?= .* FETCH_HEAD$)', $flag } else { & $real @args } }
                Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $clash
            }
            if ($r.Code -ne 1 -or $r.Lines[0] -notmatch 'clash was not read, as its fetch printed no commit for refs/heads/main$') { "'$flag': $($r.Lines -join ' / ')" }
        }
        & $check 'a line for main with another flag than * gives no commit: exit 1, naming the consumer' (-not $taken) ($taken -join "`n")

        # A file git cannot read: git grep exits 1, as for no hit, and says so on stderr alone.
        $torn = Join-Path $temp 'torn'
        New-Item -ItemType Directory -Path $torn -Force | Out-Null
        $null = & $consumer $torn 'torn' 'torn' @{ '.gitmodules' = $modules; 'use.md' = "vendor/grado-factorio-tools/scripts/a.ps1`n" }
        $blob = "$(git -C (Join-Path $torn 'torn') rev-parse HEAD:use.md)"
        Remove-Item -LiteralPath (Join-Path $torn "torn/.git/objects/$($blob.Substring(0, 2))/$($blob.Substring(2))") -Force
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $torn
        & $check 'a consumer holding a file its grep cannot read exits 1, naming it, not as one with no hit' (
            $r.Code -eq 1 -and $r.Lines[0] -match 'torn was not read, as its grep failed: .*unable to read') ($r.Lines -join "`n")

        # A consumer whose vendor/ git cannot list, as its tree object is gone.
        $treeless = Join-Path $temp 'treeless'
        New-Item -ItemType Directory -Path $treeless -Force | Out-Null
        $null = & $consumer $treeless 'treeless' 'treeless' @{ '.gitmodules' = $modules; 'vendor/other.md' = "x`n" }
        $null = & $consumer $treeless 'whole' 'whole' @{ '.gitmodules' = $modules; 'use.md' = "vendor/grado-factorio-tools/scripts/a.ps1`n" }
        $tree = "$(git -C (Join-Path $treeless 'treeless') rev-parse HEAD:vendor)"
        Remove-Item -LiteralPath (Join-Path $treeless "treeless/.git/objects/$($tree.Substring(0, 2))/$($tree.Substring(2))") -Force
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $treeless
        $text = $r.Lines -join "`n"
        & $check 'a consumer whose pin git cannot read exits 1, naming it, not as one with no pin, and the others are listed' (
            $r.Code -eq 1 -and $text -match 'treeless was not read, as its pin could not be read: .*\S' -and
            $text -match '(?m)^  `use\.md:1` names `a\.ps1`\.$' -and $r.Lines[-1] -match '^FAILED - blast-radius: 1 of 2 consumer') $text

        # What stands at the submodule's path is a plain folder, and a file.
        $plain = Join-Path $temp 'plain'
        New-Item -ItemType Directory -Path $plain -Force | Out-Null
        $null = & $consumer $plain 'file' 'file' @{ '.gitmodules' = $modules; $SUBMODULE = "x`n" }
        $null = & $consumer $plain 'folder' 'folder' @{ '.gitmodules' = $modules; "$SUBMODULE/x.md" = "x`n" }
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $plain
        & $check 'a plain folder or a file at the submodule''s path is no pin: exit 0' (
            $r.Code -eq 0 -and $r.Lines[0] -cmatch '^- file at .*, with no pin:$' -and $r.Lines[2] -cmatch '^- folder at .*, with no pin:$') ($r.Lines -join "`n")

        # Submodules at paths like the tools', and none at it. Committed with no add -A, which would
        # stage each as gone: no folder is there, and two would be one on a disk that folds case.
        $near = Join-Path $temp 'near'
        New-Item -ItemType Directory -Path $near -Force | Out-Null
        $origin = & $consumer $near 'near' 'near' @{ '.gitmodules' = $modules }
        $alike = 'Vendor/Grado-Factorio-Tools', "$SUBMODULE-old", "x/$SUBMODULE"
        foreach ($path in $alike) { git -C $origin update-index --add --cacheinfo "160000,$mainAt,$path" }
        git -C $origin commit --quiet -m 'near'
        $held = @(git -C $origin ls-tree -r --name-only HEAD) -join ' '
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $near
        & $check 'a submodule at a longer path, a deeper one or one in another case is no pin' (
            $held -ceq ".gitmodules $($alike -join ' ')" -and $r.Code -eq 0 -and $r.Lines[0] -cmatch '^- near at .*, with no pin:$') "$held`n$($r.Lines -join "`n")"

        # git stood in by a function, in a scope of its own: a grep that ends badly, silently.
        $passed = & {
            foreach ($code in -1073741819, 2, 128) {
                function git { $global:LASTEXITCODE = $code }
                try { $null = Find-Line -Folder $temp -Commit 'main' -Pattern '-F', '-e', 'x'; "$code" }
                catch { if ($_.Exception.Message -cne "its grep failed: git exited $code.") { $_.Exception.Message } }
            }
        }
        & $check 'a grep that ends below 0 or above 1 is a failure, though it wrote nothing' (-not $passed) ($passed -join "`n")
        $said = & {
            $real = @(Get-Command git -CommandType Application)[0].Source
            function git { if ($args -contains 'ls-tree') { $global:LASTEXITCODE = -1073741819 } else { & $real @args } }
            (Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $plain).Lines -join "`n"
        }
        & $check 'an ls-tree that ends badly, writing nothing, is a pin not read, with its exit code' (
            $said -match 'file was not read, as its pin could not be read: git exited -1073741819\.(\n|$)') $said


        # A consumer whose submodule is checked out, holds a hit of its own, and has an origin
        # that is not there.
        $library = Join-Path $temp 'library'
        New-Item -ItemType Directory -Path $library -Force | Out-Null
        git -C $library init --quiet
        & $write (Join-Path $library 'own.md') "vendor/grado-factorio-tools/scripts/a.ps1`n"
        $null = & $commit $library 'its own'
        $full = Join-Path $temp 'full'
        New-Item -ItemType Directory -Path $full -Force | Out-Null
        $origin = & $consumer $full 'full' 'full' @{ 'use.md' = "vendor/grado-factorio-tools/scripts/a.ps1`n" }
        git -C $origin submodule --quiet add $library $SUBMODULE
        $null = & $commit $origin 'the submodule'
        git -C (Join-Path $full 'full') pull --quiet --no-recurse-submodules
        git -C (Join-Path $full 'full') submodule --quiet update --init
        git -C (Join-Path $full "full/$SUBMODULE") remote set-url origin (Join-Path $temp 'not-there')
        # The origin moves its pin after the clone, whose HEAD and submodule keep the old one.
        & $write (Join-Path $library 'own.md') "moved on`n"
        $pin = & $commit $library 'moved on'
        git -C (Join-Path $origin $SUBMODULE) pull --quiet
        $null = & $commit $origin 'the pin moves'
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $full
        & $check 'with submodule.recurse set, the submodule is neither fetched nor read: its own line is not the consumer''s' (
            $r.Code -eq 0 -and $r.Lines.Count -eq 4 -and $r.Lines[1] -ceq '  `use.md:1` names `a.ps1`.') ($r.Lines -join "`n")
        & $check 'the pin is the one the consumer''s main has once fetched, not the clone''s HEAD''s or its submodule folder''s' (
            $r.Lines[0] -cmatch ", pinned at ``$($pin.Substring(0, 12))``:$") "wanted $pin`n$($r.Lines -join "`n")"
        # A setting of the caller's that git's ls-tree refuses a path under.
        $had = $env:GIT_ICASE_PATHSPECS
        try { $env:GIT_ICASE_PATHSPECS = '1'; $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $full }
        finally { $env:GIT_ICASE_PATHSPECS = $had }
        & $check 'the pin is read, and is the same, with GIT_ICASE_PATHSPECS set' (
            $r.Code -eq 0 -and $r.Lines[0] -cmatch ", pinned at ``$($pin.Substring(0, 12))``:$") "wanted $pin`n$($r.Lines -join "`n")"

        # The clone replaces the fetched commit by one that holds nothing, which git then reads in
        # its place.
        $clone = Join-Path $full 'full'; $none = Join-Path $temp 'none'
        [IO.File]::WriteAllBytes($none, [byte[]]::new(0))
        $bare = "$(git -C $clone commit-tree "$(git -C $clone hash-object -w -t tree $none)" -m 'nothing')"
        $fetched = "$(git -C $clone rev-parse FETCH_HEAD)"
        git -C $clone replace $fetched $bare
        # Without the replacement the run reads the same, so the case asks that one stands.
        # An ls-tree that fails prints nothing here either, so its exit code is asked.
        $held = "$(git -C $clone replace -l)" -ceq $fetched -and -not "$(git -C $clone ls-tree $fetched)" -and $LASTEXITCODE -eq 0
        $r = Invoke-BlastRadius -Repo $tools -Named 'a.ps1' -Siblings $full
        & $check 'a commit the clone replaces is read as its origin has it, its pin and its lines' (
            $held -and $r.Code -eq 0 -and $r.Lines[0] -cmatch ", pinned at ``$($pin.Substring(0, 12))``:$" -and $r.Lines[1] -ceq '  `use.md:1` names `a.ps1`.') "$($held ? '' : "the setup failed: no empty commit stands in for $fetched in the clone`n")$($r.Lines -join "`n")"

        # Each run that would read nothing.
        $empty = Join-Path $temp 'empty'
        New-Item -ItemType Directory -Path $empty -Force | Out-Null
        $nothing = @(
            @{ Run = @{ Named = 'a.ps1'; Siblings = $empty }; Says = "-Siblings $empty holds no folder with a submodule at $SUBMODULE" }
            @{ Run = @{ Named = 'a.ps1'; Siblings = (Join-Path $temp 'nowhere') }; Says = "-Siblings $(Join-Path $temp 'nowhere') is no folder" }
            @{ Run = @{ Named = @(); Siblings = $beside }; Says = 'no script was given; name the changed ones, or give -Base <ref>' }
            @{ Run = @{ Named = 'nope.ps1'; Siblings = $beside }; Says = 'scripts/nope.ps1 is tracked neither at HEAD nor at origin/main' }
            @{ Run = @{ Named = 'sub'; Siblings = $beside }; Says = 'scripts/sub is tracked neither at HEAD nor at origin/main' })
        foreach ($c in $nothing) {
            $run = $c.Run
            $r = Invoke-BlastRadius -Repo $tools @run
            & $check "exit 1, no consumer read: $($c.Says -replace [regex]::Escape($temp), '<temp>')" (
                $r.Code -eq 1 -and ($r.Lines -join "`n") -ceq "FAILED - blast-radius: $($c.Says), so no consumer was read.") ($r.Lines -join "`n")
        }
        $r = Invoke-BlastRadius -Repo $tools -Base 'no-such-ref' -Siblings $beside
        & $check 'a -Base git cannot compare exits 1, naming it' (
            $r.Code -eq 1 -and "$($r.Lines)" -match '^FAILED - blast-radius: git could not compare HEAD with no-such-ref: .*, so no consumer was read\.$') "$($r.Lines)"
        git -C $tools switch --quiet --detach $noScript
        $r = Invoke-BlastRadius -Repo $tools -Base 'origin/main' -Siblings $beside
        git -C $tools switch --quiet branch
        & $check 'a -Base since which no script changed exits 1, saying so' (
            $r.Code -eq 1 -and "$($r.Lines)" -ceq 'FAILED - blast-radius: HEAD changes no file under scripts/ since origin/main, so no consumer was read.') "$($r.Lines)"

        # The script itself, copied into the tools repository: a comma list as pwsh -File hands it
        # over, and -Siblings left out, which is the folder that repository is in.
        Copy-Item -LiteralPath $PSCommandPath, (Join-Path $PSScriptRoot 'git-environment-lib.ps1') -Destination (Join-Path $tools 'scripts')
        $said = & pwsh -NoProfile -File (Join-Path $tools 'scripts/blast-radius.ps1') 'a.ps1,same.ps1' 2>&1 | Out-String
        & $check 'run as a command from anywhere, a comma list is each script, and -Siblings is the folder the repository is in: exit 0' (
            $LASTEXITCODE -eq 0 -and $said -match '`docs/use\.md:2` names `a\.ps1`\.' -and $said -match '`docs/use\.md:3` names `same\.ps1`\.' -and
            $said -match '(?m)^OK - blast-radius: read 2 consumer\(s\) under .*, for a\.ps1, same\.ps1\.\r?$') "$LASTEXITCODE $said"
        # A repository with an origin, and one script of the same name, for GIT_DIR to name (#655).
        $foreignOrigin = Join-Path $temp 'foreign-origin'; $foreign = Join-Path $temp 'foreign'
        git init --quiet $foreignOrigin
        & $write (Join-Path $foreignOrigin 'scripts/a.ps1') "# theirs`n"
        $null = & $commit $foreignOrigin 'theirs'
        git clone --quiet $foreignOrigin $foreign
        $env:GIT_DIR = Join-Path $foreign '.git'
        try { $said = & pwsh -NoProfile -File (Join-Path $tools 'scripts/blast-radius.ps1') 'a.ps1' 2>&1 | Out-String; $code = $LASTEXITCODE } finally { Remove-Item Env:GIT_DIR }
        & $check 'with GIT_DIR naming another repository, the consumers read are the ones beside this one, and the other is not fetched' (
            $code -eq 0 -and $said -match '`docs/use\.md:2` names `a\.ps1`\.' -and $said -match '(?m)^OK - blast-radius: read 2 consumer\(s\) under ' -and
            -not (Test-Path -LiteralPath (Join-Path $foreign '.git/FETCH_HEAD'))) "$code $said"
        $said = & pwsh -NoProfile -File (Join-Path $tools 'scripts/blast-radius.ps1') -Base origin/main -Siblings $some 2>&1 | Out-String
        & $check 'run as a command with -Base and -Siblings, a consumer that could not be read is exit 1' (
            $LASTEXITCODE -eq 1 -and $said -match '(?m)^FAILED - blast-radius: 1 of 2 consumer\(s\) under .*, for a\.ps1, gone\.ps1, ') "$LASTEXITCODE $said"
    }
    finally { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
    Write-Host ''
    if ($script:failures) { Write-Host "FAILED - self-test: $($script:failures) of $($script:n) case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $($script:n) cases."
    exit 0
}

$cleared = Clear-GitEnvironment
try {
    if ($SelfTest) {
        $callerGlobal = $env:GIT_CONFIG_GLOBAL
        try { Invoke-SelfTest } finally { $env:GIT_CONFIG_GLOBAL = $callerGlobal }
    }
    # Under pwsh -File a comma list arrives as one string.
    $named = @($Script -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $result = Invoke-BlastRadius -Repo (Split-Path $PSScriptRoot -Parent) -Named $named -Base $Base -Siblings $Siblings
    foreach ($l in $result.Lines) { Write-Host $l }
    exit $result.Code
}
finally { Restore-GitEnvironment $cleared }
