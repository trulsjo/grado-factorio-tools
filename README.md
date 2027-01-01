# grado-factorio-tools

Shared tooling for the Factorio mod projects — the scripts that are not about any one mod and should
not be maintained twice.

Siblings that consume it, each carrying this repo as a submodule at `vendor/grado-factorio-tools`:

- [realistic-fusion-refreshed](https://github.com/trulsjo/realistic-fusion-refreshed) — where most of
  this tooling was written and still lives
- [grado-factorio-modpack](https://github.com/trulsjo/grado-factorio-modpack)

## Status

**One tool extracted, and that extraction is finished.** `scripts/commit-check.ps1` is here, this
repo's own `commit-msg` hook runs it, and both siblings resolve it from the submodule rather than
holding a copy. No copy of it remains anywhere.

**Three more are extracted and finished.** `scripts/fetch-mods.ps1` and the load harness are here
and nowhere else: `realistic-fusion-refreshed` deleted its copies and takes both from the
submodule. So is `scripts/pack-mods.ps1`, below: `realistic-fusion-refreshed` deleted its copy,
the modpack deleted its own zipper, and both pack through this one. ~~Everything else earmarked
still lives in `realistic-fusion-refreshed`, working and gated.~~ What is earmarked and has not
moved, `scripts/name-check.ps1`, the rest of `scripts/factorio-lib.ps1` and
`scripts/load-check.ps1`, whose harness alone moved, still lives in
`realistic-fusion-refreshed`, working and gated. See
[docs/extraction-plan.md](docs/extraction-plan.md) for what is earmarked, how entangled each piece
is, what has moved, and what has to be written from nothing.

**Three scripts have moved here from `grado-factorio-modpack`, ~~and that repository still holds
its copies~~ and that repository deleted its copies on 2026-10-11.** `scripts/markdown-check.ps1`,
`scripts/get-dump.ps1` and `scripts/refuse-cd-into-mod-cache.ps1`, all below, were ruled to move
on 2026-10-08. ~~Each copy goes when the modpack's contraction ticket for it lands.~~
grado-factorio-modpack#221 deleted all three.

**Two more have moved here from `realistic-fusion-refreshed`, ~~which still holds its copies~~
which deleted its copies by 2026-10-14.** The tree viewer and `scripts/locale-check.ps1`, both
below, came on 2026-10-11 with five helpers they and its name check use between them. ~~Each copy
goes when that repository's contraction ticket for it lands.~~ realistic-fusion-refreshed#686
deleted the five helpers on 2026-10-12, and realistic-fusion-refreshed#690 the tree viewer and
the locale check on 2026-10-14. Each contraction, with its tickets and commits, is in
[docs/extraction-plan.md](docs/extraction-plan.md), *The contractions of 2026-10-11 to
2026-10-14*.

**Two tools written here from nothing:** `scripts/resolve-modpack.ps1`
([#14](https://github.com/trulsjo/grado-factorio-tools/issues/14)) and
`scripts/pr-body-check.ps1`
([#96](https://github.com/trulsjo/grado-factorio-tools/issues/96)), both below. The second's
heading check is ported from `grado-factorio-modpack`
([#171](https://github.com/trulsjo/grado-factorio-tools/issues/171)).

The commit-message convention this repo and its siblings share is declared in
[docs/commit-convention.md](docs/commit-convention.md). The three claim grades, for a sibling
that adopts them, and the rules of review that go with them are in
[docs/claim-grades.md](docs/claim-grades.md). This repo does not apply them to its own docs.
The issue-tracker conventions shared with the siblings are in
[docs/tracker-conventions.md](docs/tracker-conventions.md), linked from a stub page as
[ADR 0003](docs/adr/0003-shared-agent-docs-are-linked-from-the-pin-never-imported.md) says.

Nothing is moved out of a working repo until it is agreed — see `CLAUDE.md`.

## What belongs here

Three things, in the order Truls named them:

1. **Coexistence checking** — loading a mod alongside other mod sets and proving they still load.
   Here: `fetch-mods.ps1` fills a cache with third-party mods at pinned versions, git first and the
   portal as fallback, and `load-harness.ps1` loads a set of mods in isolation and says whether it
   loaded. A mod's own invariants stay in its own repository and run on top — see below.
2. **Technology tree viewer** — renders a mod set's tech tree as a self-contained zoomable HTML
   page.
3. **Mod portal upload** — **does not exist yet, anywhere.** `pack-mods.ps1` builds the zips and
   says so in its own header: *"It uploads nothing and it changes no version."* This repo is where
   that machinery gets written.

Likely to follow, because they are about *a* Factorio mod rather than *this* Factorio mod: the
parts of the shared PowerShell library that are not RFR-specific. The commit-message check and
the locale check have already moved — see Status above. The prototype-name check was ruled on
2026-10-11 to stay in `realistic-fusion-refreshed` for now; the extraction plan says why.

## Resolving a modpack

`scripts/resolve-modpack.ps1` answers, for a modpack and a game build, which release of each mod in
the pack's closure, its required and recommended (`+`) mods, that build would install, and
whether those releases satisfy each other. A Grado pack runs it before every release, to check
that its declared `base >=` minimum is still true. It reads only the public
portal API, which needs no login.

    pwsh -File scripts/resolve-modpack.ps1 -Line 2.1 -Build 2.1.23 -PinFile pins.psd1 `
        Grado_NonChanging/info.json Grado_ChangingBase/info.json Grado_ABC/info.json `
        Grado_ABCX/info.json Grado_ABCS/info.json

Pass the pack and every pack it depends on, as `-InfoJson`, the trailing arguments; a pack named by
another is read from those files rather than the portal. `-PortalBaseUrl` names another portal
address; only `/api/mods/<name>/full` is read. It prints, per pack, the effective floor and every
violation or unresolvable member, and exits non-zero on either. A `-Build` off its `-Line`, as
`2.1.20` with `2.0`, is refused before the portal is asked. `-PinFile` writes the picks as one set
per pack. `-SelfTest` proves it can fail, with no network. What it cannot see is in its header.

The game's own mods (`base`, `space-age`, `quality`, `elevated-rails`, `recycler`) and the
exact-case rule they are matched by live in `scripts/game-mods.ps1`. The resolver dot-sources it,
and so does a consumer that has to agree with the resolver on which names are the game's.

## Checking that mods coexist

Three steps, no glue between them: resolve a pack (above) to a pin file, fetch that set into a
cache, and load the cache.

    pwsh -File scripts/fetch-mods.ps1 -PinFile pins.psd1 -Set Grado_NonChanging
    pwsh -File scripts/load-harness.ps1 .mod-cache/Grado_NonChanging path/to/Grado_NonChanging

`fetch-mods.ps1` reads no pins of its own: `-PinFile` is the consumer's manifest, and its header
shows the format. A mod with a Git entry is cloned at its tag; any other is downloaded from the
portal with the credentials Factorio keeps in `player-data.json`, so sign in to the game once.
`-PreferPortal` takes the portal even for a mod with a Git entry, to exercise the credential path.
`-PlayerDataPath` names another `player-data.json`, which a run off Windows must, having no default,
and `-PortalBaseUrl` another portal address; `-SelfTest` points both at its own.

Each mod version is kept once, in a store every project on the machine shares, and
`.mod-cache/<set>/` is filled with links into it, so a second project that pins the same version
downloads nothing. The store is `%LOCALAPPDATA%\grado-factorio-tools\mod-store` on Windows and
`~/.local/share/grado-factorio-tools/mod-store` elsewhere, or where `-StoreDirectory` says. One copy
is a name, a version and a source: the portal, or one Git URL and tag.

- An explicit `-CacheDirectory` gets real copies, made from the store's, unless `-Link` asks for
  links: it may be a player's own mods folder, where the game could change the store.
- `-Force` fetches again a version the store already holds, and every project sees the new copy. It
  replaces the old one only once the new one is whole, and fails, leaving the old one, where that is
  in use.
- A fetch deletes the zip it downloaded, and no other: an old `.zips` folder in a set stays.
- A copy in the store that someone edited is not noticed. `-Force` fetches it again.
- A fetch removes no version that no set links to any more. `prune-mod-store.ps1` does:

      pwsh -File scripts/prune-mod-store.ps1
      pwsh -File scripts/prune-mod-store.ps1 -Remove

`scripts/prune-mod-store.ps1` lists each version in the store that no set on record links to, with
its source and size, and changes nothing. `-Remove` deletes them. While a set on record cannot be
read, as on a drive that is not there, `-Remove` deletes nothing and names the set; `-Forget` with
that set's folder takes it off the record, and refuses a set that is there and can be read. A set
whose folder is gone holds nothing, and a project folder that was moved holds nothing until its next
fetch. `-StoreDirectory` names another store than the default. What it leaves alone and what it
cannot see are in its header.

`load-harness.ps1` takes mod directories, zips, or directories of them, and never touches the
player's mods, saves or `player-data.json`. A link in such a directory whose folder is gone stops
it, named, and fetching the set again repairs the link; the scripts below that read a directory of
mods through the same library stop too. `-With space-age` enables bundled mods. A consumer with
checks of its own passes `-Check <script>`, or dot-sources `load-harness-lib.ps1` to dump the data
stage and load again under other mod lists. `-FactorioExe` names the game; without it, the game is
`$env:FACTORIO_EXE`, then a Steam path on the machine the harness was written on, so on any other
machine pass one of the two. The scripts below that start the game take `-FactorioExe` too, except
`dump-walk.ps1`: its self-test starts the game through `get-dump.ps1` and passes none, so only
`$env:FACTORIO_EXE` or that Steam path reaches it. Both scripts take `-SelfTest`; the harness's
needs the game installed.

Two of the library's functions are for a caller's own checks, both lifted from
realistic-fusion-refreshed's `factorio-lib.ps1`. `Find-MissingAssets` reads a `--dump-data` dump
and returns each `.png` or `.ogg` its prototypes name that is not on disk, which a headless load
never opens (#349). It reads the dump, not the source, so a path built by joining strings is seen.
`Stop-LaunchedGame` kills a game a caller launched, waits for it to exit, then removes the
harness, junctions first; it only warns when the removal fails, so it never replaces the caller's
own error (#351). Their cases are in `load-harness.ps1 -SelfTest`.

## Launching the game with a set of mods

`scripts/dev-launch.ps1`, lifted from realistic-fusion-refreshed (#350), starts the full game
with its window, with the mods it is given junctioned into a mod directory of their own, so an edit
and a restart is the whole loop. The mods are its arguments, directories or zips, as the
harness's are; `-With` enables bundled mods; `-ModDirectory` says where the directory goes, under
`%TEMP%` unless given, and a folder the script did not make is refused (#423); `-FactorioExe`
names the game; `-Wait` blocks until it exits. It launches from a directory holding
`steam_appid.txt`, so a Steam build does not relaunch through Steam and lose the mod directory. It
runs with the player's own saves and settings. A run deletes the junctions in the mod directory
and the zips it copied in itself, and keeps any other zip or folder put there by hand. Before the
launch it names each folder, and each zip named `<name>_<version>.zip`, as the game loads those
too (#571).

    pwsh -File scripts/dev-launch.ps1 -With space-age ./my-mod
    pwsh -File scripts/dev-launch.ps1 -Clean

`-Clean` removes the directory, junctions first. A run and `-Clean` alike refuse an existing
`-ModDirectory` that is a file, or a folder that is not empty and holds no
`README-BEFORE-DELETING.txt`, the marker the script writes first into each folder it makes.
`-SelfTest` holds that refusal and starts no game; a launch on a Steam build and on a zip install
is recorded in `docs/measurements.md`.

`get-dump.ps1` gives the path of a `--dump-data` dump of a directory of mods, and runs the game
only when its cache holds no dump of that set:

    pwsh -File scripts/get-dump.ps1 .mod-cache/Grado_NonChanging -With space-age

The path is the last line it prints. The cache is `.dump-cache` under the current directory, or
`-CacheDirectory`; keep it out of git. A set is the game build, the bundled mods enabled and each
mod's name, version and size, so the same mods in another directory are served the same dump. It
reads sizes and not contents: what that misses is in its header. `-Disabled` loads the named mods
of the directory disabled, or a bundled one such as quality, a comma list in exact case, and
`-FactorioExe` names the game, as the harness takes it. `-SelfTest` needs no game.

## Reading a dump

Five scripts each take dumps from `get-dump.ps1` and print Markdown, so a figure in a page is
pasted and not retyped. They were written for
[grado-factorio-modpack#139](https://github.com/trulsjo/grado-factorio-modpack/issues/139), from
the measurements that repository's catalogue and load records hold. Four name no mod;
`dump-walk.ps1` knows three names of Space Age's, which its header lists. Each header says what
the script reads and what it does not see.

| Script | Dumps | Prints |
|---|---|---|
| `dump-walk.ps1` | one, or two with `-Against` | what can be researched and made from what the surfaces supply, and what each surface makes from its own materials |
| `dump-planets.ps1` | one, or two with `-Against` | each planet's resources and settings, and whether they name anything the dump lacks |
| `dump-shared-names.ps1` | four: `-Base`, `-First`, `-Second`, `-Both` | the names two mod sets each define, and which definition the two together hold |
| `dump-keys.ps1` | one, or two with `-Below`, and a `config.ini`, `-Config`, the player's unless named | the custom inputs that share a default key with an engine control or are linked to one |
| `dump-diff.ps1` | two | the prototypes one has and the other has not, and those that differ, by field; a row counts its names, and lists them unless there are more than `-MaxNames` |

    pwsh -File scripts/dump-walk.ps1 <pack dump> -Against <Space Age dump> -BroughtIn wood

All five take `-SelfTest`. The walk's runs on a dump of Space Age with Quality, which it makes
through `get-dump.ps1` and so needs the game, unless `-Dump` names one; the other four read
fixtures.

## Tracing which mods define a name

A dump says which definition of a name stands, not which mods wrote one.
`scripts/trace-definitions.ps1` loads a set of mods through the harness with a tracing mod it
writes into the harness's mod directory, which logs every `data.extend` with the mod whose stage
file made it. It prints each name two or more mods define, each definer with its stage in order,
and the one that stands. Names core or base define are counted apart. Written for
[#173](https://github.com/trulsjo/grado-factorio-tools/issues/173), for
[grado-factorio-modpack#331](https://github.com/trulsjo/grado-factorio-modpack/issues/331).

    pwsh -File scripts/trace-definitions.ps1 .mod-cache/Grado_ABCS -With space-age

`-SelfTest` loads five fixture mods, and so needs the game; `-SelfTest -NoGame` reads only two logs
written for it, and `scripts/check.ps1` runs that. `-KeepTemp` keeps the harness, the game's
`trace-stdout.txt` in it. `-FactorioExe` names the game, as the harness takes it. What the tracing
mod cannot see, such as a prototype assigned into `data.raw` directly, is in the header.

## Counting resources on a new map

Two scripts and a mod answer which resources a mod leaves with no entity, on a map of the same
seed and set with it and without it. They were written for
[#161](https://github.com/trulsjo/grado-factorio-tools/issues/161), from the throwaway scripts of
[grado-factorio-modpack#307](https://github.com/trulsjo/grado-factorio-modpack/issues/307).

```powershell
pwsh -File scripts/count-resources.ps1 .mod-cache/Grado_ABCS -With space-age -Seed 140140 `
    -Radius 48 -NoPlanets -Name abcs-rso-r48 -OutDirectory counts
pwsh -File scripts/compare-resource-counts.ps1 -Under rso-mod `
    -With counts/abcs-rso-r48.json,counts/abcs-rso-r24.json `
    -Without counts/abcs-norso-r48.json,counts/abcs-norso-r24.json `
    -AlsoDiffers Grado_ABC,Grado_ABCS,Grado_ChangingBase,Grado_NonChanging
```

The cache is the modpack's, from its checkout. Its four pack mods require `rso-mod`, so a run
without `rso-mod` leaves them out too, and `-AlsoDiffers` names them.

`count-resources.ps1` loads the mods through the harness with `scripts/grado-count`, a mod that
counts every `resource` entity by name in a square of chunks around each surface's origin. It
creates the map, runs it 700 ticks, and copies out the counts, the game's stdout, the mods it
resolved, and a fingerprint of each mod directory before and after. It needs the game, which
`-FactorioExe` names, as the harness takes it.
`-Mods` and `-With` each take a comma list, as `-With space-age,quality`.
`-Radius` sets the square, and `-NoPlanets` creates no planet's surface, so with Space Age the
map has Nauvis alone.

`compare-resource-counts.ps1` prints each resource one side places and the other places on no
surface, and per surface what each places that the other does not. A side may be several runs:
each surface is read from the run that generated the most chunks there. It refuses, and prints
only why, when the seeds, a surface's square, the surfaces counted, or the mods differ;
`-AlsoDiffers` names the mods that may differ besides `-Under`'s. `-SelfTest` runs a case
of each refusal and one of a resource neither side places, with no game. What each cannot see
is in its header, and grado-count's in its `control.lua`.

## Seeing a set's technology tree

`tree-viewer.ps1` renders the technology tree of a set of mods as one zoomable HTML page, each
technology coloured by the mod that created it:

    pwsh -File scripts/tree-viewer.ps1 .mod-cache/krastorio2 path/to/my-mod -FocusMod my-mod

It takes the same mod paths as `load-harness.ps1`, loads them the same isolated way, and writes
`tree-viewer-out/tech-tree.html` under the current directory; `-OutName` and `-OutDirectory` change
that, and `-FactorioExe` names the game, as the harness takes it. `-FocusMod` names the mods whose
items, fluids and entities are paired with like-named ones of the other mods. It is a probe: exit 0
means it ran and wrote the page, not that the tree is right. The page loads two libraries from a
CDN, so it needs the network to render. `tree-layout-probe.js` is pasted into the browser console on
a rendered page to measure layout alternatives. `-SelfTest` needs the game.
~~`realistic-fusion-refreshed` still holds its own copy of all three files, until [its
#676](https://github.com/trulsjo/realistic-fusion-refreshed/issues/676) lands.~~
`realistic-fusion-refreshed` deleted its copy of all three files on 2026-10-14, for
[realistic-fusion-refreshed#676](https://github.com/trulsjo/realistic-fusion-refreshed/issues/676).

## Checking that a mod's prototypes have names

`locale-check.ps1` fails when a prototype of the mods' own would show a player `Unknown key` in
place of its name, or a name or description with an engine error left in it:

    pwsh -File scripts/locale-check.ps1 path/to/my-mod -Prefix my-

It takes the same mod paths as `load-harness.ps1`. `-Prefix` is how it tells the mods' own
prototypes from the game's, so a mod whose prototype names share no prefix cannot use it. It
takes two dumps and creates no map: a pass says nothing about the mod loading, and it does not
read the name of a custom input. `-Nameless` names prototype types it must not ask a name of, a
comma list: a type with no name a player sees. `-FactorioExe` names the game, as the harness
takes it. `-SelfTest` plants prototypes it must catch, and needs the
game. ~~`realistic-fusion-refreshed` still
holds its own copy, until
[its #677](https://github.com/trulsjo/realistic-fusion-refreshed/issues/677) lands.~~
`realistic-fusion-refreshed` deleted its copy on 2026-10-14, for
[realistic-fusion-refreshed#677](https://github.com/trulsjo/realistic-fusion-refreshed/issues/677).

## Keeping an agent session out of the mod cache

An agent session's tooling writes state files into the directory its shell stands in, and a file
inside a mod in the cache is part of what the game loads. `scripts/refuse-cd-into-mod-cache.ps1`
is a hook that refuses a shell command which would stand in `.mod-cache` under a repository root,
or in the mod store every project shares, and lets through one that reads either by path.

This repository cannot wire it for a consumer, and keeps no mod cache of its own: a session reads
its hooks from the consumer's own tracked settings. A consumer's line in its
`.claude/settings.json` is the first `.EXAMPLE` in
[the script's header](scripts/refuse-cd-into-mod-cache.ps1), on a `PreToolUse` entry whose
`matcher` is `Bash|PowerShell`, as
[ADR 0004](docs/adr/0004-a-shared-hook-is-wired-from-the-pin-by-each-consumer.md) rules.

`-Root` is the repository whose cache is guarded, and `-CacheName` names the caches, a
comma-separated list that defaults to `.mod-cache`; the `case` has to name each. The shared store
is guarded at its default place without a parameter, once the `case` holds its name as the
example's does, and `-StoreDirectory` names one kept elsewhere, whose name the `case` then holds
too. The `case` keeps PowerShell from starting before every shell command. Exit 2 refuses and says
what to do instead. Any other failure exits non-zero and not 2, and says on stderr that the command
was not checked: no `-Root`, an empty `-CacheName`, a tool call it cannot read, or a library not
beside it, `hook-matcher.ps1`, which reads a Git Bash path, or `mod-store-lib.ps1`, which says where
the store is.

Where the script is not there, as in a clone whose submodule is not initialised, the example's
command lets the shell command run and prints JSON whose `systemMessage` and `additionalContext`
tell the agent it was not checked, naming the missing path. ~~A submodule that is not
initialised is the same posture from pwsh itself, which exits 64 for a script that is not there
(measured 2026-10-08, PowerShell 7.6.6).~~
**Changed 2026-10-12** ([#115](https://github.com/trulsjo/grado-factorio-tools/issues/115)).
What reaches the agent from that exit was not measured. By the account of
grado-factorio-modpack#228, read 2026-10-12, a wiring of that repository's that said so on
stderr and exited 1 was measured on 2026-10-11 with Claude Code 2.1.296, and what the tool call
returned to the agent held nothing of it.

`-SelfTest` proves what is refused and what is not, a list given to `-CacheName` included, that
the example's command reaches the script, and that it tells the agent where the script is not
there. A consumer runs `-SelfTest -Settings .claude/settings.json` to prove the same of its own
wiring, found by the script's name wherever it stands in the file: one that
refuses the command in that branch, says nothing on stdout, or prints JSON a quote in its
message has broken, fails. So does one whose `case` lacks the shared store's name, and one whose
`matcher` would not start the hook for the `Bash`
tool and for the `PowerShell` tool: a line above the failing case names the tool and the file.
How a matcher is read is in `scripts/hook-matcher.ps1`, from the client's hooks reference. What
the hook cannot see is in its header.

## Keeping an agent session from skipping the hooks

A session that finds a hook slow is tempted to go round it. `scripts/refuse-git-hook-skip.ps1`
is a hook that refuses a shell command running `git commit` or `git push` with `--no-verify`,
`git commit -n`, or either with a `-c core.hooksPath=` of its own, and says to run it without
the switch. `git push -n`, which is a dry run, passes, and so does a switch that is only named in
a quoted message.

This repository wires it for its own sessions in its tracked `.claude/settings.json`. A
consumer's line is the first `.EXAMPLE` in
[the script's header](scripts/refuse-git-hook-skip.ps1), beside the mod-cache hook where it has
that one.

The `case` keeps PowerShell from starting before every shell command. Exit 2 refuses; a tool
call it cannot read exits 1 and says on stderr that the command was not checked. Where the
script is not there, the example's command lets the shell command run and names the missing path
to the agent. `-SelfTest` proves what is refused and what is not, runs both branches of the
example's command, and runs the command this repository's settings wire;
`-SelfTest -Settings .claude/settings.json` runs a consumer's. Either way it fails a wiring
whose `matcher` would not start the hook for both shell tools. What the hook cannot see is in
its header: a script or an alias that passes the switch itself and a hook manager turned off
through the environment are two of them.

## Keeping an agent session from running Python from a heredoc

A Python edit script fed through a heredoc, `python - <<'EOF'`, cannot be read back or run
again, and one with a string that is not raw changes a regex's or a path's backslash escapes
unseen (#240). `scripts/refuse-python-heredoc.ps1` is a hook that refuses a shell command
running `python`, `python3`, `py` or another Python with its script read from a heredoc. It
says to write the script to a file with the Write tool, with raw strings, and run
`python -I -X utf8 <file>`, or to use the Edit tool. `-I` ignores every `PYTHON*` variable,
`PYTHONUTF8` among them; `-X utf8`, a command-line option, gives UTF-8 mode all the same (#535).
`python -c`, `python -m`, a script file given a heredoc as its input, `python - < edit.py`, and a
here-string, `<<<`, pass.

This repository wires it for its own sessions in its tracked `.claude/settings.json`, beside the
hook-skip hook. A consumer's line is the first `.EXAMPLE` in
[the script's header](scripts/refuse-python-heredoc.ps1).

The `case` keeps PowerShell from starting unless the command holds `py` and `<<`. Exit 2
refuses; a tool call it cannot read exits 1 and says on stderr that the command was not checked.
Where the script is not there, the example's command lets the shell command run and names the
missing path to the agent. `-SelfTest` proves what is refused and what is not, runs both
branches of the example's command, and runs the command this repository's
settings wire; `-SelfTest -Settings .claude/settings.json` runs a consumer's, and fails a wiring
whose `matcher` would not start the hook for both shell tools. What the hook cannot see is in
its header: a heredoc piped into Python, `cat <<EOF | python -`, is one.

## Keeping an agent session from discarding uncommitted work

A subagent once ran `git checkout --detach` in its session's working tree; the tree was clean, so
nothing was lost (#224, from grado-factorio-modpack#366). `scripts/refuse-git-discard.ps1` is a
hook that refuses a git command which would discard, overwrite or hide uncommitted work in the
tree it runs against, by Truls's rulings on that ticket. On a tree where a tracked file has
changed, staged or not, it refuses `git checkout <rev>` and `git checkout -- <path>`,
`git switch <branch>`, `git reset --hard`, `--merge` and `--keep`, `git restore` without
`--staged`, and `git stash`; `git switch -c`, `git checkout -b`, `git reset --soft`, a mixed
`git reset` and `git restore --staged` pass. `git clean` is refused wherever a file is untracked,
and with `-x` or `-X` wherever one is ignored. A redirection, as in `git stash 2>&1`, is not read
as an argument.
The refusal says to commit first, or to read another revision with `git show`, `git log -p` or
`git blame`; not `git worktree add`, which a hook on the development machine blocks (Truls, on
#224). It reads the tree in the call's `cwd`, moved by a `cd` and
by `git -C`, and finds a git call inside a compound command.

This repository wires it in its tracked `.claude/settings.json` (#360, #323 ruling 3). A
consumer's line is the first `.EXAMPLE` in [the script's header](scripts/refuse-git-discard.ps1),
beside the mod-cache hook where it has that one.

The `case` keeps PowerShell from starting unless the call names one of the six subcommands.
Exit 2 refuses. Where it cannot tell, it fails open and loudly: with no command, outside a
repository, with `--git-dir` or `--work-tree`, or with quotes it cannot pair, it lets the
command run and prints JSON whose `additionalContext` tells the agent it was NOT checked, as the
example's command does where the script is not there, naming the missing path. `-SelfTest`
proves each form on a dirty and a clean tree in a scratch repository, runs both branches of the
example's command, and runs the command this repository's settings wire;
`-SelfTest -Settings .claude/settings.json` runs a consumer's, found by the script's name, and
fails a wiring whose `matcher` would not start the hook for both shell tools. What it cannot see
is in its header: an alias, a script that runs git itself, and both shells' quoting, read
roughly.

## Keeping an agent session from resetting onto another line

A session folded its branch's commits by `git reset --soft origin/main` after `origin/main` had
moved on, so the working tree stayed at the branch's older files, and the next commit undid
`main`'s own change to one of them (#482, on PR #477's branch).
`scripts/refuse-non-ancestor-reset.ps1` is a hook that refuses, exit 2, `git reset --soft <rev>`
and a mixed `git reset <rev>` onto a commit that is not an ancestor of `HEAD`, by Truls's ruling on
that ticket, and says to run `git rebase origin/main` first. A reset onto an ancestor, as
`HEAD~2`, onto `HEAD`, with no commit or with paths passes, and so does `--hard`, which is the
discard hook's. It finds a git call in a command, and the repository it runs in, by the reading it
shares with the discard hook, in `hook-matcher.ps1`.

This repository wires it in its tracked `.claude/settings.json`. A consumer's line is the first
`.EXAMPLE` in [the script's header](scripts/refuse-non-ancestor-reset.ps1). Where it cannot tell,
as with a target in a variable, it lets the command run and tells the agent it was NOT checked, as
the discard hook does. `-SelfTest` holds each form in a scratch repository and runs the wiring;
`-SelfTest -Settings .claude/settings.json` runs a consumer's. What it cannot see is in its
header: a commit an earlier part of the same command fetches or rebases onto is one.

## Keeping an agent session from writing its settings from the shell

A session once wrote a tracked `.claude/settings.json` with a script run through the Bash tool,
so the session's own check on edits to that file was never asked (#469, from
grado-factorio-modpack#414). `scripts/refuse-settings-write.ps1` is a hook that refuses, exit 2,
a shell command that writes `.claude/settings.json` or `.claude/settings.local.json`: a
redirection onto it, `tee`, `Set-Content`, `Out-File`, `Add-Content`, .NET's `WriteAll` and
`AppendAll` methods, `sed -i`, and `cp`, `mv`, `Copy-Item` or `Move-Item` with it as the target.
It says to make the change with the Edit tool. A read, and the file as a copy's source, pass.
It reads the command line only, so a write from a script the command runs is not seen (Truls, at
#469's triage).

This repository wires it in its tracked `.claude/settings.json`; a consumer's line is the first
`.EXAMPLE` in [the script's header](scripts/refuse-settings-write.ps1), and `-SelfTest -Settings`
runs a consumer's wiring, as the discard hook's does. What it cannot see is in its header.

## Keeping an agent session from opening a pull request with a failing body

PR #252 was opened with a body `pr-body-check.ps1` failed: the check was piped to `tail`, whose
exit code let `&&` go on (#259). `scripts/refuse-pr-body.ps1` is a hook that refuses a
`gh pr create` or `gh pr edit` whose body the check fails, with its report. It refuses a body
given inline, a `gh pr create` with no `--body-file`, and a body file it cannot read or that is
not there, each as its header's WHAT IT REFUSES lists; a relative path is taken against the
call's `cwd`, where the check runs too. A `gh pr edit` that touches no body passes. The title is
not checked. Text that names `gh pr create` outside quotes, as in a heredoc, is read as a
command and may be refused: its header's WHAT IT REFUSES WRONGLY says where.

It checks a `gh pr comment`, `gh issue create` or `gh issue comment` too (#386): one whose body
file `markdown-check.ps1 -Body` fails, or that it cannot read or that is not there, is refused;
one with an inline body, or no body file, is let through. The wiring's `case` hands it commands
holding `gh` and `issue` for these. A `-MaxLineLength` the wiring passes reaches
`markdown-check.ps1 -Body` too (#483).

This repository wires it in its tracked `.claude/settings.json`, with the arguments CI hands the
check,
`-CiteSiblings -RequireSummaryVisual -CheckRuns -CheckClosing -RequireRevertList -CheckMarkdown -MaxLineLength 100`.
A consumer's line is the first `.EXAMPLE` in [the script's header](scripts/refuse-pr-body.ps1), which passes none, and the
consumer adds the arguments its own gate uses after the script's path ([ADR 0004](docs/adr/0004-a-shared-hook-is-wired-from-the-pin-by-each-consumer.md), decision 5).

Every argument after the script, `-CheckArgs`, goes to `pr-body-check.ps1` after the body
file. Exit 2 refuses; a tool call it cannot read exits 1 and says on stderr that the command was
not checked. Where the script is not there, the example's command lets the shell command run and
names the missing path to the agent. `-SelfTest` proves each refusal and pass, runs both
branches of the example's command, and runs the command the settings wire;
`-SelfTest -Settings .claude/settings.json` runs a consumer's. What it cannot see is in its
header: a command inside `sh -c`, and a body written by `gh api`, are two.

## Keeping an agent session from running a backtick span

On 2026-10-27 a Bash tool call, `python -I -c "…"`, held Markdown code spans in backticks, and
bash ran one of them, `gh pr create`, as a command substitution (#272).
`scripts/refuse-backtick-substitution.ps1` is a hook that refuses a Bash tool command holding a
backtick bash would substitute: inside double quotes, outside any quotes, or in the body of a
heredoc whose delimiter is unquoted, inside `$(...)` too. A backtick inside single quotes or
`$'...'`, one in a `#` comment, one escaped with a backslash, one in a quoted heredoc's body,
also inside `"$(...)"` as `git commit -m "$(cat <<'EOF' … EOF )"` writes, and every PowerShell
tool call pass. The refusal asks
for `$(…)`, or for literal text to be written to a file with the Write tool.

This repository wires it in its tracked `.claude/settings.json`. A consumer's line is the first
`.EXAMPLE` in [the script's header](scripts/refuse-backtick-substitution.ps1).

Exit 2 refuses; a tool call it cannot read exits 1 and says on stderr that the command was not
checked. Where the script is not there, the example's command lets the shell command run and
names the missing path to the agent. `-SelfTest` proves each refusal and pass, runs both
branches of the example's command, and runs the command the settings wire;
`-SelfTest -Settings .claude/settings.json` runs a consumer's. What it cannot see is in its
header: a substitution in a script the command runs, and a command inside `sh -c`, are two.

## Keeping an agent session from a Bash command that hangs

Under Git Bash on Windows, a bare `cat` or `python -` reads the Bash tool's stdin, a pipe never
closed, and hangs; a long heredoc has been cut short on a quote; and a pair of backslashes reaches
bash as one. `scripts/refuse-hanging-bash.ps1`, ported from realistic-fusion-refreshed's
`tools/refuse-hanging-bash.py` at `b8b6d89`, read 2026-11-06 (#352), is a hook that refuses a Bash
tool command with any of the three: a `cat` or Python reading nothing fed to it (its name in any
case, with or without `.exe`), a heredoc body over 60 lines, and on Windows a pair of backslashes
anywhere. It passes every PowerShell tool call, and appends each refusal to the consumer's
`.claude/refused-bash.log`, which the consumer git-ignores.

This repository wires it in its tracked `.claude/settings.json`. A consumer's line is the script's
first `.EXAMPLE`. `-SelfTest` runs its command cases, the log, when a pair is the reason, and the
wired command; `-SelfTest -Settings .claude/settings.json` runs a consumer's and fails where git
does not ignore its log. What it cannot see is in its header: a reader other than `cat` and Python
is one.

## Keeping an agent session from downloading a program

On 2026-10-07 a subagent fetched programs from GitHub, and packages, and ran them here
unasked (grado-factorio-modpack#179). `scripts/ask-before-download.ps1`, lifted from
grado-factorio-modpack (#353), is a hook that refuses a package install, as `npm install`,
`npx`, `pip install` or `gh release download`, and a fetch of an `.exe`, `.msi`, `.zip`,
`.tar.gz` or `.tgz` from any host but `mods.factorio.com` and those `-AllowedHost` adds. The
refusal tells the session to ask Truls, who runs the command himself if he agrees.

This repository wires it in its tracked `.claude/settings.json`, and `CLAUDE.md` states the
rule. A consumer's line is the script's first `.EXAMPLE`, with the branch that tells the agent
when the script is missing. `-SelfTest` proves what is refused and what passes, through the
wired command too; `-SelfTest -Settings .claude/settings.json` runs a consumer's, found by the
script's name. What it cannot see is in its header: a download a script it lets through makes
is one.

## Warning a session of a skipped install step

A clone that never ran `git config core.hooksPath .githooks` runs none of its repository's git
hooks, and says nothing; one that never ran `git submodule update --init` has an empty
`vendor/` (#317 ruling 6). `scripts/warn-skipped-install.ps1` is a `SessionStart` hook that
warns of either when a session starts: it prints JSON whose `systemMessage` and
`additionalContext` name each skipped step and the command that takes it, and nothing where none
was skipped. It always exits 0. It warns of the hooks path only where the repository holds a
`.githooks` directory.

A consumer's line in its `.claude/settings.json` is the first `.EXAMPLE` in
[the script's header](scripts/warn-skipped-install.ps1), on a `SessionStart` entry. Where the
script is not there, the submodule is the step that was skipped, and the line's own branch says
so, naming the missing path. Whether this repository wires it in its own settings is not ruled
(#357). `-SelfTest` builds scratch repositories, a clone of one with a submodule among them, and
proves each warning, the silence of a clone that needs none, and both branches of the example's
command; `-SelfTest -Settings .claude/settings.json` runs a consumer's, found by the script's
name. What it cannot see is in its header: a submodule at a commit other than its pin is one.

## Packing mods

`scripts/pack-mods.ps1` builds one zip per mod directory, named `<name>_<version>.zip` from the
mod's own `info.json`, with `info.json` in a single top-level folder — the shape the portal and the
game take.

    pwsh -File scripts/pack-mods.ps1 -OutputDirectory dist my-mod my-mod-graphics

The mod directories are `-ModDirectory`, the trailing arguments, each inside a git work tree.

What goes in is what git tracks under each directory, read from the working tree; untracked files
are reported and left out. A version the portal would reject — not `x.y.z`, a component above
65535, or `0.0.0` — is refused, and nothing is written. Any other version's zip of the same mod in
the output directory is deleted, so one copy is left. It uploads nothing. `-SelfTest` proves it
can fail, in a scratch repository of its own.

## Checking commit messages

`scripts/commit-check.ps1` holds a commit message to
[docs/commit-convention.md](docs/commit-convention.md). This repository's `commit-msg` hook runs
it on each message. Both siblings run it from the submodule, in their `commit-msg` hook and in
CI: grado-factorio-modpack at `9cfcdd3` and realistic-fusion-refreshed at `4f2dc44`, each read at
GitHub's `main` on 2026-10-29. A consumer's `commit-msg` hook is the script's first `.EXAMPLE`
(#361), which says what was not checked and exits 0 where `pwsh` or the submodule is missing.

    pwsh -File scripts/commit-check.ps1 -ScopeFile commit-scopes.txt -Range origin/main..HEAD -RequireCommits
    pwsh -File scripts/commit-check.ps1 -ScopeFile commit-scopes.txt -Title "<pull request title>"

`-Range` checks every commit in a range. A range with none passes and says so, unless
`-RequireCommits` is given. It is meant for a consumer's CI, where a pull request's range is never
empty by #196's account, and a local run on a branch with nothing on it yet need not pass it.
grado-factorio-modpack's CI passes it at `9cfcdd3` (grado-factorio-modpack#364);
realistic-fusion-refreshed's does not at `4f2dc44`. `-Title` checks a pull request title, which
needs a scope. `-ScopeFile` names the repository's scopes, one to a line; without it any scope
passes. `-SelfTest` proves it can fail. What it lets through is in its header.

A closing keyword before an issue reference, as `Closes #N`, is refused in every mode (#472): a
commit reaches `main` as written and closes that issue, whatever the pull request's body chose.
A ticket is cited with `Refs #N`. The reading is `scripts/closing-keyword-lib.ps1`'s, which
`pr-body-check.ps1` loads too.

With `-Range`, a commit whose subject is, character for character, an earlier commit's in the range
is refused, and both are named (#519). An option in the range that does not choose or order commits,
as `--format` or `--boundary`, is refused, as it could hide a commit from the check. So is one whose
value is a word of its own: write `--grep=x`, not `--grep x`. A `Merge …` and
a `Revert "…"` subject are exempt, as git gives two merges of one branch into another the same one,
and two reverts of one commit.

A format character, Unicode category Cf, as U+FEFF, is refused in every mode too (#562): it reads
as nothing, so only a close reader finds it. The joiner inside an emoji, between two characters
outside ASCII, is allowed. A message file that opens with a UTF-8 byte-order mark, EF BB BF, is
refused too, as git keeps the mark in the commit. The reading is
`scripts/format-character-lib.ps1`'s, which `pr-body-check.ps1` loads too, to fail a body holding
one (#563).

## Rewording a commit below the tip

A finding in a commit message is fixed by rewording that commit, and `git commit --amend` reaches
the tip only. `scripts/reword-commit.ps1`, lifted from grado-factorio-modpack (#356), rewords any
commit of an unpushed branch from a message file, replays the commits above it with their trees,
authors and author dates, and prints each old and new hash, so a reviewer can see that no tree
changed. The commit check beside it reads the new messages, with the repository's
`commit-scopes.txt` where there is one or `-ScopeFile`'s list, before the branch moves; a
rejected message leaves the branch where it was.

    pwsh -File vendor/grado-factorio-tools/scripts/reword-commit.ps1 -Commit <rev> -MessageFile <file>

It refuses, changing nothing, a commit off `origin/main..HEAD` (`-Base` for another), one already
on the branch's `origin` remote, staged changes, a detached `HEAD`, a merge commit to replay, and
a branch that moved while it ran, whose new commit is kept. `-SelfTest` proves each, in a scratch
repository. What it cannot see is in its header: a check
the consumer's own `commit-msg` hook chains is not run.

## Checking Markdown

`scripts/markdown-check.ps1` reads Markdown for four things a machine can decide: emphasis or a
code span left open at the end of its paragraph, or a `*` that can only close with nothing open
to close; a table row whose column count differs from its header's; a link to a file git does
not track, in exact case, or to a heading its file does not have; and a figure grouped in
thousands, as `580 000`, split across a line end (#345). It knows nothing of Factorio.

    pwsh -File scripts/markdown-check.ps1
    pwsh -File scripts/markdown-check.ps1 -Range origin/main...HEAD
    pwsh -File scripts/markdown-check.ps1 -All
    pwsh -File scripts/markdown-check.ps1 -Path README.md,docs/note.md

With no arguments it reads the staged files as they are staged, which is what a `pre-commit` hook
wants; `-Range` reads the files a range changed, and `-All` every tracked one, failing when
there is none, since then nothing was checked. `-Path` reads the files it names as they are on
disk, staged or not, so an edit can be checked before it is staged; it fails on a name it cannot
read as Markdown, and beside `-All` or `-Range`. With three dots
the files are those the branch at the range's end has changed since it left the base; two dots
would also list each file the base has edited or deleted since then. The check reads the
repository it is run in, so a consumer runs it from the submodule on its own Markdown.
`scripts/check.ps1` runs it here with `-All`, and so does this repository's `pre-commit` hook,
before each commit. `-SelfTest` proves each of the three can fail, and
runs the check over CommonMark's own emphasis and raw-HTML examples, failing one that draws more
emphasis findings than the spec's HTML shows literal marks; they are in
`scripts/commonmark-examples.json`, under the spec's licence (see Licence below). What it reads
as what, and what it cannot see, is in its header.

    pwsh -File scripts/markdown-check.ps1 -Body <file> -MaxLineLength 100

`-Body` reads one file, inside the repository or out, as a pull request's or issue's body (#384):
the prose rules hold it, and with `-MaxLineLength` the length, but a link is read as GitHub reads
it in a body, where a relative link leads nowhere. So a link fails unless it is a full address or
a `#fragment` to one of the body's own headings. It fails beside `-Path`, `-All` or `-Range`, and
its summary line says it read a body.

    pwsh -File scripts/markdown-check.ps1 -All -MaxLineLength 100

Handed `-MaxLineLength`, it also reports a prose line longer than that; without it, it is silent on
length. `scripts/check.ps1` hands it 100 here. Neither sibling is asked to: counted on 2026-10-09
by a throwaway script, `grado-factorio-modpack` had 326 lines over 100 and
`realistic-fusion-refreshed` 3,091.

    pwsh -File scripts/markdown-rewrap.ps1 -MaxLineLength 100
    pwsh -File scripts/markdown-rewrap.ps1 -Comment -Path .github/workflows/check.yml -MaxLineLength 100

`scripts/markdown-rewrap.ps1` repairs what that reports (#215): each paragraph holding a line
over the limit is rewrapped from that line to its end, never inside a code span, a link, an HTML
comment or a figure grouped in thousands, and never into a line that starts a list item, a heading
or another block. It takes the check's `-Range`, `-All` and `-Path`, and with none the staged files;
it writes the working tree only, and never stages. Which lines are prose and which are over is the
check's own reading, through `scripts/markdown-lib.ps1`, which both load. `-Comment` does the same
for a script's or a workflow's comment lines over the limit, a `#` block or a paragraph of a block
comment, found by length. `-Comment -Fill` fills every help paragraph of the `-Path` scripts
greedily to the limit, short lines too, or with `-Line` only the paragraphs holding those lines
(#442). `-SelfTest` needs no git and no game.

## Checking prose against the glossary

A `GLOSSARY.md` gives a term the words to avoid for it, on its `_Avoid_` line, and nothing read
new prose against them (grado-factorio-modpack#164). `scripts/glossary-check.ps1`, lifted from
grado-factorio-modpack (#348), reads the Markdown lines a range adds and fails on each that uses
an avoided word not marked `<!-- deliberate: word -->`. A word in double quotes or a code span is
a mention and passes. `-Left` names the words a repository leaves to the reviewer, each with why:
ordinary words there, avoided only as a word for one term. `-List` prints what is matched and
what is not, and `-All` counts over the whole tree without failing.

    pwsh -File scripts/glossary-check.ps1 -Range origin/main...HEAD

CI runs it here on a pull request, and `scripts/check.ps1` on every run, over
`origin/main...HEAD`, with some words left, ruled on #348 and #497: both name `glossary-left.txt`
by `-LeftFile`, a pattern and its why to a line, so the two cannot differ (#443). `-Left` is a
dictionary, so a step passes it from PowerShell, `shell: pwsh`, not through `pwsh -File`; its
first `.EXAMPLE` shows the form. `-SelfTest` builds scratch repositories and needs git. What it
cannot see is in its header: whether a use is wrong is one.

## Listing the absolute words a range adds

A word such as *every*, *only* or *never* makes a claim about each thing it covers, and reviews
kept finding such claims nobody had walked (grado-factorio-modpack#219).
`scripts/absolute-words.ps1`, lifted from grado-factorio-modpack (#354), lists each line a range
adds that holds one: a Markdown line, a comment line of any other file, or a line of a commit
message. It lists and does not fail, since the words are in ordinary use; the list is for the
session to walk before a review.

    pwsh -File scripts/absolute-words.ps1 -Range origin/main...HEAD

`-Range` takes both ends. `-SelfTest` builds a scratch repository and needs git. Code, and a
comment after code on its line, are not read; the rest is in its header.

## Checking a pull request body

`scripts/pr-body-check.ps1` reads a pull request body for commits it cites, and fails on one that
is not on `main`: a rebase-merge rewrites every SHA on a branch, so such a citation names a commit
the merge deletes.

    pwsh -File scripts/pr-body-check.ps1 ../scratch/body.md
    pwsh -File scripts/pr-body-check.ps1 -Body "$env:PR_BODY" -CiteSiblings -RequireSummaryVisual

`-Body` takes the body itself, as CI has it in the environment. Under `pwsh -File`, quote it: with
the variable unset, the unquoted form hands over no argument and the run fails. Called from a pwsh
session, as CI calls it, either form passes. `-Main` names the branch a cited commit must be on,
`origin/main` unless said.

It also fails on a closing keyword before an issue reference, such as `fixed` and then a colon
and an issue's number, on any line that is not `Closes #N` alone: GitHub closes that issue when
the pull request merges, whether or not the sentence meant it. It fails on a format character, as
U+FEFF, on any line, naming its line, column and code point (#563): it reads as nothing. And it
fails a body that lacks
the `mattpocock-skills:pr` template's `## Summary`, `## Evidence` and `## Merge Danger`, once
each and in that order: Truls's ruling of 2026-10-19 (grado-factorio-modpack#320), held here
since #171 (2026-10-20). The rule is ported from that repository's `Get-DraftProblem`
(`scripts/pr-body.ps1` at `0a58b02`, read 2026-10-20). It fails, too, a body that lacks one of
the template's four markers under its heading: **Before:** and **After:** under `## Evidence`,
**Door:** and **Blast Radius:** under `## Merge Danger` (#185, Truls's ruling of 2026-10-21). A
change with nothing to show says none after **Before:** and **After:**.

With `-CiteSiblings` it also fails a sentence about a sibling repository that lacks a commit or
an ISO date (#177). That is this repository's rule, so it is asked for; a run that does not ask,
as a sibling's CI does, checks what it did before. With `-RequireSummaryVisual` it fails a
`## Summary` that holds no fenced or indented code block, the diagram, diff sketch or tree the
template asks for there (#264); it is asked for too, since a sibling's body may hold none. With
`-CheckRuns` and `-Head`, the pull request's head commit, it fails a body that cites a run of the
`check` workflow that ran on another commit, or whose step that runs `scripts/check.ps1` did not
pass on every job (#455). It reads each run with `gh run view`. With no `-Head` it reads none.
With `-CheckClosing` it fails a body that closes an issue another open pull request closes too,
naming that pull request, and one where gh cannot list them (#463); `-PullRequest` names the
body's own, which is left out. With `-MaxLineLength` it fails a prose line longer than the
limit, by `markdown-check.ps1`'s rule, and names `markdown-rewrap.ps1` (#483). With `-CheckMarkdown`
it fails each other finding `markdown-check.ps1 -Body` has on the body, as an open code span or a
relative link (#639). With `-RequireRevertList` it fails a body that holds a table of reverts, its
first header cell `Revert` or `Reverted`, and neither their `Reverts =` list in a code block nor a
`revert-run.ps1` command with `-Defaults` or `-Conditions`, in a code span or a code block (#628).
With `-Fragment` it reads text that is not a whole body, as a reviewer's report, and leaves out the
template's headings, markers and Summary, saying so (#509).

CI runs it, with `-CiteSiblings`, `-RequireSummaryVisual`, `-CheckRuns`, `-CheckClosing`,
`-RequireRevertList`, `-CheckMarkdown` and `-MaxLineLength 100`, on the body of every pull request
here, and again when the body is edited, in a workflow of its own, `body.yml`, so that an edit does
not run the self-tests again (#627). A word that names no commit in the clone, such as one of
another repository, is said to be unchecked and passes. What else it cannot see is in its header.
`-SelfTest` proves it can fail.

## Rewriting a body's check.ps1 evidence item

`scripts/set-check-evidence.ps1` rewrites the one line under a body's `## Evidence` that says where
`scripts/check.ps1` passed (#486), in the two forms
[`docs/pr-body-convention.md`](docs/pr-body-convention.md) declares. Before a push it says the check
passed locally, on the platform it runs on; with `-Run <id>` it cites CI's run:

    pwsh -File scripts/set-check-evidence.ps1 ../scratch/body.md
    pwsh -File scripts/set-check-evidence.ps1 ../scratch/body.md -Run 123456789

It edits the file alone, every other byte as it was, and posts nothing. A body with no such line,
or with more than one, is refused and left as it was. It does not read the run: whether it is on
the head and passed is `pr-body-check.ps1 -CheckRuns`'s to say. `-SelfTest` proves both rewrites,
what is kept and what is refused.

## Holding a push to its pull request's body

`scripts/push-body-check.ps1`, which `.githooks/pre-push` runs before `scripts/check.ps1`, refuses a
push while the branch's open pull request has a body citing a CI run of another commit than the one
pushed (#487): CI would fail the new head for that alone. It names the run and the wording to put
in its place until CI has passed, which `set-check-evidence.ps1` rewrites the body's line to. It
reads git's ref lines on stdin and the body through `gh`, and which runs a body cites by
`scripts/cited-run-lib.ps1`, as `pr-body-check.ps1 -CheckRuns` does. The hook gives it the URL
pushed to as `-RemoteUrl`; a push to one that is not origin's goes on, and a line says the body was
not checked. With no open pull request, or where `gh` cannot say, the push goes on so too.
`-SelfTest` pushes through the hook in a scratch repository, with `gh` stood in.

## Checking the citations in the prose a pull request adds

`scripts/cite-check.ps1` holds the Markdown lines a range adds to the rule `-CiteSiblings`
holds a body to (#583): a sentence holding one of the names or words `Get-SiblingProblem` in
`scripts/cite-lib.ps1` lists carries a commit and an ISO date. It reads each `*.md` file the range
adds lines to whole, as at the range's end, and fails on such a sentence only where it spans an
added line, so a sentence already on `main` passes until a line of it is changed.

    pwsh -File scripts/cite-check.ps1 -Range origin/main...HEAD

The rule has one home, `scripts/cite-lib.ps1`, which `pr-body-check.ps1` loads too. CI runs the
check on a pull request; `scripts/check.ps1`, and so the pre-push hook, runs its `-SelfTest`
alone, by #583's ruling. A script's help is not read. `-SelfTest` builds a scratch repository and
needs git.

## Checking that the commits the tree cites are on main

A rebase merge leaves a branch's own commits reachable from no ref, and a page that cites one
points at nothing once `git gc` runs. `scripts/cited-commit-check.ps1` asks the body check's
question of the whole tree (#346): each word of 7 to 40 hexadecimal characters in the tracked
files `-Path` names, the `.md`, `.lua`, `.ps1`, `.py` and `.js` files unless said, a Markdown
fence aside, that names a commit `-Main` does not reach, `origin/main` unless said, fails with its
file and line. `-Exempt` names the records,
pages that cite such a commit on purpose. A shallow clone fails rather than passing.

    pwsh -File scripts/cited-commit-check.ps1 -Exempt 'docs/measurements.md,docs/agents/code-review-evidence.md'

CI runs it so, and nothing earlier does: a commit is on `origin/main` only once pushed. A word
that names no commit in the clone passes; the rest it cannot see is in its header. `-SelfTest`
runs it on a scratch repository.

## Checking that prose cites code by name, not line

A line number goes stale silently when a line is added above what it points at.
`scripts/line-cite-check.ps1` (#347), the matcher of realistic-fusion-refreshed's section 7,
fails a citation of our own code by line in the tracked files `-Path` names: a path and a line, as
`scripts/example.ps1:12`, or a backticked line number after a path on the same line. A
citation is ours when its path resolves to exactly one file `-Own` names, every tracked file
unless said; a line `-Foreign` matches is left alone, for an ancestor's, vanilla's or the game's
own lines. `-MinCitations` and `-MinContinuations` are floors that fail a run whose pattern found
too little.

    pwsh -File scripts/line-cite-check.ps1

CI runs it with `-MinCitations 50 -MinContinuations 4`, and since #404 `scripts/check.ps1` does
too, so the pre-push hook refuses what CI would. Before CI did, on 2026-11-07, it read 83
files here and failed on 1 citation, a quoted specimen it took for ours, which was reworded. Prose
that writes "lines 196-197" with no path is not seen; the rest is in its header. `-SelfTest` runs
it on a scratch repository.

## Checking that list parameters are split

Under `pwsh -File`, a `[string[]]` parameter gets `-With a,b` as one string, `"a,b"`.
`scripts/param-check.ps1` reads the param block of each script in a directory, or of a script
given alone, `-Path` taking several as a comma list, and fails on a `[string[]]` parameter that
neither takes the remaining arguments nor is split on a comma by a statement of its script. A
function's param block is not read.

    pwsh -File scripts/param-check.ps1 scripts

`scripts/check.ps1` runs it on `scripts/`, and before a push on the changed scripts alone, as
[Checking this repository](#checking-this-repository) details (#550). It
reads that a split exists, not that it runs before the parameter is used; the rest it cannot see is
in its header. `-SelfTest` proves it can fail.

## Checking that a variable is spelt one way

PowerShell variable names ignore case, so `$KEYWORD` and `$keyword` are one variable (#285).
`scripts/variable-case-check.ps1` reads each script in a directory, or a script given alone,
`-Path` taking several as a comma list, and fails on a scope
that spells one variable two ways, naming both and the first line of each. A scope is the script,
a function, a scriptblock or a trap's body, with its own parameters; a block handed to
`ForEach-Object` or `Where-Object`, but not with `-Parallel`, is read in the scope around it, as
PowerShell runs it there.

    pwsh -File scripts/variable-case-check.ps1 scripts

`scripts/check.ps1` runs it on `scripts/`, and before a push on the changed scripts alone, as
[Checking this repository](#checking-this-repository) details (#550). It cannot see a
variable reached through `Get-Variable` or a string, nor a dot-sourced file's; the rest is in its
header. `-SelfTest` proves it can fail.

## Checking strict-mode reads of a command result

Under `Set-StrictMode -Version Latest`, `.Count` off a command that gave nothing or one object
throws, and so do `.Id` and `.Name` off nothing; it shows only on the run that finds nothing or
one. `scripts/strict-list-check.ps1`, lifted from true-nukes-refreshed (#343), reads each
strict-mode script under each `-Path` given and fails on each such read, naming the fix: wrap the
command in `@(...)` for `.Count`, take `.Id` or `.Name` with `ForEach-Object`, or mark a
statement that always gives one object `# strict-lists: one`.

    pwsh -File scripts/strict-list-check.ps1 scripts

`-SelfTest` runs it on its fixtures in `scripts/strict-list-check/`, and runs those under strict
mode to prove each flagged read throws and no other does. `scripts/check.ps1` runs the self-test,
and the check over `scripts/` (#373). The `pre-commit` hook runs the check on each staged script
that sets strict mode, as staged (#456). What it cannot see, and what it flags wrongly, are in its
header.

## Checking that a script's help is read

When PowerShell cannot read a comment-based help block it drops it without a word.
`scripts/help-check.ps1` reads each script under each `-Path` given, a directory with its
subdirectories, and fails on a help block PowerShell does not read, naming each cause it sees: a
line that starts with a dot and is no help keyword, or a `#Requires` line above the block (#342).
It fails, too, on a `#Requires` line straight after a block, which is read as help text, and on a
script that does not parse.

    pwsh -File scripts/help-check.ps1 scripts

`scripts/check.ps1` runs it on `scripts/`. A sibling's CI can run the same form over its whole
tree, `help-check.ps1 <directory>`, beside any run of the staged files in its `pre-commit` hook
(#573): realistic-fusion-refreshed's `.github/workflows/gates.yml` runs `line-cite-check.ps1` and
`cited-commit-check.ps1` so at `028d385` (read 2026-12-11). It finds a help block by its
`.SYNOPSIS` line, so a script with no help passes, and it does not fail a script that opens with a
comment block and no `.SYNOPSIS`, for the reason its header gives; the rest it cannot see is there
too. `-SelfTest` proves it can fail.

## Checking comment line widths

`scripts/comment-line-check.ps1` holds comment lines to a width, `-Limit`, 100 unless said
(#344): in a script, each line of a block comment and each `#` line, a help block's `.EXAMPLE`
exempt; in a hook or a workflow, each line that begins with `#`. It reads the files `-Path` names,
git pathspecs from the repository root, `scripts/*.ps1` unless said, as staged: the staged ones,
or with `-All` every tracked one. A refusal names the `markdown-rewrap.ps1 -Comment` command that
rewraps each refused file. It also names each help line the next line's first word would fit on,
with the `-Comment -Fill` command, and does not fail on one (#442): with `-All` every one, by line
number, and without it those on a line the staged diff adds or changes, by their count, one line a
file (#457), with the numbers in the command, as `-Line`, so that it fills only the paragraphs that
hold them (#505). Where the lines on disk are not the staged copy's, or the file there cannot be
read, it gives the numbers and no command, as the rewrap reads the disk. The `pre-commit` hook runs
it on the staged scripts, hooks and workflows, and CI on every tracked one (#640), by a run for each
kind. For all three in one run, pass them:

    pwsh -File scripts/comment-line-check.ps1 -All -Path 'scripts/*.ps1,.githooks/*,.github/workflows/*.yml,.github/workflows/*.yaml'

`-All` that reads no file fails. What it cannot see is in its header. `-SelfTest` runs it on a
scratch repository. With `-All` too it reads the staged copy, and says so; it names each file
whose working-tree copy differs, "stage it to read your edit", and does not fail on one (#584).

## Running a review's reverts

A review reverts each claim of a script on a copy and runs its self-test, as
[`docs/agents/review-brief.md`](docs/agents/review-brief.md)'s *The reverts* asks.
`scripts/revert-run.ps1` runs a list of them (#284): `-Copy` is a clean git working tree,
`-List` a `.psd1` of reverts, each one exact edit of one file and the self-test to run. A revert
whose text does not occur once, or whose edit changes more lines than it names, is refused; the
rest are run and reported as *fails*, *passes*, *crashed* or *timed out*, one line each and a
Markdown table, with the file restored before the next. `-TimeoutSeconds`, 600 unless given, is
how long each self-test may run before it is killed and reported *timed out* (#424): a loop under
the revert and a self-test only slower than the limit look the same.

    pwsh -File scripts/revert-run.ps1 -Copy <copy> -List <list>

With `-Copy` left out, it clones the HEAD of the repository it is run from into a new folder under
the temp directory, names the folder and the commit, and runs there (#467). What is uncommitted is
not in that clone, and the run says so; the clone is kept and named again at the end. Its
`origin/main` is the caller's `main`, not GitHub's.

    pwsh -File scripts/revert-run.ps1 -List <list>

`-Defaults` names scripts whose default reverts it writes itself and runs after the list's (#382):
for each parameter its `param()` block gives a default, one revert per element of a list default,
that element dropped, and one for a scalar default, another value in its place. `-List` may then
be left out.

    pwsh -File scripts/revert-run.ps1 -Copy <copy> -Defaults scripts/<script>

`-Conditions` names scripts whose condition reverts it writes and runs after those (#400): one
revert per operand of an `-and` or `-or` chain, that operand dropped, and one per element of a
comma list on the right of `-in` or `-notin`, or of a list of type literals. `-Base <ref>` limits
it to the lines `git diff <ref>` changes.

    pwsh -File scripts/revert-run.ps1 -Copy <copy> -Conditions scripts/<script> -Base refs/remotes/origin/main

`-Parallel` runs the reverts at once, at most `-ThrottleLimit` at a time, 2 unless given, each on
whichever of as many clones of the HEAD commit is free, no two on one clone at once, and reports
them in the list's order (#599). It takes no `-Copy`. A clone left dirty stops any further revert
from starting, but for one already past that check, which runs on a clean clone, and a timed-out
revert's summary says to rerun it alone, as the others' load may have caused it. One 14-revert list
of `revert-run.ps1` itself ran in 1838 s serially and in 1147 s, 856 s and 737 s at caps 2, 3 and
4, on a 12-core machine (#599's pull request).

    pwsh -File scripts/revert-run.ps1 -List <list> -Parallel -ThrottleLimit 4

`-Head <commit-ish>` names the commit the run is meant for (#600): resolved once in the
repository it is run from, it refuses, exit 1 and no revert run, where the clone would be of
another `HEAD`, before any clone is made, or where `-Copy`'s `HEAD` is another commit, naming
both; under `-Parallel` each clone is compared, and a `-Head` given empty is refused. It sees only
the commit the caller names: after a commit a hook refused, `HEAD` is the commit before, so a
`-Head` naming `HEAD` matches, and so does one naming a pull request's head where the checkout
was at that head; where it held commits not yet pushed, that head is an earlier commit, and the
run is refused.

    pwsh -File scripts/revert-run.ps1 -List <list> -Head <pull request's head commit>

It exits 0 once every revert was run or refused, and 1 only when it could not run, as for a copy
left dirty. The list's shape, and what it cannot see, are in its header. `-SelfTest` runs it on a
scratch repository.

## Measuring a sibling's pin move

`scripts/pin-measure.ps1` measures what moving a sibling's `vendor/grado-factorio-tools` pin
changes (#247), as [`docs/agents/issue-tracker.md`](docs/agents/issue-tracker.md)'s *Pin tickets*
asks. Run from the sibling's root, with the submodule checked out at the new pin:

    pwsh -File vendor/grado-factorio-tools/scripts/pin-measure.ps1 -Old 8189e45 -New 2c13393 -Out ../pin-move

It clones the sibling twice at GitHub's `main`, one clone per pin, each with that pin's
`scripts/` in its `vendor/`, and runs each form the sibling lists in its forms file, `-Forms`,
`scripts/pin-forms.psd1` unless said, at both. A relative `-Forms` is read in the clone; an
absolute one from that path, as the sibling's working tree, so a form the pin ticket's branch adds
is run too (#464); it runs in the clones of `main`, so a `sibling` form whose script only the
branch adds fails at both pins. `-Out`, empty or new, gets each form's output and
exit code at both pins, `<form>.diff` for each form whose outputs differ (#494), `ls-remote.txt`,
`breaking.txt` with the move's breaking commits by the rule in `scripts/breaking-lib.ps1` (#255),
and `table.md`, which names the forms file read and where from, compares the two runs of each form,
naming the `.diff` of one that differs, and lists each place the consumer names a script here that
no form runs. It reports and does not judge: exit 0 whatever the forms did, exit 1 only when it
could not measure. The forms file's shape and its four placeholders are in the header.

`-Ref <commit-ish>` makes a branch measurement (#476): both clones at that commit of the sibling's
checkout, `HEAD`, a branch or a SHA, instead of GitHub's `main`, with `origin/main` still at the
fetched `main`. A relative `-Forms` is then read as committed there. `table.md` names the `-Ref`,
its SHA and each file changed or untracked against the checkout's `HEAD`. Where `-Ref` is `HEAD`
the clones hold none of those changes: a file committed at `HEAD` is there as committed, without
its edits, and one never committed, staged or untracked, is not there. Only the pull request whose
branch it measured cites such a run; a pin move cites one without `-Ref`.

`-SelfTest`
builds both repositories offline and needs no game.

## Checking that a sibling's forms cover its gates

`scripts/form-check.ps1`, run from a sibling's root, fails, exit 1, where a script here that one
of the sibling's gates runs has no form in its forms file, naming the script and each gate line
(#470, from grado-factorio-modpack#424). The gates are the files under `.githooks/` and
`.github/workflows/`, and `.claude/settings.json`; a call is the literal path into the submodule,
or one through a variable the same file sets to it. A `-SelfTest` form is enough (Truls,
2026-11-14). The forms file is `-Forms`, `scripts/pin-forms.psd1` unless said, read from the
working tree. The tools scripts are the `*.ps1` in `-Tools`, the folder the script is run from
unless said. What it cannot see is in its header.

    pwsh -NoProfile -File vendor/grado-factorio-tools/scripts/form-check.ps1

## Listing where the consumers use a changed script

`scripts/blast-radius.ps1` lists each line of each consumer that names a changed script's path in
`vendor/grado-factorio-tools/scripts`, or where that path itself ends (#503), as
[`docs/agents/issue-tracker.md`](docs/agents/issue-tracker.md)'s *Blast Radius* asks a pull request
body to. The scripts are those named, `-Script`, comma-separated, and with `-Base <ref>` each file
under `scripts/` that `HEAD` changed since it left that ref. The consumers are the folders beside
this repository, or in the folder the second command names, whose `.gitmodules` holds a submodule at
`vendor/grado-factorio-tools`; each is fetched and read at its `origin/main`.

    pwsh -File scripts/blast-radius.ps1 -Base refs/remotes/origin/main
    pwsh -File scripts/blast-radius.ps1 markdown-check.ps1,markdown-lib.ps1 -Siblings C:/src/mods

Each item of the list carries the consumer's commit and the date, so it passes
`pr-body-check.ps1 -CiteSiblings` as it is pasted. It also gives the commit of this repository the
consumer pins there, or says it has no pin (#520); that check refuses an item whose pin is a commit
in this repository's clone that is not on `origin/main`, and passes one whose pin the clone does not
hold. What a hit means is the session's to say. Exit 0 means every consumer was read, exit 1 names
one that could not be or says why none was. `-SelfTest` runs it on fixtures, offline.

## Keeping a sibling's submodule at its pin

`scripts/follow-pin.ps1` brings a sibling's `vendor/grado-factorio-tools` to the pin the new
`HEAD` records, run by the sibling's `post-checkout`, `post-merge` and `post-rewrite` hooks
(#253). A branch switch, a merge or a rebase otherwise leaves the submodule where it was, and
`git status` shows it modified. Each hook passes its name and git's arguments through, as
`-Hook` and `-HookArgs`; `-Path` names the submodule, `vendor/grado-factorio-tools` unless said:

    pwsh -NoProfile -File vendor/grado-factorio-tools/scripts/follow-pin.ps1 post-checkout "$@"

It updates only a submodule that is initialised, clean and at the pin the old `HEAD` records,
and prints `<hook>: <path> <old> -> <new>`; otherwise it leaves it, with one line saying why and
the command to run. It always exits 0, as a hook's exit status would become the checkout's. Its
header holds a sibling's wrapper and what changes for each hook; with no pwsh, or no script in
`vendor/`, the wrapper prints two lines naming the command to run (#307). `-SelfTest` builds a
sibling with this repository as a submodule and runs git through the hooks; it needs no game and
no network.

## Checking this repository

`scripts/check.ps1` is the one command before a push. It parses every script here, runs each
self-test that needs neither the game nor the network, runs `param-check.ps1`,
`variable-case-check.ps1`, `help-check.ps1` and `strict-list-check.ps1` over `scripts/`,
`line-cite-check.ps1` over the tracked files with CI's floors (#404) and
`markdown-check.ps1` over the tracked Markdown, holds the agent pages to their size limits, and
fails on a script parameter this README never names as `-<Name>` (#194), or a script's comment
line over 100 characters; the `pre-commit` hook holds the staged scripts, hooks and workflows to
that rule, through `scripts/comment-line-check.ps1` (#225, #640). CI runs `check.ps1`, and so does
the `pre-push` hook, with `-SkipIfPassed`, which runs nothing when a recorded run passed this same
tree; only what reads the index when only the index differs from that one (#426); no self-test when
the tree differs only in whitespace between a script's tokens (#405), when the parse and the width
check still run; and, when only scripts and Markdown changed, only the changed scripts' own
self-tests, with the rest of the check, leaving to CI those of the scripts whose code names a
changed file, in turn, which it names (#427, #539), and running the four checks over `scripts/` on
the changed scripts alone, so a finding in a script not changed waits for CI (#550). Two pushes give
the folder instead: one where a changed script's name holds a comma, which the list cannot carry,
gives it to all four, and one that changes one of the four's own script gives it to that one, as a
changed rule judges every script anew. Where no changed script remains on disk, as when only
Markdown changed or the one changed script was deleted, none of the four runs, and where the changed
scripts are given alone and none sets strict mode, `strict-list-check.ps1` does not run; the notice
names each not run, and why. With no record, it compares the tree with `origin/main` instead, and
with no `origin/main` either it runs the whole check (#539). CI runs every self-test but those that
need the game. What it cannot see is in its header.

    pwsh -File scripts/check.ps1

## What does not belong here

Anything that encodes one mod's domain. A reactor invariant, a fuel table, a balance figure or a
prototype name is that mod's business. If a script needs to know `rf-`, it stays where it is.

## Layout

```
scripts/     PowerShell entry points, one job each, and the libraries they
             dot-source: load-harness-lib.ps1, dump-lib.ps1, game-mods.ps1,
             mod-info.ps1, which reads a mod's info.json for four of them,
             mod-store-lib.ps1, where the shared mod store is by default, and
             what fetch-mods.ps1 and prune-mod-store.ps1 both do with its folders,
             markdown-lib.ps1, the reading markdown-check.ps1 and markdown-rewrap.ps1 share,
             and what pr-body-check.ps1 reads a body's Markdown by,
             comment-line-lib.ps1, the comment-line rule check.ps1 and
             comment-line-check.ps1 share, and the help paragraphs
             markdown-rewrap.ps1 -Fill fills,
             check-input-lib.ps1, which lists the files cited-commit-check.ps1,
             line-cite-check.ps1 and comment-line-check.ps1 are given, with
             its own -SelfTest,
             git-environment-lib.ps1, which clears the variables that point git at another
             repository, as GIT_DIR, for pr-body-check.ps1, cited-commit-check.ps1,
             reword-commit.ps1, blast-radius.ps1, revert-run.ps1, prune-mod-store.ps1 and
             fetch-mods.ps1, with its own -SelfTest,
             breaking-lib.ps1, the rule for a pin move's breaking commits pin-measure.ps1 loads,
             closing-keyword-lib.ps1, the reading of a closing keyword commit-check.ps1
             and pr-body-check.ps1 share,
             format-character-lib.ps1, the reading of a format character, as U+FEFF,
             the same two share,
             cite-lib.ps1, the rule pr-body-check.ps1 -CiteSiblings holds a body to,
             which cite-check.ps1 holds a range's added Markdown lines to,
             cited-run-lib.ps1, the reading of the CI runs a body cites, which
             pr-body-check.ps1 and push-body-check.ps1 share,
             self-test-halves.ps1, the runner a -SelfTest hands its halves to,
             and hook-matcher.ps1, which reads a session hook's matcher, a Git Bash
             path, /c/..., for refuse-git-discard.ps1, refuse-pr-body.ps1 and
             refuse-cd-into-mod-cache.ps1, and a command's git calls for
             refuse-git-discard.ps1 and refuse-non-ancestor-reset.ps1;
             grado-count/, the counting mod count-resources.ps1 loads;
             strict-list-check/, the fixtures strict-list-check.ps1 -SelfTest reads;
             commonmark-examples.json, CommonMark's examples, which
             markdown-check.ps1 -SelfTest reads (CC BY-SA 4.0)
.githooks/   this repo's own pre-commit (the staged Markdown, the comment lines of the
             scripts, hooks and workflows, and the scripts' strict-mode reads),
             commit-msg and pre-push hooks,
             opted into once per clone
.claude/     settings.json, which wires the session hooks: one refuses a commit
             or push skipping those, one Python run from a heredoc, one a
             pull request body the check fails, one a Bash command bash
             would run a backtick span in, one a download of a program, one
             a Bash command that hangs, one a git command that discards
             uncommitted work, one a reset onto another line than HEAD's, and
             one a shell write to a settings file
.github/     two workflows: check.yml runs scripts/check.ps1 on pull requests and main, and
             body.yml checks a pull request's title and body, again when either is edited
docs/        the commit convention, the ADRs, the notes agents read, the
             extraction record — what moved, from where, and why — and
             measurements.md, the runs behind the rules the scripts state
GLOSSARY.md  the glossary this repo's own prose is held to
commit-scopes.txt
             the scopes this repo's commits and pull request titles take
LICENSE      MIT; see Licence below for why it is not a sibling's
```

There is no Python here, and nothing is written in anticipation of any. An entry appears above once
it exists.

## Licence

MIT, in `LICENSE`. Decided 2026-09-21. The sibling `realistic-fusion-refreshed` is LGPLv3 because
it carries Krastorio 2 code; that reasoning does not transfer to tooling written from scratch.
Forced then rather than later because a submodule makes this repo a build dependency of two
others, so "all rights reserved by default" stopped being harmless.

One file is not under MIT: `scripts/commonmark-examples.json` holds the examples of two sections
of the [CommonMark Spec](https://spec.commonmark.org/0.31.2/) by John MacFarlane, version 0.31.2,
each example's text and HTML unchanged, under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). That file stays
under that licence, as its own header says. Truls chose to keep it here on 2026-10-19 (#167).
