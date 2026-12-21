<#
.SYNOPSIS
    Launches the Factorio client, the full game with its window, with the mods it is given, in a mod
    directory of their own. Exit 0 means the game was started; with -Wait, the game's own exit code
    is returned. With -Clean it removes that mod directory, junctions first, and starts nothing.

.DESCRIPTION
    WHERE IT CAME FROM (grado-factorio-tools#350, #321 ruling 3). realistic-fusion-refreshed's
    scripts/dev-launch.ps1 at 605b960, read 2026-11-06, which launched that repository's own three
    mods. What changed in the move: the mods are its arguments, as the packer's were when it moved,
    each a mod directory or zip, named by its info.json through Get-HarnessMods; the mod directory
    defaults to one under %TEMP%; a zip is copied in beside the junctions; -With is one
    comma-separated string, not a [string[]]; the two console hints it printed, /editor and
    research_all_technologies, are dropped, as about one mod's testing; and it prints the game it
    launched.

    WHAT IT BUILDS. A mod directory holding the mods given and the bundled mods -With names, with
    their dependencies, beside any mod put there by hand, which it keeps (below). A mod directory is
    junctioned in, so an edit to a prototype and a restart of the game is the whole edit-test loop:
    nothing is copied and nothing needs reinstalling. Data-stage changes need a full restart;
    Factorio has no hot reload for them. The junctions and the copied zips are rebuilt every run, so
    a mod renamed or removed cannot linger. It writes mod-list.json, and a
    README-BEFORE-DELETING.txt that says how to remove the directory.

    NO FOLDER THIS DID NOT MAKE IS USED UNLESS IT IS EMPTY (#423, #434). A run deletes the junctions
    in -ModDirectory, and the zips it lists as its own, and overwrites its mod-list.json; -Clean
    deletes it whole. So a run and -Clean alike refuse, exit 1 before anything in it changes, naming
    it, an existing -ModDirectory that is a file, or a folder that is not empty and does not hold
    the README-BEFORE-DELETING.txt this writes into every folder it makes, first, before it changes
    anything there. A new folder, an empty one and one holding the marker are used, but for one
    exception: a player's mod directory, refused by its path whether it is there, empty or marked
    (#454). Those are the Steam build's %APPDATA%\Factorio\mods and the mods folder at the root of
    the install whose Factorio.exe this starts, <root>\bin\x64\Factorio.exe, where a zip install
    keeps its mods (docs/factorio-facts.md, *Read*). Each path is compared in full, in any case and
    without a trailing separator, so another spelling of it, relative or in other case, is refused
    too; one that names it through a junction, a link or a short 8.3 name is not. The install is the
    one -FactorioExe, or $env:FACTORIO_EXE, names; with neither, the Steam path the game is looked
    for at, so a zip install's mods are guarded only where one of those names its Factorio.exe, as
    for a run they must for it to start that install. The marker alone did not cover them, as #423
    took it to: a start of the game with its window, on the Steam build 2.1.24 and the zip install
    of that build, closed by its pid at the main menu, left an empty mod directory empty
    (docs/factorio-facts.md, *Measured*, #439), which was then taken. It cannot see any other folder
    the player's game loads mods from, a --mod-directory the player chose or one a config-path.cfg
    or a config.ini moves; nor a folder that holds a file of the marker's name it did not write,
    which it then treats as its own. The game runs with the player's own write-data, so saves and
    settings are the player's. That is the difference from the load harness, which gives every run a
    write-data of its own.

    ON A STEAM BUILD, running Factorio.exe directly makes the Steam API relaunch the game through
    Steam and exit ("Steam requires game restart, restarting..."), and Steam starts it WITHOUT
    --mod-directory, so the player's mods load silently in place of these. A steam_appid.txt in the
    working directory tells the Steam API not to restart. This launches the game from a scratch
    directory under %TEMP% that holds one, so the Steam installation is never changed. Passing
    arguments through steam:// URLs does not work: Steam clients ignore them. On a zip install the
    file is not read. Both were launched on 2026-11-11; docs/measurements.md has the runs.

    A MOD PUT THERE BY HAND STAYS, AND IS NAMED BEFORE THE LAUNCH (#571). The game enables a mod in
    its mod directory that mod-list.json does not name, so a mod put into -ModDirectory by hand
    loads beside the mods given. A run deletes only the zips it copied in itself, which it lists in
    dev-launch-zips.txt there, each by its file name once it is copied, and so the zips the run
    before it copied; it keeps every other zip (Truls, 2026-12-20, recorded in PR #607's comment
    7894640966). It then prints `also loads`, naming by its file name each mod there it did not put
    there: a zip `<name>_<version>.zip` it did not copy or is not to copy, and every folder,
    whatever its name, so a copy by hand of a mod given or bundled is named too, in its version, as
    two zips of one mod are each. With none it prints no such line. A junction there is not named,
    as a run deletes each and makes its own; a symbolic link to a folder stays, and is named as a
    folder. A folder from before the list, or one whose list is gone, has every zip kept, those an
    earlier run copied too, each named; given one of those mods rebuilt, a run refuses, as below,
    and its message says so. A line of the list names a file as the file system does, in any case on
    Windows and macOS. Where a zip it did not copy has the file name of one it is to copy, and other
    bytes, the run refuses, exit 1, before anything there changes, naming the file: it would
    overwrite it. With the same bytes, as a zip there given as its own source, it is left as it is,
    neither copied nor listed, so it stays. A zip the list names, given as its own source, is not:
    the run deletes it as its own, then fails to copy it, so give such a zip from outside the
    folder. -Clean still deletes the whole directory, these zips too.

    THE GAME VERSION. -FactorioExe, else $env:FACTORIO_EXE, else the Steam path Resolve-FactorioExe
    names. Steam updates on its own, so a run without either changes version silently (#321 ruling
    7).

    WHAT IT CANNOT SEE. Whether the game loaded the mods: it starts the game and returns, and the
    game's own window says what failed. A mod a given mod depends on and was not given, which the
    game then reports missing. Whether a folder it names holds a mod the game can load, as its
    info.json is not read. A zip put there by hand of a mod also given, in another version, which is
    named, as both stay: which of the two the game loads is not measured. And a zip put there by
    hand under a file name the list holds, which is deleted.

.PARAMETER Mods
    The mods to launch with: mod directories, mod zips, or directories of those. The trailing
    arguments, so `pwsh -File` can pass several. See Get-HarnessMods in load-harness-lib.ps1 for
    what is picked up from a directory.

.PARAMETER With
    Bundled mods to enable, comma-separated, e.g. -With space-age. Dependencies are pulled in, and
    an unknown name is refused.

.PARAMETER ModDirectory
    Where to build the mod directory. Defaults to dev-launch-mods under %TEMP%.

.PARAMETER FactorioExe
    Path to Factorio.exe. Defaults to $env:FACTORIO_EXE, then the Steam path Resolve-FactorioExe
    names.

.PARAMETER Wait
    Block until the game exits, and exit with its code. Without it the script returns as soon as the
    game has started.

.PARAMETER Clean
    Remove the junctions and the mod directory, then exit without launching. Use this rather than
    deleting the directory by hand: it holds junctions into the mods' sources, and Windows
    PowerShell 5.1's Remove-Item -Recurse follows them instead of skipping them, which would delete
    the sources through the links.

.PARAMETER SelfTest
    Run the cases that hold the refusal of a folder this did not make, by a run and by -Clean,
    written whole to stderr with nothing on stdout (#429), a folder whose one file is hidden among
    them (#430); the refusal of a player's mod directory by its path, in any spelling, under a
    scratch %APPDATA% (#454); the use of one it made, a new one and an empty one; and the marker a
    run writes into the folder it builds; the mods it did not put there kept and named, a zip it
    copied deleted by the next run, a zip by hand it would overwrite refused, one with the same
    bytes left unlisted, each zip listed once copied, a list line naming no file but its exact name,
    not one that differs in case, by a soft hyphen or by a letter .NET folds and NTFS does not, and
    no line where there is none (#571); in folders under the temp directory; and the runner's own
    verdict on a case. A run is refused, or cleans, or builds its folder from a mod zip for a game
    whose Factorio.exe is text: it is cut short by a copy that fails, or it writes steam_appid.txt
    into %TEMP%\dev-launch, as every run does, and fails at the launch it attempts, as no system
    starts a text file. So no game is needed or started. Not run: a launch that starts, a run given
    a mod directory, which it would junction in, a bundled mod.

.EXAMPLE
    pwsh -File vendor/grado-factorio-tools/scripts/dev-launch.ps1 ./my-mod ./my-mod-assets

.EXAMPLE
    pwsh -File vendor/grado-factorio-tools/scripts/dev-launch.ps1 -With space-age -ModDirectory ../_dev-mods ./my-mod

.EXAMPLE
    pwsh -File vendor/grado-factorio-tools/scripts/dev-launch.ps1 -Clean -ModDirectory ../_dev-mods
#>

#Requires -Version 7
[CmdletBinding(PositionalBinding = $false)]
param(
    [Parameter(ValueFromRemainingArguments)] [string[]] $Mods,
    [string] $With,
    [string] $ModDirectory,
    [string] $FactorioExe,
    [switch] $Wait,
    [switch] $Clean,
    [switch] $SelfTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/load-harness-lib.ps1"

# Written into every folder this makes, before anything else there; the folders it may change.
$MARKER = 'README-BEFORE-DELETING.txt'
# The zips a run copied in, by file name, one a line: the next run deletes those, and no other.
$COPIED = 'dev-launch-zips.txt'

# Why $Path may not be used as the mod directory, or nothing: it is a file, or a folder that holds
# anything and not $MARKER, so this did not make it (#423). Its junctions would be deleted and its
# mod-list.json overwritten, or with -Clean the whole of it.
# A folder of $Player, a player's mod directory, is refused first, empty, missing or marked
# (#454): the game loads its mods from it.
function Get-ModDirectoryRefusal {
    param([Parameter(Mandatory)] [string] $Path, [string[]] $Player = @())
    # A full path, without a trailing separator, compared in any case: one folder, however spelt.
    $full = { param([string] $p) [IO.Path]::GetFullPath($p).TrimEnd('\', '/') }
    foreach ($p in $Player) {
        if ((& $full $Path) -ieq (& $full $p)) {
            return "Refusing -ModDirectory $Path`: it is a player's mod directory, $p, which the game loads its mods from. " +
                'A run would put these mods there and -Clean would delete it, empty or not. Name a new or empty folder of its own.'
        }
    }
    if (-not (Test-Path -LiteralPath $Path)) { return }
    $isFolder = Test-Path -LiteralPath $Path -PathType Container
    if ($isFolder -and (Test-Path -LiteralPath (Join-Path $Path $MARKER) -PathType Leaf)) { return }
    if ($isFolder -and -not (Get-ChildItem -LiteralPath $Path -Force | Select-Object -First 1)) { return }
    "Refusing -ModDirectory $Path`: it is $($isFolder ? "a folder that holds files and no $MARKER" : 'a file'), so dev-launch.ps1 did not make it. " +
        'A run would delete its junctions and overwrite its mod-list.json, and -Clean would delete it. Name a new or empty folder.'
}

# The player's mod directories a run must not take (#454): the Steam build's, under %APPDATA%,
# and the mods folder at the root of the install whose Factorio.exe this starts,
# <root>\bin\x64\Factorio.exe, where a zip install keeps its mods (docs/factorio-facts.md,
# *Read*). No game found, as for a -Clean on a machine without one, gives the first alone.
function Get-PlayerModDirectory {
    param([string] $FactorioExe)
    if ($env:APPDATA) { Join-Path $env:APPDATA 'Factorio' 'mods' }
    $exe = try { Resolve-FactorioExe -Path $FactorioExe } catch { $null }
    if ($exe) { Join-Path (Split-Path (Split-Path (Split-Path $exe -Parent) -Parent) -Parent) 'mods' }
}

# The file names of the mods in $ModDirectory that a run did not put there: a zip named
# <name>_<version>.zip that is not among $Copied, the file names it copied or found there with
# their bytes, compared as Test-FileNameIn compares them; and every folder, whatever its name, as a
# run puts none there but its junctions. A junction is not named, as Remove-ModJunctions deletes
# it; a symbolic link to a folder is, as a folder.
function Get-UnnamedMod {
    param([Parameter(Mandatory)] [string] $ModDirectory, [string[]] $Copied = @())
    foreach ($item in Get-ChildItem -LiteralPath $ModDirectory -Force | Sort-Object Name) {
        if ($item.PSIsContainer) {
            if ($item.LinkType -cne 'Junction') { $item.Name }
        }
        elseif ($item.Name -match '\A.+_\d+\.\d+\.\d+\.zip\z' -and -not (Test-FileNameIn $item.Name $Copied)) { $item.Name }
    }
}

# Whether $Names holds $Name exactly, character by character, on every system. A file system's
# own folding is not .NET's: NTFS keeps mod-<U+1E9B>_1.0.0.zip and mod-<U+1E60>_1.0.0.zip apart,
# which OrdinalIgnoreCase takes for one name, and -in, by the culture, skips a soft hyphen. So a
# list line names only the file under its exact name, and a mod whose file name changed only in
# case since the run that listed it is refused, or named, as a zip by hand.
function Test-FileNameIn {
    param([string] $Name, [string[]] $Names)
    foreach ($n in $Names) { if ([string]::Equals($Name, $n, [StringComparison]::Ordinal)) { return $true } }
    $false
}

# The file names of the zips $ModDirectory's list says a run copied there: a bare name ending .zip,
# so a line naming another folder deletes nothing.
function Get-CopiedZip {
    param([Parameter(Mandatory)] [string] $ModDirectory)
    $list = Join-Path $ModDirectory $COPIED
    if (-not (Test-Path -LiteralPath $list -PathType Leaf)) { return }
    Get-Content -LiteralPath $list | Where-Object { $_ -match '\A[^\\/:*?"<>|]+\.zip\z' }
}

if ($SelfTest) {
    $temp = Join-Path ([IO.Path]::GetTempPath()) "dev-launch-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    New-Item -ItemType Directory -Path $temp | Out-Null
    # This script run on $Folder with $Arguments; its exit code, what it wrote to stdout and to
    # stderr apart (#429), and both in the order written. A line the child wrote to stderr reaches
    # this as an ErrorRecord, and one it wrote to stdout as a string. Both are read as UTF-8, which
    # the child starts in as it shares this console, so a name past the console's code page
    # reaches this whole and a case matches it whole (PR #607's review, turn 6, Codex 14).
    $run = {
        param([string] $Folder, [string[]] $Arguments)
        $was = [Console]::OutputEncoding
        [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
        try { $lines = @(& pwsh -NoProfile -File $PSCommandPath -ModDirectory $Folder @Arguments 2>&1) }
        finally { [Console]::OutputEncoding = $was }
        $code = $LASTEXITCODE
        $isErr = { $args[0] -is [Management.Automation.ErrorRecord] }
        @{ Code = $code; Said = ($lines | ForEach-Object { "$_" } | Out-String)
           Out = ($lines | Where-Object { -not (& $isErr $_) } | ForEach-Object { "$_" } | Out-String)
           Err = ($lines | Where-Object { & $isErr $_ } | ForEach-Object { "$_" } | Out-String) }
    }
    # A run refused as $Refusal says: exit 1, the whole refusal in one line on stderr, and nothing
    # on stdout, where a caller reading a run's result would take it for output (#429). An empty
    # $Refusal, a folder not refused, is no refusal: every string contains ''.
    $refused = {
        param([hashtable] $Got, [string] $Refusal)
        $Refusal -ne '' -and $Got.Code -eq 1 -and $Got.Err.Contains($Refusal) -and $Got.Out.Trim() -eq ''
    }
    # A folder of a player's mods: a zip and a mod-list.json, no marker.
    $theirs = {
        param([string] $Name)
        $folder = Join-Path $temp $Name
        New-Item -ItemType Directory -Path $folder | Out-Null
        Set-Content -LiteralPath (Join-Path $folder 'some-mod_1.0.0.zip') -Value 'zip'
        Set-Content -LiteralPath (Join-Path $folder 'mod-list.json') -Value '{"mods":[]}'
        $folder
    }
    $both = { param([string] $Folder) (Test-Path -LiteralPath (Join-Path $Folder 'some-mod_1.0.0.zip')) -and (Test-Path -LiteralPath (Join-Path $Folder 'mod-list.json')) }
    # A case passes on one output, $true (#419). Any other output fails it, saying
    # why: [bool] of two values or more is true whatever they are.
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
    # A game that is no game: Factorio.exe is text, which no system starts, and data/ holds no
    # bundled mod. A run on it gets as far as the launch, having built the mod directory, and fails
    # there; so no game is needed or started.
    $fakeGame = {
        $game = Join-Path $temp 'game'
        New-Item -ItemType Directory -Path (Join-Path $game 'bin/x64'), (Join-Path $game 'data') -Force | Out-Null
        $exe = Join-Path $game 'bin/x64/Factorio.exe'; Set-Content -LiteralPath $exe -Value 'not a program'
        $exe
    }
    # A mod zip of version 1.0.0 whose info.json gives $Name, in a folder of its own: a zip and
    # not a directory, as a junction cannot be made on every system CI runs.
    $modZip = {
        param([string] $Name = 'some-mod')
        $key = $Name -replace '[^\w-]', '-'
        $source = Join-Path $temp "mod-source-$key"
        New-Item -ItemType Directory -Path (Join-Path $source 'mod') | Out-Null
        Set-Content -LiteralPath (Join-Path $source 'mod/info.json') -Value (@{ name = $Name; version = '1.0.0' } | ConvertTo-Json)
        $zip = Join-Path $temp "$($key)_1.0.0.zip"
        [IO.Compression.ZipFile]::CreateFromDirectory($source, $zip)
        $zip
    }
    # A player's mod directory, $Folder, for the game at $Exe: a run and -Clean each refuse it,
    # naming it, empty and then holding the marker, and it is left as it was (#454).
    $playerRefused = {
        param([string] $Folder, [string] $Exe)
        $refusal = Get-ModDirectoryRefusal $Folder -Player @(Get-PlayerModDirectory -FactorioExe $Exe)
        $said = @(foreach ($marked in $false, $true) {
                if ($marked) { Set-Content -LiteralPath (Join-Path $Folder $MARKER) -Value 'made by dev-launch.ps1' }
                & $run $Folder @('-FactorioExe', $Exe, 'some-mod')
                & $run $Folder @('-FactorioExe', $Exe, '-Clean')
            })
        $kept = Test-Path -LiteralPath (Join-Path $Folder $MARKER) -PathType Leaf
        $kept -and $refusal -and $refusal.Contains("it is a player's mod directory") -and
            @($said | Where-Object { & $refused $_ $refusal }).Count -eq 4
    }
    $cases = @(
        @{ Name = $leakCase; Test = { $null; $false } }
        @{ Name = 'a case passes on one $true; two values, a string or none fail it, and say so (#419)'; Test = {
            (& $judgeCase { $true }) -eq $true -and (& $judgeCase { $false }) -eq $false -and
                "$(& $judgeCase { $null; $true } 6>&1)" -ceq '    gave 2 values, not one [bool] False' -and
                "$(& $judgeCase { 'x' } 6>&1)" -ceq '    gave String, not a [bool] False' -and "$(& $judgeCase { } 6>&1)" -ceq '    gave 0 values, not one [bool] False' }}
        @{ Name = 'a run marks the folder it makes before the launch: on a game that cannot start, it leaves the marker, the zip and a mod-list.json, and a second run takes the folder (#423)'; Test = {
            $exe = & $fakeGame; $zip = & $modZip
            $folder = Join-Path $temp 'built'
            $first = & $run $folder @('-FactorioExe', $exe, $zip)
            $marked = Test-Path -LiteralPath (Join-Path $folder $MARKER) -PathType Leaf
            $built = & $both $folder
            $second = & $run $folder @('-FactorioExe', $exe, $zip)
            $first.Code -ne 0 -and $first.Said.Contains("mod dir    : $folder") -and $marked -and $built -and
                $second.Code -ne 0 -and -not $second.Said.Contains('Refusing -ModDirectory') -and $second.Said.Contains("mod dir    : $folder") } }
        @{ Name = 'a run cut short while it builds, before mod-list.json, has marked the folder first, and a second run takes it (#423)'; Test = {
            # A mod whose info.json names it bad/name: the zip's copy, to bad/name_1.0.0.zip in a
            # folder bad/ that is not there, fails after the folder is made and before
            # Write-ModList, which the marker followed until #423.
            $exe = & $fakeGame; $zip = & $modZip 'bad/name'
            $folder = Join-Path $temp 'cut'
            $first = & $run $folder @('-FactorioExe', $exe, $zip)
            $marked = Test-Path -LiteralPath (Join-Path $folder $MARKER) -PathType Leaf
            $listed = Test-Path -LiteralPath (Join-Path $folder 'mod-list.json')
            $second = & $run $folder @('-FactorioExe', $exe, $zip)
            $first.Code -ne 0 -and -not $first.Said.Contains('mod dir    :') -and $marked -and -not $listed -and
                $second.Code -ne 0 -and -not $second.Said.Contains('Refusing -ModDirectory') } }
        # The refusal cases below, through $refused, look for the whole refusal, which is longer
        # than any console is wide: a message wrapped at the width, as a thrown one is, fails them
        # on any machine.
        @{ Name = 'a run refuses a folder holding a zip and a mod-list.json and no marker, says why in one piece on stderr and nothing on stdout, and leaves both files'; Test = {
            $folder = & $theirs 'run'
            $got = & $run $folder @('some-mod')
            (& $refused $got (Get-ModDirectoryRefusal $folder)) -and (& $both $folder) } }
        @{ Name = '-Clean refuses that folder too, says why in one piece on stderr and nothing on stdout, and leaves both files'; Test = {
            $folder = & $theirs 'clean'
            $got = & $run $folder @('-Clean')
            (& $refused $got (Get-ModDirectoryRefusal $folder)) -and (& $both $folder) } }
        @{ Name = '-Clean refuses a file named as the mod directory, says it is a file in one piece on stderr, and leaves it'; Test = {
            $file = Join-Path $temp 'a-file.txt'; Set-Content -LiteralPath $file -Value 'x'
            $refusal = Get-ModDirectoryRefusal $file
            $got = & $run $file @('-Clean')
            $refusal.Contains('it is a file') -and (& $refused $got $refusal) -and (Test-Path -LiteralPath $file -PathType Leaf) } }
        @{ Name = 'a folder whose one file is hidden is not empty: a run and -Clean refuse it, say why, and leave the file (#430)'; Test = {
            # Hidden as the system it runs on reads it: by a leading dot off Windows, and by the
            # Hidden attribute on Windows. A listing without -Force must not see it, or the case
            # holds nothing.
            $folder = Join-Path $temp 'hidden'; New-Item -ItemType Directory -Path $folder | Out-Null
            $file = Join-Path $folder '.hidden-file'; Set-Content -LiteralPath $file -Value 'x'
            if ($IsWindows) { $item = Get-Item -LiteralPath $file -Force; $item.Attributes = $item.Attributes -bor [IO.FileAttributes]::Hidden }
            $unseen = -not (Get-ChildItem -LiteralPath $folder | Select-Object -First 1)
            $refusal = Get-ModDirectoryRefusal $folder
            $ran = & $run $folder @('some-mod')
            $cleaned = & $run $folder @('-Clean')
            $unseen -and [bool] $refusal -and (& $refused $ran $refusal) -and (& $refused $cleaned $refusal) -and (Test-Path -LiteralPath $file -PathType Leaf) } }
        @{ Name = '-Clean removes a folder holding the marker, its zip and its mod-list.json'; Test = {
            $folder = & $theirs 'made'
            Set-Content -LiteralPath (Join-Path $folder $MARKER) -Value 'made by dev-launch.ps1'
            $got = & $run $folder @('-Clean')
            $got.Code -eq 0 -and $got.Said.Contains("removed $folder") -and -not (Test-Path -LiteralPath $folder) } }
        @{ Name = 'a run and -Clean refuse the Steam build''s mod directory under %APPDATA%, empty and holding the marker, and leave it (#454)'; Test = {
            $exe = & $fakeGame
            $folder = Join-Path $env:APPDATA 'Factorio/mods'; New-Item -ItemType Directory -Path $folder -Force | Out-Null
            & $playerRefused $folder $exe } }
        @{ Name = 'a run and -Clean refuse the mods folder of the install whose Factorio.exe it starts, empty and holding the marker, and leave it (#454)'; Test = {
            $exe = & $fakeGame
            $folder = Join-Path $temp 'game/mods'; New-Item -ItemType Directory -Path $folder -Force | Out-Null
            & $playerRefused $folder $exe } }
        @{ Name = 'a player''s mod directory in another spelling, other case, a trailing separator or a relative path, is refused too (#454)'; Test = {
            $exe = & $fakeGame
            $folder = Join-Path $temp 'game/mods'; New-Item -ItemType Directory -Path $folder -Force | Out-Null
            $spellings = @($folder.ToUpperInvariant(), "$folder$([IO.Path]::DirectorySeparatorChar)", [IO.Path]::GetRelativePath((Get-Location).Path, $folder))
            $got = @(foreach ($s in $spellings) { & $run $s @('-FactorioExe', $exe, '-Clean') })
            $ok = @($got | Where-Object { & $refused $_ "it is a player's mod directory" })
            $ok.Count -eq 3 -and (Test-Path -LiteralPath $folder -PathType Container) } }
        @{ Name = 'a new folder, an empty one and one holding the marker are not refused; -Clean of a new one says there is nothing'; Test = {
            $empty = Join-Path $temp 'empty'; New-Item -ItemType Directory -Path $empty | Out-Null
            $made = & $theirs 'made-too'; Set-Content -LiteralPath (Join-Path $made $MARKER) -Value 'x'
            $new = Join-Path $temp 'new'
            $nothing = & $run $new @('-Clean')
            -not (Get-ModDirectoryRefusal $new) -and -not (Get-ModDirectoryRefusal $empty) -and -not (Get-ModDirectoryRefusal $made) -and
                $nothing.Code -eq 0 -and $nothing.Said.Contains("nothing to clean at $new") } }
        @{ Name = 'a run keeps each zip and folder put there by hand and names each by its file name before the launch as loading, two zips of one mod and a folder of a mod given among them, and no other file (#571)'; Test = {
            $exe = & $fakeGame; $zip = & $modZip 'given-mod'
            $folder = Join-Path $temp 'by-hand'
            New-Item -ItemType Directory -Path $folder, (Join-Path $folder 'plain-mod'), (Join-Path $folder 'dated_mod_1.2.3'), (Join-Path $folder 'given-mod') | Out-Null
            # notes.zip has no version in its name, so it is no mod, and not named.
            foreach ($f in $MARKER, 'mod-settings.dat', 'notes.zip', 'EditorExtensions_2.5.2.zip', 'FNEI_0.4.6.zip', 'flib_0.16.5.zip', 'flib_0.17.0.zip', 'helmod_2.2.14.zip') {
                Set-Content -LiteralPath (Join-Path $folder $f) -Value 'x'
            }
            # As the game leaves it after a run that loaded them: it names them.
            Set-Content -LiteralPath (Join-Path $folder 'mod-list.json') -Value '{"mods":[{"name":"flib","enabled":true},{"name":"plain-mod","enabled":true}]}'
            $got = & $run $folder @('-FactorioExe', $exe, $zip)
            $lines = @($got.Out -split '\r?\n' | Where-Object { $_ -match '^also loads' })
            $kept = @('EditorExtensions_2.5.2.zip', 'FNEI_0.4.6.zip', 'flib_0.16.5.zip', 'helmod_2.2.14.zip' | Where-Object { (Get-Content -LiteralPath (Join-Path $folder $_) -Raw -ErrorAction SilentlyContinue) -match '^x' })
            $lines.Count -eq 1 -and $lines[0].StartsWith('also loads : dated_mod_1.2.3, EditorExtensions_2.5.2.zip, flib_0.16.5.zip, flib_0.17.0.zip, FNEI_0.4.6.zip, given-mod, helmod_2.2.14.zip, plain-mod (') -and
                $kept.Count -eq 4 -and (Test-Path -LiteralPath (Join-Path $folder 'given-mod_1.0.0.zip')) -and
                (Test-Path -LiteralPath (Join-Path $folder 'plain-mod') -PathType Container) } }
        @{ Name = 'a zip a run copied is deleted by the next run, which was not given it, and a list line naming a file outside the folder, or a file there no zip, deletes nothing (#571)'; Test = {
            $exe = & $fakeGame; $first = & $modZip 'first-mod'; $second = & $modZip 'second-mod'
            $folder = Join-Path $temp 'two-runs'
            $null = & $run $folder @('-FactorioExe', $exe, $first)
            $outside = Join-Path $temp 'outside_1.0.0.zip'; Set-Content -LiteralPath $outside -Value 'x'
            Add-Content -LiteralPath (Join-Path $folder $COPIED) -Value '..\outside_1.0.0.zip', '../outside_1.0.0.zip', $outside, $MARKER
            $got = & $run $folder @('-FactorioExe', $exe, $second)
            $got.Said.Contains("mod dir    : $folder") -and $got.Said -cnotmatch 'also loads' -and
                (Test-Path -LiteralPath (Join-Path $folder $MARKER)) -and
                -not (Test-Path -LiteralPath (Join-Path $folder 'first-mod_1.0.0.zip')) -and
                (Test-Path -LiteralPath (Join-Path $folder 'second-mod_1.0.0.zip')) -and (Test-Path -LiteralPath $outside) -and
                ((Get-Content -LiteralPath (Join-Path $folder $COPIED)) -join ',') -ceq 'second-mod_1.0.0.zip' } }
        @{ Name = 'a zip by hand under the file name of one to copy is refused with exit 1 and left, the folder unchanged; with the same bytes, as from before the list or given as its own source, it is neither copied nor listed, and stays (#571)'; Test = {
            $exe = & $fakeGame; $zip = & $modZip 'clash-mod'
            $folder = Join-Path $temp 'clash'
            New-Item -ItemType Directory -Path $folder | Out-Null
            Set-Content -LiteralPath (Join-Path $folder $MARKER) -Value 'made by dev-launch.ps1'
            $there = Join-Path $folder 'clash-mod_1.0.0.zip'; Set-Content -LiteralPath $there -Value 'by hand'
            $got = & $run $folder @('-FactorioExe', $exe, $zip)
            # The refusal comes before anything there changes: the marker too keeps its bytes.
            $left = (Get-Content -LiteralPath $there -Raw) -match '^by hand' -and -not (Test-Path -LiteralPath (Join-Path $folder $COPIED)) -and
                (Get-Content -LiteralPath (Join-Path $folder $MARKER) -Raw) -match '\Amade by dev-launch\.ps1\s*\z'
            Copy-Item -LiteralPath $zip -Destination $there -Force
            $same = & $run $folder @('-FactorioExe', $exe, $zip)
            $unlisted = -not (Get-Content -LiteralPath (Join-Path $folder $COPIED) -Raw)
            # Given as its own source, then not given: it stays, and is named.
            $self = & $run $folder @('-FactorioExe', $exe, $there)
            $after = & $run $folder @('-FactorioExe', $exe, (& $modZip 'other-mod'))
            (& $refused $got "it holds clash-mod_1.0.0.zip, which dev-launch.ps1 did not copy there") -and $left -and
                $same.Said.Contains("mod dir    : $folder") -and $unlisted -and $self.Said.Contains("mod dir    : $folder") -and
                $after.Said -cmatch 'also loads : clash-mod_1\.0\.0\.zip \(' -and (Test-Path -LiteralPath $there) } }
        @{ Name = 'a zip the list names is copied over by the next run given its mod rebuilt, not refused (#571)'; Test = {
            $exe = & $fakeGame; $zip = & $modZip 'rebuilt-mod'
            $folder = Join-Path $temp 'rebuilt'
            $null = & $run $folder @('-FactorioExe', $exe, $zip)
            $archive = [IO.Compression.ZipFile]::Open($zip, 'Update'); $null = $archive.CreateEntry('mod/rebuilt.txt'); $archive.Dispose()
            $got = & $run $folder @('-FactorioExe', $exe, $zip)
            $got.Said.Contains("mod dir    : $folder") -and
                (Get-FileHash -LiteralPath (Join-Path $folder 'rebuilt-mod_1.0.0.zip')).Hash -eq (Get-FileHash -LiteralPath $zip).Hash } }
        @{ Name = 'a zip is listed once copied: a run whose second copy fails leaves the first listed alone (#571)'; Test = {
            # zz/listed_1.0.0.zip goes to a folder zz/ that is not there, so its copy, after
            # good-mod's in name order, fails.
            $exe = & $fakeGame; $good = & $modZip 'good-mod'; $bad = & $modZip 'zz/listed'
            $folder = Join-Path $temp 'listed-once'
            $got = & $run $folder @('-FactorioExe', $exe, $good, $bad)
            $got.Code -ne 0 -and ((Get-Content -LiteralPath (Join-Path $folder $COPIED)) -join ',') -ceq 'good-mod_1.0.0.zip' } }
        @{ Name = 'a list line in other case does not name the zip there, so its rebuilt mod is refused, not copied over it, on every system (#571)'; Test = {
            $exe = & $fakeGame; $zip = & $modZip 'case-mod'
            $folder = Join-Path $temp 'case'
            $null = & $run $folder @('-FactorioExe', $exe, $zip)
            Set-Content -LiteralPath (Join-Path $folder $COPIED) -Value 'CASE-MOD_1.0.0.zip'
            # The mod rebuilt: other bytes, under the same file name.
            $archive = [IO.Compression.ZipFile]::Open($zip, 'Update'); $null = $archive.CreateEntry('mod/rebuilt.txt'); $archive.Dispose()
            $got = & $run $folder @('-FactorioExe', $exe, $zip)
            (& $refused $got 'it holds case-mod_1.0.0.zip, which dev-launch.ps1 did not copy there') -and
                (Get-FileHash -LiteralPath (Join-Path $folder 'case-mod_1.0.0.zip')).Hash -ne (Get-FileHash -LiteralPath $zip).Hash } }
        @{ Name = 'a zip by hand of a mod given, with its bytes and its file name in other case, is left and named, on every system (#571)'; Test = {
            $exe = & $fakeGame; $zip = & $modZip 'upper-mod'
            $folder = Join-Path $temp 'upper'
            New-Item -ItemType Directory -Path $folder | Out-Null
            Set-Content -LiteralPath (Join-Path $folder $MARKER) -Value 'made by dev-launch.ps1'
            Copy-Item -LiteralPath $zip -Destination (Join-Path $folder 'UPPER-MOD_1.0.0.zip')
            $got = & $run $folder @('-FactorioExe', $exe, $zip)
            $got.Said.Contains("mod dir    : $folder") -and $got.Said.Contains('also loads : UPPER-MOD_1.0.0.zip (') } }
        @{ Name = 'a list line a letter .NET folds and NTFS does not apart does not name the zip by hand, which is refused, not overwritten (#571)'; Test = {
            # mod-<U+1E9B> and mod-<U+1E60>: one name to OrdinalIgnoreCase, two files on NTFS.
            $exe = & $fakeGame; $zip = & $modZip "mod-$([char]0x1E60)"
            $folder = Join-Path $temp 'fold'
            New-Item -ItemType Directory -Path $folder | Out-Null
            Set-Content -LiteralPath (Join-Path $folder $MARKER) -Value 'made by dev-launch.ps1'
            $there = Join-Path $folder "mod-$([char]0x1E60)_1.0.0.zip"; Set-Content -LiteralPath $there -Value 'by hand'
            Set-Content -LiteralPath (Join-Path $folder $COPIED) -Value "mod-$([char]0x1E9B)_1.0.0.zip" -Encoding utf8
            $got = & $run $folder @('-FactorioExe', $exe, $zip)
            (& $refused $got "it holds mod-$([char]0x1E60)_1.0.0.zip, which dev-launch.ps1 did not copy there") -and
                (Get-Content -LiteralPath $there -Raw) -match '^by hand' } }
        @{ Name = 'a list line in other case does not delete the zip by hand under its own case, which is kept and named (#571)'; Test = {
            $exe = & $fakeGame; $zip = & $modZip 'beside-mod'
            $folder = Join-Path $temp 'keep-case'
            New-Item -ItemType Directory -Path $folder | Out-Null
            Set-Content -LiteralPath (Join-Path $folder $MARKER) -Value 'made by dev-launch.ps1'
            $there = Join-Path $folder 'keep-mod_1.0.0.zip'; Set-Content -LiteralPath $there -Value 'by hand'
            Set-Content -LiteralPath (Join-Path $folder $COPIED) -Value 'KEEP-MOD_1.0.0.zip'
            $got = & $run $folder @('-FactorioExe', $exe, $zip)
            $got.Said.Contains('also loads : keep-mod_1.0.0.zip (') -and (Get-Content -LiteralPath $there -Raw) -match '^by hand' } }
        @{ Name = 'a zip by hand whose name differs in case from a listed zip given is not taken for it: where the file system folds the two, it is refused, not overwritten, and elsewhere named (#571)'; Test = {
            $exe = & $fakeGame; $zip = & $modZip 'fold-mod'
            $folder = Join-Path $temp 'fold-listed'
            New-Item -ItemType Directory -Path $folder | Out-Null
            Set-Content -LiteralPath (Join-Path $folder $MARKER) -Value 'made by dev-launch.ps1'
            $there = Join-Path $folder 'FOLD-MOD_1.0.0.zip'; Set-Content -LiteralPath $there -Value 'by hand'
            Set-Content -LiteralPath (Join-Path $folder $COPIED) -Value 'fold-mod_1.0.0.zip'
            $folds = Test-Path -LiteralPath (Join-Path $folder 'fold-mod_1.0.0.zip')
            $got = & $run $folder @('-FactorioExe', $exe, $zip)
            $said = if ($folds) { & $refused $got 'it holds a file the name fold-mod_1.0.0.zip reaches, spelled otherwise there, which dev-launch.ps1 did not copy there' }
                else { $got.Said.Contains('also loads : FOLD-MOD_1.0.0.zip (') }
            $said -and (Get-Content -LiteralPath $there -Raw) -match '^by hand' } }
        @{ Name = 'a refusal names no file a .NET fold guesses: given mod-<U+1E9B> beside MOD-<U+1E9B> and mod-<U+1E60> by hand, it names the given name, and both keep their bytes (#571)'; Test = {
            # OrdinalIgnoreCase takes all three names for one; NTFS takes the given one for
            # MOD-<U+1E9B> alone.
            $exe = & $fakeGame; $zip = & $modZip "mod-$([char]0x1E9B)"
            $folder = Join-Path $temp 'fold-guess'
            New-Item -ItemType Directory -Path $folder | Out-Null
            Set-Content -LiteralPath (Join-Path $folder $MARKER) -Value 'made by dev-launch.ps1'
            $upper = Join-Path $folder "MOD-$([char]0x1E9B)_1.0.0.zip"; Set-Content -LiteralPath $upper -Value 'by hand, upper'
            $dot = Join-Path $folder "mod-$([char]0x1E60)_1.0.0.zip"; Set-Content -LiteralPath $dot -Value 'by hand, dot'
            $folds = Test-Path -LiteralPath (Join-Path $folder "mod-$([char]0x1E9B)_1.0.0.zip")
            $got = & $run $folder @('-FactorioExe', $exe, $zip)
            $said = if ($folds) { & $refused $got "it holds a file the name mod-$([char]0x1E9B)_1.0.0.zip reaches, spelled otherwise there, which dev-launch.ps1 did not copy there" }
                else { $got.Said.Contains("mod dir    : $folder") }
            $said -and (Get-Content -LiteralPath $upper -Raw) -match '^by hand, upper' -and (Get-Content -LiteralPath $dot -Raw) -match '^by hand, dot' } }
        @{ Name = 'a list line holding a soft hyphen does not name the zip without one, so the zip by hand under that name is refused, not overwritten (#571)'; Test = {
            $exe = & $fakeGame; $zip = & $modZip 'softmod'
            $folder = Join-Path $temp 'soft'
            New-Item -ItemType Directory -Path $folder | Out-Null
            Set-Content -LiteralPath (Join-Path $folder $MARKER) -Value 'made by dev-launch.ps1'
            $there = Join-Path $folder 'softmod_1.0.0.zip'; Set-Content -LiteralPath $there -Value 'by hand'
            # In the file's own case, so the soft hyphen alone sets them apart.
            Set-Content -LiteralPath (Join-Path $folder $COPIED) -Value "soft$([char]0xAD)mod_1.0.0.zip"
            $got = & $run $folder @('-FactorioExe', $exe, $zip)
            (& $refused $got 'it holds softmod_1.0.0.zip, which dev-launch.ps1 did not copy there') -and
                (Get-Content -LiteralPath $there -Raw) -match '^by hand' } }
        @{ Name = 'a run prints no such line where the folder holds only the mod given, its own zip of the run before and the files the script and the game write (#571)'; Test = {
            $exe = & $fakeGame; $zip = & $modZip 'our-mod'
            $folder = Join-Path $temp 'only-ours'
            $null = & $run $folder @('-FactorioExe', $exe, $zip)
            Set-Content -LiteralPath (Join-Path $folder 'mod-settings.dat') -Value 'x'
            $got = & $run $folder @('-FactorioExe', $exe, $zip)
            $got.Said.Contains("mod dir    : $folder") -and $got.Said -cnotmatch 'also loads' } }
        @{ Name = 'a run deletes a junction put there by hand and does not name it, keeps and names a symbolic link to a folder, tried off Windows, and names a folder whatever its name (#571)'; Test = {
            $exe = & $fakeGame; $zip = & $modZip 'beside-links'
            $folder = Join-Path $temp 'linked'; $source = Join-Path $temp 'linked-source'; $link = Join-Path $folder 'linked-mod'
            New-Item -ItemType Directory -Path $folder, $source, (Join-Path $folder 'base') | Out-Null
            Set-Content -LiteralPath (Join-Path $folder $MARKER) -Value 'made by dev-launch.ps1'
            New-Item -ItemType $(if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }) -Path $link -Target $source | Out-Null
            $got = & $run $folder @('-FactorioExe', $exe, $zip)
            $left = Test-Path -LiteralPath $link
            if ($left) { Remove-Item -LiteralPath $link -Force }
            $left -eq (-not $IsWindows) -and (Test-Path -LiteralPath $source) -and
                $got.Said.Contains("also loads : $((@('base') + @(if (-not $IsWindows) { 'linked-mod' })) -join ', ') (") } }
    )
    $failures = 0
    $n = 0
    # A scratch %APPDATA%, which each run started here inherits, so no case reaches the player's.
    $appData = $env:APPDATA
    $env:APPDATA = Join-Path $temp 'appdata'
    try {
        foreach ($c in $cases) {
            $n++
            $ok = try { & $judgeCase $c.Test } catch { Write-Host "    threw: $($_.Exception.Message)"; $false }
            if ($c.Name -ceq $leakCase) { $ok = -not $ok }
            Write-Host ("self-test {0}/{1}: {2} -- {3}" -f $n, $cases.Count, $c.Name, $(if ($ok) { 'ok' } else { 'FAILED' }))
            if (-not $ok) { $failures++ }
        }
    }
    finally {
        $env:APPDATA = $appData
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Host ''
    if ($failures) { Write-Host "FAILED - self-test: $failures of $($cases.Count) case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $($cases.Count) cases."
    exit 0
}

if (-not $ModDirectory) { $ModDirectory = Join-Path ([IO.Path]::GetTempPath()) 'dev-launch-mods' }
$ModDirectory = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ModDirectory)

# Before anything in it changes, for a run and for -Clean alike (#423). Written whole, not thrown:
# the error view wraps a thrown message at the console's width, breaking the path inside it.
$refusal = Get-ModDirectoryRefusal -Path $ModDirectory -Player @(Get-PlayerModDirectory -FactorioExe $FactorioExe)
if ($refusal) { [Console]::Error.WriteLine($refusal); exit 1 }

if ($Clean) {
    if (Test-Path -LiteralPath $ModDirectory) {
        Remove-ModJunctions -ModDirectory $ModDirectory
        Remove-Item -LiteralPath $ModDirectory -Recurse -Force
        Write-Host "removed $ModDirectory"
    }
    else { Write-Host "nothing to clean at $ModDirectory" }
    exit 0
}
if (-not $Mods) { throw 'Name the mods to launch with: mod directories, zips, or directories of them. Or -Clean.' }

$exe = Resolve-FactorioExe -Path $FactorioExe
$bundled = Get-BundledMods -FactorioExe $exe
try { $enabled = Resolve-BundledSelection -Requested @($With -split ',' | ForEach-Object Trim | Where-Object { $_ }) -Bundled $bundled }
catch { throw "-With $($_.Exception.Message)" }
$rows = @(Get-HarnessMods -Path $Mods)
$copies = [ordered]@{}
foreach ($r in $rows | Where-Object { $_.Kind -ne 'directory' }) { $copies["$($r.Name)_$($r.Version).zip"] = $r.Path }

# Before anything there changes: a zip the run did not copy, under the file name of one it is to
# copy, would be overwritten. One with the same bytes is left as it is, neither copied nor listed,
# so it stays the next run too: as a zip an earlier run copied into a folder from before the list,
# or a zip there given as its own source. A zip is the run's own only where a file there is spelled
# exactly as the list line: where the file system folds case, the copy would overwrite a file whose
# name differs in case from the line.
$same = @()
if (Test-Path -LiteralPath $ModDirectory -PathType Container) {
    $ours = @(Get-CopiedZip -ModDirectory $ModDirectory)
    $present = @(Get-ChildItem -LiteralPath $ModDirectory -File -Force | ForEach-Object Name)
    foreach ($file in $copies.Keys) {
        $there = Join-Path $ModDirectory $file
        if (-not (Test-Path -LiteralPath $there -PathType Leaf)) { continue }
        if ((Test-FileNameIn $file $ours) -and (Test-FileNameIn $file $present)) { continue }
        # A file reached under another spelling is not named: which entry the file system folds to
        # is its own to say, and a .NET fold can name another (PR #607's review, turn 5, Codex 13).
        $name = if (Test-FileNameIn $file $present) { $file } else { "a file the name $file reaches, spelled otherwise there" }
        if ((Get-FileHash -LiteralPath $there).Hash -ne (Get-FileHash -LiteralPath $copies[$file]).Hash) {
            [Console]::Error.WriteLine("Refusing -ModDirectory $ModDirectory`: it holds $name, which dev-launch.ps1 did not copy there, and the run would overwrite it with $($copies[$file]). Move it out of the folder, or give it as a mod. A folder an earlier dev-launch.ps1 built, before it listed its zips in $COPIED, holds its copies unlisted: delete those, or run -Clean.")
            exit 1
        }
        $same += $file
    }
}

New-Item -ItemType Directory -Path $ModDirectory -Force | Out-Null
# These junctions outlive the script, since the game needs them while it runs, so a warning goes
# where whoever finds this directory later will see it. Written first: it marks the folder as this
# script's (#423), so a run cut short below leaves one the next run still takes.
@"
This directory is generated by dev-launch.ps1, from grado-factorio-tools.

DO NOT delete it with ``Remove-Item -Recurse`` from Windows PowerShell 5.1, or with any tool that
follows reparse points. The mod folders here are JUNCTIONS pointing into the mods' sources, and 5.1
recurses through them: it would delete the sources, not just these links.

To remove it safely:

    pwsh -File $PSCommandPath -Clean -ModDirectory "$ModDirectory"
"@ | Set-Content -LiteralPath (Join-Path $ModDirectory $MARKER) -Encoding utf8

# Rebuilt every run, so a mod renamed or removed cannot linger as a stale link or zip; a zip is
# deleted only where the list says a run copied it, under its exact name: a list line's path, on
# Windows, would reach a file whose name differs in case.
Remove-ModJunctions -ModDirectory $ModDirectory
$ours = @(Get-CopiedZip -ModDirectory $ModDirectory)
foreach ($onDisk in @(Get-ChildItem -LiteralPath $ModDirectory -File -Force)) {
    if (Test-FileNameIn $onDisk.Name $ours) { Remove-Item -LiteralPath $onDisk.FullName -Force }
}
# Each zip is listed once copied, so the list names no file the run did not put there, a run cut
# short among the copies too.
$list = Join-Path $ModDirectory $COPIED
Set-Content -LiteralPath $list -Value $null -NoNewline
$links = @{}
foreach ($r in $rows | Where-Object { $_.Kind -eq 'directory' }) { $links[$r.Name] = $r.Path }
foreach ($file in $copies.Keys) {
    if ($file -cin $same) { continue }
    Copy-Item -LiteralPath $copies[$file] -Destination (Join-Path $ModDirectory $file)
    Add-Content -LiteralPath $list -Value $file -Encoding utf8
}
if ($links.Count) { New-ModJunctions -ModDirectory $ModDirectory -Links $links }
Write-ModList -ModDirectory $ModDirectory -Bundled $bundled -EnabledBundled $enabled -Mods @($rows | ForEach-Object Name)
$unnamed = @(Get-UnnamedMod -ModDirectory $ModDirectory -Copied @($copies.Keys))

Write-Host "mods       : $(($rows | ForEach-Object { "$($_.Name) ($($_.Kind))" }) -join ', ')"
Write-Host "bundled    : $(if ($enabled) { $enabled -join ', ' } else { 'none (base only)' })"
Write-Host "mod dir    : $ModDirectory"
Write-Host "game       : $exe"
if ($unnamed) { Write-Host "also loads : $($unnamed -join ', ') (in the mod directory, not put there by this run; the game enables a mod mod-list.json does not name)" }
Write-Host ''
Write-Host 'Restart the game to pick up prototype, recipe or locale edits.'
Write-Host ''

# From a scratch directory holding steam_appid.txt: the Steam API reads it from the WORKING
# directory, not from beside the executable, and then skips the relaunch through Steam that would
# drop --mod-directory. 427520 is Factorio's Steam app id.
$launchDir = Join-Path ([IO.Path]::GetTempPath()) 'dev-launch'
New-Item -ItemType Directory -Path $launchDir -Force | Out-Null
'427520' | Set-Content -LiteralPath (Join-Path $launchDir 'steam_appid.txt') -Encoding ascii -NoNewline

$proc = Start-Process -FilePath $exe -ArgumentList @('--mod-directory', (ConvertTo-NativeArgument $ModDirectory)) -WorkingDirectory $launchDir -PassThru  # strict-lists: one
Write-Host "launched Factorio (pid $($proc.Id))"

if ($Wait) {
    $proc.WaitForExit()
    Write-Host "Factorio exited with code $($proc.ExitCode)"
    exit $proc.ExitCode
}
exit 0
