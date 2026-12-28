#Requires -Version 7
<#
    Where the shared mod store is by default, declared here and nowhere else, and what
    fetch-mods.ps1, which fills the store, and prune-mod-store.ps1, which removes from it, both do
    with its folders and the paths that lead there. Each dot-sources this; so can a script that has
    to know the store's place without fetching. The store's layout is in fetch-mods.ps1's header.

    WHAT IT CANNOT SEE: a store a caller named with either script's -StoreDirectory.
#>

function Get-DefaultModStore {
    <#  The store's default path: %LOCALAPPDATA%\grado-factorio-tools\mod-store on Windows, and
        ~/.local/share/grado-factorio-tools/mod-store elsewhere. $null where the variable it is
        built from, LOCALAPPDATA or HOME, is not set. The folder may not be there yet.  #>
    $base = if ($IsWindows) { $env:LOCALAPPDATA } elseif ($env:HOME) { Join-Path $env:HOME '.local/share' }
    if ($base) { Join-Path $base 'grado-factorio-tools' 'mod-store' }
}

function Move-Folder {
    <#  Rename a folder on its own volume, all of it or nothing. Throws where the destination is
        there, or the folder is not. A folder just written can be held open for a moment by a virus
        scanner, so any other failure is tried again for a second.  #>
    param([Parameter(Mandatory)] [string] $Path, [Parameter(Mandatory)] [string] $Destination)

    foreach ($try in 1..5) {
        try { [IO.Directory]::Move($Path, $Destination); return }
        catch [IO.DirectoryNotFoundException] { throw }
        catch {
            if ($try -eq 5 -or (Test-Path -LiteralPath $Destination)) { throw }
            Start-Sleep -Milliseconds 250
        }
    }
}

function New-WorkDirectory {
    <#  A new folder in $Parent to build a copy in, or to move one aside to. Its name begins with a
        dot, and the copy stands a level below it, so nothing takes one left there for a mod.  #>
    param([Parameter(Mandatory)] [string] $Parent)

    $path = Join-Path $Parent ('.staging-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    (New-Item -ItemType Directory -Path $path -Force).FullName
}

function Get-RealPath {
    <#  The full path $Path with each link on the way followed, whether or not it is there. A
        Windows 8.3 short name in it stays as it is.  #>
    param([Parameter(Mandatory)] [string] $Path)

    # Not Split-Path, which fails on the root off Windows.
    $Path = [IO.Path]::TrimEndingDirectorySeparator($Path)
    $parent = [IO.Path]::GetDirectoryName($Path)
    if (-not $parent) { return $Path }
    $at = Join-Path (Get-RealPath $parent) ([IO.Path]::GetFileName($Path))
    $item = Get-Item -LiteralPath $at -Force -ErrorAction SilentlyContinue
    if (-not $item -or $item.LinkType -notin 'Junction', 'SymbolicLink') { return $at }
    # What it leads to can itself stand below a link.
    Get-RealPath $item.ResolveLinkTarget($true).FullName
}

function Test-SamePath {
    <#  Whether two full paths are spelled alike, as the system reads names: letter case tells two
        folders apart off Windows.  #>
    param([Parameter(Mandatory)] [string] $One, [Parameter(Mandatory)] [string] $Other)

    [string]::Equals($One, $Other, $IsWindows ? [StringComparison]::OrdinalIgnoreCase : [StringComparison]::Ordinal)
}

function Get-StoreCopyName {
    <#  The name of a copy's folder in the store, from what makes it that copy and no other: a
        record with its Name, Version, Source, Url and Tag, as its source.json holds.  #>
    param([Parameter(Mandatory)] [object] $Record)

    # The id is of the whole record, so it also keeps apart two names that differ in case alone,
    # which are one folder name on Windows.
    $bytes = [Text.Encoding]::UTF8.GetBytes(@($Record.Name, $Record.Version, $Record.Source, $Record.Url, $Record.Tag) -join "`n")
    $id = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes)).Substring(0, 12).ToLowerInvariant()
    "$($Record.Name)_$($Record.Version)-$($Record.Source)-$id"
}
