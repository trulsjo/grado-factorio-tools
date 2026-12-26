<#
.SYNOPSIS
    Fill a cache directory with third-party mods at pinned versions, for a load to run against. Exit
    0 means every mod in the set is in the cache at its pinned version.

.DESCRIPTION
    WHERE IT CAME FROM. Written in realistic-fusion-refreshed (#60 there) and moved here
    (grado-factorio-tools#15); the issue numbers below without a repository are that one's. It
    carried that repository's pins inside the script. They are the consumer's version decisions, not
    machinery, so they now come from -PinFile, and the only change to what a fetch does is where the
    pins are read from.

    The one step that was missing (#60). A load that junctions whatever mod directories it finds
    already existed; what did not was a way to GET a third-party mod onto disk at a version somebody
    chose. load-harness.ps1 here takes the cache this writes as its mod source.

    GIT FIRST, PORTAL AS THE FALLBACK -- Truls's call, 2026-08-26 (#60). The ticket set out three
    shapes and declined to choose between them. Git-only is cheapest but cannot reach a mod that
    publishes nowhere else; portal-only reaches everything but makes every coexistence check
    unrunnable on a machine that has never signed in to Factorio. This does both, and the cost is
    honestly two mechanisms to keep working rather than one.

    Consequence worth stating: a mod with a Git entry NEVER touches the portal, so it never reads
    player-data.json and never builds a URL with a token in it. realistic-fusion-refreshed's whole
    Krastorio 2 set is in that category, which is why the credential path below can be exercised
    deliberately (-PreferPortal) rather than only by accident.

    WHY A TAG IS A BETTER PIN THAN A VERSION STRING. Fetching `refs/tags/v2.0.19` names an immutable
    object and git verifies its own integrity on the way in, so there is no sha1 step to write and
    no "latest" to drift. A branch of the tag's name is never read for it. The portal half has no
    such property, which is why it does have one: every release carries a `sha1` and it is checked
    before the zip is unpacked.

    GIT'S REPOSITORY VARIABLES (#655). A fetch from Git makes a repository of its own, whatever
    GIT_DIR or another of them says: git-environment-lib.ps1 clears them for it and puts them back.
    A setting handed on in the environment, as `git -c` does, is left for it to read: it can say how
    to reach the pin's URL. -SelfTest clears the settings too, for the whole of its run: it commits
    and tags in repositories it makes.

    ONE COPY OF EACH MOD VERSION, IN A STORE EVERY PROJECT SHARES (grado-factorio-tools#648). A
    fetch puts each mod in the store, -StoreDirectory, once, and fills the set's folder with links
    to it: junctions on Windows, symbolic links elsewhere. A second set or project that pins the
    same version from the same source downloads nothing. One copy is a name, a version and a source:
    the portal, by -PortalBaseUrl, or one Git URL and tag, the URL as the pin spells it. So a tag's
    tree and the release of one version are two copies, as are two URLs' or two tags', and a fetch
    that adds a copy says which others of that version are there. In the store:

      <name>_<version>-<git|portal>-<id>/mod          the mod, where a set's link leads
      <name>_<version>-<git|portal>-<id>/source.json  its name, version, source, URL and tag
      .sets/<id>.txt                                  the full path of a set folder that a fetch
                                                      began to fill with links; it may hold none
      .staging-<id>/                                  a fetch at work, or one that was killed; its
                                                      `old`, if there, is a copy being replaced

    A copy is built in a .staging- folder and renamed into place once its sha1 and version are
    checked, so one cut short is never taken for whole, and of two fetches of one version at once
    the first to end is kept. What is replaced, there or in a set, is renamed into the .staging-
    folder first and back if the new one cannot take its place. A fetch killed between those two
    renames leaves the old copy there alone, as `old`. No zip is kept. A fetch deletes only the zip
    it downloaded: a `.zips` folder an earlier version of this script filled stays in the set's
    folder.

    A LINK MAKES THE STORE WRITABLE THROUGH A SET. Editing a file in a linked mod edits it for every
    project, and A COPY EDITED BY HAND IS NOT NOTICED: with no zip kept there is nothing to check it
    against. -Force fetches it again. Deleting a set, or replacing a link, leaves the store's copy.

    WHAT THE PIN DOES NOT GUARANTEE, and it is worth knowing before trusting this for a coexistence
    claim: a git tag is the mod's SOURCE, and the portal zip is the mod's RELEASE. They are usually
    the same tree and are not required to be. Every mod fetched here therefore has its info.json
    version checked against the pin afterwards -- that catches a mistagged release, though not a
    release built from a tree that was never tagged.

    THE TOKEN IS THE DANGEROUS PART. The portal's download endpoint takes credentials as QUERY
    PARAMETERS, so the URL itself is a secret. Four things follow, and all four are enforced rather
    than hoped for: the URL is never written to output; `Invoke-WebRequest` is called with
    -Verbose:$false so a caller's -Verbose cannot print it; every error that escapes the download is
    scrubbed before it is rethrown; and the ErrorRecord PowerShell files in $Error is DROPPED,
    because a scrubbed message is not the only copy -- the record's TargetObject holds the request
    URI, token and all, even when the message does not. `-SelfTest` proves all of it with a sentinel
    rather than asserting it, and it checks the captured output and $Error separately for that
    reason: a child process takes its $Error to the grave, so only an in-process call can see that
    leak.

    WHAT IT CANNOT SEE. It fetches what the manifest names and nothing else: a dependency the
    manifest omits is not fetched, and nothing here reports it -- that is the load's job, and
    resolve-modpack.ps1's before it. Exit 0 says the mods are on disk at their pins, never that they
    load together. Nor that a copy in the store is as it was fetched, as above: it reads the version
    in the copy's info.json and no more. It removes no copy no set links to any more.

    ITS INFO.JSON READ IS ITS OWN. The packer, the load harness and the resolver read a mod's
    info.json through mod-info.ps1 (grado-factorio-tools#59). This one wants only the version, to
    hold against a pin, and answers "not a mod" for anything it cannot read. The shared reader would
    refuse fetched mods this accepts today -- one with no `name` key, one whose info.json is a
    one-element array holding an object, one whose version is not a string -- and each would be
    reported as having no readable info.json. The load that follows reads through the shared reader
    and refuses those by name. So an info.json this reads and the others do not, or the reverse, is
    a defect to fix in Get-ModVersion as well as there.

.PARAMETER PinFile
    The manifest: a .psd1 holding the pinned sets, which is the caller's and not this script's.

        @{
            Default = 'krastorio2'                        # optional: the set when -Set is omitted
            Sets = @{
                krastorio2 = @(
                    @{ Name = 'flib'; Version = '0.16.2'
                       Git = 'https://github.com/factoriolib/flib.git' }
                    @{ Name = 'Krastorio2Assets'; Version = '2.0.5' }
                )
                riteg = @( @{ Name = 'RITEG'; Version = '1.3.11' } )
            }
            Lanes = @{ 'k2-riteg' = @('krastorio2', 'riteg') }        # optional: unions of sets
        }

    Each entry is Name and Version, plus an optional Git URL -- a mod with one is cloned rather than
    downloaded -- and an optional Tag, which defaults to 'v' + Version. resolve-modpack.ps1 writes
    this format, one set per pack and no Git.

    A LANE IS A UNION OF SETS, composed rather than written out again, so a pin lives in one place:
    refreshing a set refreshes every lane it appears in. Which unions are possible at all is a
    matter of what the mods declare -- a `!` between two sets means that lane is not meant to exist.

.PARAMETER Set
    Which set or lane of -PinFile to fetch. Defaults to the file's Default.

.PARAMETER CacheDirectory
    The set's folder, each mod in it under its own name. Defaults to `.mod-cache/<set>/` under the
    current directory, so a consumer run from its own root caches there; git-ignore it. There each
    mod is a link into the store, and anything else under a pinned mod's name is replaced by one: a
    real copy, a link to another version or source, or a link whose folder is gone. A real copy is
    fetched again and not moved into the store, since it does not say where it came from.

    GIVEN EXPLICITLY, IT GETS REAL COPIES, made from the store's, unless -Link asks for links: it
    may be a player's own mods folder, where the game could change the store through a link. A real
    copy already there at the pinned version is taken as it is, whatever its source; a link is
    replaced with a real copy.

    Neither may be in the store, by its own path or through a link: the fetch refuses that. It
    follows links and no more, so one named by a Windows 8.3 short name, as `A-LONG~1`, is not seen.

    PER SET, AND NOT BY PREFERENCE. One shared directory accumulates every set ever fetched, and a
    load junctions everything it finds -- so fetching seablock after krastorio2 there produced a
    51-mod directory containing both, which is not a set anybody chose and which SeaBlockWanne
    forbids outright (`! Krastorio2`). The same shape bites on versions: `flib` was pinned 0.16.2 in
    one set and 0.16.5 in the other, and a cache keyed by name alone can only hold one of them.
    Separate directories remove both problems, and the store keeps them from costing a download or a
    copy each. Pass one directory for several sets only if you want that behaviour back.

.PARAMETER Link
    Fill an explicit -CacheDirectory with links into the store, as the default folder is, and not
    with real copies.

.PARAMETER StoreDirectory
    Where the shared store is. Defaults to %LOCALAPPDATA%\grado-factorio-tools\mod-store on Windows
    and to ~/.local/share/grado-factorio-tools/mod-store elsewhere, by Get-DefaultModStore in
    mod-store-lib.ps1. Links hold its full path, so a set is fetched again after a move.

.PARAMETER PreferPortal
    Take the portal route even for a mod that has a Git source. Nothing needs this to work; it
    exists so the credential path can be exercised on a mod whose git route is known good, instead
    of only ever running when some other mod happens to lack a repository.

.PARAMETER Force
    Fetch again though the store already holds the pinned version. EVERY PROJECT SEES THE NEW COPY:
    the store's is replaced, and each set that links to it reads the new one from then on. The old
    copy is replaced only once the new one is whole, so a fetch that fails leaves it. The links lead
    nowhere for the moment between the old one's rename and the new one's. On Windows a
    copy with a file held open, as by a running game, cannot be replaced, in the store or as a real
    copy in the set's folder: the fetch fails, says so, and leaves it whole.

.PARAMETER PlayerDataPath
    Where to read the mod-portal credentials. Defaults to %APPDATA%\Factorio\player-data.json, and
    has no default where there is no %APPDATA%, as off Windows: a fetch there is given it. A
    parameter rather than a constant so -SelfTest can point it at a file it controls.

.PARAMETER PortalBaseUrl
    The mod portal's base URL. A parameter for the same reason: it lets -SelfTest exercise the
    download path against an address that refuses instantly, so the leak check needs no network and
    no real credentials.

.PARAMETER SelfTest
    Prove what a passing fetch does not show, against a portal on the loopback address and a fixture
    manifest of its own: each check prints what it must show and whether it did. It uses no real
    credentials, no network beyond loopback, and a store in a temporary folder, never the real one.
    Given -PinFile as well, it also certifies that file's lanes.

.EXAMPLE
    pwsh -File vendor/grado-factorio-tools/scripts/fetch-mods.ps1 -PinFile scripts/mod-sets.psd1 -Set krastorio2
    pwsh -File vendor/grado-factorio-tools/scripts/load-harness.ps1 -Mods .mod-cache/krastorio2

.EXAMPLE
    pwsh -File scripts/fetch-mods.ps1 -PinFile pins.psd1 -Set riteg -CacheDirectory D:/sets/riteg -Link

.EXAMPLE
    pwsh -File scripts/fetch-mods.ps1 -PinFile pins.psd1 -PreferPortal
    pwsh -File scripts/fetch-mods.ps1 -SelfTest -PinFile pins.psd1
#>

#Requires -Version 7
[CmdletBinding()]
param(
    [string] $PinFile,
    [string] $Set,
    [string] $CacheDirectory,
    [switch] $Link,
    [string] $StoreDirectory,
    [switch] $PreferPortal,
    [switch] $Force,
    [switch] $SelfTest,
    [string] $PlayerDataPath,
    [string] $PortalBaseUrl = 'https://mods.factorio.com'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'mod-store-lib.ps1')
. (Join-Path $PSScriptRoot 'git-environment-lib.ps1')

# What git 2.56.1 reads and does not list: another repository's branches, and a tree for attributes.
$GIT_NOT_LISTED = 'GIT_REFERENCE_BACKEND', 'GIT_ATTR_SOURCE'

# Off Windows there is no %APPDATA%, and Join-Path fails on it before -SelfTest can start
# (grado-factorio-tools#117). The path is then the caller's to give.
if (-not $PlayerDataPath -and $env:APPDATA) { $PlayerDataPath = Join-Path $env:APPDATA 'Factorio\player-data.json' }

# ---------------------------------------------------------------------------------------------
# The pins, read from -PinFile.
#
# THESE ARE VERSION DECISIONS, NOT MACHINERY, and #60 said so in as many words: "build the pin as a
# parameter and the answer fills it in later". The parameter is the file. What to fetch, at which
# version, belongs to the repository that runs the check; this script only fetches it.
#
# $MOD_SETS and $COMBINED_SETS are what the pins were called while they lived in this file, and
# Join-ModSets and Resolve-ModSet still read them by those names. Main and -SelfTest set them.
# ---------------------------------------------------------------------------------------------
function Import-PinFile {
    <#  A manifest's sets and lanes, checked for shape so a malformed entry is named here rather
        than failing somewhere inside a fetch.  #>
    param([Parameter(Mandatory)] [string] $Path)

    if (-not (Test-Path -LiteralPath $Path)) { throw "No pin file at $Path." }
    $data = Import-PowerShellDataFile -LiteralPath $Path
    if ($data['Sets'] -isnot [hashtable]) { throw "$Path has no Sets table." }
    $sets = @{}
    foreach ($name in $data.Sets.Keys) {
        $sets[$name] = @($data.Sets[$name])
        foreach ($mod in $sets[$name]) {
            if ($mod -isnot [hashtable] -or -not $mod['Name'] -or -not $mod['Version']) {
                throw "$Path`: set '$name' has an entry without a Name and a Version."
            }
        }
    }
    $lanes = [ordered]@{}
    if ($data['Lanes']) { foreach ($name in $data.Lanes.Keys) { $lanes[$name] = @($data.Lanes[$name]) } }
    @{ Sets = $sets; Lanes = $lanes; Default = $data['Default'] }
}

function Join-ModSets {
    <#  One lane's mods from several sets, deduplicated by name.

        The overlap is real rather than defensive: in realistic-fusion-refreshed, `madclowns`
        carries six Angel's mods that `angels` carries too. A name pinned at two DIFFERENT versions
        is refused rather than resolved, because picking one would be a version decision made
        silently by a helper -- `flib` was 0.16.2 in one of that repository's sets and 0.16.5 in
        another, so the case is real and only stayed out of its unions by luck.  #>
    param([Parameter(Mandatory)] [string[]] $Names)

    $byName = [ordered]@{}
    foreach ($set in $Names) {
        if (-not $MOD_SETS.ContainsKey($set)) { throw "Join-ModSets: no such set '$set'." }
        foreach ($mod in $MOD_SETS[$set]) {
            if ($byName.Contains($mod.Name)) {
                if ($byName[$mod.Name].Version -ne $mod.Version) {
                    throw ("$($mod.Name) is pinned at $($byName[$mod.Name].Version) and at " +
                           "$($mod.Version) across $($Names -join ' + '). One lane cannot hold both " +
                           "versions of a mod; reconcile the pins rather than letting this pick.")
                }
                continue
            }
            $byName[$mod.Name] = $mod
        }
    }
    return @($byName.Values | Sort-Object { $_.Name })
}

# LANES ARE COMPOSED PER REQUEST, not when the file is read.
#
# Composing every lane at load looks tidier and puts the guard's blast radius everywhere: the day
# someone bumps `flib` in one set and not another, Join-ModSets throws before `param` dispatch is
# reached, and a single-mod set sharing nothing with any of it dies with an unhandled error. So
# does `-SelfTest`, the one run that exists to explain what went wrong. Resolving per request keeps
# the refusal exactly where it belongs and nowhere else.

function Resolve-ModSet {
    <#  One set's mods by name, whether it is a family or a composed lane.  #>
    param([Parameter(Mandatory)] [string] $Name)

    if ($MOD_SETS.Contains($Name))      { return @($MOD_SETS[$Name]) }
    if ($COMBINED_SETS.Contains($Name)) { return @(Join-ModSets $COMBINED_SETS[$Name]) }
    $known = @($MOD_SETS.Keys) + @($COMBINED_SETS.Keys) | Sort-Object
    throw "Unknown set '$Name'. Defined: $($known -join ', ')."
}

# ---------------------------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------------------------

function Get-ModVersion {
    <#  The version a fetched directory actually declares, or $null if it is not a mod at all.

        Read as a hashtable because an empty key is legal JSON and ConvertFrom-Json refuses it
        otherwise. fluid-connection-indicators 0.2.9's `package` table holds `"": ""`, and until
        grado-factorio-tools#38 that ordinary zip was reported as having no readable info.json. Not
        read through mod-info.ps1: see ITS INFO.JSON READ IS ITS OWN in the header.  #>
    param([Parameter(Mandatory)] [string] $Path)

    $info = Join-Path $Path 'info.json'
    if (-not (Test-Path -LiteralPath $info)) { return $null }
    try { return (Get-Content -LiteralPath $info -Raw | ConvertFrom-Json -AsHashtable).version }
    catch { return $null }
}

function Assert-PinnedVersion {
    <#  A tag is a promise about a tree, not about what the tree says it is. Check.  #>
    param(
        [Parameter(Mandatory)] [string] $Path,
        [Parameter(Mandatory)] [string] $Name,
        [Parameter(Mandatory)] [string] $Version,
        [Parameter(Mandatory)] [string] $Source
    )

    $actual = Get-ModVersion -Path $Path
    if (-not $actual) {
        throw "$Name`: fetched from $Source but there is no readable info.json in $Path -- the source may not have the mod at its root."
    }
    if ($actual -ne $Version) {
        throw "$Name`: pinned at $Version but $Source delivered $actual. Either the pin is wrong or the tag moved; fix the pin in $PinFile rather than loosening this check."
    }
}

function Protect-Token {
    <#  Replace a secret with a marker wherever it appears in a string.

        THE LAST LINE OF DEFENCE FOR THE DOWNLOAD URL. Invoke-WebRequest's failures can carry the
        request URI, and the URI carries the token as a query parameter, so an unscrubbed error
        message is a leak into whatever captured it. Called on the way out of every portal
        failure.  #>
    param(
        [string] $Text,
        [string] $Secret
    )

    if (-not $Text) { return $Text }
    if (-not $Secret) { return $Text }
    return $Text.Replace($Secret, '<token-redacted>')
}

function Get-PortalCredential {
    <#  Read service-username and service-token out of Factorio's own player-data.json.

        FAILS BY NAMING THE CAUSE, which is a requirement rather than politeness (#60). A machine
        that has never signed in to Factorio cannot fetch from the portal at all, and that is a real
        new precondition on these checks. Surfaced here, it says so; surfaced by the game, it is a
        403 behind a Cloudflare challenge or a missing-zip error, and reads as this repo being
        broken.  #>
    param([Parameter(Mandatory)] [string] $Path)

    $advice = @(
        "The mod portal needs the credentials Factorio itself stores. Sign in once in the game"
        "(Settings -> Your Factorio account) and they appear. Mods with a Git source need none of"
        "this -- only the portal fallback does."
    ) -join ' '

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "No Factorio credentials: $Path does not exist. $advice"
    }

    try { $data = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json }
    catch { throw "No Factorio credentials: $Path could not be parsed as JSON. $advice" }

    $username = $null
    $token    = $null
    foreach ($p in $data.PSObject.Properties) {
        if ($p.Name -eq 'service-username') { $username = $p.Value }
        if ($p.Name -eq 'service-token')    { $token    = $p.Value }
    }

    $missing = @()
    if (-not $username) { $missing += 'service-username' }
    if (-not $token)    { $missing += 'service-token' }
    if ($missing) {
        throw "No Factorio credentials: $Path has no $($missing -join ' and '). $advice"
    }

    return @{ Username = $username; Token = $token }
}

function Get-PortalRelease {
    <#  The pinned release's file_name, sha1 and download_url.

        This half of the API needs no authentication -- the portal's own wiki says so -- which is
        why the token is not read until the download itself. Picks by exact version: taking "latest"
        is what makes a check that passes today fail the next time an author bumps a major.  #>
    param(
        [Parameter(Mandatory)] [string] $Name,
        [Parameter(Mandatory)] [string] $Version,
        [Parameter(Mandatory)] [string] $BaseUrl
    )

    $url = "$BaseUrl/api/mods/$([uri]::EscapeDataString($Name))/full"
    try { $full = Invoke-RestMethod -Uri $url -Method Get -Verbose:$false }
    catch { throw "$Name`: could not reach the mod portal API at $url -- $($_.Exception.Message)" }

    $release = @($full.releases) | Where-Object { $_.version -eq $Version } | Select-Object -First 1
    if (-not $release) {
        $have = (@($full.releases) | ForEach-Object { $_.version }) -join ', '
        throw "$Name`: the portal has no release $Version. It has: $have."
    }
    return $release
}

function Save-PortalMod {
    <#  Download the pinned release into $WorkDirectory, check its sha1, and unpack it to $Target.
        The zip stays in $WorkDirectory, which is the caller's to remove.  #>
    param(
        [Parameter(Mandatory)] [hashtable] $Mod,
        [Parameter(Mandatory)] [string]    $WorkDirectory,
        [Parameter(Mandatory)] [string]    $Target,
        [Parameter(Mandatory)] [string]    $PlayerDataPath,
        [Parameter(Mandatory)] [string]    $BaseUrl
    )

    $name    = $Mod.Name
    $version = $Mod.Version
    $release = Get-PortalRelease -Name $name -Version $version -BaseUrl $BaseUrl
    $zip     = Join-Path $WorkDirectory 'release.zip'

    # The token is read HERE and nowhere earlier, so a git-only run never touches it.
    $cred = Get-PortalCredential -Path $PlayerDataPath
    $url  = "$BaseUrl$($release.download_url)?username=$([uri]::EscapeDataString($cred.Username))&token=$([uri]::EscapeDataString($cred.Token))"
    Write-Host "  $name`: downloading $($release.file_name) from the mod portal"
    # The newest error before the request, so the records this one adds can be dropped again. Not a
    # count: that stays at 256 once $Error is full.
    $newest = $Error.Count ? $Error[0] : $null
    try {
        # -Verbose:$false so a caller's -Verbose cannot print the URI, which is a secret here.
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -Uri $url -OutFile $zip -Verbose:$false | Out-Null
    }
    catch {
        $safe = Protect-Token -Text $_.Exception.Message -Secret $cred.Token
        # THE RETHROWN MESSAGE IS NOT THE ONLY COPY, which is what the first version of this
        # missed. PowerShell appends the original ErrorRecord to $Error whatever we throw, and
        # that record's TargetObject is the HttpRequestMessage -- whose RequestUri still holds
        # ?username=...&token=... in clear, even when Exception.Message does not. Measured on
        # 7.6.5: Message clean, TargetObject dirty, `$Error[0] | Format-List *` dirty.
        #
        # Scrubbing the message and leaving the record is a leak into anything that later reads
        # $Error: a CI wrapper dumping it on failure, a transcript, or a session that
        # dot-sourced this script. Dropping the records rather than trusting nobody looks.
        while ($Error.Count -and -not [object]::ReferenceEquals($Error[0], $newest)) { $Error.RemoveAt(0) }
        throw "$name`: the mod portal download failed -- $safe"
    }
    finally { $url = $null; $cred = $null }

    $hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA1).Hash
    if ($hash -ne $release.sha1.ToUpperInvariant()) {
        throw "$name`: the downloaded zip's sha1 is $hash but the portal says $($release.sha1). Not using it."
    }

    # A mod's folder inside its zip is named {name}_{version}, and is moved out of it.
    $unpacked = Join-Path $WorkDirectory 'unpacked'
    Expand-Archive -LiteralPath $zip -DestinationPath $unpacked -Force
    $inner = @(Get-ChildItem -LiteralPath $unpacked -Directory)
    $root  = if ($inner.Count -eq 1 -and (Test-Path -LiteralPath (Join-Path $inner[0].FullName 'info.json'))) { $inner[0].FullName } else { $unpacked }
    Move-Folder -Path $root -Destination $Target
}

function Save-GitMod {
    <#  Check the pinned tag out to $Target, shallow. No credential, no hash step: git verifies its
        own objects. Not by `git clone --branch`, which takes a branch before a tag.  #>
    param(
        [Parameter(Mandatory)] [string] $Name,
        [Parameter(Mandatory)] [string] $Url,
        [Parameter(Mandatory)] [string] $Tag,
        [Parameter(Mandatory)] [string] $Target
    )

    Write-Host "  $Name`: cloning $Tag from $Url"
    # First, as it throws where git lists no variables, and nothing is to be put back then.
    $cleared = Clear-GitEnvironment -Keep 'GIT_CONFIG_PARAMETERS', 'GIT_CONFIG_COUNT' -Also $GIT_NOT_LISTED
    # GIT_TERMINAL_PROMPT=0 so a moved tag or a private URL fails instead of blocking on a prompt
    # this script has no way to answer.
    $previous = $env:GIT_TERMINAL_PROMPT, $env:GIT_ATTR_NOSYSTEM
    $env:GIT_TERMINAL_PROMPT = '0'
    # The system's attributes file can change line endings, as the user's can below.
    $env:GIT_ATTR_NOSYSTEM = '1'
    try {
        # git writes ordinary progress to stderr, and with $ErrorActionPreference = 'Stop' that
        # alone would throw before the exit code is ever read. Gather the streams under Continue
        # and judge the command by its exit code, which is the only thing that means failure.
        # The store's copy is every project's, so it holds what was committed, whatever line endings
        # the user's git writes, and on Windows a path longer than git takes by default. Of the
        # attributes files only the mod's own is read: a git template can hold one, so none is used.
        $settings = '-c', 'core.autocrlf=false', '-c', 'core.eol=lf', '-c', 'core.longpaths=true', '-c', 'core.attributesFile='
        $ref = "refs/tags/$Tag"
        $steps = @('init', '--quiet', '--template=', '--', $Target),
            @('-C', $Target, 'fetch', '--quiet', '--depth', '1', '--no-tags', '--', $Url, "${ref}:$ref"),
            @('-C', $Target, 'checkout', '--quiet', '--detach', $ref)
        foreach ($step in $steps) {
            $output = & {
                $ErrorActionPreference = 'Continue'
                & git @settings @step 2>&1
            }
            if ($LASTEXITCODE -ne 0) {
                throw "$Name`: git could not fetch the tag $Tag from $Url -- $(($output | ForEach-Object { $_.ToString() }) -join ' ')"
            }
        }
    }
    finally { $env:GIT_TERMINAL_PROMPT, $env:GIT_ATTR_NOSYSTEM = $previous; Restore-GitEnvironment $cleared }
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
    <#  A new folder in $Parent to build a copy in. Its name begins with a dot, and what is built
        stands a level below it, so nothing takes a half-built mod left there for a mod.  #>
    param([Parameter(Mandatory)] [string] $Parent)

    $path = Join-Path $Parent ('.staging-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    (New-Item -ItemType Directory -Path $path -Force).FullName
}

function Remove-WorkDirectory {
    <#  Remove the work folder at $Path, unless it holds the last of what stood at $Place: its
        `old`, with nothing at $Place.  #>
    param([Parameter(Mandatory)] [string] $Path, [Parameter(Mandatory)] [string] $Place)

    $old = Join-Path $Path 'old'
    if ((Test-Path -LiteralPath $old) -and -not (Test-Path -LiteralPath $Place)) {
        Write-Warning "fetch-mods: the old copy could not be put back. It is whole at $old; move it to $Place."
        return
    }
    # A link in it, the new one or the old, goes first, so that nothing is deleted through one.
    foreach ($name in 'mod', 'old') { Remove-SetLink -Path (Join-Path $Path $name) }
    Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $Path) { Write-Warning "fetch-mods: could not remove all of $Path; it is no mod, and can be deleted." }
}

function Get-StoreCopy {
    <#  Which copy in the store $Mod is, by the source this fetch asks for: Folder, the copy's own
        folder; Path, the mod inside it; and Record, what makes it this copy and no other.  #>
    param(
        [Parameter(Mandatory)] [hashtable] $Mod,
        [Parameter(Mandatory)] [string]    $StoreDirectory,
        [Parameter(Mandatory)] [string]    $BaseUrl,
        [switch] $PreferPortal
    )

    $record = [ordered]@{ Name = $Mod.Name; Version = $Mod.Version; Source = 'portal'; Url = $BaseUrl; Tag = '' }
    if ($Mod['Git'] -and -not $PreferPortal) {
        $record.Source = 'git'
        # A path is written in full: `../mod` in two projects' pins is two repositories.
        $record.Url = if (Test-Path -LiteralPath $Mod.Git) { [IO.Path]::TrimEndingDirectorySeparator((Resolve-Path -LiteralPath $Mod.Git).ProviderPath) } else { $Mod.Git }
        $record.Tag = if ($Mod.ContainsKey('Tag')) { $Mod.Tag } else { 'v' + $Mod.Version }
    }
    # The id is of the whole record, so it also keeps apart two names that differ in case alone,
    # which are one folder name on Windows.
    $bytes = [Text.Encoding]::UTF8.GetBytes(@($record.Values) -join "`n")
    $id = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes)).Substring(0, 12).ToLowerInvariant()
    $folder = Join-Path $StoreDirectory "$($Mod.Name)_$($Mod.Version)-$($record.Source)-$id"
    [pscustomobject]@{ Folder = $folder; Path = Join-Path $folder 'mod'; Record = $record }
}

function Test-StoreCopy {
    <#  Whether the store holds $Copy. A copy is renamed into place once it is whole, so one that is
        there with the pinned version in its info.json is taken as whole.  #>
    param([Parameter(Mandatory)] [object] $Copy)

    (Get-ModVersion -Path $Copy.Path) -eq $Copy.Record.Version
}

function Publish-StoreCopy {
    <#  Rename a whole copy into the store. A whole one already there stays, unless -Force, also one
        another fetch puts there while this runs: it is as good as this one. With -Force, or where
        what is there is not whole, that is moved aside to $Aside first, and back if the new one
        cannot take its place.  #>
    param(
        [Parameter(Mandatory)] [string] $Staged,
        [Parameter(Mandatory)] [object] $Copy,
        [Parameter(Mandatory)] [string] $Aside,
        [switch] $Force
    )

    if (-not $Force) {
        if (Test-StoreCopy -Copy $Copy) { return }
        # The rename fails where a folder is there, so it cannot displace a copy that came just now.
        try { Move-Folder -Path $Staged -Destination $Copy.Folder; return }
        catch {
            if (Test-StoreCopy -Copy $Copy) { return }
            if (-not (Test-Path -LiteralPath $Copy.Folder)) { throw }
        }
    }
    Switch-Folder -New $Staged -Place $Copy.Folder -Aside $Aside -What "$($Copy.Record.Name)`: the store's copy" -OrAnother
}

function Switch-Folder {
    <#  Rename the folder $New to $Place, what stands there moved to $Aside first, and back if $New
        cannot take its place. Throws where it did not, what stood there left whole. With -OrAnother
        one that another fetch put at $Place meanwhile will do as well.  #>
    param(
        [Parameter(Mandatory)] [string] $New,
        [Parameter(Mandatory)] [string] $Place,
        [Parameter(Mandatory)] [string] $Aside,
        [Parameter(Mandatory)] [string] $What,
        [switch] $OrAnother
    )

    if (Test-Path -LiteralPath $Place) {
        try { Move-Folder -Path $Place -Destination $Aside }
        catch [IO.DirectoryNotFoundException] { Write-Verbose 'another fetch moved it' }
        catch { throw "$What at $Place is in use, so it was left as it was and the new one dropped -- $($_.Exception.Message)" }
    }
    try { Move-Folder -Path $New -Destination $Place }
    catch {
        $why = $_
        if (Test-Path -LiteralPath $Place) { if ($OrAnother) { return } }
        elseif (Test-Path -LiteralPath $Aside) {
            # Remove-WorkDirectory keeps it and says where it is, should this fail too.
            try { Move-Folder -Path $Aside -Destination $Place } catch { Write-Verbose "not put back: $($_.Exception.Message)" }
        }
        throw $why
    }
}

function Save-StoreCopy {
    <#  See that the store holds $Copy, fetching it where it does not, or with -Force. Returns where
        it came from: 'store', 'git' or 'portal'.  #>
    param(
        [Parameter(Mandatory)] [hashtable] $Mod,
        [Parameter(Mandatory)] [object]    $Copy,
        [Parameter(Mandatory)] [string]    $StoreDirectory,
        [Parameter(Mandatory)] [string]    $PlayerDataPath,
        [Parameter(Mandatory)] [string]    $BaseUrl,
        [switch] $Force
    )

    if (-not $Force -and (Test-StoreCopy -Copy $Copy)) { return 'store' }

    $record = $Copy.Record
    foreach ($file in Get-ChildItem -Path (Join-Path ([WildcardPattern]::Escape($StoreDirectory)) '*' 'source.json') -ErrorAction SilentlyContinue) {
        # Another copy's record is only read to be named, so a broken one stops no fetch.
        try {
            $other = Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json # strict-lists: one
            $alike = $other.Name -ceq $record.Name -and $other.Version -eq $record.Version -and $file.DirectoryName -ne $Copy.Folder
            $from = "$($other.Url) $($other.Tag)".Trim()
        }
        catch {
            if (Test-Path -LiteralPath $file.FullName) { Write-Warning "fetch-mods: cannot read $($file.FullName), so its copy is not compared with this one -- $($_.Exception.Message)" }
            continue
        }
        if ($alike) {
            Write-Host "  $($record.Name)`: the store has another copy of $($record.Version), from $from; this one is kept apart"
        }
    }

    $work = New-WorkDirectory -Parent $StoreDirectory
    try {
        $staged = Join-Path $work 'new'
        New-Item -ItemType Directory -Path $staged | Out-Null
        $target = Join-Path $staged 'mod'
        if ($record.Source -eq 'git') { Save-GitMod -Name $record.Name -Url $record.Url -Tag $record.Tag -Target $target }
        else { Save-PortalMod -Mod $Mod -WorkDirectory $work -Target $target -PlayerDataPath $PlayerDataPath -BaseUrl $BaseUrl }
        Assert-PinnedVersion -Path $target -Name $record.Name -Version $record.Version `
            -Source ($record.Source -eq 'git' ? "git tag $($record.Tag)" : 'the mod portal')
        $record | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $staged 'source.json') -Encoding utf8
        Publish-StoreCopy -Staged $staged -Copy $Copy -Aside (Join-Path $work 'old') -Force:$Force
    }
    finally { Remove-WorkDirectory -Path $work -Place $Copy.Folder }
    return $record.Source
}

function Add-SetRecord {
    <#  Record in the store that $CacheDirectory may hold links into it: one file per set folder in
        .sets, holding its full path. Made before the first link, so that none goes unrecorded.  #>
    param([Parameter(Mandatory)] [string] $StoreDirectory, [Parameter(Mandatory)] [string] $CacheDirectory)

    $path = [IO.Path]::TrimEndingDirectorySeparator($CacheDirectory)
    $same = $IsWindows ? $path.ToLowerInvariant() : $path
    $id = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($same))).Substring(0, 12).ToLowerInvariant()
    $file = Join-Path $StoreDirectory '.sets' "$id.txt"
    if (Test-Path -LiteralPath $file) { return }
    New-Item -ItemType Directory -Path (Split-Path $file) -Force | Out-Null
    Set-Content -LiteralPath $file -Value $path -Encoding utf8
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

function Test-InFolder {
    <#  Whether $Path is $Folder or in it, by the paths Get-RealPath gives.  #>
    param([Parameter(Mandatory)] [string] $Path, [Parameter(Mandatory)] [string] $Folder)

    # One separator at the end of each: a drive's root has one already.
    $end = [IO.Path]::DirectorySeparatorChar
    $real, $around = $Path, $Folder | ForEach-Object { "$((Get-RealPath $_).TrimEnd($end))$end" }
    $real.StartsWith($around, ($IsWindows ? [StringComparison]::OrdinalIgnoreCase : [StringComparison]::Ordinal))
}

function Test-SamePath {
    <#  Whether two full paths are spelled alike, as the system reads names: letter case tells two
        folders apart off Windows.  #>
    param([Parameter(Mandatory)] [string] $One, [Parameter(Mandatory)] [string] $Other)

    [string]::Equals($One, $Other, $IsWindows ? [StringComparison]::OrdinalIgnoreCase : [StringComparison]::Ordinal)
}

function Get-LinkTarget {
    <#  Where the link at $Path leads, whether or not that is there; $null for anything else.  #>
    param([Parameter(Mandatory)] [string] $Path)

    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($item -and $item.LinkType -in 'Junction', 'SymbolicLink') { [string] $item.Target }
}

function Remove-SetLink {
    <#  Remove the link at $Path in a set, if one is there: the link itself, never what it leads to,
        and never a real copy.  #>
    param([Parameter(Mandatory)] [string] $Path)

    if (Get-LinkTarget -Path $Path) { (Get-Item -LiteralPath $Path -Force).Delete() }
}

function Invoke-Fetch {
    <#  Fetch one set into $CacheDirectory by way of the store, as links into it with -Link and as
        real copies without, and report where each mod came from: 'cache' where the set already held
        it, 'store' where the store did, else 'git' or 'portal'.  #>
    param(
        [Parameter(Mandatory)] [array]  $Mods,
        [Parameter(Mandatory)] [string] $CacheDirectory,
        [Parameter(Mandatory)] [string] $StoreDirectory,
        [Parameter(Mandatory)] [string] $PlayerDataPath,
        [Parameter(Mandatory)] [string] $BaseUrl,
        [switch] $Link,
        [switch] $PreferPortal,
        [switch] $Force
    )

    # There a mod's place in the set can be the store's own copy, which would become a link.
    if (Test-InFolder -Path $CacheDirectory -Folder $StoreDirectory) {
        throw "fetch-mods: the set's folder $CacheDirectory is in the store at $StoreDirectory. Give one outside it."
    }

    New-Item -ItemType Directory -Path $CacheDirectory, $StoreDirectory -Force | Out-Null
    $results = @()

    foreach ($mod in $Mods) {
        $entry = Join-Path $CacheDirectory $mod.Name
        $copy = Get-StoreCopy -Mod $mod -StoreDirectory $StoreDirectory -BaseUrl $BaseUrl -PreferPortal:$PreferPortal
        $isRight = {
            $to = Get-LinkTarget -Path $entry
            if ($Link) { $to -and (Test-SamePath $to $copy.Path) -and (Test-StoreCopy -Copy $copy) }
            else { -not $to -and (Get-ModVersion -Path $entry) -eq $mod.Version }
        }
        $linked = Get-LinkTarget -Path $entry
        if ($Link) { Add-SetRecord -StoreDirectory $StoreDirectory -CacheDirectory $CacheDirectory }
        if (-not $Force -and (& $isRight)) {
            Write-Host "  $($mod.Name)`: already cached at $($mod.Version)"
            $results += @{ Name = $mod.Name; Version = $mod.Version; Source = 'cache' }
            continue
        }

        $source = Save-StoreCopy -Mod $mod -Copy $copy -StoreDirectory $StoreDirectory `
            -PlayerDataPath $PlayerDataPath -BaseUrl $BaseUrl -Force:$Force
        # Built beside its place, then renamed: a copy cut short is not taken for whole, and what is
        # there, a link or a real copy as in a player's mods folder, stays where it cannot be.
        $work = New-WorkDirectory -Parent $CacheDirectory
        try {
            $new = Join-Path $work 'mod'
            if ($Link) { New-Item -ItemType ($IsWindows ? 'Junction' : 'SymbolicLink') -Path $new -Target $copy.Path | Out-Null }
            else { Copy-Item -LiteralPath $copy.Path -Destination $new -Recurse -Force }
            # A link whose folder is gone holds nothing, and off Windows cannot be moved aside.
            if ($linked -and -not [IO.Directory]::Exists("$entry$([IO.Path]::DirectorySeparatorChar)")) { Remove-SetLink -Path $entry }
            try { Switch-Folder -New $new -Place $entry -Aside (Join-Path $work 'old') -What "$($mod.Name)`: the set's copy" }
            # Another fetch may have filled the set meanwhile. With -Force what is right may be the
            # old copy, so there it does not do.
            catch { if ($Force -or -not (& $isRight)) { throw } }
        }
        finally { Remove-WorkDirectory -Path $work -Place $entry }
        $results += @{ Name = $mod.Name; Version = $mod.Version; Source = $source }
    }

    return $results
}

# ---------------------------------------------------------------------------------------------
# Self-test
# ---------------------------------------------------------------------------------------------

function Start-FakePortal {
    <#  A mod portal on loopback, so the download path can be driven without credentials.

        WHY THIS EXISTS RATHER THAN A REFUSING ADDRESS. The first version of this self-test pointed
        -PortalBaseUrl at a port nothing listens on and searched the output for a sentinel token. It
        passed, and it proved nothing: the API call fails first, so Get-PortalCredential is never
        reached and the token never enters the URL the check exists to police. A leak test that
        never handles the secret is the same class of pass as an asset check that never opens the
        archive.

        So this answers /api/mods/{name}/full for real, hands back a download_url, and logs every
        request line it receives -- INCLUDING the query string, token and all. That log is the proof
        the token actually travelled; the leak check is only meaningful because it did.  #>
    param(
        [Parameter(Mandatory)] [int]    $Port,
        [Parameter(Mandatory)] [string] $RequestLog,
        [Parameter(Mandatory)] [string] $Name,
        [Parameter(Mandatory)] [string] $Version,
        [Parameter(Mandatory)] [string] $ClaimedSha1,
        [string] $ZipPath,
        [switch] $FailDownload,
        # Answer no download until two have been asked for, so that two fetches are at work at once.
        [switch] $HoldForTwo
    )

    $job = Start-ThreadJob -Name 'fetch-mods self-test portal' -ScriptBlock {
        param($port, $log, $name, $version, $sha1, $zip, $fail, $hold)
        $held = [System.Collections.Generic.List[object]]::new()
        $h = [System.Net.HttpListener]::new()
        $h.Prefixes.Add("http://localhost:$port/")
        $h.Start()
        try {
            while ($true) {
                # In steps, so that removing the job ends it: a waiting GetContext cannot stop.
                $next = $h.GetContextAsync()
                while (-not $next.Wait(200)) { }
                $ctx = $next.Result
                $req = $ctx.Request
                $res = $ctx.Response
                Add-Content -LiteralPath $log -Value $req.Url.PathAndQuery
                $path = $req.Url.AbsolutePath
                if ($path -eq '/__stop') { $res.StatusCode = 200; $res.Close(); break }
                elseif ($path -like '/api/mods/*/full') {
                    $body = @{
                        name     = $name
                        releases = @(@{
                            version      = $version
                            file_name    = ($name + '_' + $version + '.zip')
                            sha1         = $sha1
                            download_url = '/download/' + $name + '/0000000000000000000000000000000000000000'
                        })
                    } | ConvertTo-Json -Depth 5
                    $b = [Text.Encoding]::UTF8.GetBytes($body)
                    $res.ContentType = 'application/json'
                    $res.StatusCode = 200
                    $res.OutputStream.Write($b, 0, $b.Length)
                    $res.Close()
                }
                elseif ($path -like '/download/*') {
                    if ($fail -or -not $zip) { $res.StatusCode = 500; $res.Close() }
                    else {
                        $held.Add($res)
                        if ($hold -and $held.Count -lt 2) { continue }
                        $b = [IO.File]::ReadAllBytes($zip)
                        foreach ($r in $held) {
                            $r.ContentType = 'application/zip'
                            $r.StatusCode = 200
                            $r.OutputStream.Write($b, 0, $b.Length)
                            $r.Close()
                        }
                        $held.Clear()
                    }
                }
                else { $res.StatusCode = 404; $res.Close() }
            }
        }
        finally { $h.Stop(); $h.Close() }
    } -ArgumentList $Port, $RequestLog, $Name, $Version, $ClaimedSha1, $ZipPath, ([bool]$FailDownload), ([bool]$HoldForTwo)
    # The listener starts on the job's thread, and a caller in this process can reach the port
    # before it does. On ubuntu-latest the self-test's last check, which calls from this process,
    # failed for want of this wait (grado-factorio-tools#117, in docs/measurements.md). So wait
    # here until the port answers, and after 60 s go on without an answer: the check that needed
    # one then fails by itself. On a busy machine the job can take over 5 s to begin.
    $waited = [Diagnostics.Stopwatch]::StartNew()
    while ($waited.Elapsed.TotalSeconds -lt 60) {
        try { [System.Net.Sockets.TcpClient]::new('localhost', $Port).Dispose(); break }
        catch { Start-Sleep -Milliseconds 100 }
    }
    $job
}

function Remove-FakePortal {
    <#  Remove what is left of the portals, and none of the session's own jobs, listed beside.  #>
    Get-Job -Name 'fetch-mods self-test portal' -ErrorAction SilentlyContinue |
        Remove-Job -Force -ErrorAction SilentlyContinue
}

function Test-ModStore {
    <#  The self-test's cases on the store and the links into it. Returns how many did not hold.
        Most call Invoke-Fetch in this process; those on what the parameters default to run the
        script itself. Every store is under $Temp.  #>
    param(
        [Parameter(Mandatory)] [string] $ScriptPath,
        [Parameter(Mandatory)] [string] $Temp,
        [Parameter(Mandatory)] [string] $PinFile,
        [Parameter(Mandatory)] [string] $ModName,
        [Parameter(Mandatory)] [string] $Zip,
        [Parameter(Mandatory)] [string] $Sha1,
        [Parameter(Mandatory)] [string] $PlayerDataPath,
        [Parameter(Mandatory)] [int]    $Port,
        [Parameter(Mandatory)] [scriptblock] $StopPortal
    )

    $root = Join-Path $Temp 'stores'
    $store = Join-Path $root 'store'
    $log = Join-Path $root 'requests.log'
    New-Item -ItemType File -Path $log -Force | Out-Null
    $baseUrl = "http://localhost:$Port"
    $servePortal = {
        param([hashtable] $More = @{})
        Start-FakePortal -Port $Port -RequestLog $log -Name $ModName -Version '1.0.0' -ClaimedSha1 $Sha1 -ZipPath $Zip @More
    }
    $downloads = { @(Get-Content -LiteralPath $log | Where-Object { $_ -like '/download/*' }).Count }

    # Two repositories of the same mod. Each tag's tree says in from.txt which it is; v3.0.0 is
    # mistagged, its info.json still at 2.0.0.
    $commit = {
        param($repo, $version, $tag)
        Set-Content -LiteralPath (Join-Path $repo 'info.json') -Value "{`"name`":`"$ModName`",`"version`":`"$version`"}"
        Set-Content -LiteralPath (Join-Path $repo 'from.txt') -Value "$(Split-Path $repo -Leaf) $tag"
        git -C $repo add .
        git -C $repo -c user.name=t -c user.email=t@example.invalid -c core.hooksPath=none -c commit.gpgSign=false commit -q -m $tag
        git -C $repo -c tag.gpgSign=false tag $tag
        if ($LASTEXITCODE) { throw "git could not make the tag $tag; the self-test needs git." }
    }
    $repoA = Join-Path $root 'repo-a'; $repoB = Join-Path $root 'repo-b'
    foreach ($repo in $repoA, $repoB) { git -c init.defaultBranch=main init -q $repo }
    & $commit $repoA '1.0.0' 'v1.0.0'
    & $commit $repoA '1.0.0' 'rel-1'
    & $commit $repoA '2.0.0' 'v2.0.0'
    & $commit $repoA '2.0.0' 'v3.0.0'
    & $commit $repoB '1.0.0' 'v1.0.0'

    $portalPin = @{ Name = $ModName; Version = '1.0.0' }
    $gitPin = @{ Name = $ModName; Version = '1.0.0'; Git = $repoA }
    # One fetch of one mod into the set folder named $Set: what it printed, and why it threw.
    $fetch = {
        param([string] $Set, [hashtable] $Pin, [hashtable] $More = @{ Link = $true })
        $said = [System.Collections.Generic.List[string]]::new()
        $why = ''
        try {
            Invoke-Fetch -Mods @($Pin) -CacheDirectory (Join-Path $root $Set) -StoreDirectory $store `
                -PlayerDataPath $PlayerDataPath -BaseUrl $baseUrl @More 6>&1 |
                Where-Object { $_ -isnot [hashtable] } | ForEach-Object { $said.Add("$_") }
        }
        catch { $why = $_.Exception.Message }
        foreach ($line in $said) { Write-Host "    $line" }
        if ($why) { Write-Host "    threw: $why" }
        @{ Text = $said -join "`n"; Threw = $why }
    }
    # A pin at a tag of its own, so that the store holds no copy of it yet.
    $freshPin = {
        param([string] $Tag)
        git -C $repoA -c tag.gpgSign=false tag $Tag v1.0.0
        @{ Name = $ModName; Version = '1.0.0'; Git = $repoA; Tag = $Tag }
    }
    # What another fetch would have put at $Folder, marked as not this one's.
    $another = {
        param([string] $Folder)
        New-Item -ItemType Directory -Path (Join-Path $Folder 'mod') -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $Folder 'mod' 'info.json') -Value "{`"name`":`"$ModName`",`"version`":`"1.0.0`"}"
        Set-Content -LiteralPath (Join-Path $Folder 'mod' 'from.txt') -Value 'another fetch'
    }
    $modIn = { param([string] $Set) Join-Path $root $Set $ModName }
    $linkIn = { param([string] $Set) Get-LinkTarget -Path (& $modIn $Set) }
    # Which tree a set reads: a tag's from.txt, or 'portal' for the zip, which has none.
    $readIn = {
        param([string] $Set)
        $mod = & $modIn $Set
        if (Test-Path -LiteralPath (Join-Path $mod 'from.txt')) { Get-Content -LiteralPath (Join-Path $mod 'from.txt') }
        elseif (Test-Path -LiteralPath (Join-Path $mod 'info.json')) { 'portal' }
        else { 'nothing' }
    }
    $listing = {
        param([string] $Path)
        @(Get-ChildItem -LiteralPath $Path -Recurse -File -Force | ForEach-Object { "$($_.FullName) $($_.Length)" }) -join "`n"
    }
    # The store's folders for a version, a fetch's work folders with them.
    $kept = {
        param([string] $Version)
        @(Get-ChildItem -LiteralPath $store -Directory -Force | Where-Object { $_.Name -like "*_$Version-*" -or $_.Name -like '.staging-*' } | ForEach-Object Name)
    }

    $cases = [ordered]@{
        'two sets that pin one portal version make one download, and both read one copy' = {
            $before = & $downloads
            & $fetch 'portal-1' $portalPin | Out-Null
            & $fetch 'portal-2' $portalPin | Out-Null
            ((& $downloads) - $before) -eq 1 -and (& $linkIn 'portal-1') -and
                (& $linkIn 'portal-1') -eq (& $linkIn 'portal-2') -and (& $readIn 'portal-2') -ceq 'portal'
        }
        'the store records each set folder that links into it' = {
            $recorded = @(Get-ChildItem -LiteralPath (Join-Path $store '.sets') -File | ForEach-Object { Get-Content -LiteralPath $_.FullName } | Sort-Object)
            Write-Host "    $($recorded -join ', ')"
            ($recorded -join '|') -ceq ((Join-Path $root 'portal-1'), (Join-Path $root 'portal-2') -join '|')
        }
        'one version from Git and from the portal is two copies, and a set gets the one it asks for' = {
            & $fetch 'git-1' $gitPin | Out-Null
            $first = & $readIn 'git-1'
            & $fetch 'git-1' $gitPin @{ Link = $true; PreferPortal = $true } | Out-Null
            $preferred = & $readIn 'git-1'
            & $fetch 'git-1' $gitPin | Out-Null
            Write-Host "    $first, then $preferred, then $(& $readIn 'git-1'); portal-1 reads $(& $readIn 'portal-1')"
            $first -ceq 'repo-a v1.0.0' -and $preferred -ceq 'portal' -and (& $readIn 'git-1') -ceq $first -and (& $readIn 'portal-1') -ceq 'portal'
        }
        'one version from two Git URLs, or at two tags of one, is a copy each, and the fetch says so' = {
            $url = & $fetch 'git-b' @{ Name = $ModName; Version = '1.0.0'; Git = $repoB }
            $tag = & $fetch 'git-tag' @{ Name = $ModName; Version = '1.0.0'; Git = $repoA; Tag = 'rel-1' }
            $names = "another copy of 1\.0\.0, from $([regex]::Escape($repoA)) v1\.0\.0"
            Write-Host "    read: $(& $readIn 'git-1'), $(& $readIn 'git-b'), $(& $readIn 'git-tag')"
            $url.Text -match $names -and $tag.Text -match $names -and (& $readIn 'git-1') -ceq 'repo-a v1.0.0' -and
                (& $readIn 'git-b') -ceq 'repo-b v1.0.0' -and (& $readIn 'git-tag') -ceq 'repo-a rel-1'
        }
        'a set moved to a new version reads it, one still on the old reads that, and the old copy keeps its files' = {
            & $fetch 'git-2' $gitPin | Out-Null
            $old = & $linkIn 'git-1'
            $before = & $listing $old
            & $fetch 'git-1' @{ Name = $ModName; Version = '2.0.0'; Git = $repoA } | Out-Null
            Write-Host "    git-1 reads $(& $readIn 'git-1'), git-2 $(& $readIn 'git-2')"
            (& $readIn 'git-1') -ceq 'repo-a v2.0.0' -and (& $readIn 'git-2') -ceq 'repo-a v1.0.0' -and
                $before -and (& $listing $old) -ceq $before
        }
        'a set link whose folder is gone is repaired, from Git and from the portal' = {
            foreach ($set in 'git-2', 'portal-1') { Remove-Item -LiteralPath (Split-Path (& $linkIn $set)) -Recurse -Force }
            $gone = "$(& $readIn 'git-2'), $(& $readIn 'portal-1')"
            & $fetch 'git-2' $gitPin | Out-Null
            & $fetch 'portal-1' $portalPin | Out-Null
            Write-Host "    read: $gone, then $(& $readIn 'git-2'), $(& $readIn 'portal-1')"
            $gone -ceq 'nothing, nothing' -and (& $readIn 'git-2') -ceq 'repo-a v1.0.0' -and (& $readIn 'portal-1') -ceq 'portal'
        }
        'a real copy in a linked set becomes a link, by a download and not by a move' = {
            $real = & $modIn 'was-real'
            New-Item -ItemType Directory -Path $real -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $real 'info.json') -Value "{`"name`":`"$ModName`",`"version`":`"1.0.0`"}"
            Set-Content -LiteralPath (Join-Path $real 'edited.txt') -Value 'by hand'
            Remove-Item -LiteralPath (Split-Path (& $linkIn 'portal-1')) -Recurse -Force
            $before = & $downloads
            & $fetch 'was-real' $portalPin | Out-Null
            ((& $downloads) - $before) -eq 1 -and (& $linkIn 'was-real') -and (& $linkIn 'was-real') -eq (& $linkIn 'portal-1') -and
                (& $readIn 'was-real') -ceq 'portal' -and -not (Test-Path -LiteralPath (Join-Path $real 'edited.txt'))
        }
        'an explicit folder gets a real copy from the store with no download, in place of a link too' = {
            $before = & $downloads
            & $fetch 'explicit' $portalPin @{} | Out-Null
            & $fetch 'portal-2' $portalPin @{} | Out-Null
            $same = (& $listing (& $linkIn 'portal-1')).Replace((& $linkIn 'portal-1'), '')
            (& $downloads) -eq $before -and -not (& $linkIn 'explicit') -and -not (& $linkIn 'portal-2') -and
                (& $listing (& $modIn 'explicit')).Replace((& $modIn 'explicit'), '') -ceq $same -and
                (& $listing (& $modIn 'portal-2')).Replace((& $modIn 'portal-2'), '') -ceq $same -and
                (Test-Path -LiteralPath (& $linkIn 'portal-1')) -and
                -not @(Get-ChildItem -LiteralPath (Join-Path $root 'explicit') -Force -Filter '.staging-*')
        }
        'a real copy already in an explicit folder at the pinned version is taken as it is' = {
            $mark = Join-Path (& $modIn 'explicit') 'mark.txt'
            Set-Content -LiteralPath $mark -Value 'here'
            & $fetch 'explicit' $gitPin @{} | Out-Null
            (Test-Path -LiteralPath $mark) -and (& $readIn 'explicit') -ceq 'portal'
        }
        'a copy that is not the pinned version reaches neither the store nor the set' = {
            $r = & $fetch 'mistagged' @{ Name = $ModName; Version = '3.0.0'; Git = $repoA }
            $left = @(& $kept '3.0.0')
            Write-Host "    in the store: $($left.Count)"
            $r.Threw -match 'pinned at 3\.0\.0 but git tag v3\.0\.0 delivered 2\.0\.0' -and -not $left -and (& $readIn 'mistagged') -ceq 'nothing'
        }
        'a fetch stopped before its copy is renamed into place leaves none, and the next one is whole' = {
            $pin = @{ Name = $ModName; Version = '2.0.0'; Git = $repoA }
            Remove-Item -LiteralPath (Split-Path (& $linkIn 'git-1')) -Recurse -Force
            $stopped = & { function Publish-StoreCopy { throw 'stopped here' }; & $fetch 'stopped' $pin }
            $left = @(& $kept '2.0.0')
            & $fetch 'stopped' $pin | Out-Null
            $stopped.Threw -ceq 'stopped here' -and -not $left -and (& $readIn 'stopped') -ceq 'repo-a v2.0.0'
        }
        '-Force replaces the copy every set reads' = {
            $mark = Join-Path (& $linkIn 'git-2') 'mark.txt'
            Set-Content -LiteralPath $mark -Value 'old'
            $r = & $fetch 'git-b' $gitPin @{ Link = $true; Force = $true }
            -not $r.Threw -and -not (Test-Path -LiteralPath $mark) -and (& $readIn 'git-2') -ceq 'repo-a v1.0.0' -and -not (& $kept 'none')
        }
        '-Force on a copy with a file held open fails, says so, and leaves the copy whole (Windows)' = {
            if (-not $IsWindows) { Write-Host '    not run: off Windows an open file stops no rename'; return $true }
            $copy = & $linkIn 'git-2'
            $before = & $listing $copy
            $open = [IO.File]::Open((Join-Path $copy 'info.json'), 'Open', 'Read', 'ReadWrite')
            try { $r = & $fetch 'git-2' $gitPin @{ Link = $true; Force = $true } } finally { $open.Dispose() }
            $r.Threw -match 'is in use' -and (& $listing $copy) -ceq $before -and -not (& $kept 'none')
        }
        '-Force on a real copy in an explicit folder with a file held open fails, says so, and leaves it whole (Windows)' = {
            if (-not $IsWindows) { Write-Host '    not run: off Windows an open file stops no rename'; return $true }
            $copy = & $modIn 'explicit'
            $before = & $listing $copy
            $open = [IO.File]::Open((Join-Path $copy 'info.json'), 'Open', 'Read', 'ReadWrite')
            try { $r = & $fetch 'explicit' $gitPin @{ Force = $true } } finally { $open.Dispose() }
            $r.Threw -match 'is in use' -and (& $listing $copy) -ceq $before -and
                -not @(Get-ChildItem -LiteralPath (Join-Path $root 'explicit') -Force -Filter '.staging-*')
        }
        '-Force whose new copy cannot be renamed into place puts the old one back, in the store and in an explicit folder' = {
            $held = foreach ($case in @{ Set = 'git-2'; Link = $true; Built = 'new' }, @{ Set = 'explicit'; Link = $false; Built = 'mod' }) {
                $stood = $case.Link ? (& $linkIn $case.Set) : (& $modIn $case.Set)
                $before = & $listing $stood
                # The rename of what was built fails; the one back is let through.
                $r = & {
                    function Move-Folder {
                        param($Path, $Destination)
                        if ((Split-Path $Path -Leaf) -ceq $case.Built) { throw 'rename refused' }
                        [IO.Directory]::Move($Path, $Destination)
                    }
                    & $fetch $case.Set $gitPin @{ Force = $true; Link = $case.Link }
                }
                $same = (& $listing $stood) -ceq $before
                Write-Host "    $($case.Set): as it was: $same"
                $r.Threw -match 'rename refused' -and $same
            }
            $held -notcontains $false -and -not (& $kept 'none')
        }
        'an old copy that cannot be put back either is kept whole, and the fetch says where' = {
            $stood = & $modIn 'explicit'
            $before = (& $listing $stood).Replace($stood, '')
            $r = & {
                function Move-Folder {
                    param($Path, $Destination)
                    if ($Destination -ceq $stood) { throw 'rename refused' }
                    [IO.Directory]::Move($Path, $Destination)
                }
                & $fetch 'explicit' $gitPin @{ Force = $true }
            } 3>&1
            $old = @(Get-ChildItem -LiteralPath (Split-Path $stood) -Force -Directory -Filter '.staging-*' | ForEach-Object { Get-Item -LiteralPath (Join-Path $_.FullName 'old') })
            $whole = $old.Count -eq 1 -and (& $listing $old[0].FullName).Replace($old[0].FullName, '') -ceq $before
            $warned = @($r | Where-Object { $_ -is [Management.Automation.WarningRecord] -and "$_" -match 'It is whole at .*old; move it to' }).Count
            Write-Host "    kept whole: $whole; warnings that say where: $warned"
            if ($old) { [IO.Directory]::Move($old[0].FullName, $stood); Remove-Item -LiteralPath (Split-Path $old[0].FullName) -Recurse -Force }
            $whole -and $warned -eq 1
        }
        'without -Force, a copy another fetch puts in the store just before the rename stays, and one that is not whole goes' = {
            $test = ${function:Test-StoreCopy}
            $calls = @{ N = 0 }
            $r = & {
                # The second look is the publisher's own: the other copy comes right after it.
                function Test-StoreCopy {
                    param($Copy)
                    $calls.N++
                    if ($calls.N -ne 2) { return & $test -Copy $Copy }
                    & $another $Copy.Folder
                    $false
                }
                & $fetch 'late' (& $freshPin 'late')
            }
            $stays = & $readIn 'late'
            Remove-Item -LiteralPath (Join-Path (& $linkIn 'late') 'info.json')
            $s = & $fetch 'late' @{ Name = $ModName; Version = '1.0.0'; Git = $repoA; Tag = 'late' }
            Write-Host "    read: $stays, then $(& $readIn 'late')"
            -not $r.Threw -and $stays -ceq 'another fetch' -and -not $s.Threw -and (& $readIn 'late') -ceq 'repo-a v1.0.0' -and -not (& $kept 'none')
        }
        'a record in the store that cannot be read is named in a warning, and stops no fetch' = {
            $records = @(foreach ($set in 'git-2', 'git-tag') { Join-Path (Split-Path (& $linkIn $set)) 'source.json' })
            $were = @(foreach ($file in $records) { Get-Content -LiteralPath $file -Raw })
            Set-Content -LiteralPath $records[0] -Value 'not json {'
            Set-Content -LiteralPath $records[1] -Value '{ "Version": "1.0.0" }'
            $r = @(& { & $fetch 'broken-record' (& $freshPin 'broken-record') } 3>&1)
            foreach ($i in 0, 1) { Set-Content -LiteralPath $records[$i] -Value $were[$i] }
            $warned = @($r | Where-Object { $_ -is [Management.Automation.WarningRecord] })
            foreach ($w in $warned) { Write-Host "    warned: $w" }
            $named = @(foreach ($file in $records) { @($warned | Where-Object { "$_".Contains($file) }).Count })
            $warned.Count -eq 2 -and ($named -join ',') -ceq '1,1' -and (& $readIn 'broken-record') -ceq 'repo-a v1.0.0'
        }
        'a set link that cannot be replaced is put back, and no link is in the work folder when that is deleted' = {
            $stood = & $linkIn 'git-2'
            $seen = [System.Collections.Generic.List[int]]::new()
            $refuse = @{ Now = $true }
            $r = & {
                function Move-Folder {
                    param($Path, $Destination)
                    if ($refuse.Now -and (Split-Path $Path -Leaf) -ceq 'mod') { throw 'rename refused' }
                    [IO.Directory]::Move($Path, $Destination)
                }
                function Remove-Item {
                    [CmdletBinding()] param([string] $LiteralPath, [switch] $Recurse, [switch] $Force)
                    $seen.Add(@(Get-ChildItem -LiteralPath $LiteralPath -Force | Where-Object LinkType).Count)
                    Microsoft.PowerShell.Management\Remove-Item @PSBoundParameters
                }
                & $fetch 'git-2' @{ Name = $ModName; Version = '1.0.0'; Git = $repoB }
                $refuse.Now = $false
                & $fetch 'replaced' $gitPin | Out-Null
                & $fetch 'replaced' @{ Name = $ModName; Version = '1.0.0'; Git = $repoB } | Out-Null
            }
            Write-Host "    linked to $(& $linkIn 'git-2'); links in each folder deleted: $($seen -join ', ')"
            $r.Threw -match 'rename refused' -and $stood -and (& $linkIn 'git-2') -ceq $stood -and (& $readIn 'git-2') -ceq 'repo-a v1.0.0' -and
                (& $readIn 'replaced') -ceq 'repo-b v1.0.0' -and $seen.Count -gt 0 -and -not ($seen -ne 0) -and
                -not @(Get-ChildItem -LiteralPath (Join-Path $root 'git-2') -Force -Filter '.staging-*')
        }
        'a branch is not taken for a tag of its name, whether or not that tag is there' = {
            git -C $repoA branch only-branch v1.0.0
            git -C $repoA branch both v2.0.0
            $none = & $fetch 'branch' @{ Name = $ModName; Version = '1.0.0'; Git = $repoA; Tag = 'only-branch' }
            $left = & $readIn 'branch'
            $both = & $fetch 'branch' (& $freshPin 'both')
            Write-Host "    read: $left, then $(& $readIn 'branch')"
            $none.Threw -match 'could not fetch the tag only-branch' -and $left -ceq 'nothing' -and -not (& $kept 'none') -and
                -not $both.Threw -and (& $readIn 'branch') -ceq 'repo-a v1.0.0'
        }
        'a fetch with git''s variables naming another repository gets the mod, writes nothing there, and leaves them set' = {
            $pin = & $freshPin 'elsewhere'
            $refs = { @(git -C $repoB for-each-ref) + @(git -C $repoB rev-parse HEAD) + @(git -C $repoB status --short) -join ' ' }
            $before = & $refs
            $theirs = Join-Path $repoB '.git'
            $names = @{ GIT_DIR = $theirs; GIT_WORK_TREE = $repoB; GIT_INDEX_FILE = Join-Path $theirs 'index'; GIT_ATTR_SOURCE = 'no-such-tree'
                GIT_REFERENCE_BACKEND = "files://$($theirs.Replace('\', '/'))" }
            foreach ($name in $names.Keys) { [Environment]::SetEnvironmentVariable($name, $names[$name]) }
            try {
                $r = & $fetch 'elsewhere' $pin
                $lost = @($names.Keys | Where-Object { [Environment]::GetEnvironmentVariable($_) -cne $names[$_] })
            }
            finally { foreach ($name in $names.Keys) { Remove-Item -LiteralPath "Env:$name" -ErrorAction SilentlyContinue } }
            if ($lost) { Write-Host "    not put back: $lost"; return $false }
            Write-Host "    reads $(& $readIn 'elsewhere')"
            $changed = git -C (& $modIn 'elsewhere') status --short
            -not $r.Threw -and -not $LASTEXITCODE -and -not $changed -and (& $readIn 'elsewhere') -ceq 'repo-a v1.0.0' -and $before -and (& $refs) -ceq $before
        }
        'where git does not list its variables, a fetch fails and leaves the caller''s environment as it was' = {
            $pin = & $freshPin 'no-list'
            $was = $env:GIT_TERMINAL_PROMPT, $env:GIT_ATTR_NOSYSTEM
            try {
                $env:GIT_TERMINAL_PROMPT, $env:GIT_ATTR_NOSYSTEM = 'mine', 'mine too'
                $r = & {
                    function git { $global:LASTEXITCODE = 128 }
                    & $fetch 'no-list' $pin
                }
                $after = "$env:GIT_TERMINAL_PROMPT, $env:GIT_ATTR_NOSYSTEM"
            }
            finally { $env:GIT_TERMINAL_PROMPT, $env:GIT_ATTR_NOSYSTEM = $was }
            Write-Host "    after: $after"
            $r.Threw -match 'git did not list the variables' -and $after -ceq 'mine, mine too'
        }
        'a setting handed on in the environment is read by a fetch' = {
            $pin = & $freshPin 'handed-on'
            $pin.Git = 'https://example.invalid/mod'
            $names = @{ GIT_CONFIG_COUNT = '1'; GIT_CONFIG_KEY_0 = "url.$repoA.insteadOf"; GIT_CONFIG_VALUE_0 = $pin.Git }
            foreach ($name in $names.Keys) { [Environment]::SetEnvironmentVariable($name, $names[$name]) }
            try { $r = & $fetch 'handed-on' $pin }
            finally { foreach ($name in $names.Keys) { Remove-Item -LiteralPath "Env:$name" -ErrorAction SilentlyContinue } }
            -not $r.Threw -and (& $readIn 'handed-on') -ceq 'repo-a v1.0.0'
        }
        'a copy from Git holds the bytes committed, whatever line endings the user''s git writes, and a long path' = {
            $repo = Join-Path $root 'repo-c'
            git -c init.defaultBranch=main init -q $repo
            $long = Join-Path ('d' * 60) ('e' * 60) ('f' * 60) 'deep.txt'
            New-Item -ItemType Directory -Path (Split-Path (Join-Path $repo $long)) -Force | Out-Null
            $files = 'plain.txt', 'marked.lua', 'templated.txt', $long
            foreach ($file in $files) { [IO.File]::WriteAllText((Join-Path $repo $file), "a`nb`n") }
            Set-Content -LiteralPath (Join-Path $repo '.gitattributes') -Value '*.lua text'
            git -C $repo config core.longpaths true
            git -C $repo config core.safecrlf false
            & $commit $repo '1.0.0' 'v1.0.0'
            $config = Join-Path $root 'crlf.gitconfig'
            $attributes = Join-Path $root 'crlf.gitattributes'
            Set-Content -LiteralPath $attributes -Value 'plain.txt text eol=crlf'
            $template = Join-Path $root 'crlf-template'
            New-Item -ItemType Directory -Path (Join-Path $template 'info') | Out-Null
            Set-Content -LiteralPath (Join-Path $template 'info' 'attributes') -Value 'templated.txt text eol=crlf'
            Set-Content -LiteralPath $config -Value @(
                "[core]`n`tautocrlf = true`n`teol = crlf`n`tattributesFile = $($attributes.Replace('\', '/'))"
                "[init]`n`ttemplateDir = $($template.Replace('\', '/'))")
            $was = $env:GIT_CONFIG_GLOBAL, $env:GIT_ATTR_NOSYSTEM
            $program = (Get-Command git -CommandType Application)[0].Source
            $seen = [System.Collections.Generic.List[string]]::new()
            try {
                $env:GIT_CONFIG_GLOBAL = $config
                $env:GIT_ATTR_NOSYSTEM = 'mine'
                $r = & {
                    # Whether the system's file is read shows in this variable alone.
                    function git { if ($args -cnotcontains '--local-env-vars') { $seen.Add($env:GIT_ATTR_NOSYSTEM) }; & $program @args }
                    & $fetch 'bytes' @{ Name = $ModName; Version = '1.0.0'; Git = $repo }
                }
                $after = $env:GIT_ATTR_NOSYSTEM
            }
            finally { $env:GIT_CONFIG_GLOBAL, $env:GIT_ATTR_NOSYSTEM = $was }
            $sizes = @(foreach ($file in $files) { (Get-Item -LiteralPath (Join-Path (& $linkIn 'bytes') $file)).Length }) -join ','
            Write-Host "    bytes, 4 committed in each: $sizes; GIT_ATTR_NOSYSTEM for git: $($seen -join ','), then $after"
            -not $r.Threw -and $sizes -ceq '4,4,4,4' -and $seen.Count -gt 0 -and -not ($seen -cne '1') -and $after -ceq 'mine'
        }
        'a link to the copy''s path in other letter case is right on Windows, and another folder elsewhere' = {
            $copy = Split-Path (& $linkIn 'git-tag')
            $upper = Join-Path $root 'STORE' (Split-Path $copy -Leaf)
            if (-not $IsWindows) { & $another $upper }
            $entry = & $modIn 'other-case'
            New-Item -ItemType Directory -Path (Split-Path $entry) -Force | Out-Null
            New-Item -ItemType ($IsWindows ? 'Junction' : 'SymbolicLink') -Path $entry -Target (Join-Path $upper 'mod') | Out-Null
            $r = & $fetch 'other-case' @{ Name = $ModName; Version = '1.0.0'; Git = $repoA; Tag = 'rel-1' }
            Write-Host "    reads $(& $readIn 'other-case')"
            ($r.Text -match 'already cached') -eq $IsWindows -and (& $readIn 'other-case') -ceq 'repo-a rel-1'
        }
        'of two fetches into one set, the later one takes the link the other made, but not a link to another copy' = {
            $filled = {
                param([string] $Set, [string] $Target)
                & {
                    # The other fetch's link comes just before this one's rename.
                    function Move-Folder {
                        param($Path, $Destination)
                        if ((Split-Path $Path -Leaf) -ceq 'mod') { New-Item -ItemType ($IsWindows ? 'Junction' : 'SymbolicLink') -Path $Destination -Target $Target | Out-Null }
                        [IO.Directory]::Move($Path, $Destination)
                    }
                    & $fetch $Set $gitPin
                }
            }
            $same = & $filled 'two-same' (& $linkIn 'git-2')
            $other = & $filled 'two-other' (& $linkIn 'git-tag')
            Write-Host "    read: $(& $readIn 'two-same'), $(& $readIn 'two-other')"
            -not $same.Threw -and (& $readIn 'two-same') -ceq 'repo-a v1.0.0' -and $other.Threw -and (& $readIn 'two-other') -ceq 'repo-a rel-1'
        }
        'a set folder in the store is refused, by its path and through a link, and one beside the store is not' = {
            $copy = Split-Path (& $linkIn 'git-tag')
            $before = & $listing $copy
            New-Item -ItemType ($IsWindows ? 'Junction' : 'SymbolicLink') -Path (Join-Path $root 'into') -Target $store | Out-Null
            $inside = "store/$(Split-Path $copy -Leaf)", "into/$(Split-Path $copy -Leaf)", 'store', 'into/new/set'
            $refused = @(foreach ($set in $inside) { (& $fetch $set $gitPin).Threw -match 'is in the store at' })
            $beside = & $fetch 'store-beside' $gitPin
            Write-Host "    refused: $($refused -join ', ')"
            $refused -notcontains $false -and (& $listing $copy) -ceq $before -and -not (Test-Path -LiteralPath (Join-Path $store 'new')) -and
                -not $beside.Threw -and (& $readIn 'store-beside') -ceq 'repo-a v1.0.0'
        }
        'a folder under the root of its drive is in that root, and the root is not in the folder' = {
            $top = [IO.Path]::GetPathRoot($root)
            $found = (Test-InFolder -Path $root -Folder $top), (Test-InFolder -Path $top -Folder $top), (Test-InFolder -Path $top -Folder $root)
            Write-Host "    $root in ${top}: $($found -join ', ')"
            ($found -join ',') -ceq 'True,True,False'
        }
        '-Force takes a copy another fetch puts in the store at the rename for its own' = {
            $r = & {
                function Move-Folder {
                    param($Path, $Destination)
                    if ((Split-Path $Path -Leaf) -ceq 'new') { & $another $Destination }
                    [IO.Directory]::Move($Path, $Destination)
                }
                & $fetch 'forced' (& $freshPin 'forced') @{ Link = $true; Force = $true }
            }
            Write-Host "    reads $(& $readIn 'forced')"
            -not $r.Threw -and (& $readIn 'forced') -ceq 'another fetch' -and -not (& $kept 'none')
        }
        'one set folder in two letter cases is recorded once on Windows, and twice elsewhere' = {
            $count = { @(Get-ChildItem -LiteralPath (Join-Path $store '.sets') -File).Count }
            & $fetch 'cased' $gitPin | Out-Null
            $before = & $count
            & $fetch 'CASED' $gitPin | Out-Null
            Write-Host "    records: $before, then $(& $count)"
            (& $count) - $before -eq ($IsWindows ? 0 : 1)
        }
        'a mod whose name differs in letter case alone is not named as another copy' = {
            $r = & $fetch 'upper' @{ Name = $ModName.ToUpperInvariant(); Version = '1.0.0'; Git = $repoA }
            -not $r.Threw -and $r.Text -match 'cloning' -and $r.Text -notmatch 'another copy'
        }
        'a folder in a pin with a separator at its end is the same repository as without' = {
            $r = & $fetch 'ended' @{ Name = $ModName; Version = '1.0.0'; Git = "$repoA$([IO.Path]::DirectorySeparatorChar)" }
            -not $r.Threw -and (& $linkIn 'ended') -and (& $linkIn 'ended') -ceq (& $linkIn 'git-2')
        }
        'a pin can name a file by a relative path, as a bundle' = {
            git -C $repoB bundle create -q (Join-Path $root 'mod.bundle') --all
            Push-Location -LiteralPath $root
            try { $r = & $fetch 'bundle' @{ Name = $ModName; Version = '1.0.0'; Git = 'mod.bundle' } } finally { Pop-Location }
            -not $r.Threw -and (& $readIn 'bundle') -ceq 'repo-b v1.0.0'
        }
    }
    # These start a portal of their own: one whose downloads fail, and two that count two at once.
    $ownPortal = [ordered]@{
        '-Force whose download fails leaves the old copy whole' = {
            $copy = & $linkIn 'portal-1'
            Set-Content -LiteralPath (Join-Path $copy 'mark.txt') -Value 'old'
            $before = & $listing $copy
            $job = & $servePortal @{ FailDownload = $true }
            try { $r = & $fetch 'portal-1' $portalPin @{ Link = $true; Force = $true } } finally { & $StopPortal $job }
            $r.Threw -match 'download failed' -and (& $listing $copy) -ceq $before
        }
        'two fetches of one version at once both end with a whole copy, the script''s own -Link linking them' = {
            $shared = Join-Path $root 'store-raced'
            $before = & $downloads
            $job = & $servePortal @{ HoldForTwo = $true }
            try {
                $runs = foreach ($set in 'raced-1', 'raced-2') {
                    Start-Process -FilePath 'pwsh' -NoNewWindow -PassThru -RedirectStandardOutput (Join-Path $root "$set.txt") `
                        -RedirectStandardError (Join-Path $root "$set-error.txt") -ArgumentList @(
                            '-NoProfile', '-File', $ScriptPath, '-PinFile', $PinFile, '-Set', 'selftest', '-CacheDirectory', (Join-Path $root $set), '-Link',
                            '-StoreDirectory', $shared, '-PlayerDataPath', $PlayerDataPath, '-PortalBaseUrl', $baseUrl)
                }
                # Read now: a process whose handle was never read gives no exit code once it ends.
                foreach ($p in $runs) { $null = $p.Handle }
                $ended = @(foreach ($p in $runs) { $p.WaitForExit(90000) })
                foreach ($p in $runs) { if (-not $p.HasExited) { $p.Kill() } }
            }
            finally { & $StopPortal $job }
            $codes = @(foreach ($p in $runs) { $p.ExitCode }) -join ','
            Write-Host "    exit $codes, $((& $downloads) - $before) downloads; $(& $readIn 'raced-1'), $(& $readIn 'raced-2')"
            foreach ($set in 'raced-1', 'raced-2') { Get-Content -LiteralPath (Join-Path $root "$set-error.txt") | ForEach-Object { Write-Host "    $_" } }
            $false -notin $ended -and $codes -ceq '0,0' -and ((& $downloads) - $before) -eq 2 -and (& $readIn 'raced-1') -ceq 'portal' -and
                (& $linkIn 'raced-1') -and (& $linkIn 'raced-1') -eq (& $linkIn 'raced-2') -and
                -not @(Get-ChildItem -LiteralPath $shared -Force -Filter '.staging-*')
        }
        'with neither folder given, .mod-cache/<set>/ gets links into the default store' = {
            $variable = $IsWindows ? 'LOCALAPPDATA' : 'HOME'
            $place = Join-Path $root 'home'
            $project = Join-Path $root 'project'
            New-Item -ItemType Directory -Path $place, $project -Force | Out-Null
            $was = [Environment]::GetEnvironmentVariable($variable)
            $job = & $servePortal
            try {
                [Environment]::SetEnvironmentVariable($variable, $place)
                $p = Start-Process -FilePath 'pwsh' -NoNewWindow -Wait -PassThru -WorkingDirectory $project `
                    -RedirectStandardOutput (Join-Path $root 'default.txt') -RedirectStandardError (Join-Path $root 'default-error.txt') `
                    -ArgumentList @('-NoProfile', '-File', $ScriptPath, '-PinFile', $PinFile, '-Set', 'selftest', '-PlayerDataPath', $PlayerDataPath, '-PortalBaseUrl', $baseUrl)
            }
            finally { [Environment]::SetEnvironmentVariable($variable, $was); & $StopPortal $job }
            $expected = $IsWindows ? (Join-Path $place 'grado-factorio-tools\mod-store') : (Join-Path $place '.local/share/grado-factorio-tools/mod-store')
            $led = Get-LinkTarget -Path (Join-Path $project '.mod-cache' 'selftest' $ModName)
            Write-Host "    exit $($p.ExitCode), linked to $led"
            $p.ExitCode -eq 0 -and $led -and $led.StartsWith($expected + [IO.Path]::DirectorySeparatorChar) -and
                (Get-ModVersion -Path $led) -ceq '1.0.0'
        }
    }

    $failed = 0
    $run = {
        param([string] $Name, [scriptblock] $Case)
        $ok = try { & $Case } catch { Write-Host "    threw: $($_.Exception.Message)"; $false }
        # One $true and nothing else: a case that leaks a value fails.
        $ok = $ok -is [bool] -and $ok
        Write-Host "  $($ok ? 'ok' : 'FAILED'): $Name"
        $ok
    }
    $job = & $servePortal
    try { foreach ($name in $cases.Keys) { if (-not (& $run $name $cases[$name])) { $failed++ } } }
    finally { & $StopPortal $job }
    foreach ($name in $ownPortal.Keys) { if (-not (& $run $name $ownPortal[$name])) { $failed++ } }
    return $failed
}

function Invoke-KeepingErrors {
    <#  Run $Action, and leave $Error as it was before, whatever $Action did to it.  #>
    param([Parameter(Mandatory)] [scriptblock] $Action)

    $held = $Error.ToArray()
    try { & $Action }
    finally {
        $Error.Clear()
        $Error.AddRange($held)
    }
}

function Invoke-SelfTest {
    <#  Prove what a passing fetch does not show.

        Every portal check but the last runs the real script in a child process against the loopback
        portal above, so what is exercised is the shipped code path rather than a re-implementation
        of it. The last calls Save-PortalMod in this process, because a child takes its $Error with
        it and that is the leak it looks for.  #>
    param([Parameter(Mandatory)] [string] $ScriptPath, [string] $UserPinFile)

    $temp = Join-Path ([IO.Path]::GetTempPath()) ('fetchmods-selftest-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Path $temp -Force | Out-Null
    $failures = 0
    $sentinel = 'SENTINEL-TOKEN-b3a1f29c47d5'

    # THE FIXTURE MANIFEST. The self-test brings its own pins rather than borrowing a consumer's,
    # so it proves the same thing in every repository. `selftest` has no Git entry on purpose: that
    # is what makes it take the portal route, and so drives the token.
    $modName = 'fetchmods-selftest-mod'
    $fixture = Join-Path $temp 'pins.psd1'
    @"
@{
    Sets = @{
        selftest = @( @{ Name = '$modName'; Version = '1.0.0' } )
        low      = @( @{ Name = 'shared'; Version = '1.0.0' }; @{ Name = 'only-low'; Version = '1.0.0' } )
        high     = @( @{ Name = 'shared'; Version = '2.0.0' } )
        also     = @( @{ Name = 'shared'; Version = '1.0.0' }; @{ Name = 'only-also'; Version = '1.0.0' } )
    }
    Lanes = @{ 'low-also' = @('low', 'also') }
}
"@ | Set-Content -LiteralPath $fixture -Encoding utf8

    # The credentials the child will use: real shape, invented values.
    $creds = Join-Path $temp 'player-data.json'
    @{ 'service-username' = 'selftest-user'; 'service-token' = $sentinel } |
        ConvertTo-Json | Set-Content -LiteralPath $creds -Encoding utf8

    # The zip the fake portal serves: a real archive holding a real info.json, so the unpack and the
    # version check downstream are exercised rather than stubbed. Its `package` table carries an
    # empty key, as fluid-connection-indicators 0.2.9's does: valid JSON that ConvertFrom-Json
    # refuses without -AsHashtable, which is why Get-ModVersion once could not read that release.
    # The good-download check fails if it again cannot.
    $stage = Join-Path $temp ('stage\' + $modName + '_1.0.0')
    New-Item -ItemType Directory -Path $stage -Force | Out-Null
    @{ name = $modName; version = '1.0.0'; title = 'fetch-mods self-test fixture'
       author = 'fetch-mods.ps1'; factorio_version = '2.0'; dependencies = @('base'); package = @{ '' = '' } } |
        ConvertTo-Json | Set-Content -LiteralPath (Join-Path $stage 'info.json') -Encoding utf8
    $zip = Join-Path $temp 'served.zip'
    Compress-Archive -Path $stage -DestinationPath $zip -Force
    $trueSha1 = (Get-FileHash -LiteralPath $zip -Algorithm SHA1).Hash

    # A free port, taken and released so the listener can claim it.
    $probe = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
    $probe.Start(); $port = $probe.LocalEndpoint.Port; $probe.Stop()

    $runChild = {
        param([string] $CacheDir, [string] $CaptureDir, [bool] $Loud)
        New-Item -ItemType Directory -Path $CaptureDir -Force | Out-Null
        $out = Join-Path $CaptureDir 'stdout.txt'
        $err = Join-Path $CaptureDir 'stderr.txt'
        $psArgs = @(
            '-NoProfile', '-File', $ScriptPath,
            '-PinFile', $fixture,
            '-Set', 'selftest',
            '-CacheDirectory', $CacheDir,
            '-StoreDirectory', "$CacheDir-store",
            '-PlayerDataPath', $creds,
            '-PortalBaseUrl', ('http://localhost:' + $port),
            '-Force'
        )
        if ($Loud) { $psArgs += '-Verbose' }
        $p = Start-Process -FilePath 'pwsh' -ArgumentList $psArgs -NoNewWindow -Wait -PassThru `
            -RedirectStandardOutput $out -RedirectStandardError $err
        $text = (Get-Content -LiteralPath $out -Raw -ErrorAction SilentlyContinue) + "`n" +
                (Get-Content -LiteralPath $err -Raw -ErrorAction SilentlyContinue)
        return @{ Code = $p.ExitCode; CaptureDir = $CaptureDir; Text = $text }
    }

    $stopPortal = {
        param($Job)
        try { Invoke-WebRequest -Uri ('http://localhost:' + $port + '/__stop') -TimeoutSec 5 -Verbose:$false | Out-Null } catch { }
        Wait-Job -Job $Job -Timeout 10 | Out-Null
        Remove-Job -Job $Job -Force -ErrorAction SilentlyContinue
    }

    try {
        # -------------------------------------------------------------------------------------
        # THE MANIFEST BEFORE THE PORTAL. This half needs no network and no credentials, so a
        # broken set list is reported before a fake portal is spent on it.
        #
        # What it holds is Join-ModSets' refusal, not its arithmetic. A union that deduplicates by
        # name has exactly one way to be quietly wrong: two sets pinning the same mod at different
        # versions, where picking either is a version decision that belongs in the manifest rather
        # than in a helper. The fixture's `low` + `high` is that case, and it is not a lane, so
        # without this the guard would never run.
        Write-Host 'self-test: a union of two sets pinning one mod at two versions must be refused.'

        # THE EXPECTED SIZES ARE DERIVED, NOT WRITTEN DOWN. Refreshing the pins is editing numbers
        # in a manifest, and a refresh that grows a set must not fail the one check meant to
        # certify the manifest. So the expectation is counted from the sets by hand here -- same
        # data, different code path from Join-ModSets, which is what makes it worth asserting at
        # all. Over the fixture's lanes, and over -PinFile's when one was given.
        $manifests = [ordered]@{ 'the fixture' = Import-PinFile -Path $fixture }
        if ($UserPinFile) { $manifests[(Split-Path $UserPinFile -Leaf)] = Import-PinFile -Path $UserPinFile }
        $composed = [ordered]@{}
        $dupes = @()
        $wrongSize = @()
        foreach ($label in $manifests.Keys) {
            $script:MOD_SETS = $manifests[$label].Sets
            $script:COMBINED_SETS = $manifests[$label].Lanes
            foreach ($lane in $COMBINED_SETS.Keys) {
                # A lane that refuses to compose is a finding, not a crash: the self-test is the run
                # that exists to explain what went wrong, so it goes on to its other halves.
                try { $lanes = @(Join-ModSets $COMBINED_SETS[$lane]) }
                catch { $wrongSize += "$lane ($label) does not compose -- $($_.Exception.Message)"; continue }
                $composed["$lane ($label)"] = $lanes.Count
                $distinct = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
                foreach ($family in $COMBINED_SETS[$lane]) {
                    foreach ($mod in $MOD_SETS[$family]) { [void] $distinct.Add($mod.Name) }
                }
                # PER LANE, not across all of them: two lanes may share members by design, and
                # flattening them together reported every one of those as a duplicate.
                foreach ($g in ($lanes | Group-Object { $_.Name })) {
                    if ($g.Count -gt 1) { $dupes += "$($g.Name) twice in $lane ($label)" }
                }
                if ($lanes.Count -ne $distinct.Count) {
                    $wrongSize += "$lane ($label) is $($lanes.Count) mods, expected $($distinct.Count)"
                }
            }
        }
        $script:MOD_SETS = $manifests['the fixture'].Sets
        $script:COMBINED_SETS = $manifests['the fixture'].Lanes

        # OUTSIDE THE CATCH. These three assertions used to sit inside it, so they ran only when the
        # guard threw -- if it ever stopped throwing, the run reported that one failure and
        # silently skipped the other two rather than also evaluating them.
        $refused = ''
        try {
            Join-ModSets 'low', 'high' | Out-Null
        }
        catch { $refused = $_.Exception.Message }

        if (-not $refused) {
            Write-Host '  FAILED: shared at 1.0.0 and 2.0.0 in one lane was not refused.'; $failures++
        }
        elseif ($refused -notmatch 'shared is pinned at') {
            Write-Host "  FAILED: refused for the wrong reason -- $refused"; $failures++
        }
        if ($dupes)     { Write-Host "  FAILED: $($dupes -join '; ')"; $failures++ }
        if ($wrongSize) { Write-Host "  FAILED: $($wrongSize -join '; ')"; $failures++ }
        if ($refused -match 'shared is pinned at' -and -not $dupes -and -not $wrongSize) {
            Write-Host '  ok: the conflict is named and refused, and the composed lanes are'
            Write-Host ("      $(($composed.Keys | ForEach-Object { "$_ $($composed[$_])" }) -join ', ') " +
                        'mods, each matching its sets'' distinct count with no name appearing twice')
        }

        # -------------------------------------------------------------------------------------
        Write-Host 'self-test: a machine with no Factorio credentials must say so.'
        try {
            Get-PortalCredential -Path (Join-Path $temp 'absent.json') | Out-Null
            Write-Host '  FAILED: a missing player-data.json did not throw.'; $failures++
        }
        catch {
            if ($_.Exception.Message -match 'No Factorio credentials') { Write-Host '  ok: a missing file names the cause' }
            else { Write-Host "  FAILED: wrong message -- $($_.Exception.Message)"; $failures++ }
        }
        $signedOut = Join-Path $temp 'signed-out.json'
        '{ "last-played-version": { "build_version": 84539 } }' | Set-Content -LiteralPath $signedOut -Encoding utf8
        try {
            Get-PortalCredential -Path $signedOut | Out-Null
            Write-Host '  FAILED: a player-data.json without the keys did not throw.'; $failures++
        }
        catch {
            if ($_.Exception.Message -match 'service-username' -and $_.Exception.Message -match 'service-token') {
                Write-Host '  ok: a signed-out player-data.json names both missing keys'
            }
            else { Write-Host "  FAILED: wrong message -- $($_.Exception.Message)"; $failures++ }
        }

        # -------------------------------------------------------------------------------------
        Write-Host 'self-test: the token must travel, and must reach no captured output.'
        $log = Join-Path $temp 'requests-fail.log'
        New-Item -ItemType File -Path $log -Force | Out-Null
        $job = Start-FakePortal -Port $port -RequestLog $log -Name $modName -Version '1.0.0' `
            -ClaimedSha1 $trueSha1 -ZipPath $zip -FailDownload
        $r = & $runChild (Join-Path $temp 'cache-fail') (Join-Path $temp 'capture-fail') $true
        & $stopPortal $job

        $served = Get-Content -LiteralPath $log -Raw -ErrorAction SilentlyContinue
        # The anti-vacuous half: unless the portal SAW the token, the leak check below is empty.
        if ($served -notmatch [regex]::Escape($sentinel)) {
            Write-Host '  FAILED: the token never reached the download request, so this proves nothing.'
            Write-Host "          requests seen: $served"
            $failures++
        }
        elseif ($r.Code -eq 0) {
            Write-Host '  FAILED: a 500 from the download endpoint did not fail the run.'; $failures++
        }
        else {
            $leaked = @(Get-ChildItem -Path $r.CaptureDir -File -Recurse | Where-Object {
                (Get-Content -LiteralPath $_.FullName -Raw -ErrorAction SilentlyContinue) -match [regex]::Escape($sentinel) })
            if ($leaked) {
                Write-Host "  FAILED: the token reached $($leaked.Count) captured file(s): $(($leaked | ForEach-Object Name) -join ', ')"
                $failures++
            }
            else {
                Write-Host "  ok: the portal saw the token, the run failed, and $($r.Text.Length) bytes of"
                Write-Host '      captured stdout/stderr -- taken with -Verbose, the obvious way a URL leaks -- hold none of it'
            }
        }

        # -------------------------------------------------------------------------------------
        Write-Host 'self-test: a download whose sha1 does not match must be refused.'
        $log2 = Join-Path $temp 'requests-badsha.log'
        New-Item -ItemType File -Path $log2 -Force | Out-Null
        $job = Start-FakePortal -Port $port -RequestLog $log2 -Name $modName -Version '1.0.0' `
            -ClaimedSha1 ('a' * 40) -ZipPath $zip
        $cacheBad = Join-Path $temp 'cache-badsha'
        $r = & $runChild $cacheBad (Join-Path $temp 'capture-badsha') $false
        & $stopPortal $job

        if ($r.Code -eq 0) {
            Write-Host '  FAILED: a zip whose sha1 disagreed with the portal was accepted.'; $failures++
        }
        elseif ($r.Text -notmatch 'sha1') {
            Write-Host "  FAILED: it failed, but not with a message about the hash -- $($r.Text)"; $failures++
        }
        elseif (Test-Path (Join-Path $cacheBad $modName)) {
            Write-Host '  FAILED: the mod was unpacked into the cache despite failing its hash.'; $failures++
        }
        elseif (Get-ChildItem -LiteralPath "$cacheBad-store" -Force) {
            Write-Host "  FAILED: the store was left holding $((Get-ChildItem -LiteralPath "$cacheBad-store" -Force | ForEach-Object Name) -join ', ')."; $failures++
        }
        else { Write-Host '  ok: the mismatch is named and nothing reaches the cache or the store' }

        # -------------------------------------------------------------------------------------
        Write-Host 'self-test: a good download lands, and its zip goes while one already in .zips stays.'
        $log3 = Join-Path $temp 'requests-good.log'
        New-Item -ItemType File -Path $log3 -Force | Out-Null
        $job = Start-FakePortal -Port $port -RequestLog $log3 -Name $modName -Version '1.0.0' `
            -ClaimedSha1 $trueSha1 -ZipPath $zip
        $cacheGood = Join-Path $temp 'cache-good'
        $oldZip = Join-Path $cacheGood '.zips' "${modName}_1.0.0.zip"
        New-Item -ItemType Directory -Path (Split-Path $oldZip) -Force | Out-Null
        Copy-Item -LiteralPath $zip -Destination $oldZip
        $first = & $runChild $cacheGood (Join-Path $temp 'capture-good') $false
        & $stopPortal $job
        $zips = @(Get-ChildItem -LiteralPath $cacheGood, "$cacheGood-store" -Recurse -Force -Filter '*.zip' | ForEach-Object FullName)

        $landed = Get-ModVersion -Path (Join-Path $cacheGood $modName)
        if ($first.Code -ne 0) {
            Write-Host "  FAILED: a valid download did not succeed (exit $($first.Code)) -- $($first.Text)"; $failures++
        }
        elseif ($landed -ne '1.0.0') {
            Write-Host "  FAILED: the cache holds '$landed', not the pinned 1.0.0."; $failures++
        }
        elseif ($zips.Count -ne 1 -or $zips[0] -ne $oldZip) {
            Write-Host "  FAILED: the zips left are '$($zips -join ', ')', not the one that was there before."; $failures++
        }
        elseif (Get-LinkTarget -Path (Join-Path $cacheGood $modName)) {
            Write-Host '  FAILED: an explicit -CacheDirectory got a link without -Link.'; $failures++
        }
        else { Write-Host '  ok: a real copy at its pinned version, the downloaded zip gone and the old one there' }

        # -------------------------------------------------------------------------------------
        # THE LEAK THE CHILD-PROCESS CHECK CANNOT SEE. The token check above reads files the child
        # wrote, and a child that exits takes its $Error with it -- so a token sitting in the
        # ErrorRecord looks identical to no token at all. This calls Save-PortalMod IN THIS PROCESS,
        # where $Error survives the failure and can be read, which is the only way to tell those
        # apart.
        Write-Host 'self-test: a failed download must leave no token in $Error either.'
        # PowerShell keeps 256: past that, a new error pushes the oldest out and the count stays.
        foreach ($before in 0, 256) {
            $log4 = Join-Path $temp "requests-errorscan-$before.log"
            New-Item -ItemType File -Path $log4 -Force | Out-Null
            $job = Start-FakePortal -Port $port -RequestLog $log4 -Name $modName -Version '1.0.0' `
                -ClaimedSha1 $trueSha1 -ZipPath $zip -FailDownload
            # Only now, as the wait for the portal leaves errors of its own.
            $Error.Clear()
            for ($i = 1; $i -le $before; $i++) { try { throw "earlier error $i" } catch { } }
            $thrown = ''
            try {
                Save-PortalMod -Mod @{ Name = $modName; Version = '1.0.0' } `
                    -WorkDirectory (New-WorkDirectory -Parent $temp) -Target (Join-Path $temp "errorscan-$before") `
                    -PlayerDataPath $creds -BaseUrl ('http://localhost:' + $port) | Out-Null
            }
            catch { $thrown = $_.Exception.Message }
            # Read before the stop call: one that is lost leaves an error of its own, which pushes
            # out another. The second call here finds no portal, so one is lost each time.
            $errorDump = ($Error | Format-List * -Force | Out-String)
            # Newest first. The one record a failed request adds pushes out the oldest, number 1.
            $stayed = @($Error | ForEach-Object { "$_" } | Where-Object { $_ -like 'earlier error *' }) -join ','
            $expected = @(for ($i = $before; $i -gt 1; $i--) { "earlier error $i" }) -join ','
            & $stopPortal $job
            if ($before) { & $stopPortal $job }

            $sawToken = (Get-Content -LiteralPath $log4 -Raw -ErrorAction SilentlyContinue) -match [regex]::Escape($sentinel)
            if (-not $sawToken) {
                Write-Host '  FAILED: the token never reached the download request, so this proves nothing.'
                $failures++
            }
            elseif (-not $thrown) {
                Write-Host '  FAILED: a 500 from the download endpoint did not throw.'; $failures++
            }
            elseif ($thrown -match [regex]::Escape($sentinel)) {
                Write-Host '  FAILED: the thrown message carries the token.'; $failures++
            }
            elseif ($errorDump -match [regex]::Escape($sentinel)) {
                Write-Host '  FAILED: the token survives in $Error -- the ErrorRecord holds the request'
                Write-Host '          URI even when the message is clean, so scrubbing the message is not enough.'
                $failures++
            }
            elseif ($stayed -cne $expected) {
                Write-Host '  FAILED: the errors that were in $Error before the download are not all there still.'; $failures++
            }
            else {
                Write-Host "  ok: the portal saw the token, the throw is clean, and `$Error, holding $before before, holds no copy"
            }
        }

        # -------------------------------------------------------------------------------------
        # The checks clear $Error, and a session can run this self-test in itself.
        Write-Host 'self-test: a session that runs this in itself keeps the errors it held.'
        $Error.Clear()
        foreach ($i in 1, 2) { try { throw "held $i" } catch { } }
        Invoke-KeepingErrors { $Error.Clear(); try { throw 'made meanwhile' } catch { } }
        $stayed = $Error -join ', '
        if ($stayed -cne 'held 2, held 1') { Write-Host "  FAILED: `$Error holds '$stayed', not the two errors held before."; $failures++ }
        else { Write-Host '  ok: the two errors held before are there, in order, and none made meanwhile' }

        # -------------------------------------------------------------------------------------
        Write-Host 'self-test: a session that runs this in itself keeps its own jobs.'
        $own = Start-ThreadJob -Name 'held' -ScriptBlock { Start-Sleep 600 }
        $job = Start-FakePortal -Port $port -RequestLog (Join-Path $temp 'requests-jobs.log') -Name $modName `
            -Version '1.0.0' -ClaimedSha1 $trueSha1
        Remove-FakePortal
        $stayed = @($own, $job | Where-Object { Get-Job -Id $_.Id -ErrorAction SilentlyContinue } | ForEach-Object Name) -join ', '
        $own, $job | Remove-Job -Force -ErrorAction SilentlyContinue
        if ($stayed -cne 'held') { Write-Host "  FAILED: the jobs left are '$stayed', not the session's own alone."; $failures++ }
        else { Write-Host "  ok: the portal's job is removed, and the session's own is left" }

        # -------------------------------------------------------------------------------------
        Write-Host 'self-test: the store.'
        $failures += Test-ModStore -ScriptPath $ScriptPath -Temp $temp -PinFile $fixture -ModName $modName `
            -Zip $zip -Sha1 $trueSha1 -PlayerDataPath $creds -Port $port -StopPortal $stopPortal
    }
    finally {
        Remove-FakePortal
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }

    Write-Host ''
    if ($failures -gt 0) {
        Write-Host "FAILED - self-test: $failures check(s) did not hold."
        exit 1
    }
    Write-Host 'OK - self-test passed.'
    exit 0
}

# ---------------------------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------------------------

if ($SelfTest) {
    $cleared = Clear-GitEnvironment -Also $GIT_NOT_LISTED
    try { Invoke-KeepingErrors { Invoke-SelfTest -ScriptPath $PSCommandPath -UserPinFile $PinFile } }
    finally { Restore-GitEnvironment $cleared }
}

if (-not $PinFile) { throw 'Give -PinFile: the manifest of pinned sets. Get-Help shows its format.' }
$pins = Import-PinFile -Path $PinFile
$MOD_SETS = $pins.Sets
$COMBINED_SETS = $pins.Lanes
if (-not $Set) { $Set = $pins.Default }
if (-not $Set) { throw "Give -Set: $PinFile names no Default." }
if (-not $CacheDirectory) { $CacheDirectory = Join-Path '.mod-cache' $Set; $Link = $true }
if (-not $StoreDirectory) { $StoreDirectory = Get-DefaultModStore }
if (-not $StoreDirectory) { throw "fetch-mods: $($IsWindows ? 'LOCALAPPDATA' : 'HOME') is not set, so there is no default place for the mod store. Give -StoreDirectory." }
# In full, as a link's target has to be.
$CacheDirectory, $StoreDirectory = $CacheDirectory, $StoreDirectory |
    ForEach-Object { $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($_) }

# @() FOR THE SAME REASON THE $results LINE BELOW HAS ONE, and this needed it only once
# Resolve-ModSet existed: `$MOD_SETS[$Set]` was a hashtable INDEX and indexes do not unroll, while a
# function RETURN does. Without it a one-mod set came back as the bare hashtable, so $mods.Count
# counted its two KEYS and the banner said "2 mods" for a set of one. Invoke-Fetch declares [array]
# $Mods and coerces, so the fetch itself still worked and -SelfTest still passed -- which is exactly
# why the wrong number is the only symptom, and why it would have survived a long time.
$mods = @(Resolve-ModSet -Name $Set)

Write-Host "fetch-mods: $Set -- $($mods.Count) mods into $CacheDirectory, as $($Link ? 'links to' : 'real copies from') the store at $StoreDirectory"
if ($PreferPortal) { Write-Host '            -PreferPortal: taking the portal route even where a git source exists' }

# @() BECAUSE POWERSHELL UNROLLS A ONE-ELEMENT ARRAY ON RETURN. Without it a single-mod set --
# a one-mod set -- comes back as the bare hashtable, and $results.Count then counts its three KEYS
# rather than one mod, so the summary claimed "3 mods" for a set of one.
if (-not $PlayerDataPath) { throw 'fetch-mods: there is no %APPDATA% to find player-data.json under, so give -PlayerDataPath.' }
$results = @(Invoke-Fetch -Mods $mods -CacheDirectory $CacheDirectory -StoreDirectory $StoreDirectory `
    -PlayerDataPath $PlayerDataPath -BaseUrl $PortalBaseUrl -Link:$Link -PreferPortal:$PreferPortal -Force:$Force)

Write-Host ''
foreach ($r in $results) {
    Write-Host ("  {0,-28} {1,-8} {2}" -f $r.Name, $r.Version, $r.Source)
}
Write-Host ''
Write-Host "OK - $($results.Count) mods at their pinned versions in $CacheDirectory"
Write-Host "     Load them with: pwsh -File $(Join-Path $PSScriptRoot 'load-harness.ps1') -Mods $CacheDirectory"
