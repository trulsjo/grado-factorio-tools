<#
.SYNOPSIS
    Lists the versions in the shared mod store that no set links to, and with -Remove deletes them.
    Exit 0 means the store was read, or is not there yet, and what was asked was done: with -Remove,
    each version listed as unused is gone, or a set links to it by now.

.DESCRIPTION
    WHY (grado-factorio-tools#650). fetch-mods.ps1 keeps one copy of each mod version in a store
    every project shares, and removes none: once a project moves a pin, the old version stays. The
    store's layout is in that script's header.

    LISTING IS THE DEFAULT, AND CHANGES NOTHING. It prints each version no set links to, with its
    source and size, and then the total. It also prints each set on record that is gone or cannot be
    read, each .staging- folder, and each entry it does not know as a copy.

    WHAT HOLDS A VERSION is a link to it in a set folder the store has on record. A set is GONE
    where its folder is not there and the root of its path, a drive or a share, is: it holds
    nothing, and -Remove deletes its record. A set CANNOT BE READ where that root is not there, or
    where its folder, a link in it or its record cannot be read, or where the record names no full
    path. The record says which folder and not which versions, so while one set cannot be read,
    -Remove deletes nothing, names it and exits 1. Bring the set back, or have it forgotten with
    -Forget.

    WHAT -Remove DOES. Each unused version is renamed into a .staging- folder of the store, the sets
    are read again, and it is deleted if there is still no link to it, or put back if there is one.
    One whose place is taken by then, as by a fetch, is left in that folder and named, and the exit
    is 1. One that cannot be renamed, as on Windows with a file held open, is named and left whole,
    the others are still removed, and the exit is 1. A run that is killed can leave the version it
    was at in that folder, as `unused`, whole or in part: move it back if a set needs it.

    WHAT IT LEAVES ALONE. A .staging- folder, which is a fetch or a -Remove at work or one that was
    killed: its `old` or `unused` can be the only copy of a mod. An entry that is a link, whose
    source.json it cannot read, or whose name is not the one fetch-mods.ps1 gives that source.
    Nothing outside the store is deleted: of a link inside a version, the link alone goes.

    WHAT IT CANNOT SEE. A link into the store from a folder no fetch put on record, as one made by
    hand. A project folder that was moved or renamed: its set reads as gone, and holds nothing until
    its next fetch. Off Windows, a drive that is not mounted leaves its mount point there, so a set
    on it reads as gone. And a fetch at work at the same time: one that found a version whole just
    before the rename here can make its link just after the delete. That link leads nowhere, which
    the load harness stops on and names, and the next fetch repairs. One that fills a set folder
    anew just as its record is deleted leaves that set off the record until its next fetch. So run
    no fetch beside -Remove. And a .sets swapped for a link just after the last reading: a record is
    then deleted where that link leads.

.PARAMETER StoreDirectory
    The store. Defaults to the one fetch-mods.ps1 uses, by Get-DefaultModStore in mod-store-lib.ps1.
    A folder that holds neither a .sets folder nor a copy with a source.json is refused, and so is a
    store whose .sets is a link.

.PARAMETER Remove
    Delete each version no set links to, and the record of each set that is gone.

.PARAMETER Forget
    A set's folder, as the listing prints it, or the path of a record that names none. Deletes that
    set's record and no version, so that the next run judges without it. One that is not on record
    is refused, and so is one that is there and can be read, as the versions it links to would be
    unused without its record; and -Remove beside it. A set that comes back is on record again at
    its next fetch, and until then holds nothing.

.PARAMETER SelfTest
    Prove what is listed, removed and left, on stores made in a temporary folder, never the real
    one. It needs git, and no network. A case that cannot be run on this system says why, and is
    counted as skipped.

.EXAMPLE
    pwsh -File scripts/prune-mod-store.ps1
    pwsh -File scripts/prune-mod-store.ps1 -Remove

.EXAMPLE
    pwsh -File scripts/prune-mod-store.ps1 -Forget E:\old-project\.mod-cache\krastorio2
#>

#Requires -Version 7
[CmdletBinding()]
param(
    [string] $StoreDirectory,
    [switch] $Remove,
    [string] $Forget,
    [switch] $SelfTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'mod-store-lib.ps1')
. (Join-Path $PSScriptRoot 'git-environment-lib.ps1')

function Test-SameFolder {
    <#  Whether two paths, the links in them followed, are one folder: spelled alike, or made at the
        same instant, as one folder is by its Windows short name or a mapped drive. Two folders that
        keep one time, as after a restore, are taken for one: that keeps a version too many, and
        deletes none.  #>
    param([Parameter(Mandatory)] [string] $One, [Parameter(Mandatory)] [string] $Other)

    $first, $second = $One, $Other
    if (Test-SamePath $first $second) { return $true }
    [IO.Directory]::Exists($first) -and [IO.Directory]::Exists($second) -and
        [IO.Directory]::GetCreationTimeUtc($first) -eq [IO.Directory]::GetCreationTimeUtc($second)
}

function Get-MissingRoot {
    <#  The drive or share $Path stands on, or leads to by a link, where that is not there; else
        nothing.  #>
    param([Parameter(Mandatory)] [string] $Path)

    # Its own first: Get-RealPath throws on a drive that is not there, and does not say which.
    $root = [IO.Path]::GetPathRoot($Path)
    if ([IO.Directory]::Exists($root)) { $root = [IO.Path]::GetPathRoot((Get-RealPath $Path)) }
    if (-not [IO.Directory]::Exists($root)) { $root }
}

function Get-StoreEntry {
    <#  What stands in the store beside .sets, each with its Kind: 'copy', with its Record;
        'staging', the work folder of a fetch or a removal; or 'unknown'.  #>
    param([Parameter(Mandatory)] [string] $StoreDirectory)

    foreach ($item in [IO.DirectoryInfo]::new($StoreDirectory).GetFileSystemInfos() | Sort-Object Name) {
        if ($item.Name -ceq '.sets') { continue }
        $kind = 'unknown'
        $record = $null
        if ($item -is [IO.DirectoryInfo] -and -not $item.LinkTarget) {
            if ($item.Name -like '.staging-*') { $kind = 'staging' }
            else {
                try {
                    $record = [IO.File]::ReadAllText((Join-Path $item.FullName 'source.json')) | ConvertFrom-Json # strict-lists: one
                    if ($item.Name -ceq (Get-StoreCopyName -Record $record)) { $kind = 'copy' }
                }
                catch { Write-Verbose "$($item.FullName): $($_.Exception.Message)" }
            }
        }
        [pscustomobject]@{ Kind = $kind; Name = $item.Name; Path = $item.FullName; Record = $record; Changed = $item.LastWriteTimeUtc }
    }
}

function Get-PathStop {
    <#  Each place $Path, a full path, passes, by its own path: every folder on the way, and every
        link, which is then followed. Off Windows a .. behind a link is taken from where the link
        leads, as the system takes it; Windows takes it off the text first. Past a place that is not
        there, as a copy moved aside, it goes on by the names alone. Throws at a link this user may
        not read, or one to a drive that is not there, as either can lead to anything. $Targets
        keeps what each place links to, for one reading of the sets: most of their paths are the
        same.  #>
    param([Parameter(Mandatory)] [string] $Path, [Parameter(Mandatory)] [AllowEmptyCollection()] [Collections.Generic.Dictionary[string, string]] $Targets)

    # The names still to come, the next one on top.
    $names = [Collections.Generic.Stack[string]]::new()
    $links = 0
    $from = $IsWindows ? [IO.Path]::GetFullPath($Path) : $Path
    while ($from -or $names.Count) {
        if ($from) {
            # A path starts at its root, its names before what was left of the one that led here.
            $at = [IO.Path]::GetPathRoot($from)
            if (-not [IO.Directory]::Exists($at)) { throw "$at is not there" }
            $split = $from.Substring($at.Length).Split([char[]] ([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar), [StringSplitOptions]::RemoveEmptyEntries)
            for ($i = $split.Count - 1; $i -ge 0; $i--) { $names.Push($split[$i]) }
            $from = $null
            continue
        }
        $in = $at
        $name = $names.Pop()
        if ($name -ceq '.') { continue }
        if ($name -ceq '..') { $at = [IO.Path]::GetDirectoryName($in) ?? $in; continue }
        $at = [IO.Path]::Combine($in, $name)
        $at
        if (-not $Targets.ContainsKey($at)) {
            $place = [IO.DirectoryInfo]::new($at)
            $Targets[$at] = $place.LinkTarget
            # A link this user may not read says so only when it is opened. -1 is of no place.
            if (-not $place.LinkTarget -and [int] $place.Attributes -ne -1 -and $place.Attributes.HasFlag([IO.FileAttributes]::ReparsePoint)) { $null = $place.GetFileSystemInfos() }
        }
        $target = $Targets[$at]
        if ($target) {
            if (++$links -gt 40) { throw "$Path leads through more than 40 links" }
            $from = $IsWindows ? [IO.Path]::GetFullPath($target, $in) : [IO.Path]::Combine($in, $target)
        }
    }
}

function Get-RecordedSet {
    <#  Each set the store has on record: Folder, as the record names it, or the record's own path
        where it names none; State, 'here', 'gone' or 'unreadable'; Why, for the last; Holds, the
        names of the copies its links lead to; and File, the record. Throws where .sets is a link,
        at each reading, as it can be swapped for one during a run.  #>
    param([Parameter(Mandatory)] [string] $StoreDirectory)

    $records = Join-Path $StoreDirectory '.sets'
    # Its records would be deleted where the link leads.
    $led = [IO.DirectoryInfo]::new($records).LinkTarget
    if ($led) { throw "the store at $StoreDirectory is refused: its .sets is a link, to $led, and nothing outside the store is to be deleted." }
    if (-not (Test-Path -LiteralPath $records)) { return }
    $store = Get-RealPath $StoreDirectory
    $targets = [Collections.Generic.Dictionary[string, string]]::new([StringComparer]::Ordinal)
    # Whether a folder is the store, asked once for each: the links of all sets lead to few. By its
    # exact spelling, as @{} would take store and Store for one.
    $isStore = [Collections.Generic.Dictionary[string, bool]]::new([StringComparer]::Ordinal)
    foreach ($file in [IO.Directory]::GetFiles($records)) {
        $set = [pscustomobject]@{ Folder = $file; State = 'unreadable'; Why = ''; Holds = @(); File = $file }
        try {
            $folder = [IO.File]::ReadAllText($file).Trim("`r", "`n")
            if (-not [IO.Path]::IsPathFullyQualified($folder)) { throw 'the record names no full path' }
            $set.Folder = $folder
            try { $entries = [IO.DirectoryInfo]::new($folder).GetFileSystemInfos() }
            catch [IO.DirectoryNotFoundException] {
                $missing = Get-MissingRoot $folder
                if ($missing) { throw "$missing is not there" }
                $set.State = 'gone'
                $set
                continue
            }
            $set.Holds = @(foreach ($entry in $entries) {
                    if (-not $entry.LinkTarget -and -not ($entry -is [IO.DirectoryInfo] -and $entry.Attributes.HasFlag([IO.FileAttributes]::ReparsePoint))) { continue }
                    # Each stop just in the store is a copy the link needs, the last or one that
                    # leads on. None ends the walk, as a copy made at the store's own instant is
                    # taken for the store.
                    foreach ($at in Get-PathStop $entry.FullName $targets) {
                        $above = [IO.Path]::GetDirectoryName($at)
                        if (-not $above) { continue }
                        if (-not $isStore.ContainsKey($above)) { $isStore[$above] = Test-SameFolder $above $store }
                        if ($isStore[$above]) { [IO.Path]::GetFileName($at) }
                    }
                })
            $set.State = 'here'
        }
        catch { $set.Why = $_.Exception.GetBaseException().Message }
        $set
    }
}

function Test-Held {
    <#  Whether a set holds the copy named $Name.  #>
    param([Parameter(Mandatory)] [string] $Name, [object[]] $Sets)

    [bool] @($Sets | ForEach-Object { $_.Holds } | Where-Object { Test-SamePath $_ $Name })
}

function Get-FolderSize {
    <#  The bytes of the files under $Path, those behind a link not counted.  #>
    param([Parameter(Mandatory)] [string] $Path)

    $all = [IO.EnumerationOptions]@{ RecurseSubdirectories = $true; AttributesToSkip = 'ReparsePoint' }
    $sum = [long] 0
    foreach ($file in [IO.DirectoryInfo]::new($Path).EnumerateFiles('*', $all)) { $sum += $file.Length }
    $sum
}

function Format-Size {
    param([Parameter(Mandatory)] [long] $Bytes)

    if ($Bytes -lt 1KB) { return "$Bytes bytes" }
    $unit, $by = if ($Bytes -lt 1MB) { 'KB', 1KB } else { 'MB', 1MB }
    ($Bytes / $by).ToString('0.0', [cultureinfo]::InvariantCulture) + " $unit"
}

function Format-Age {
    param([Parameter(Mandatory)] [datetime] $Since)

    $age = [datetime]::UtcNow - $Since
    if ($age.TotalDays -ge 1) { return "$([math]::Floor($age.TotalDays)) day(s)" }
    if ($age.TotalHours -ge 1) { return "$([math]::Floor($age.TotalHours)) hour(s)" }
    "$([math]::Max(0, [math]::Floor($age.TotalMinutes))) minute(s)"
}

function Remove-UnusedCopy {
    <#  Delete $Copy unless a set links to it by now. $Known is what the sets held at the first
        reading. Returns Done, whether it is gone or held, and Say, what became of it.  #>
    param([Parameter(Mandatory)] [object] $Copy, [Parameter(Mandatory)] [string] $StoreDirectory, [string[]] $Known)

    $answer = { param([bool] $done, [string] $say) [pscustomobject]@{ Done = $done; Say = $say } }
    $name = $Copy.Name
    $work = New-WorkDirectory -Parent $StoreDirectory
    $aside = Join-Path $work 'unused'
    try { Move-Folder -Path $Copy.Path -Destination $aside }
    catch {
        Remove-Item -LiteralPath $work -Force -ErrorAction SilentlyContinue
        if (-not (Test-Path -LiteralPath $Copy.Path)) { return & $answer $true "gone already: $name" }
        return & $answer $false "not removed: $name -- it could not be moved, as where a file in it is open, and was left whole: $($_.Exception.GetBaseException().Message)"
    }
    $held = $false
    try {
        $sets = @(Get-RecordedSet -StoreDirectory $StoreDirectory)
        $unread = $sets | Where-Object State -EQ 'unreadable' | Select-Object -First 1 | ForEach-Object Folder
        # A Windows short name is not read back once the folder is moved. One that was not there at
        # the first reading and leads nowhere now can be this copy's: the next run sees whose it is.
        $short = @($sets | ForEach-Object { $_.Holds } | Where-Object { $_ -match '~' -and $_ -notin $Known -and -not (Test-Path -LiteralPath (Join-Path $StoreDirectory $_)) })
        $held = $short -or (Test-Held -Name $name -Sets $sets)
    }
    catch { $unread = $_.Exception.GetBaseException().Message }
    if ($unread -or $held) {
        try { Move-Folder -Path $aside -Destination $Copy.Path }
        catch {
            # What stands there can be a copy a fetch made anew, or a part of one, and the one moved
            # aside can be the only whole one. So it is never deleted here.
            return & $answer $false "not removed: $name -- it could not be put back; it is whole at $aside, move it to $($Copy.Path)$(if (Test-Path -LiteralPath $Copy.Path) { ', in place of what stands there, or delete this one if a fetch has made a whole copy there' })"
        }
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
        if ($unread) { return & $answer $false "not removed: $name -- it is in its place, as a set cannot be read by now: $unread" }
        return & $answer $true "kept: $name, as a set links to it by now"
    }
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $work) { return & $answer $false "not removed: $name -- not all of it could be deleted; what is left is no mod, at $work" }
    & $answer $true "removed: $name"
}

function Invoke-Prune {
    <#  List the store, and with -Remove delete what no set links to, or with -Forget one set's
        record. Returns the exit code. Throws where the store is refused or cannot be read.  #>
    param([Parameter(Mandatory)] [string] $StoreDirectory, [switch] $Remove, [string] $Forget)

    $there = Test-Path -LiteralPath $StoreDirectory
    $missing = if (-not $there) { Get-MissingRoot $StoreDirectory }
    if ($missing) { throw "the store at $StoreDirectory cannot be read: $missing is not there." }
    if (-not $there -and -not $Forget) {
        Write-Host "OK - the store at $StoreDirectory is empty: no fetch has made it yet."
        return 0
    }
    if ($there -and -not (Test-Path -LiteralPath $StoreDirectory -PathType Container)) { throw "$StoreDirectory is no mod store: it is a file." }
    $entries = @(if ($there) { Get-StoreEntry -StoreDirectory $StoreDirectory })
    $copies = @($entries | Where-Object Kind -EQ 'copy')
    $sets = @(if ($there) { Get-RecordedSet -StoreDirectory $StoreDirectory })
    if ($there -and -not $copies -and -not (Test-Path -LiteralPath (Join-Path $StoreDirectory '.sets') -PathType Container)) {
        throw "$StoreDirectory is no mod store: it holds neither a .sets folder nor a copy with a source.json."
    }

    if ($Forget) {
        $folder = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($Forget, $PWD.ProviderPath))
        # As it was printed too: a full path has a Windows short name in it written out.
        $known = @($sets | Where-Object { (Test-SamePath $_.Folder $Forget) -or (Test-SamePath ([IO.Path]::TrimEndingDirectorySeparator($_.Folder)) $folder) })
        if (-not $known) { throw "$folder is not on record in the store at $StoreDirectory." }
        if ($known | Where-Object State -EQ 'here') { throw "$folder is there and can be read, so its record stays: without it, the versions it links to would be taken for unused." }
        foreach ($set in $known) { [IO.File]::Delete($set.File) }
        Write-Host "OK - forgot $folder. No version was removed."
        return 0
    }

    Write-Host "prune-mod-store: the store at $StoreDirectory -- $($copies.Count) version(s), $($sets.Count) set(s) on record"
    $unused = @($copies | Where-Object { -not (Test-Held -Name $_.Name -Sets $sets) })
    $total = [long] 0
    foreach ($copy in $unused) {
        $size = Get-FolderSize -Path $copy.Path
        $total += $size
        $record = $copy.Record
        Write-Host "  unused: $($record.Name) $($record.Version), $(Format-Size $size), from $($record.Source) $("$($record.Url) $($record.Tag)".Trim())"
    }
    Write-Host "  $($unused.Count) unused, $(Format-Size $total) in all"
    foreach ($set in $sets | Where-Object State -EQ 'gone') { Write-Host "  set gone, so it holds nothing: $($set.Folder)" }
    $unread = @($sets | Where-Object State -EQ 'unreadable')
    foreach ($set in $unread) { Write-Host "  set cannot be read: $($set.Folder) -- $($set.Why)" }
    foreach ($entry in $entries | Where-Object Kind -EQ 'staging') {
        $aside = @('old', 'unused' | Where-Object { Test-Path -LiteralPath (Join-Path $entry.Path $_) })
        $holds = if ($aside) { "holds a copy that was moved aside, $($aside -join ' and '), maybe the only one" } else { 'holds no copy that was moved aside' }
        Write-Host "  left alone: $($entry.Name), a fetch or a removal at work or one that was killed, last changed $(Format-Age $entry.Changed) ago, $holds"
    }
    foreach ($entry in $entries | Where-Object Kind -EQ 'unknown') { Write-Host "  left alone: $($entry.Name), not known as a copy" }

    if (-not $Remove) {
        if ($unread) { Write-Host 'OK - listed. A set that cannot be read may link to a version above: -Remove deletes nothing until it can be, or is forgotten with -Forget.' }
        else { Write-Host 'OK - listed. Nothing was changed; -Remove deletes the unused.' }
        return 0
    }
    if ($unread) {
        Write-Host 'FAILED - nothing was removed, as a set cannot be read and may link to a version above. Bring it back, or give its folder to -Forget.'
        return 1
    }
    $left = 0
    foreach ($copy in $unused) {
        $answer = Remove-UnusedCopy -Copy $copy -StoreDirectory $StoreDirectory -Known @($sets | ForEach-Object { $_.Holds })
        if (-not $answer.Done) { $left++ }
        Write-Host "  $($answer.Say)"
    }
    # Read again, as a fetch may have made one of them anew.
    $last = @(Get-RecordedSet -StoreDirectory $StoreDirectory)
    $lost = @($last | Where-Object State -EQ 'unreadable')
    foreach ($set in $lost) { Write-Host "  set cannot be read by now: $($set.Folder) -- $($set.Why)" }
    foreach ($set in $last | Where-Object State -EQ 'gone') {
        if ($lost -or [IO.Directory]::Exists($set.Folder)) { continue }
        [IO.File]::Delete($set.File)
        Write-Host "  record removed: $($set.Folder)"
    }
    if ($lost) { Write-Host 'FAILED - no record was removed, as a set cannot be read by now, named above.' }
    if ($left) { Write-Host "FAILED - $left unused version(s) could not be removed, each named above." }
    if ($lost -or $left) { return 1 }
    Write-Host 'OK - each version listed as unused is gone, or is held by now.'
    0
}

# ---------------------------------------------------------------------------------------------
# Self-test
# ---------------------------------------------------------------------------------------------

function Invoke-SelfTest {
    <#  Each case makes a store of its own under one temporary folder. Returns the exit code.  #>
    param([Parameter(Mandatory)] [string] $ScriptPath)

    $temp = Join-Path ([IO.Path]::GetTempPath()) "prune-mod-store-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    $linkType = $IsWindows ? 'Junction' : 'SymbolicLink'
    # The layout is fetch-mods.ps1's, written out here; one case below holds it to that script.
    $newCopy = {
        param([string] $Store, [string] $Version, [int] $Bytes = 2048)
        $record = [ordered]@{ Name = 'm'; Version = $Version; Source = 'git'; Url = 'https://example.invalid/m.git'; Tag = "v$Version" }
        $folder = Join-Path $Store (Get-StoreCopyName -Record $record)
        New-Item -ItemType Directory -Path (Join-Path $folder 'mod') -Force | Out-Null
        [IO.File]::WriteAllText((Join-Path $folder 'source.json'), ($record | ConvertTo-Json))
        [IO.File]::WriteAllBytes((Join-Path $folder 'mod' 'data.bin'), [byte[]]::new($Bytes))
        $folder
    }
    $newRecord = {
        param([string] $Store, [string] $Folder)
        New-Item -ItemType Directory -Path (Join-Path $Store '.sets') -Force | Out-Null
        $file = Join-Path $Store '.sets' "$([guid]::NewGuid().ToString('N').Substring(0, 12)).txt"
        Set-Content -LiteralPath $file -Value $Folder -Encoding utf8
        $file
    }
    $newLink = {
        param([string] $At, [string] $To)
        New-Item -ItemType Directory -Path (Split-Path $At) -Force | Out-Null
        New-Item -ItemType $linkType -Path $At -Target $To | Out-Null
    }
    # A store with 1.0.0, linked to by project a, 2.0.0 by project b, and 3.0.0 by none.
    $newStore = {
        param([string] $Name)
        $root = Join-Path $temp $Name
        $store = Join-Path $root 'store'
        $s = @{ Root = $root; Store = $store; A = Join-Path $root 'a' '.mod-cache' 's'; B = Join-Path $root 'b' '.mod-cache' 's' }
        foreach ($version in '1.0.0', '2.0.0', '3.0.0') { $s[$version] = & $newCopy $store $version }
        & $newLink (Join-Path $s.A 'm') (Join-Path $s['1.0.0'] 'mod')
        & $newLink (Join-Path $s.B 'm') (Join-Path $s['2.0.0'] 'mod')
        $s.RecordA = & $newRecord $store $s.A
        $s.RecordB = & $newRecord $store $s.B
        $s
    }
    $prune = {
        param([string] $Store, [hashtable] $More = @{})
        $said = [Collections.Generic.List[string]]::new()
        $code = 'threw'
        try {
            foreach ($o in Invoke-Prune -StoreDirectory $Store @More 6>&1) { if ($o -is [int]) { $code = $o } else { $said.Add("$o") } }
        }
        catch { $said.Add($_.Exception.Message) }
        foreach ($line in $said) { Write-Host "    $line" }
        Write-Host "    exit $code"
        @{ Code = $code; Text = $said -join "`n" }
    }
    # Gives a folder a time of its own: two made within one tick of the clock are taken for one.
    $apart = { param([string] $Folder) [IO.Directory]::SetCreationTimeUtc($Folder, [datetime]::UtcNow.AddDays(-1)) }
    # Each file and folder under a path, with its size and when it was written. The time is asked of
    # each by its path, as a folder's own listing can show an older one on Windows.
    $listing = {
        param([string] $Path)
        @(Get-ChildItem -LiteralPath $Path -Recurse -Force | Sort-Object FullName | ForEach-Object { "$($_.FullName) $($_ -is [IO.FileInfo] ? $_.Length : '') $([IO.File]::GetLastWriteTimeUtc($_.FullName).Ticks)" }) -join "`n"
    }
    $has = { param([hashtable] $S) (@('1.0.0', '2.0.0', '3.0.0') | Where-Object { Test-Path -LiteralPath (Join-Path $S[$_] 'mod' 'data.bin') }) -join ' ' }

    $cases = [ordered]@{
        'a listing names each unused version with its source and size, and the total, and changes nothing' = {
            $s = & $newStore 'list'
            $null = & $newCopy $s.Store '4.0.0' (3 * 1MB)
            $before = & $listing $s.Root
            $r = & $prune $s.Store
            $r.Code -eq 0 -and $r.Text -match 'unused: m 3\.0\.0, 2\.\d KB, from git https://example\.invalid/m\.git v3\.0\.0' -and
                $r.Text -match 'unused: m 4\.0\.0, 3\.0 MB' -and $r.Text -match '2 unused, 3\.0 MB in all' -and
                $r.Text -notmatch 'unused: m [12]\.' -and (& $listing $s.Root) -ceq $before
        }
        '-Remove deletes the unused version, and leaves those that sets of two projects link to' = {
            $s = & $newStore 'remove'
            $before = (& $listing $s['1.0.0']) + (& $listing $s['2.0.0'])
            $r = & $prune $s.Store @{ Remove = $true }
            $r.Code -eq 0 -and (& $has $s) -ceq '1.0.0 2.0.0' -and ((& $listing $s['1.0.0']) + (& $listing $s['2.0.0'])) -ceq $before -and
                (Test-Path -LiteralPath $s.RecordA) -and (Test-Path -LiteralPath $s.RecordB) -and -not (Test-Path -LiteralPath $s['3.0.0']) -and
                -not @(Get-ChildItem -LiteralPath $s.Store -Force -Filter '.staging-*')
        }
        'a version reached by another path to the store, through a second link, or through a link in the store, is held' = {
            $s = & $newStore 'alias'
            $other = Join-Path $s.Root 'other-name'
            & $newLink $other $s.Store
            & $newLink (Join-Path $s.A 'by-other-name') (Join-Path $other (Split-Path $s['3.0.0'] -Leaf) 'mod')
            $fourth = & $newCopy $s.Store '4.0.0'
            $between = Join-Path $s.Root 'between'
            & $newLink $between (Join-Path $fourth 'mod')
            & $newLink (Join-Path $s.B 'by-a-second-link') $between
            $fifth = & $newCopy $s.Store '5.0.0'
            & $newLink (Join-Path $s.Store 'current') $fifth
            & $newLink (Join-Path $s.B 'by-a-link-in-the-store') (Join-Path $s.Store 'current' 'mod')
            $r = & $prune $s.Store @{ Remove = $true }
            $r.Code -eq 0 -and $r.Text -match ' 0 unused' -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0' -and
                (Test-Path -LiteralPath $fourth) -and (Test-Path -LiteralPath $fifth)
        }
        'a version whose mod is itself a link is held by the set that links to it' = {
            $s = & $newStore 'mod-link'
            $mod = Join-Path $s['3.0.0'] 'mod'
            Move-Item -LiteralPath $mod -Destination (Join-Path $s.Root 'kept-elsewhere')
            & $newLink $mod (Join-Path $s.Root 'kept-elsewhere')
            & $newLink (Join-Path $s.A 'm3') $mod
            $r = & $prune $s.Store @{ Remove = $true }
            $r.Code -eq 0 -and $r.Text -match ' 0 unused' -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0'
        }
        'a version a chain of links goes through on its way out of the store is held, and not moved' = {
            $s = & $newStore 'through'
            $mod = Join-Path $s['3.0.0'] 'mod'
            Move-Item -LiteralPath $mod -Destination (Join-Path $s.Root 'kept-elsewhere')
            & $newLink $mod (Join-Path $s.Root 'kept-elsewhere')
            $between = Join-Path $s.Root 'between'
            & $newLink $between $mod
            & $newLink (Join-Path $s.A 'm3') $between
            $r = & $prune $s.Store @{ Remove = $true }
            $r.Code -eq 0 -and $r.Text -match ' 0 unused' -and $r.Text -notmatch 'kept: ' -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0'
        }
        'the links of all sets are read once for each place in a reading, and anew for the next' = {
            $s = & $newStore 'once'
            foreach ($i in 1..5) { & $newLink (Join-Path $s.A "again$i") (Join-Path $s['1.0.0'] 'mod') }
            $follow = ${function:Get-PathStop}
            $seen = [Collections.Generic.List[object]]::new()
            $r = & {
                function Get-PathStop { param($Path, $Targets) $seen.Add($Targets); & $follow $Path $Targets }
                & $prune $s.Store @{ Remove = $true }
            }
            # One reading for the listing, one for 3.0.0 once it is moved aside, and the last.
            $readings = [Collections.Generic.HashSet[object]]::new($seen, [Collections.Generic.ReferenceEqualityComparer]::Instance)
            Write-Host "    $($seen.Count) links, $($readings.Count) readings"
            # What is kept is used, and the place not asked again: given another answer than the one
            # on disk, which leads to 1.0.0, the walk follows it.
            $at = [IO.Path]::GetFullPath((Join-Path $s.A 'm'))
            $kept = [Collections.Generic.Dictionary[string, string]]::new([StringComparer]::Ordinal)
            $kept[$at] = $s['2.0.0']
            $end = @(Get-PathStop $at $kept)[-1]
            Write-Host "    kept as leading to 2.0.0, it ends at $end"
            $r.Code -eq 0 -and $seen.Count -eq 21 -and $readings.Count -eq 3 -and $seen[0].ContainsKey($s.Store) -and
                (Split-Path $end -Leaf) -ceq (Split-Path $s['2.0.0'] -Leaf)
        }
        'a version made at the same instant as the store is held by the set that links to it' = {
            $s = & $newStore 'one-instant'
            $at = [IO.Directory]::GetCreationTimeUtc($s.Store)
            foreach ($path in $s['1.0.0'], (Join-Path $s['1.0.0'] 'mod')) { [IO.Directory]::SetCreationTimeUtc($path, $at) }
            $r = & $prune $s.Store @{ Remove = $true }
            $r.Code -eq 0 -and $r.Text -match ' 1 unused' -and $r.Text -notmatch 'unused: m 1\.' -and (& $has $s) -ceq '1.0.0 2.0.0'
        }
        'a second link to a version is followed where the store is given by another spelling (Windows)' = {
            if (-not $IsWindows) { Write-Host '    not run: off Windows a path without links has one spelling'; return 'not run' }
            $s = & $newStore 'spelled-link'
            $between = Join-Path $s.Root 'between'
            & $newLink $between (Join-Path $s['3.0.0'] 'mod')
            & $newLink (Join-Path $s.A 'by-a-second-link') $between
            $r = & $prune "\\?\$($s.Store)" @{ Remove = $true }
            $r.Code -eq 0 -and $r.Text -match ' 0 unused' -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0'
        }
        'a relative link in a set recorded through a link is read from where the set is (off Windows)' = {
            if ($IsWindows) { Write-Host '    not run: a junction has no relative target, and a symbolic link needs a right on Windows'; return 'not run' }
            $s = & $newStore 'relative'
            $deep = Join-Path $s.Root 'deep' 'er' 'project'
            New-Item -ItemType Directory -Path (Join-Path $deep 'set') -Force | Out-Null
            & $newLink (Join-Path $s.Root 'p') $deep
            New-Item -ItemType SymbolicLink -Path (Join-Path $deep 'set' 'm') -Target "../../../../store/$(Split-Path $s['3.0.0'] -Leaf)/mod" | Out-Null
            $null = & $newRecord $s.Store (Join-Path $s.Root 'p' 'set')
            $r = & $prune $s.Store @{ Remove = $true }
            $r.Code -eq 0 -and $r.Text -match ' 0 unused' -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0'
        }
        'a link written with .. behind another link holds the version it leads to (off Windows)' = {
            if ($IsWindows) { Write-Host '    not run: Windows takes a .. off the text, before any link'; return 'not run' }
            $s = & $newStore 'dots'
            New-Item -ItemType Directory -Path (Join-Path $s['3.0.0'] 'deep') | Out-Null
            & $newLink (Join-Path $s.Root 'jump') (Join-Path $s['3.0.0'] 'deep')
            New-Item -ItemType SymbolicLink -Path (Join-Path $s.A 'm3') -Target "$($s.Root)/./jump/../mod" | Out-Null
            $r = & $prune $s.Store @{ Remove = $true }
            $r.Code -eq 0 -and $r.Text -match ' 0 unused' -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0' -and (Test-Path -LiteralPath (Join-Path $s.A 'm3' 'data.bin'))
        }
        'a set with a link this user may not read stops -Remove, named (Windows)' = {
            if (-not $IsWindows) { Write-Host '    not run: off Windows a link is read by who can list its folder'; return 'not run' }
            $s = & $newStore 'no-link'
            $link = Join-Path $s.B 'm'
            icacls $link /L /deny '*S-1-1-0:(F)' | Out-Null
            try {
                if ([IO.DirectoryInfo]::new($link).LinkTarget) { Write-Host '    not run: this user reads a link no one may'; return 'not run' }
                $r = & $prune $s.Store @{ Remove = $true }
            }
            finally { icacls $link /L /remove:d '*S-1-1-0' | Out-Null }
            $r.Code -eq 1 -and $r.Text -match "set cannot be read: $([regex]::Escape($s.B))" -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0'
        }
        'a set whose link leads on through a second one this user may not read stops -Remove, named (Windows)' = {
            if (-not $IsWindows) { Write-Host '    not run: off Windows a link is read by who can list its folder'; return 'not run' }
            $s = & $newStore 'no-second-link'
            $between = Join-Path $s.Root 'between'
            & $newLink $between (Join-Path $s['3.0.0'] 'mod')
            & $newLink (Join-Path $s.B 'm3') $between
            icacls $between /L /deny '*S-1-1-0:(F)' | Out-Null
            try {
                if ([IO.DirectoryInfo]::new($between).LinkTarget) { Write-Host '    not run: this user reads a link no one may'; return 'not run' }
                $r = & $prune $s.Store @{ Remove = $true }
            }
            finally { icacls $between /L /remove:d '*S-1-1-0' | Out-Null }
            $r.Code -eq 1 -and $r.Text -match "set cannot be read: $([regex]::Escape($s.B))" -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0'
        }
        'a path to a drive that is not there cannot be followed (Windows)' = {
            if (-not $IsWindows) { Write-Host '    not run: off Windows there is no drive to be missing'; return 'not run' }
            # Asked of the function: Windows makes no junction to such a drive, one is left when the
            # drive goes.
            $free = 'QXYZWVUT'.ToCharArray() | Where-Object { -not [IO.Directory]::Exists("$($_):\") } | Select-Object -First 1
            $said = try { $null = Get-PathStop "$($free):\between" ([Collections.Generic.Dictionary[string, string]]::new()); 'followed' } catch { $_.Exception.Message }
            Write-Host "    $said"
            $said -ceq "$($free):\ is not there"
        }
        'one folder spelled two ways is one, and two folders are two (Windows)' = {
            if (-not $IsWindows) { Write-Host '    not run: off Windows a path without links has one spelling'; return 'not run' }
            $s = & $newStore 'spelled'
            & $apart $s.B
            (Test-SameFolder "\\?\$($s.Store)" $s.Store) -and -not (Test-SameFolder $s.A $s.B)
        }
        'the record of a set filled anew while -Remove runs stays' = {
            $s = & $newStore 'refilled'
            Remove-Item -LiteralPath (Join-Path $s.Root 'b') -Recurse -Force
            $read = ${function:Get-RecordedSet}
            $r = & {
                # The folder is back just after the last reading, the one after the last removal.
                function Get-RecordedSet {
                    param($StoreDirectory)
                    & $read -StoreDirectory $StoreDirectory
                    if (-not (Test-Path -LiteralPath $s['3.0.0']) -and -not @(Get-ChildItem -LiteralPath $s.Store -Force -Filter '.staging-*')) { New-Item -ItemType Directory -Path $s.B -Force | Out-Null }
                }
                & $prune $s.Store @{ Remove = $true }
            }
            $r.Code -eq 0 -and (Test-Path -LiteralPath $s.B) -and (Test-Path -LiteralPath $s.RecordB)
        }
        'a store is told from one whose name differs in letter case alone, whichever is read first (off Windows)' = {
            if ($IsWindows) { Write-Host '    not run: on Windows the two are one folder'; return 'not run' }
            if (Test-Path -LiteralPath (Join-Path (& $newStore 'case').Root 'Store')) { Write-Host '    not run: this folder takes the two for one'; return 'not run' }
            $held = foreach ($first in 'store', 'Store') {
                $s = & $newStore "case-first-$($first.Length)-$($first[0])"
                $other = Join-Path $s.Root 'Store'
                # These two links alone: one into store read before them would give the right answer
                # first.
                [IO.File]::Delete($s.RecordB)
                Remove-Item -LiteralPath (Join-Path $s.A 'm') -Force
                $links = @{ store = Join-Path $s['3.0.0'] 'mod'; Store2 = Join-Path (& $newCopy $other '4.0.0') 'mod' }
                & $apart $other
                # A folder is read in an order of the system's own, so each of the two is read first
                # in one of these sets.
                foreach ($name in ($first -ceq 'store' ? ('store', 'Store2') : ('Store2', 'store'))) { & $newLink (Join-Path $s.A "to-$name") $links[$name] }
                $r = & $prune $s.Store @{ Remove = $true }
                $r.Code -eq 0 -and (& $has $s) -ceq '3.0.0'
            }
            @($held).Count -eq 2 -and $held -notcontains $false
        }
        'a set that cannot be read at the last reading is named, no record is removed, and the exit is 1' = {
            $s = & $newStore 'last-loss'
            Remove-Item -LiteralPath (Join-Path $s.Root 'b') -Recurse -Force
            $read = ${function:Get-RecordedSet}
            $r = & {
                function Get-RecordedSet {
                    param($StoreDirectory)
                    # No copy but the one in use, and none moved aside: the reading after the last
                    # removal.
                    if ((& $has $s) -ceq '1.0.0' -and -not @(Get-ChildItem -LiteralPath $s.Store -Force -Filter '.staging-*')) { Set-Content -LiteralPath $s.RecordA -Value '' -Encoding utf8 }
                    & $read -StoreDirectory $StoreDirectory
                }
                & $prune $s.Store @{ Remove = $true }
            }
            $r.Code -eq 1 -and $r.Text -match "set cannot be read by now: $([regex]::Escape($s.RecordA))" -and $r.Text -match 'FAILED - no record was removed' -and
                (Test-Path -LiteralPath $s.RecordB) -and (& $has $s) -ceq '1.0.0'
        }
        'a set linked to a copy of the same name in another store does not hold this one' = {
            $s = & $newStore 'two-stores'
            $elsewhere = Join-Path $s.Root 'store-2'
            & $newLink (Join-Path $s.A 'm3') (Join-Path (& $newCopy $elsewhere '3.0.0') 'mod')
            & $apart $elsewhere
            $r = & $prune $s.Store @{ Remove = $true }
            $r.Code -eq 0 -and (& $has $s) -ceq '1.0.0 2.0.0' -and (Test-Path -LiteralPath (Join-Path $s.A 'm3' 'data.bin'))
        }
        'a set that is gone is named and holds nothing; its record goes with -Remove alone' = {
            $s = & $newStore 'gone'
            Remove-Item -LiteralPath (Join-Path $s.Root 'b') -Recurse -Force
            $listed = & $prune $s.Store
            $stays = Test-Path -LiteralPath $s.RecordB
            $r = & $prune $s.Store @{ Remove = $true }
            $named = "set gone, so it holds nothing: $([regex]::Escape($s.B))"
            $listed.Code -eq 0 -and $listed.Text -match $named -and $listed.Text -match 'unused: m 2\.0\.0' -and $stays -and
                $r.Code -eq 0 -and $r.Text -match $named -and (& $has $s) -ceq '1.0.0' -and
                -not (Test-Path -LiteralPath $s.RecordB) -and (Test-Path -LiteralPath $s.RecordA)
        }
        'a set on a drive that is not there stops -Remove, named, until it is forgotten (Windows)' = {
            if (-not $IsWindows) { Write-Host '    not run: off Windows there is no drive to be missing'; return 'not run' }
            $s = & $newStore 'no-drive'
            $free = 'QXYZWVUT'.ToCharArray() | Where-Object { -not [IO.Directory]::Exists("$($_):\") } | Select-Object -First 1
            $folder = "$($free):\p\.mod-cache\s"
            $file = & $newRecord $s.Store $folder
            $before = & $listing $s.Root
            $listed = & $prune $s.Store
            $r = & $prune $s.Store @{ Remove = $true }
            $same = (& $listing $s.Root) -ceq $before
            $named = "set cannot be read: $([regex]::Escape($folder)) -- $($free):\\ is not there"
            $f = & $prune $s.Store @{ Forget = $folder }
            $kept = (& $has $s) -ceq '1.0.0 2.0.0 3.0.0' -and (Test-Path -LiteralPath $s.RecordA) -and (Test-Path -LiteralPath $s.RecordB)
            $next = & $prune $s.Store @{ Remove = $true }
            $listed.Code -eq 0 -and $listed.Text -match $named -and $r.Code -eq 1 -and $r.Text -match $named -and $same -and
                $f.Code -eq 0 -and -not (Test-Path -LiteralPath $file) -and $kept -and $next.Code -eq 0 -and (& $has $s) -ceq '1.0.0 2.0.0'
        }
        'a set whose folder cannot be listed stops -Remove, named' = {
            $s = & $newStore 'no-list'
            if ($IsWindows) { icacls $s.B /deny '*S-1-1-0:(RD)' | Out-Null } else { chmod 000 $s.B }
            try {
                $can = try { $null = [IO.Directory]::GetFileSystemEntries($s.B); $true } catch { $false }
                if ($can) { Write-Host '    not run: this user lists a folder no one may'; return 'not run' }
                $r = & $prune $s.Store @{ Remove = $true }
            }
            finally { if ($IsWindows) { icacls $s.B /remove:d '*S-1-1-0' | Out-Null } else { chmod 755 $s.B } }
            $r.Code -eq 1 -and $r.Text -match "set cannot be read: $([regex]::Escape($s.B))" -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0'
        }
        'a record that names no folder stops -Remove, named by its own path, which -Forget takes' = {
            $s = & $newStore 'no-name'
            $file = & $newRecord $s.Store ''
            $r = & $prune $s.Store @{ Remove = $true }
            $kept = & $has $s
            $f = & $prune $s.Store @{ Forget = $file }
            $r.Code -eq 1 -and $r.Text -match "set cannot be read: $([regex]::Escape($file))" -and $kept -ceq '1.0.0 2.0.0 3.0.0' -and
                $f.Code -eq 0 -and -not (Test-Path -LiteralPath $file)
        }
        '-Forget takes a folder as the listing prints it, and with a separator at its end' = {
            $s = & $newStore 'as-printed'
            $end = [IO.Path]::DirectorySeparatorChar
            $gone = Join-Path $s.Root 'gone'
            $files = @((& $newRecord $s.Store "$gone$end"), (& $newRecord $s.Store "$gone-2"))
            if ($IsWindows) { $files += & $newRecord $s.Store 'C:\PROGRA~1\prune-mod-store-not-there' }
            $given = @("$gone$end", "$gone-2$end") + @(if ($IsWindows) { 'C:\PROGRA~1\prune-mod-store-not-there' })
            $codes = @($given | ForEach-Object { (& $prune $s.Store @{ Forget = $_ }).Code })
            -not @($codes | Where-Object { $_ -cne 0 }) -and -not @($files | Where-Object { Test-Path -LiteralPath $_ })
        }
        '-Forget of a folder that is not on record is refused, and one that is loses its record alone' = {
            $s = & $newStore 'forget'
            $before = & $listing $s.Root
            $r = & $prune $s.Store @{ Forget = Join-Path $s.Root 'c' }
            $same = (& $listing $s.Root) -ceq $before
            Remove-Item -LiteralPath (Join-Path $s.Root 'a') -Recurse -Force
            $f = & $prune $s.Store @{ Forget = "$($s.A)$([IO.Path]::DirectorySeparatorChar)" }
            $r.Code -ceq 'threw' -and $r.Text -match 'is not on record' -and $same -and $f.Code -eq 0 -and
                -not (Test-Path -LiteralPath $s.RecordA) -and (Test-Path -LiteralPath $s.RecordB) -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0'
        }
        '-Forget of a set that is there and can be read is refused, and its versions stay held' = {
            $s = & $newStore 'forget-here'
            $before = & $listing $s.Root
            $f = & $prune $s.Store @{ Forget = $s.A }
            $same = (& $listing $s.Root) -ceq $before
            $r = & $prune $s.Store @{ Remove = $true }
            $f.Code -ceq 'threw' -and $f.Text -match 'is there and can be read, so its record stays' -and $same -and $r.Code -eq 0 -and (& $has $s) -ceq '1.0.0 2.0.0'
        }
        'a link made after the sets were first read keeps its version, put back whole' = {
            $s = & $newStore 'late-link'
            $before = & $listing (Join-Path $s['3.0.0'] 'mod')
            $move = ${function:Move-Folder}
            $r = & {
                # The link is made just before the first rename, which is after the first read.
                function Move-Folder {
                    param($Path, $Destination)
                    $late = Join-Path $s.A 'late'
                    if (-not (Test-Path -LiteralPath $late)) { & $newLink $late (Join-Path $s['3.0.0'] 'mod') }
                    & $move -Path $Path -Destination $Destination
                }
                & $prune $s.Store @{ Remove = $true }
            }
            $r.Code -eq 0 -and $r.Text -match 'kept: m_3\.0\.0' -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0' -and
                (& $listing (Join-Path $s['3.0.0'] 'mod')) -ceq $before -and -not @(Get-ChildItem -LiteralPath $s.Store -Force -Filter '.staging-*')
        }
        'a link made late by the short name of a version keeps it, and one that led nowhere before keeps none (Windows)' = {
            if (-not $IsWindows) { Write-Host '    not run: off Windows a folder has no short name'; return 'not run' }
            $s = & $newStore 'late-short'
            # mklink, as New-Item writes the long name.
            cmd /c mklink /J "$(Join-Path $s.B 'dead')" "$(Join-Path $s.Store 'NOTHER~1' 'mod')" | Out-Null
            $short = @(cmd /c dir /x /ad $s.Store | ForEach-Object { if ($_ -match '\s(\S+~\S+)\s+m_3\.0\.0') { $Matches[1] } })
            if (-not $short) { Write-Host '    not run: this volume gives no short names'; return 'not run' }
            $move = ${function:Move-Folder}
            $late = Join-Path $s.A 'late'
            $r = & {
                function Move-Folder {
                    param($Path, $Destination)
                    if (-not (Test-Path -LiteralPath $late)) { cmd /c mklink /J $late "$(Join-Path $s.Store $short[0] 'mod')" | Out-Null }
                    & $move -Path $Path -Destination $Destination
                }
                & $prune $s.Store @{ Remove = $true }
            }
            $kept = & $has $s
            [IO.Directory]::Delete($late)
            $next = & $prune $s.Store @{ Remove = $true }
            $r.Code -eq 0 -and $r.Text -match 'kept: m_3\.0\.0' -and $kept -ceq '1.0.0 2.0.0 3.0.0' -and $next.Code -eq 0 -and (& $has $s) -ceq '1.0.0 2.0.0'
        }
        'a set that cannot be read at the second reading keeps the version, put back whole' = {
            $s = & $newStore 'late-loss'
            $move = ${function:Move-Folder}
            $r = & {
                function Move-Folder {
                    param($Path, $Destination)
                    Set-Content -LiteralPath $s.RecordB -Value '' -Encoding utf8
                    & $move -Path $Path -Destination $Destination
                }
                & $prune $s.Store @{ Remove = $true }
            }
            $r.Code -eq 1 -and $r.Text -match 'not removed: m_3\.0\.0\S* -- it is in its place, as a set cannot be read by now' -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0'
        }
        'a copy that cannot be put back is said to be whole where it is, and the exit is 1' = {
            $s = & $newStore 'not-back'
            $move = ${function:Move-Folder}
            $r = & {
                function Move-Folder {
                    param($Path, $Destination)
                    if ($Path -like '*unused') { throw 'refused here' }
                    & $newLink (Join-Path $s.A 'late') (Join-Path $s['3.0.0'] 'mod')
                    & $move -Path $Path -Destination $Destination
                }
                & $prune $s.Store @{ Remove = $true }
            }
            $aside = @(Get-ChildItem -LiteralPath $s.Store -Force -Filter '.staging-*' | ForEach-Object { Join-Path $_.FullName 'unused' })
            $r.Code -eq 1 -and $aside.Count -eq 1 -and $r.Text.Contains("it is whole at $($aside[0])") -and (Test-Path -LiteralPath (Join-Path $aside[0] 'mod' 'data.bin'))
        }
        'a copy whose place is taken by a folder that is no whole copy is said to be whole where it is, and the exit is 1' = {
            $right = foreach ($taken in 'empty', 'no-mod', 'empty-mod') {
                $s = & $newStore "taken-$taken"
                $sourceJson = [IO.File]::ReadAllText((Join-Path $s['3.0.0'] 'source.json'))
                $move = ${function:Move-Folder}
                $r = & {
                    function Move-Folder {
                        param($Path, $Destination)
                        & $move -Path $Path -Destination $Destination
                        if ($Destination -like '*unused') {
                            # A junction is made to a folder that is there alone, so its folder goes
                            # after it.
                            $gone = Join-Path $s['3.0.0'] 'mod'
                            New-Item -ItemType Directory -Path $gone | Out-Null
                            & $newLink (Join-Path $s.A 'late') $gone
                            if ($taken -cne 'empty-mod') { [IO.Directory]::Delete($gone) }
                            if ($taken -cne 'empty') { [IO.File]::WriteAllText((Join-Path $s['3.0.0'] 'source.json'), $sourceJson) }
                        }
                    }
                    & $prune $s.Store @{ Remove = $true }
                }
                $aside = @(Get-ChildItem -LiteralPath $s.Store -Force -Filter '.staging-*' | ForEach-Object { Join-Path $_.FullName 'unused' })
                $r.Code -eq 1 -and $r.Text -notmatch 'kept: ' -and $aside.Count -eq 1 -and $r.Text.Contains("it is whole at $($aside[0])") -and
                    $r.Text -match 'in place of what stands there' -and (Test-Path -LiteralPath (Join-Path $aside[0] 'mod' 'data.bin'))
            }
            @($right).Count -eq 3 -and $right -notcontains $false
        }
        'a copy a fetch made anew in the place of the one moved aside stays, and the other is named and left' = {
            $s = & $newStore 'made-anew'
            $move = ${function:Move-Folder}
            $r = & {
                function Move-Folder {
                    param($Path, $Destination)
                    & $move -Path $Path -Destination $Destination
                    if ($Destination -like '*unused') {
                        [IO.File]::WriteAllText((Join-Path (& $newCopy $s.Store '3.0.0') 'mod' 'new.txt'), 'x')
                        & $newLink (Join-Path $s.A 'late') (Join-Path $s['3.0.0'] 'mod')
                    }
                }
                & $prune $s.Store @{ Remove = $true }
            }
            $aside = @(Get-ChildItem -LiteralPath $s.Store -Force -Filter '.staging-*' | ForEach-Object { Join-Path $_.FullName 'unused' })
            $r.Code -eq 1 -and $r.Text -notmatch 'kept: ' -and $aside.Count -eq 1 -and $r.Text.Contains("it is whole at $($aside[0])") -and
                (Test-Path -LiteralPath (Join-Path $s['3.0.0'] 'mod' 'new.txt')) -and (Test-Path -LiteralPath (Join-Path $aside[0] 'mod' 'data.bin'))
        }
        'a version that is gone before it is moved is said to be gone already' = {
            $s = & $newStore 'gone-already'
            $move = ${function:Move-Folder}
            $r = & {
                function Move-Folder {
                    param($Path, $Destination)
                    Remove-Item -LiteralPath $Path -Recurse -Force
                    & $move -Path $Path -Destination $Destination
                }
                & $prune $s.Store @{ Remove = $true }
            }
            $r.Code -eq 0 -and $r.Text -match 'gone already: m_3\.0\.0' -and (& $has $s) -ceq '1.0.0 2.0.0' -and -not @(Get-ChildItem -LiteralPath $s.Store -Force -Filter '.staging-*')
        }
        'a version that cannot all be deleted is said to be left, where it is, and the exit is 1' = {
            $s = & $newStore 'part-deleted'
            $move = ${function:Move-Folder}
            $stuck = @{}
            try {
                $r = & {
                    function Move-Folder {
                        param($Path, $Destination)
                        & $move -Path $Path -Destination $Destination
                        $mod = Join-Path $Destination 'mod'
                        if ($IsWindows) { $stuck.File = [IO.File]::Open((Join-Path $mod 'data.bin'), 'Open', 'Read', 'Read') } else { chmod 555 $mod; $stuck.Folder = $mod }
                    }
                    & $prune $s.Store @{ Remove = $true }
                }
            }
            finally { if ($IsWindows) { $stuck.File?.Dispose() } elseif ($stuck.Folder -and (Test-Path -LiteralPath $stuck.Folder)) { chmod 755 $stuck.Folder } }
            $aside = @(Get-ChildItem -LiteralPath $s.Store -Force -Filter '.staging-*')
            if (-not $IsWindows -and -not $aside) { Write-Host '    not run: this user deletes from a folder no one may write in'; return 'not run' }
            $r.Code -eq 1 -and $aside.Count -eq 1 -and $r.Text.Contains("what is left is no mod, at $($aside[0].FullName)") -and $r.Text -notmatch 'removed: m_3\.0\.0\S*(\r?\n|$)' -and
                (& $has $s) -ceq '1.0.0 2.0.0'
        }
        'a .staging- folder is listed with its age and the copy moved aside in it, and stays whole' = {
            $s = & $newStore 'staging'
            foreach ($name in 'old', 'new', 'unused') {
                $folder = Join-Path $s.Store ".staging-$name"
                New-Item -ItemType Directory -Path (Join-Path $folder $name 'mod') -Force | Out-Null
                Copy-Item -LiteralPath (Join-Path $s['3.0.0'] 'source.json') -Destination (Join-Path $folder $name)
                [IO.File]::WriteAllText((Join-Path $folder $name 'mod' 'info.json'), '{}')
            }
            [IO.Directory]::SetLastWriteTimeUtc((Join-Path $s.Store '.staging-old'), [datetime]::UtcNow.AddDays(-3).AddHours(-1))
            [IO.Directory]::SetLastWriteTimeUtc((Join-Path $s.Store '.staging-new'), [datetime]::UtcNow.AddMinutes(-5))
            $before = '.staging-old', '.staging-new', '.staging-unused' | ForEach-Object { & $listing (Join-Path $s.Store $_) }
            $r = & $prune $s.Store @{ Remove = $true }
            $after = '.staging-old', '.staging-new', '.staging-unused' | ForEach-Object { & $listing (Join-Path $s.Store $_) }
            $r.Code -eq 0 -and $r.Text -match '\.staging-old, .* 3 day\(s\) ago, holds a copy that was moved aside, old, ' -and
                $r.Text -match '\.staging-unused, .* holds a copy that was moved aside, unused, ' -and
                $r.Text -match '\.staging-new, .* 5 minute\(s\) ago, holds no copy that was moved aside' -and $before -and ($after -join "`n") -ceq ($before -join "`n") -and
                (& $has $s) -ceq '1.0.0 2.0.0'
        }
        'an entry that is no copy is named and left: no source.json, a broken one, a name that is not its source''s, a link, a file' = {
            $s = & $newStore 'unknown'
            New-Item -ItemType Directory -Path (Join-Path $s.Store 'bare') | Out-Null
            $broken = & $newCopy $s.Store '5.0.0'
            [IO.File]::WriteAllText((Join-Path $broken 'source.json'), '{ "Name": ')
            Copy-Item -LiteralPath $s['3.0.0'] -Destination (Join-Path $s.Store 'my-notes') -Recurse
            $sixth = & $newCopy $s.Store '6.0.0'
            Move-Item -LiteralPath $sixth -Destination (Join-Path $s.Root 'moved')
            & $newLink $sixth (Join-Path $s.Root 'moved')
            [IO.File]::WriteAllText((Join-Path $s.Store 'notes.txt'), 'x')
            $r = & $prune $s.Store @{ Remove = $true }
            $names = 'bare', (Split-Path $broken -Leaf), 'my-notes', (Split-Path $sixth -Leaf), 'notes.txt'
            $wrong = @($names | Where-Object { -not $r.Text.Contains("left alone: $_, not known as a copy") -or -not (Test-Path -LiteralPath (Join-Path $s.Store $_)) })
            $r.Code -eq 0 -and -not $wrong -and (& $has $s) -ceq '1.0.0 2.0.0'
        }
        'a version with a file held open is named and left whole, and the others go (Windows)' = {
            if (-not $IsWindows) { Write-Host '    not run: off Windows an open file stops no rename'; return 'not run' }
            $s = & $newStore 'open'
            $free = & $newCopy $s.Store '4.0.0'
            $before = & $listing $s['3.0.0']
            $open = [IO.File]::Open((Join-Path $s['3.0.0'] 'mod' 'data.bin'), 'Open', 'Read', 'ReadWrite')
            try { $r = & $prune $s.Store @{ Remove = $true } } finally { $open.Dispose() }
            $r.Code -eq 1 -and $r.Text -match 'not removed: m_3\.0\.0\S* -- it could not be moved' -and (& $listing $s['3.0.0']) -ceq $before -and
                -not (Test-Path -LiteralPath $free) -and -not @(Get-ChildItem -LiteralPath $s.Store -Force -Filter '.staging-*')
        }
        'a folder that is no store is refused, and so is a file, with -Remove and without, and nothing in it changes' = {
            $folder = Join-Path $temp 'no-store'
            New-Item -ItemType Directory -Path (Join-Path $folder 'm_1.0.0' 'mod') -Force | Out-Null
            [IO.File]::WriteAllText((Join-Path $folder 'm_1.0.0' 'info.json'), '{}')
            $before = & $listing $folder
            $file = Join-Path $folder 'm_1.0.0' 'info.json'
            $runs = @((& $prune $folder), (& $prune $folder @{ Remove = $true }), (& $prune $file), (& $prune $file @{ Remove = $true }))
            -not @($runs | Where-Object { $_.Code -cne 'threw' -or $_.Text -notmatch 'is no mod store' }) -and (& $listing $folder) -ceq $before
        }
        'a store whose .sets is a link is refused, by a listing, -Remove and -Forget, and nothing changes' = {
            $s = & $newStore 'sets-link'
            Remove-Item -LiteralPath (Join-Path $s.Root 'b') -Recurse -Force
            $elsewhere = Join-Path $s.Root 'elsewhere'
            Move-Item -LiteralPath (Join-Path $s.Store '.sets') -Destination $elsewhere
            & $newLink (Join-Path $s.Store '.sets') $elsewhere
            $before = & $listing $s.Root
            $runs = @((& $prune $s.Store), (& $prune $s.Store @{ Remove = $true }), (& $prune $s.Store @{ Forget = $s.B }))
            -not @($runs | Where-Object { $_.Code -cne 'threw' -or $_.Text -notmatch 'its \.sets is a link, to ' }) -and (& $listing $s.Root) -ceq $before -and
                @(Get-ChildItem -LiteralPath $elsewhere).Count -eq 2
        }
        'a .sets swapped for a link after the first reading is refused, the version put back, and nothing where it leads goes' = {
            $s = & $newStore 'sets-swapped'
            $elsewhere = Join-Path $s.Root 'elsewhere'
            New-Item -ItemType Directory -Path $elsewhere | Out-Null
            $theirs = Join-Path $elsewhere 'theirs.txt'
            Set-Content -LiteralPath $theirs -Value (Join-Path $s.Root 'gone') -Encoding utf8
            $move = ${function:Move-Folder}
            $r = & {
                function Move-Folder {
                    param($Path, $Destination)
                    & $move -Path $Path -Destination $Destination
                    if ($Destination -like '*unused') {
                        [IO.Directory]::Move((Join-Path $s.Store '.sets'), (Join-Path $s.Root 'old-sets'))
                        & $newLink (Join-Path $s.Store '.sets') $elsewhere
                    }
                }
                & $prune $s.Store @{ Remove = $true }
            }
            $r.Code -ceq 'threw' -and $r.Text -match 'its \.sets is a link, to ' -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0' -and (Test-Path -LiteralPath $theirs)
        }
        'a store with copies and no .sets is read, one that is not there is empty, and one on a missing drive is not read' = {
            $store = Join-Path $temp 'no-sets' 'store'
            $copy = & $newCopy $store '1.0.0'
            $listed = & $prune $store
            $r = & $prune $store @{ Remove = $true }
            $none = & $prune (Join-Path $temp 'not-there')
            $free = 'QXYZWVUT'.ToCharArray() | Where-Object { -not [IO.Directory]::Exists("$($_):\") } | Select-Object -First 1
            $away = if ($IsWindows) { & $prune "$($free):\none\store" } else { @{ Code = 'threw'; Text = '' } }
            $listed.Code -eq 0 -and $listed.Text -match 'unused: m 1\.0\.0' -and $r.Code -eq 0 -and -not (Test-Path -LiteralPath $copy) -and
                $none.Code -eq 0 -and $none.Text -match 'is empty' -and $away.Code -ceq 'threw' -and (-not $IsWindows -or $away.Text -match ' is not there') -and -not (Test-Path -LiteralPath (Join-Path $temp 'not-there'))
        }
        'a version that holds a link to a folder elsewhere is removed, and that folder keeps its files' = {
            $s = & $newStore 'inner-link'
            $elsewhere = Join-Path $s.Root 'elsewhere'
            New-Item -ItemType Directory -Path (Join-Path $elsewhere 'sub') -Force | Out-Null
            [IO.File]::WriteAllBytes((Join-Path $elsewhere 'sub' 'keep.bin'), [byte[]]::new(5MB))
            & $newLink (Join-Path $s['3.0.0'] 'mod' 'linked') $elsewhere
            $before = & $listing $elsewhere
            $r = & $prune $s.Store @{ Remove = $true }
            $r.Code -eq 0 -and $r.Text -match 'unused: m 3\.0\.0, 2\.\d KB' -and (& $has $s) -ceq '1.0.0 2.0.0' -and (& $listing $elsewhere) -ceq $before
        }
        'the script itself, on a store fetch-mods.ps1 filled: the version a set moved off goes, and the new one stays' = {
            $root = Join-Path $temp 'fetched'
            $repo = Join-Path $root 'repo'
            # Each step's exit is read, so that a setting of git's that breaks one is named by it.
            $git = {
                $told = git @args 2>&1 | Out-String
                if ($LASTEXITCODE) { throw "git $args exited $LASTEXITCODE`: $($told.Trim())" }
            }
            & $git -c init.defaultBranch=main init -q $repo
            foreach ($version in '1.0.0', '1.1.0') {
                [IO.File]::WriteAllText((Join-Path $repo 'info.json'), "{`"name`":`"m`",`"version`":`"$version`"}")
                & $git -C $repo add info.json
                & $git -C $repo -c user.name=t -c user.email=t@example.invalid -c core.hooksPath=none -c commit.gpgSign=false commit -q -m $version
                & $git -C $repo -c tag.gpgSign=false tag "v$version"
                [IO.File]::WriteAllText((Join-Path $root "$version.psd1"), "@{ Default = 's'; Sets = @{ s = @( @{ Name = 'm'; Version = '$version'; Git = '$($repo -replace "'", "''")' } ) } }")
                $said = pwsh -NoProfile -File (Join-Path $PSScriptRoot 'fetch-mods.ps1') -PinFile (Join-Path $root "$version.psd1") -CacheDirectory (Join-Path $root 'set') -Link `
                    -StoreDirectory (Join-Path $root 'store') -PlayerDataPath (Join-Path $root 'none.json') 2>&1 | Out-String
                if ($LASTEXITCODE) { Write-Host "    the fetch failed: $said"; return $false }
            }
            $said = pwsh -NoProfile -File $ScriptPath -StoreDirectory (Join-Path $root 'store') -Remove 2>&1 | Out-String
            $code = $LASTEXITCODE
            Write-Host "    exit $code $($said.Trim())"
            $names = @(Get-ChildItem -LiteralPath (Join-Path $root 'store') -Force | ForEach-Object Name | Sort-Object)
            $code -eq 0 -and $names.Count -eq 2 -and $names[0] -ceq '.sets' -and $names[1] -like 'm_1.1.0-git-*' -and (Test-Path -LiteralPath (Join-Path $root 'set' 'm' 'info.json'))
        }
        'the script refuses a blank or an empty -StoreDirectory, inside a store too, and removes nothing' = {
            $s = & $newStore 'blank'
            $call = Join-Path $temp 'blank-store.ps1'
            $variable = $IsWindows ? 'LOCALAPPDATA' : 'HOME'
            $was = [Environment]::GetEnvironmentVariable($variable)
            $codes = @()
            try {
                # So that the empty one, were it taken for the default, is not the real store.
                [Environment]::SetEnvironmentVariable($variable, (Join-Path $temp 'no-home'))
                foreach ($given in '   ', '') {
                    [IO.File]::WriteAllText($call, "Set-Location -LiteralPath '$($s.Store -replace "'", "''")'; & '$($ScriptPath -replace "'", "''")' -Remove -StoreDirectory '$given'; exit `$LASTEXITCODE")
                    $said = pwsh -NoProfile -File $call 2>&1 | Out-String
                    $codes += $LASTEXITCODE
                    Write-Host "    '$given': exit $($codes[-1]) $($said.Trim())"
                    if ($said -notmatch '-StoreDirectory was given no folder') { return $false }
                }
            }
            finally { [Environment]::SetEnvironmentVariable($variable, $was) }
            ($codes -join ',') -ceq '1,1' -and (& $has $s) -ceq '1.0.0 2.0.0 3.0.0'
        }
        'the script reads the default store with none named, and refuses -Forget beside -Remove or with no folder, each with its exit' = {
            $variable = $IsWindows ? 'LOCALAPPDATA' : 'HOME'
            $home2 = Join-Path $temp 'home'
            $store = Join-Path $home2 ($IsWindows ? 'grado-factorio-tools\mod-store' : '.local/share/grado-factorio-tools/mod-store')
            $copy = & $newCopy $store '1.0.0'
            $was = [Environment]::GetEnvironmentVariable($variable)
            try {
                [Environment]::SetEnvironmentVariable($variable, $home2)
                $listed = pwsh -NoProfile -File $ScriptPath 2>&1 | Out-String
                $codes = @($LASTEXITCODE)
                $both = pwsh -NoProfile -File $ScriptPath -Remove -Forget $home2 2>&1 | Out-String
                $codes += $LASTEXITCODE
                # By a file, as an empty argument is dropped on the way to a child's -Forget.
                $call = Join-Path $temp 'empty-forget.ps1'
                [IO.File]::WriteAllText($call, "& '$($ScriptPath -replace "'", "''")' -Remove -Forget ''; exit `$LASTEXITCODE")
                $empty = pwsh -NoProfile -File $call 2>&1 | Out-String
                $codes += $LASTEXITCODE
            }
            finally { [Environment]::SetEnvironmentVariable($variable, $was) }
            Write-Host "    exits $($codes -join ', '): $($listed.Trim()) $($both.Trim()) $($empty.Trim())"
            ($codes -join ',') -ceq '0,1,1' -and $empty -match 'was given no folder' -and $listed.Contains("the store at $store ") -and $listed -match 'unused: m 1\.0\.0' -and
                $both -match 'one at a time' -and (Test-Path -LiteralPath $copy)
        }
    }

    $failed = $skipped = 0
    $n = 0
    try {
        foreach ($name in $cases.Keys) {
            $n++
            $ok = try { & $cases[$name] } catch { Write-Host "    threw: $($_.Exception.Message) $($_.ScriptStackTrace)"; $false }
            if ($ok -is [string] -and $ok -ceq 'not run') {
                $skipped++
                Write-Host "self-test $n/$($cases.Count): $name -- skipped"
                continue
            }
            # One $true and nothing else: a case that leaks a value fails.
            $ok = $ok -is [bool] -and $ok
            if (-not $ok) { $failed++ }
            Write-Host "self-test $n/$($cases.Count): $name -- $($ok ? 'ok' : 'FAILED')"
        }
    }
    finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue } }
    Write-Host ''
    if ($failed) { Write-Host "FAILED - self-test: $failed of $n case(s) did not hold."; return 1 }
    if ($skipped) { Write-Host "OK - self-test passed: $($n - $skipped) of $n cases; $skipped skipped on this system, each with why above."; return 0 }
    Write-Host "OK - self-test passed: all $n cases."
    0
}

# ---------------------------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------------------------

if ($SelfTest) {
    $cleared = Clear-GitEnvironment
    try { $code = Invoke-SelfTest -ScriptPath $PSCommandPath }
    finally { Restore-GitEnvironment $cleared }
    exit $code
}
# A message is written whole: the view of a thrown one breaks it at the console's width.
try {
    # Not by its text, so that a caller's empty variable is refused and not passed over.
    $forgets = $PSBoundParameters.ContainsKey('Forget')
    if ($forgets -and -not $Forget.Trim()) { throw '-Forget was given no folder.' }
    if ($Remove -and $forgets) { throw 'give -Remove or -Forget, one at a time.' }
    # Blank, Windows would read it as the folder the shell is in; empty, it would be the default.
    if ($PSBoundParameters.ContainsKey('StoreDirectory') -and -not $StoreDirectory.Trim()) { throw '-StoreDirectory was given no folder.' }
    if (-not $StoreDirectory) { $StoreDirectory = Get-DefaultModStore }
    if (-not $StoreDirectory) { throw "$($IsWindows ? 'LOCALAPPDATA' : 'HOME') is not set, so there is no default place for the mod store. Give -StoreDirectory." }
    # Not by PowerShell's own reading, which fails on a drive that is not there.
    $StoreDirectory = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($StoreDirectory, $PWD.ProviderPath))
    $code = Invoke-Prune -StoreDirectory $StoreDirectory -Remove:$Remove -Forget $Forget
}
catch {
    [Console]::Error.WriteLine("prune-mod-store: $($_.Exception.Message)")
    exit 1
}
exit $code
