#Requires -Version 7
<#
    Where the shared mod store is by default, declared here and nowhere else. fetch-mods.ps1
    dot-sources this; so can a script that has to know the store's place without fetching.

    WHAT IT CANNOT SEE: a store a caller moved with fetch-mods.ps1's -StoreDirectory.
#>

function Get-DefaultModStore {
    <#  The store's default path: %LOCALAPPDATA%\grado-factorio-tools\mod-store on Windows, and
        ~/.local/share/grado-factorio-tools/mod-store elsewhere. $null where the variable it is
        built from, LOCALAPPDATA or HOME, is not set. The folder may not be there yet.  #>
    $base = if ($IsWindows) { $env:LOCALAPPDATA } elseif ($env:HOME) { Join-Path $env:HOME '.local/share' }
    if ($base) { Join-Path $base 'grado-factorio-tools' 'mod-store' }
}
