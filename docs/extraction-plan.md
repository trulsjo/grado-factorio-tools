# Extraction plan

What is earmarked to move here from `realistic-fusion-refreshed`, and how hard each one will be.
Since 2026-10-08 three scripts of `grado-factorio-modpack` are ruled to move too: see *From the
modpack* below.

**One script has been extracted, and that extraction is finished.** `scripts/commit-check.ps1` is
here and nowhere else; both siblings resolve it from this repo as a submodule.

**Two more are extracted, and finished too.** `fetch-mods.ps1` and the load-check harness are here
and nowhere else: `realistic-fusion-refreshed` deleted its copies, reads its pins from a file of
its own, and takes every harness function from this repository's `load-harness-lib.ps1`. See
*Expanded and contracted* below.

**So is a fourth.** `pack-mods.ps1` is here and nowhere else: `realistic-fusion-refreshed`
deleted its copy and `grado-factorio-modpack` deleted `Publish-PackZip`, its own zipper, and both
pack through this repository's. See *The packer, expanded and contracted* below. ~~Everything else
in the table below still lives in `realistic-fusion-refreshed`.~~ What else in the table below
has not moved, `name-check.ps1`, the rest of `factorio-lib.ps1` and `load-check.ps1`, still lives
in `realistic-fusion-refreshed`.

**~~Two more are expanded and not contracted, since 2026-10-11.~~ Two more are extracted and
finished, 2026-10-14.** The tree viewer and `locale-check.ps1` are here, with five helpers, and
~~`realistic-fusion-refreshed` still holds its copy of each~~ `realistic-fusion-refreshed` has
deleted its copies. `name-check.ps1` was measured and ruled to stay where it is for now. See
*The last three earmarked* below.

**The three from `grado-factorio-modpack` are extracted and finished, 2026-10-11:** it deleted
its copies. See *From the modpack*. Each contraction is under *The contractions of 2026-10-11 to
2026-10-14*.

This file is an inventory, and — for whatever has moved — the record of where it came from.

## Method

Line counts and reference counts measured 2026-09-20 against
`C:/src/factorio/realistic-fusion-refreshed`. "Project references" is
`grep -ci "realistic-fusion\|rf-"` — a crude proxy for entanglement, but it separates *generic with
a hardcoded path* from *generic in name only*. It undercounts: a script can be tied to the project
through an assumed directory layout or an invariant without ever naming it.

## Candidates, least entangled first

| Script | Lines | Project refs | Verdict |
|---|---|---|---|
| ~~`scripts/commit-check.ps1`~~ | 393 | **0** | **Moved 2026-09-21.** See *Extracted* below. |
| ~~`scripts/fetch-mods.ps1`~~ | 1,049 | 3 | **Expanded 2026-09-24, contracted 2026-09-25.** See *Expanded and contracted* below. Fills a cache directory with third-party mods at pinned versions — git first, portal as fallback. This is half of the coexistence check and the more reusable half. |
| ~~`scripts/pack-mods.ps1`~~ | 322 | 7 | **Moved 2026-09-28: expanded 2026-09-25, contracted 2026-09-28.** See *The packer, expanded and contracted* below. Builds one distributable zip per mod, named as the portal requires, and enforces the version bounds the portal enforces at upload. The natural home for the upload step that does not exist yet. |
| ~~`scripts/tree-viewer.ps1` + `tree-viewer.template.html` + `tree-layout-probe.js`~~ | 533 + 2 files | 7 | ~~**Expanded 2026-10-11**~~ **Moved 2026-10-14: expanded 2026-10-11, contracted 2026-10-14**, see *The last three earmarked* below. ~~Move the set.~~ Renders a mod set's technology tree as a self-contained zoomable HTML viewer. Already takes a mod set rather than assuming one. |
| ~~`scripts/locale-check.ps1`~~ | 391 | ~~—~~ 16 | ~~**Expanded 2026-10-11**~~ **Moved 2026-10-14: expanded 2026-10-11, contracted 2026-10-14**, see *The last three earmarked* below. ~~Probably move.~~ Fails if a prototype would show a player something other than its proper name. The rule is general; ~~only the prototype list is local~~ the mods and their prefix were local. |
| `scripts/name-check.ps1` | ~~1,749~~ 1,847 | ~~—~~ 74 | **Stays in `realistic-fusion-refreshed` for now**, ruled 2026-10-11, see *The last three earmarked* below. ~~Probably move.~~ Fails if a repo defines a prototype name that is not its own, or one another mod already claims. General rule, large implementation. |
| `scripts/factorio-lib.ps1` | 1,357 | **22** | **Split, do not move whole.** Five helpers moved: expanded 2026-10-11, contracted 2026-10-12, see *The shared helpers*; the rest stays. The shared PowerShell library, and the most entangled file in the list. Needs a real read to separate what is generic from what is RFR's. |
| `scripts/load-check.ps1` | 2,294 | many | **Harness expanded 2026-09-24, contracted 2026-09-25**, as `load-harness.ps1` and `load-harness-lib.ps1`; see below. **Move the harness, not the file.** Most of it is thirteen RFR-specific invariants that belong to that mod. What is generic is the surrounding machinery: build an isolated mod directory, junction or zip the mods in, create a throwaway map, report which way it loaded. That harness is the other half of the coexistence check. |

## Extracted

This section is the commit check's. The three extracted since each have one of their own, with
origin and pins: `fetch-mods.ps1` and the harness under *Expanded and contracted*, and
`pack-mods.ps1` — from `realistic-fusion-refreshed` `5671460`, pinned at `fc322ff` there and
`d09fba3` in the modpack — under *The packer, expanded and contracted*.

**`scripts/commit-check.ps1`** — from `realistic-fusion-refreshed` at
`8a4fb90e370540fa963c127c9bcece8f4fc7be8d`, on 2026-09-21. Transferred byte-identical. No edit was
needed to run it outside its origin repo, which is what "self-contained" was asserting.

Two things measured during the move, both of which correct what this plan and
[issue #1](https://github.com/trulsjo/grado-factorio-tools/issues/1) had said:

- **`grado-factorio-modpack` already held a byte-identical copy**, with its own
  `.githooks/commit-msg`, added in `172848a`. So the duplication this extraction removes is real
  rather than hypothetical. That repo has been gated since `172848a`, its fourth commit — the three
  before it are ungated and all three fail the check.
- **Nothing but the hook depended on it in `realistic-fusion-refreshed`.** `commit-check` is named
  only by `.githooks/commit-msg` and twice in prose in that repo's `CLAUDE.md`. `ship-check.ps1`
  does not call it, so the "a move that breaks `ship-check`" risk below does not apply to this
  script.

**Both siblings wired, both copies gone.** Each carries this repo as a submodule at
`vendor/grado-factorio-tools`, pinned to a commit it bumps deliberately:

| Consumer | Wired in | Pinned at | Bump commit | On |
|---|---|---|---|---|
| `grado-factorio-modpack` | issue #9 | `5d3c561` → `0e421eb` | `93dd5f3` | `bump-shared-check-convention` |
| `realistic-fusion-refreshed` | issue #4 | `5d3c561` → `0e421eb` | `5f54299` | `bump-shared-check-convention` |

~~**The bumps are on branches, not on either `main`.** Both siblings landed their wiring through a
pull request and this follows that; until each is merged, a clone of either `main` still resolves
the check at `5d3c561` and still prints the old rejection text.~~ **Both merged 2026-09-22**, as
`realistic-fusion-refreshed` `7567254` and `grado-factorio-modpack` `828ce4b`. The `Pinned at`
column is what those bumps set, not what either `main` reads today. ~~**Both now pin `99d4b57`**,
moved by `grado-factorio-modpack` `ad9ead7` on 2026-09-24 and by `realistic-fusion-refreshed`
`84db1b6`, on that repository's `main` since PR #465 was merged on 2026-09-25 (see *The contract
half* of *Expanded and contracted*).~~ **The pins differ since 2026-09-28:** each consumer moved off
`99d4b57` to take the packer, `realistic-fusion-refreshed` to `fc322ff` and `grado-factorio-modpack`
to `d09fba3` — see *The packer, expanded and contracted*.

The modpack was wired first on purpose — it is the cheaper consumer to be wrong in, so a failure
there would have been the mechanism rather than the other repository.

**The pin has been exercised, not just installed.** `0e421eb` changed the check's rejection message
here (issue #10) and changes nothing in either sibling until each bumps.

Measured at each bump, 2026-09-22, and **named by commit rather than by `main`**, because `main`
moves and a span written as `-504 main` stops meaning what it meant:

| Consumer | Span | Commits | Rejected |
|---|---|---|---|
| `realistic-fusion-refreshed` | `-504 e7376b8` | 504 | 144 |
| `grado-factorio-modpack` | all of `main` at `45a3042` | 26 | 3 |

Each produced output byte-identical to the same span swept before the bump — the same commits, for
the same named reasons. Neither figure is a change from the 145 that issue #4 records: that
baseline was the 504 ending at `8a4fb90`, a different set. What is compared here is before against
after on one span, which is the only comparison that means anything.

An earlier draft of this paragraph called the first span "the 504 ending at today's `main`". That
was wrong by one commit — `main` had gained the bump itself by then, and `-504 main` now answers
143. The figure was right and the sentence describing it was not, which is this repository's
signature defect and is why the spans above are pinned.

The check each sibling was wired at is byte-identical to the origin copy: `8a4fb90`'s 393 lines and
19,407 bytes, unchanged through `5d3c561`. `0e421eb` is the first commit for which that stops being
true, and it is after both wirings.

**The abandon tripwire never fired.** It was to stop the work if wiring a sibling needed a third
setup step or a change to `commit-check.ps1` itself. Both siblings are two steps per clone, and
both were wired with the check byte-identical to the origin copy. The edit in `0e421eb` came after
the wiring, as its own ticket, which is what keeps the two distinguishable.

## Expanded and contracted

Ruled on [grado-factorio-modpack#16](https://github.com/trulsjo/grado-factorio-modpack/issues/16),
2026-09-24: both halves of the coexistence check move here, harness only for `load-check`. Each is
an expand-contract pair, the shape #3 and #4 were for the commit check. ~~**Two copies exist between
the halves**, which is tolerable only because an open ticket deletes each one.~~ **Contracted,
and no copy is left**: merged into `realistic-fusion-refreshed` on 2026-09-25 — see *The contract
half* at the end of this section.
Nothing in `realistic-fusion-refreshed` was changed by the expand half.

### The expand half

**`scripts/fetch-mods.ps1`** — from `realistic-fusion-refreshed` at
`19e2d9205b31871076f7b508e3837e58fd7beb58` (the file last changed in `e5019a6`; blob `f7a3970`),
on 2026-09-24, [#15](https://github.com/trulsjo/grado-factorio-tools/issues/15).

The three references to that repository were not the three the grep counts — those are the
self-test fixture's name, twice, and its temp prefix, all renamed. They are:

| Was | Is now |
|---|---|
| The pins, as `$MOD_SETS` and `$COMBINED_SETS` inside the script | `-PinFile`, a `.psd1` of `Sets`, optional `Lanes` and optional `Default` |
| `-Set` defaulting to `krastorio2` | the pin file's `Default` |
| The cache under the script's parent directory, which in a submodule is `vendor/` | `.mod-cache/<set>` under the current directory |

**The pins were the entanglement the proxy missed**: eleven sets and five lanes of one mod's version
decisions, naming the project nowhere. The format did not have to be invented — each entry keeps
the shape it had, and a `.psd1` takes the two hashtable literals verbatim, comments included.
Measured: both literals lifted from `19e2d92` by AST into a `.psd1` resolve all seventeen —
those sixteen and the old self-test fixture — identically through `-PinFile`, and
`-SelfTest -PinFile` certifies that file's five lanes the way the old self-test certified its own.
So #456 is a file move plus call sites. The self-test now brings a fixture manifest of its own,
which is the one change to its first half; the credential path, `Protect-Token`, the `$Error` scrub
and the sha1 checks are unchanged, halves 2 to 6 assert what they did — their child runs are only
handed the fixture's `-PinFile` — and all six pass. `resolve-modpack.ps1` writes this format, and
the chain runs with no glue: resolved, fetched and loaded on 2026-09-24, `Grado_NonChanging`'s 28
mods at 2.0.77 load and create a map.

**`scripts/load-harness.ps1` and `scripts/load-harness-lib.ps1`** — from
`realistic-fusion-refreshed` at the same `19e2d92`: `load-check.ps1` (blob `ddf0672`, last changed
`c3758f7`) and `factorio-lib.ps1` (blob `e7da675`, last changed `463aa6e`), on 2026-09-24,
[#16](https://github.com/trulsjo/grado-factorio-tools/issues/16).

Taken from `factorio-lib.ps1` with names and code kept, and some doc comments trimmed to what is
true outside that repository: `Resolve-FactorioExe`, `Get-FactorioDataDirectory`,
`ConvertTo-NativeArgument`, `Invoke-Factorio`, `Write-FactorioTail`, `Remove-TempDirectory`,
`Get-BundledMods`, `Resolve-BundledSelection`, `Write-ModList`, `Remove-ModJunctions`.
`New-ModJunctions` takes a map of link name to source rather than a repo root and a list, because a
harness does not know where the mods came from. The rest of that library did not move.

From `load-check.ps1`, the shape rather than the code: an isolated mod directory under temp, the
mods junctioned or zipped in, a throwaway map, "exit 0 but no save" as a failure, and a
`--dump-data` whose path is deleted first and whose copy is kept aside. Those are now
`New-LoadHarness`, `Invoke-HarnessLoad`, `Invoke-HarnessDump` and `Remove-LoadHarness`, which a
consumer dot-sources to run its own checks; `load-harness.ps1` is the same as a command, with
`-Check` for a caller with one script to run. **Nothing of Realistic Fusion's own came across**:
not the invariants (`check_prototypes()` runs them inside the game, on the map the harness creates),
not the asset, containment, render, socket or mockup gates, and not `Find-MissingAssets`, which is
generic but a check rather than harness and is a candidate of its own.

### The contract half

All of it landed in `realistic-fusion-refreshed` through
[PR #465](https://github.com/trulsjo/realistic-fusion-refreshed/pull/465), rebase-merged on
2026-09-25, which put that repository's `main` at `5671460`. It superseded
[PR #464](https://github.com/trulsjo/realistic-fusion-refreshed/pull/464), which held only the first
two commits, under their pre-rebase hashes, and was closed unmerged. The measurements are the
commits' own, and the PR's, and none was re-run here; the one check made here is the last
paragraph's, that no copy is left.

| Consumer commit | Ticket | What it did |
|---|---|---|
| `84db1b6` | [#456](https://github.com/trulsjo/realistic-fusion-refreshed/issues/456) | bumped `vendor/grado-factorio-tools` `0e421eb` → `99d4b57`; deleted `scripts/fetch-mods.ps1`; the two pin literals moved, comments included, into `scripts/mod-sets.psd1` |
| `7b6e51e` | [#457](https://github.com/trulsjo/realistic-fusion-refreshed/issues/457) | `load-check.ps1` loads and dumps through `load-harness-lib.ps1`; its temp and mod directory, `Invoke-LoadCheck`, `Invoke-DataDump` and the junction and zip-copy code deleted |
| `42629a2` | [#458](https://github.com/trulsjo/realistic-fusion-refreshed/issues/458) | `factorio-lib.ps1` dot-sources the harness and deletes its copies of the ten functions whose code matched it |
| `27d915e`, `d2598d2`, `f4cbb25` | [#459](https://github.com/trulsjo/realistic-fusion-refreshed/issues/459)–[#461](https://github.com/trulsjo/realistic-fusion-refreshed/issues/461) | every `New-ModJunctions` call site — 13 rigs, 22 in 17 probes, 14 elsewhere — moved to the harness's `-Links` form |
| `8aece32` | [#462](https://github.com/trulsjo/realistic-fusion-refreshed/issues/462) | deleted `factorio-lib.ps1`'s own `New-ModJunctions` |

Four fixes followed on the same PR: `e037275` (#463, a bad `-With` refused before any zip is
built, as before #457); `181f9c5` and `5671460` from its reviews; and `bf001d9`, which a full sweep
of the gates caught — a regression #458 introduced, where `ship-check -SelfTest`'s runner canary
copied `factorio-lib.ps1` to `%TEMP%` and could no longer find the submodule from there.

**The fetcher.** Measured at `84db1b6`: all 16 sets and lanes resolve to the same names, versions,
git URLs and tags from the old literals and from `mod-sets.psd1`; fresh fills of `fluid`, `riteg`
and `krastorio2` by the old and new fetchers are byte-identical — 2,903 files outside `.git`, the
same five git HEADs; and `-SelfTest -PinFile scripts/mod-sets.psd1` passes. Sixteen, not the
seventeen measured here at the expand half: the old self-test fixture set was dropped from the pin
file, because the shared self-test brings its own.

**The harness.** Measured across `7b6e51e`: one full run of 20 lanes before and after — plain,
`-With space-age`, `-FromZips`, `-SelfTest`, `-SelfTest -FromZips`, and `-AlsoModDirectory` over
all 14 cached sets plus seablock `-With quality` — gives the same exit code on every lane, 12 pass
and 8 fail, and each red lane fails with the same first FAILED line and the same missing-asset
list. The invariants' self-test halves and the asset, containment, render, socket and mockup gates
stayed there, as ruled. By design, a failed `--dump-data` now throws (exit 1) rather than exiting
with Factorio's code; the verdict is the same.

**Nothing is left duplicated.** Checked here against that repository's `main` at `5671460`: none of
the eleven functions taken from `factorio-lib.ps1` is defined anywhere under its `scripts/`, which
now dot-sources `load-harness-lib.ps1` from the submodule, and `scripts/fetch-mods.ps1` is gone.
`8aece32` states the wider check, by parsing: none of the 17 functions `load-harness-lib.ps1`
defines is defined under `scripts/` or `tools/` there. One consequence is recorded in PR #465:
every script there that loads `factorio-lib.ps1` — `ship-check.ps1` and `pack-mods.ps1` included,
which start no game — now needs the submodule initialised.

## The packer, expanded and contracted

**`scripts/pack-mods.ps1`**, from `realistic-fusion-refreshed` at `5671460`; now pinned by that
repository at `fc322ff` and by `grado-factorio-modpack` at `d09fba3`.

Called *Expanded, not yet contracted* until 2026-09-28 (UTC), when the second
consumer's rewire merged. **No copy is left**: see *The contract half* at the end of this section.

### The expand half

**`scripts/pack-mods.ps1`** — from `realistic-fusion-refreshed` at
`5671460c05c6c38d5895b6d4d04edc9cc75e1709` (the file last changed in `0b40a22`; blob `efb098a`),
on 2026-09-25, [#19](https://github.com/trulsjo/grado-factorio-tools/issues/19). Issue #19 names
that repository's HEAD as `2e7b034` when it was filed. That commit is on branch `pr-465` only; it
is the pre-rebase form of `bf001d9`, which is on `main`. The file is blob `efb098a` at all three.

**Why now:** `grado-factorio-modpack` grew a second, weaker zipper — `stage-pack.ps1`'s
`Publish-PackZip` (grado-factorio-modpack#24, PR #56), which packed every file under the pack
directory and checked only `x.y.z`. ~~So three zippers stand — the origin, `Publish-PackZip` and
this one — until both rewires land.~~ **One stands since 2026-09-28**: both rewires landed and
deleted the other two.

Of the seven references the grep counts, all seven are the self-test — its temp prefix, one comment,
and five uses of `realistic-fusion-refreshed-core` as the fixture. The entanglement it missed is
the layout, as the method section warns:

| Was | Is now |
|---|---|
| The mods, from `factorio-lib.ps1`'s `Get-RepoMods` | the mod directories, as trailing arguments |
| Paths relative to the script's parent directory | each directory's own git work tree, so the mods need not share one |
| `-OutputDirectory` defaulting to `dist/` in that repository | required |
| The self-test packing that repository's three mods, with the plant in `realistic-fusion-refreshed-core/prototypes/.omc` | a scratch git repository of fixture mods; the planted-file half kept, the plant still under an ignored `.omc/` |
| A closing hint to run `load-check.ps1 -FromZips` | dropped |

**One behaviour changed, as #19 asked: one copy per mod.** The origin replaces only a zip of the
same name and version, so a version bump left the old zip beside the new. Here, once a mod's new zip
is in place, every other `<name>_<x.y.z>.zip` of it in the output directory is deleted; a mod whose
name only contains this one stays, and so does anything that is not a zip. That is narrower than
`Publish-PackZip`, which also removed `<name>_<x.y.z>` and `<name>` directories — ~~the modpack's
rewire has to decide whether it still needs that~~ **it does** (`dc63a87`): `stage-pack` still
removes those directories itself, and leaves the zips to the packer. The rewire changes one more
thing: the folder inside the zip is `<name>/`, as the origin's is, where `Publish-PackZip` wrote
`<name>_<version>/`.
The portal and the game take either. Two refusals are new too: the same mod given
twice, and a directory outside any git work tree. And every manifest is now read before any zip is
written, so a refused mod stops the run with nothing packed, where the origin had already packed
every mod before it.

**The name check is case-sensitive since
[#23](https://github.com/trulsjo/grado-factorio-tools/issues/23), 2026-09-26.** The origin refuses
a mod directory whose name is not its `info.json` `name`, and compares without regard to case; the
first extraction kept that, while its new one-copy rule matched case-sensitively. So `Alpha`
holding `alpha` was packed and left `alpha_*.zip` beside an earlier `Alpha_*.zip`. Factorio 2.0.77
and the mod portal both treat mod names as case-sensitive — measured, and recorded in the script's
header — so both halves now do too: that directory is refused, and `Alpha_*.zip` is another mod's
zip, left alone at any other version. `-SelfTest` now passes 15 cases; the new one turns red under
each of three mutations — the name check made case-insensitive, the one-copy rule made
case-insensitive, and the directory's name read from the path as typed rather than from disk. That
last one is measured on Windows and is only reachable on a case-insensitive file system, since the
case passes the wrong-case path only where it resolves; elsewhere the case cannot see it.

**Measured, 2026-09-25**, against `realistic-fusion-refreshed` at `5671460`: the three mods packed
by the origin and by this script give the same entries, the same sizes and the same CRC-32s — 41,
20 and 178, 239 in all. `-SelfTest` passed 14 cases (15 since #23, above), and each of eight
mutations to the script turns at least one red: packing the untracked and ignored set, dropping
the 65535 bound, dropping the 0.0.0 bound, dropping the one-copy removal, unanchoring its pattern,
dropping the duplicate guard, dropping the up-front missing-file guard, and leaving a relative
output directory unresolved. PR #22's record gives the count and names none of them, so the
source is a re-run: on 2026-09-28 each of the eight was applied to the script as PR #22 merged it
(`bb8991c`), and each turned at least one of its 14 cases red
([#25](https://github.com/trulsjo/grado-factorio-tools/issues/25)).

### The contract half

~~**Contract half, not started.**~~ Each consumer adopted it in a ticket of its own, through a pull
request that was rebase-merged. The measurements are the commits' own and none was re-run here;
the one check made here is the last paragraph's, that no copy is left.

| Consumer | Ticket | Merged | Commit | Pin | What it did |
|---|---|---|---|---|---|
| `realistic-fusion-refreshed` | [#466](https://github.com/trulsjo/realistic-fusion-refreshed/issues/466) | [PR #471](https://github.com/trulsjo/realistic-fusion-refreshed/pull/471), 2026-09-28 18:22 UTC | `69f36a2` | `99d4b57` → `fc322ff` | deleted `scripts/pack-mods.ps1`; `load-check.ps1 -FromZips` passes its three mod directories to the shared packer |
| `grado-factorio-modpack` | [#64](https://github.com/trulsjo/grado-factorio-modpack/issues/64) | [PR #67](https://github.com/trulsjo/grado-factorio-modpack/pull/67), 2026-09-28 22:19 UTC | `dc63a87`, and `5c89815` from its review | `99d4b57` → `d09fba3` | deleted `Publish-PackZip`; `stage-pack.ps1` zips a pack and every pack under it in one call to the shared packer |

**`realistic-fusion-refreshed`**, measured in `69f36a2`: before its copy was deleted, the old and
shared packers gave the same three zips at `5671460`, with the same top-level folder and the same
239 entries by name, size and CRC-32. On 2026-09-28, against Factorio 2.0.77 build 84539,
`load-check.ps1 -FromZips` loaded all three mods, `-SelfTest -FromZips` passed, and `ship-check.ps1`
ran 210 checks with no failure.

**`grado-factorio-modpack`**, measured in `dc63a87`: a stage of `Grado_NonChanging` loaded through
the load harness on 2.0.77 on 2026-09-28, base only — 29 mods validated, a map created — and the
`stage-pack` self-test passed 13 of 13. No `info.json` was modified. `5c89815` widened that
self-test to stage a two-pack chain, as a real stage does.

**The two pins differ since 2026-09-28.** `fc322ff` is where PR #22 (#19) merged; `d09fba3`
carries #23's fix, `607ceef`, so `realistic-fusion-refreshed` packs with the name check that ignores
case, and the modpack with the one that does not. Both are this file, at two commits, which is what
a pin is for — not a copy. Moving `realistic-fusion-refreshed` onto #23 is a bump of its own, and
its decision.

**Nothing is left duplicated.** Checked here on 2026-09-29, against `realistic-fusion-refreshed`
`main` at `433cc4b` and `grado-factorio-modpack` `main` at `5c89815`: `scripts/pack-mods.ps1` is
gone from the first, `Publish-PackZip` is defined nowhere in the second, and outside `vendor/`
neither writes a zip. The only zip code left in either reads or unpacks one: `bench-reactors.ps1`
and `load-check.ps1 -FromZips` there, and `stage-pack`'s self-test in the modpack.

## From the modpack

**Ruled by Truls on 2026-10-08, on
[#73](https://github.com/trulsjo/grado-factorio-tools/issues/73): all three move.** ~~Nothing has
moved yet.~~ **All three are expanded, 2026-10-08, ~~and none is contracted:~~ ~~two copies of
each stand until its contraction ticket lands~~ and all three contracted, 2026-10-11:** no copy
is left in the modpack (*The contractions of 2026-10-11 to 2026-10-14*, below).
`grado-factorio-modpack` wrote the three in grado-factorio-modpack#170,
merged 2026-10-06, because their tickets were there. Each move is an expand-contract pair, a ticket
here and one in the modpack, so no copy is left behind. ~~The order of the three is not ruled.~~
Ruled the same day: #74, #75, #76.

| Script in `grado-factorio-modpack` | Lines | Last changed | Blob | Move | Contraction |
|---|---|---|---|---|---|
| `scripts/markdown-check.ps1` | 380 | `fa61c15` | `a2d8ff8` | [#74](https://github.com/trulsjo/grado-factorio-tools/issues/74) | [grado-factorio-modpack#182](https://github.com/trulsjo/grado-factorio-modpack/issues/182); landed 2026-10-11, its commit on the modpack's `main`, `3985d00` |
| `scripts/get-dump.ps1`, the dump cache | 272 | `d6157a9` | `bf96c8c` | [#75](https://github.com/trulsjo/grado-factorio-tools/issues/75) | [grado-factorio-modpack#183](https://github.com/trulsjo/grado-factorio-modpack/issues/183); landed 2026-10-11, its commit on the modpack's `main`, `0653339` |
| `scripts/refuse-cd-into-mod-cache.ps1`, the hook | 189 | `d6157a9` | `7e5d07a` | [#76](https://github.com/trulsjo/grado-factorio-tools/issues/76) | [grado-factorio-modpack#184](https://github.com/trulsjo/grado-factorio-modpack/issues/184); landed 2026-10-11, its commit on the modpack's `main`, `598d8f2` |

Measured 2026-10-08 against that repository's `main` at `4cc5805`, and read from each file, not
counted by grep:

- **The Markdown check** names nothing of the modpack or of Factorio in its code, and finds the
  repository through git. Its header and one comment cite modpack pages. Run with `-All` here at
  `ac96493` it read 13 files and found nothing; in `realistic-fusion-refreshed` at `c608044` it
  found 6 things in 109 files, all under `docs/research/`. It overlaps `check.ps1`'s relative-link
  check, which asks the disk and not git; ~~#74 has to say whether both stay~~ #74 replaced it,
  below. No existing linter
  replaces it: grado-factorio-modpack#174, closed 2026-10-07.
- **The dump cache** takes the repository root from its own path, which in a submodule is
  `vendor/grado-factorio-tools`, and knows `.mod-cache/<Pack>`, `.dump-cache` and `stage-pack.ps1`.
  All of it becomes parameters or is dropped. No gate calls it there, and the modpack is its one
  consumer: `realistic-fusion-refreshed` dumps through its own `load-check.ps1` and does not call
  it.
- **The hook** takes the root the same way and holds `.mod-cache` as a literal. Its self-test
  reads the consumer's `.claude/settings.json`, which a submodule cannot supply, so the wiring
  stays with each consumer. `realistic-fusion-refreshed` ignores `.claude/*` and could not wire
  it from a tracked file as it stands.

~~None of the three has a commit scope here yet, and `CLAUDE.md`, which lists the scopes, is at
3,998 of the 4,000 bytes `check.ps1` allows it.~~ Each gets its scope as it moves; `CLAUDE.md`
lost its opening sentence, which the README's first line says, to make the room.

### The Markdown check, the expand half

**`scripts/markdown-check.ps1`** — from `grado-factorio-modpack` at
`4cc5805e35f42223ff3550a03fd67943b26b6349` (the file last changed in `fa61c15`; blob `a2d8ff8`), on
2026-10-08, [#74](https://github.com/trulsjo/grado-factorio-tools/issues/74). The modpack's copy and
its `pre-commit` hook were untouched by the move; grado-factorio-modpack#182 ~~deletes the one and
rewires the other~~ deleted the one and rewired the other, 2026-10-11.

No line of code changed but the closing message, which named the script by the path it had there.
The header and one comment named two of the modpack's pages and its hook file, and now name none
of the three. The header also gained two sentences: that the script reads the repository it is
run in, from its root, and that `check.ps1` here runs it with `-All`.
`-SelfTest` passes the 13 cases it passed there.

**Changed 2026-10-09: the code now differs from the origin's**
([#83](https://github.com/trulsjo/grado-factorio-tools/issues/83)). Run from a directory below the
root, the copy that moved misreported links that resolve, and with `-All` threw at the first file:
`git ls-files` and `git ls-tree` answer for the current directory, and `git show` reads from the
root. Every git call that lists or reads a file now runs from the root, which one `git rev-parse`
finds, so each mode says below the root what it says at it, and `-SelfTest` has a fourteenth
case for it. The modpack's copy ~~is as it was, and stays so until grado-factorio-modpack#182
deletes it~~ stayed as it was until grado-factorio-modpack#182 deleted it: its `pre-commit` hook
ran at the root, where the two copies said the same. The
header no longer says the script has to be run at the root.

**Changed again 2026-10-09: an opt-in length limit**
([#93](https://github.com/trulsjo/grado-factorio-tools/issues/93)). Handed `-MaxLineLength`, the
check here also reports a prose line longer than that; handed none, it reports what it did
before, so the modpack's `pre-commit` hook, which hands it none, would see no difference from
this change. `check.ps1` here hands it 100. The modpack's copy ~~has~~ had no such parameter, and
the two copies ~~now differ~~ differed by this as well until grado-factorio-modpack#182.

**Changed 2026-10-10: the length rule asks PowerShell's parser what is code**
([#95](https://github.com/trulsjo/grado-factorio-tools/issues/95)). Which lines are an indented
code block, and so not held to the limit, is now read from `ConvertFrom-Markdown` and no longer
worked out by the script from lists, blank lines and rules. The parser is asked only when a limit
is handed in, so the modpack's hook, which hands it none, would see no difference from this
change either. The modpack's copy ~~has~~ had no length rule, and so nothing that asks which lines
are code (read 2026-10-10 at its `f17fd53`): the length rule the two copies ~~differ~~ differed by
until grado-factorio-modpack#182 ~~is now~~ was then a rule that leans on the parser. The header
names the shapes found where the parser and GitHub's renderer disagree about code, and
`docs/measurements.md` has the run.

**`check.ps1`'s own relative-link check is replaced by it, not kept beside it.** `check.ps1` now
runs the Markdown check with `-All`. What that changes for this repository's Markdown:

| | The old link check | Now |
|---|---|---|
| A link's target is asked of | the disk | git, in exact case |
| A `[label]: path` line | not read | read |
| A link from the repository root, `/docs/x.md` | failed, as misread | resolved |
| Emphasis or a code span left open, a ragged table row | not looked for | reported |
| The Markdown is read from | the working tree | the index, so an unstaged edit is not seen |

Run on this repository at `145b221` it reads 13 files and finds nothing, and a file staged with a
dead link and an open `*` turned `check.ps1` red with both named.

### The dump cache, the expand half

**`scripts/get-dump.ps1`** — from `grado-factorio-modpack` at
`4cc5805e35f42223ff3550a03fd67943b26b6349` (the file last changed in `d6157a9`; blob `bf96c8c`),
on 2026-10-08, [#75](https://github.com/trulsjo/grado-factorio-tools/issues/75). The modpack's
copy was untouched by the move; grado-factorio-modpack#183 ~~deletes its caching~~ deleted it,
2026-10-11.

| Was | Is now |
|---|---|
| A pack name, read as `.mod-cache/<Pack>` under the repository root | `-Mods`, a directory of mods, as the first argument |
| The repository root, as the parent of the script's own directory | not read |
| The harness library under `vendor/grado-factorio-tools/scripts/` | beside the script |
| The cache defaulting to `.dump-cache` under the repository root | `-CacheDirectory`, defaulting to `.dump-cache` under the current directory, as `fetch-mods.ps1`'s cache does |
| A dump named for the pack | named for the last part of the mod directory's path, which for `.mod-cache/<Pack>` is the same name |
| A hint to run `stage-pack.ps1` when the pack is not staged | dropped; a directory that is not there is refused |

`Get-PackDump` is `Get-CachedDump` and its `-Pack` is `-Name`. The lines that build the key did
not change. It takes the `coexistence` scope and none of its own.

**Measured 2026-10-08** against Factorio 2.0.77 (build 84539), on the modpack's staged
`.mod-cache/Grado_NonChanging`, 29 mods: a first request made a dump in 14 seconds, a second was
served from the cache with nothing run, and the 1,625 files under the mod directory were the same
1,625 after. The modpack's copy at `4cc5805`, run with the harness library its pin `d251481`
carries, was then asked for the same set against that cache and was served the dump this script
made: the two write the same key. The run is in [measurements.md](measurements.md). `-SelfTest`
passes the 11 cases it passed there.

One thing the modpack's contraction ~~has~~ had to know: its own `.dump-cache` held one dump of
`Grado_NonChanging`, made 2026-10-07, and it was not served, because the pack's zip had been
staged again since at another size, 2,892 bytes against 677. That is the key working, not the
move.

### The hook, the expand half

**`scripts/refuse-cd-into-mod-cache.ps1`** — from `grado-factorio-modpack` at
`4cc5805e35f42223ff3550a03fd67943b26b6349` (the file last changed in `d6157a9`; blob `7e5d07a`),
on 2026-10-08, [#76](https://github.com/trulsjo/grado-factorio-tools/issues/76). The modpack's
copy and its `.claude/settings.json` were untouched by the move; grado-factorio-modpack#184
~~deletes the one and rewires the other~~ deleted the one and rewired the other, 2026-10-11.

| Was | Is now |
|---|---|
| The repository root, as the parent of the script's own directory | `-Root`, which the wiring gives as `$CLAUDE_PROJECT_DIR`; without it nothing is checked, and that is said |
| `.mod-cache`, a literal in the test and the refusal | `-CacheName`, defaulting to `.mod-cache`, where `fetch-mods.ps1` puts a cache |
| The self-test's last case reading the modpack's `.claude/settings.json` | a fixture of its own, the command the header shows pointed at this script; or a consumer's settings file, given as `-Settings` |
| The refusal naming the modpack's ticket and `<Pack>` | names neither |

**The self-test's wiring half does both of what #76 allowed.** With no argument it runs a command
of its own, so `check.ps1` proves here that the script works through `sh` with the tool call on
stdin. Given `-Settings`, it runs the command a consumer wired, so the modpack keeps the case it
had: one that fails when its settings stop reaching the hook.

The 37 commands of the self-test's table moved as they were and give the answers they gave. Two
cases are new, which makes ~~39~~ against the origin's 38: a cache given another name is the one
guarded, and the wiring case above. Measured 2026-10-08, PowerShell 7.6.6: through the README's
command a `cd` into the cache exits 2 with the reason, and a read by path exits 0 in silence;
`-SelfTest -Settings` given the modpack's file passes, its first hook being the command it has
at `4cc5805`, though what that wiring ~~reaches today is the modpack's own copy~~ reached then
was the modpack's own copy. Since grado-factorio-modpack#221 (`598d8f2`, 2026-10-11) it reaches
this script through `vendor/grado-factorio-tools` (the modpack's `.claude/settings.json` at its
`f055cfa`, read 2026-10-14).

**Changed 2026-10-12** ([#113](https://github.com/trulsjo/grado-factorio-tools/issues/113)): a
fortieth case came, so 40 where the line above says 39, and off Windows four of the 37
commands are named as skipped and not run.
What each platform printed is in [measurements.md](measurements.md).

**Changed again 2026-10-12** ([#115](https://github.com/trulsjo/grado-factorio-tools/issues/115)):
a forty-first case, so 41 where the paragraph above says 40. It runs the wired command for a
project that holds no hook script, and the command of this repository's own that the wiring
half runs now has a branch for that. It also runs with this repository as its project, where
it had the self-test's fixture.

**Changed again 2026-10-12** ([#120](https://github.com/trulsjo/grado-factorio-tools/issues/120)):
given `-Settings`, a forty-second case reads the matcher of the entry the command came from, and
fails unless it starts the hook for both shell tools. Without `-Settings` the count stays 41.

## The last three earmarked, the expand halves

Asked for by Truls on 2026-10-11: the tree viewer, `locale-check.ps1` and `name-check.ps1`, each
measured against `realistic-fusion-refreshed`'s `origin/main` at `c48fadf`. No hook, workflow or
gate runner there calls any of the three (`git grep -n -E "tree-viewer|locale-check|name-check"`
over its scripts, hooks and workflow, read for callers, 2026-10-11).

### The shared helpers, the expand half

**Five helpers of `scripts/factorio-lib.ps1`** (blob `b255eff`, last changed `9269eb9`), which
the three scripts use between them, expanded 2026-10-11 by
[#100](https://github.com/trulsjo/grado-factorio-tools/issues/100). The contract half is
[realistic-fusion-refreshed#675](https://github.com/trulsjo/realistic-fusion-refreshed/issues/675),
~~open: until it lands that repository holds its own copy of each~~ closed 2026-10-12: that
repository deleted its copies.

| Helper | Where it is here | What differs from the origin |
|---|---|---|
| `Get-ModLinks` | `load-harness-lib.ps1` | code unchanged |
| `Invoke-FactorioStep` | `load-harness-lib.ps1` | code unchanged |
| `Get-LocaleFailure`, with its two lists of markers | `load-harness-lib.ps1` | code unchanged |
| `Invoke-SelfTestHalves` | `self-test-halves.ps1` | code unchanged |
| `Test-SelfTestRunner` | `self-test-halves.ps1` | its last case, and the name of its temporary file |

Only `Get-ModLinks` is named by all three scripts there, `Invoke-FactorioStep` by the viewer
alone, and `Test-SelfTestRunner` by none of them: it is the runner's canary, which that
repository's `ship-check.ps1` runs. #100's table had it called by `Invoke-SelfTestHalves`, which
it is not.

All five were taken; none was replaced by a harness function. `New-LoadHarness` does for a caller
with paths what `Get-ModLinks` and `New-ModJunctions` do together, and the two tools below use
it, but the contract half deletes the origin's copies and its callers call these names.
Comments were trimmed to what is true outside that repository.

**The one difference in code.** The runner's canary breaks a copy of its own file and loads the
copy in a child process. In the origin that file dot-sources the harness from the submodule, so
the canary rewrote that path in the copy. Here the runner is a file that loads nothing, so the
copy runs from anywhere and the rewrite is gone. `load-harness-lib.ps1` dot-sources it, so a
caller of the library has the runner already. The temporary file was named `rf-runner-floor-`
and is `runner-floor-`.

**What runs them.** `self-test-halves.ps1 -SelfTest` runs the canary with no game, and
`check.ps1` runs it. `load-harness.ps1 -SelfTest` has a case for each of the other three, and
needs the game.

### The tree viewer, the expand half

**`scripts/tree-viewer.ps1`** (blob `afe54fb`, last changed `f4cbb25`),
**`scripts/tree-viewer.template.html`** (blob `f305aa2`, last changed `7da7fd8`) and
**`scripts/tree-layout-probe.js`** (blob `237f90c`, last changed `6db38ae`), expanded 2026-10-11
by [#101](https://github.com/trulsjo/grado-factorio-tools/issues/101). The contract half is
[realistic-fusion-refreshed#676](https://github.com/trulsjo/realistic-fusion-refreshed/issues/676),
~~open: until it lands that repository holds its own copy of all three~~ closed 2026-10-14: that
repository deleted all three.

What changed on the way in:

| Was, in the origin | Is, here |
|---|---|
| That repository's three mods, from `Get-RepoMods`, unless `-NoRepoMods` | no mods of its own |
| `-AlsoModDirectory`, directories of unpacked mods | the mod paths `load-harness.ps1` takes, as trailing arguments |
| Its own mod directory and junctions | `New-LoadHarness` and `Remove-LoadHarness` |
| `-FocusMod` defaulting to that repository's mods | no focus unless one is named; several separated by commas |
| Output in `tree-viewer-out` under the repository root | `-OutDirectory`, by default `tree-viewer-out` under the current directory |
| No self-test | `-SelfTest`, which needs the game |
| `-FocusMod` naming a mod the set does not hold: named on the page as the left side of every pair | dropped with a warning |
| The page written with `Set-Content -Path` | `-LiteralPath`, since `-OutDirectory` may hold `[` |
| `rf-treeview-history`, the exporter mod and its file | `treeview-history` |
| Bare ticket numbers and `docs/research/` paths in comments | each named as that repository's |

The template and the probe changed in their comments, and in one ticket number in the message
the page shows when a library does not load. Everything from the parsing of the
dumps to the page is the origin's code, but for a list named `$mods`, which collided with the new
`-Mods` parameter and is `$legend`.

**The same set through both, 2026-10-11.** Krastorio 2 from that repository's
`.mod-cache/krastorio2` with its three mods as the focus, its working tree at `c48fadf`, on
Factorio 2.0.77. Both printed `338 techs (119 changed by another mod, 1 unresearchable), 209
overlap candidates (100 base-flagged), 4 mods named`. The two pages' datasets were compared key
by key: `mods`, `packs`, `packLabels`, `techs` and `overlaps` are equal, and `meta` differs in
the name handed in and in the order of its mod list, which the harness sorts by name. The page
from here, loaded in headless Edge with `--dump-dom`, drew 338 `div` elements of class `card`
and 626 `path` elements of class `edge` (`grep -o '<div class="card[ "]'` and
`grep -o '<path class="edge'` over the dump; a first count of 339 took in the template's own
`class="card${` in the page's script).

### The locale check, the expand half

**`scripts/locale-check.ps1`** (blob `8d7c273`, last changed `f4cbb25`), expanded 2026-10-11 by
[#102](https://github.com/trulsjo/grado-factorio-tools/issues/102). The contract half is
[realistic-fusion-refreshed#677](https://github.com/trulsjo/realistic-fusion-refreshed/issues/677),
~~open: until it lands that repository holds its own copy~~ closed 2026-10-14: that repository
deleted its copy. It had 16 lines matching
`rf-|realistic|rfr` (`git show origin/main:scripts/locale-check.ps1 | grep -c -i`, 2026-10-11,
at `c48fadf`); the table above had no count for it.

What changed on the way in:

| Was, in the origin | Is, here |
|---|---|
| That repository's three mods, from `Get-RepoMods` | the mod paths `load-harness.ps1` takes, as trailing arguments |
| `$PREFIX = 'rf-'` | `-Prefix`, required |
| A prefix nothing carries passes, having checked 0 prototypes | it fails, and asks whether the prefix is right |
| A type the game defines none of: add it to `$NAMELESS_TYPES` in the script | `-Nameless`, beside `animation`, which is built in; the message of the throw says so |
| `custom-input` matched to the shortcuts' file and every one reported missing | declared, with `animation`, and not read |
| The self-test's first half, `repo-resolves` | `mods-resolve` |
| Its own mod directory and junctions | `New-LoadHarness` and `Remove-LoadHarness` |
| Each dump through `Invoke-Factorio` and its own exit check | `Invoke-FactorioStep` |
| `-SelfTest` on that repository's mods, canary named `rf-localecheck-canary` | on the mods handed in, or on a mod it builds when handed none; the canary's prototypes take the prefix |

`Test-Locale`, which makes the comparison, is the origin's code with `$PREFIX` renamed and the
message of its one throw reworded.

**The custom input, found in review on 2026-10-11.** A planted mod with one item and one
`custom-input`, with and without a `[controls]` entry for it, was reported the same both times:
`custom-input -> shortcut-locale.json (86 % of the game's own)` and the input missing. The
method is the origin's and its mods define no custom input, so it never met this. The type is
declared and the header says a custom input's name is not read.

**How the mods' own prototypes are told apart: a prefix, and nothing else.** #102 left this to
be settled. A prototype is the mods' own when its name starts with `-Prefix`. A mod whose
prototype names share no prefix cannot use the check, and the header says so. The alternative
read was to take a second dump without the mods and call the difference theirs. It was not
taken: it costs another run of the game, it would count the prototypes of every dependency
loaded with the mods unless those were told apart as well, and the one consumer there is has a
prefix. It is the way in for a mod without one, if one ever asks.

**The same mods through both, 2026-10-11.** That repository's three mods, working tree at
`c48fadf`, Factorio 2.0.77, the shared check handed `-Prefix rf-`. The two outputs differ in
their first line only, which here also prints the prefix and lists the mods by name order: both
end `83 of 135 named prototypes also carry a description` and `OK - all 135 prototypes resolve
to a name`, and with `-With space-age` both say 165. `-SelfTest` on those mods passes both
halves, and `-Prefix zz-` fails.

### The name check, measured and ruled to stay

**`scripts/name-check.ps1`** was read whole on 2026-10-11, at `c48fadf`, for
[#103](https://github.com/trulsjo/grado-factorio-tools/issues/103), whose comment holds the
measurement and a recommendation.

**Ruled by Truls on 2026-10-11: it stays in `realistic-fusion-refreshed` for now.** The reasons
are that comment's:

- **There is no second consumer.** Whatever moved would have one caller, and the general form
  of `Get-SetDerived`, one of the two classifiers below, would be designed against one example.
- **The rule's line count overstates what is portable.** 427 of its 862 lines are two
  classifiers whose reasoning is that repository's own measurements. Moving them moves the place
  a finding gets excused out of the repository whose findings it excuses.
- **A third of the file is a self-test that would be rewritten, not moved**, and it holds 42 of
  the 76 project references by #103's pattern.

What staying costs: a later mod with its own prefix gets no name check from here until the
ruling changes, and this page keeps one earmarked script that does not move. The comment says
where the seam is clean if an engine ever moves: five functions that take a prefix, allowed
edits and reference rows as parameters. Whether anything moves later is not ruled.

The figures:

- **1,847 lines** (`git show origin/main:scripts/name-check.ps1 | wc -l`), where the table said
  1,749 on 2026-09-20.
- **74 project references** by this page's pattern (the same, through
  `grep -ci 'realistic-fusion\|rf-'`), and 76 by the pattern #103 used
  (`grep -c -i 'rf-\|realistic\|rfr'`). The table had no count.
- **Placed line by line:** 862 lines of rule, 635 of self-test, 209 of header, 96 of machinery
  the harness already has, and 45 of lists that are that mod's own. 427 of the rule's lines are
  two classifiers whose code names nothing of the mod and whose reasoning is that repository's
  measurements.

## The contractions of 2026-10-11 to 2026-10-14

Each sibling deleted its copies in tickets of its own, through a pull request that was
rebase-merged. Read on 2026-10-14 with `gh issue view` and `gh pr view` in each sibling, the tip
being the `mergeCommit` that names; the commits that deleted a file are from
`git log --diff-filter=D origin/main -- <path>` there, the same day, and `b7eaf94`, which took
the helpers out of `factorio-lib.ps1` and deleted no file, from `git show --stat b7eaf94`. The
measurements are the pull requests' own, and none was re-run here.

| Script | Sibling | Tickets | Pull request | Merged | Tip | Deleted in |
|---|---|---|---|---|---|---|
| `markdown-check.ps1`, `get-dump.ps1`, `refuse-cd-into-mod-cache.ps1` | `grado-factorio-modpack` | grado-factorio-modpack#182, grado-factorio-modpack#183, grado-factorio-modpack#184 | [grado-factorio-modpack#221](https://github.com/trulsjo/grado-factorio-modpack/pull/221) | 2026-10-11 | `59a6096` | `3985d00`, `0653339`, `598d8f2` |
| the five shared helpers of `factorio-lib.ps1` | `realistic-fusion-refreshed` | realistic-fusion-refreshed#675 | [realistic-fusion-refreshed#686](https://github.com/trulsjo/realistic-fusion-refreshed/pull/686) | 2026-10-12 | `3ba6d3d` | `b7eaf94` |
| the tree viewer set, `locale-check.ps1` | `realistic-fusion-refreshed` | realistic-fusion-refreshed#676, realistic-fusion-refreshed#677 | [realistic-fusion-refreshed#690](https://github.com/trulsjo/realistic-fusion-refreshed/pull/690) | 2026-10-14 | `88f45f2` | `0c4bef0`, `4f6bab3` |

**`get-dump.ps1` was deleted, not renamed.** grado-factorio-modpack#183's title says it deletes
"the caching in get-dump.ps1", but grado-factorio-modpack#221's diff shows the file with
`deleted file mode`, and no path holding `dump` is in
`git ls-tree -r --name-only origin/main` there.

**Nothing is left duplicated.** Checked here on 2026-10-14 by `git cat-file -e origin/main:<path>`
and `git grep` for each helper's `function` line, against `realistic-fusion-refreshed` at
`c79c0fe` and `grado-factorio-modpack` at `f055cfa`. The modpack has none of its three scripts.
`realistic-fusion-refreshed` has none of the three viewer files nor `scripts/locale-check.ps1`,
and defines none of the five helpers under `scripts/` or `tools/`. It still has
`scripts/name-check.ps1` and `scripts/factorio-lib.ps1`, which stay, as ruled above.

## The heading anchors, ported and the copy removed

`Get-HeadingAnchor` in `scripts/markdown-check.ps1` is ported from `realistic-fusion-refreshed`'s
`scripts/ship-check.ps1`, `Get-HeadingAnchors`, at `f3238c5` (read 2026-10-15, #155). For a
while the two were copies, since `ship-check.ps1`'s section 10 used its own. Truls decided on
2026-10-15 that section 10's anchor code goes, which settled realistic-fusion-refreshed#710.
realistic-fusion-refreshed#712 removed it, merged as `3ad277c` the same day, where
`ship-check.ps1` names no `Get-HeadingAnchors` (read 2026-10-15). This is now the only copy.

The two differed wherever a heading renders other than it is written, the reason section 10's
comment at `3ad277c` gives for the removal. That one made the anchor from the text as written,
less each link's target, so it kept the underscores of `_` emphasis, a closing `##`, an image's
alt text and an entity's name, and read no setext heading, no quoted one and no indented one.
The port follows GitHub in each.

## From the map of shared agent practices, ruled 2026-11-06

**Ruled by Truls on 2026-11-06, on the map
[#309](https://github.com/trulsjo/grado-factorio-tools/issues/309): 21 lifts, and the row
`docs/claim-grades.md` lacked.** Each row is a ticket here, and its *Lift* cell says when it moved.
Its *Contraction* cell names the tickets that delete copies the lift replaces, and can name a copy
or a line that stays. The order is ruled.
*Rulings: the order of the lifts* ([#333](https://github.com/trulsjo/grado-factorio-tools/issues/333)): every lift lands here
first, each sibling then moves its pin and switches over, and contracts last, the modpack first,
then rf, then tn. The tickets were filed by
[#334](https://github.com/trulsjo/grado-factorio-tools/issues/334).

**A lift's pull request cannot name its own commit on `main`**: a rebase merge rewrites every
branch hash. So its row records the date and the pull request, and **the next lift's pull request
adds the commit on `main` to every row that names a merged pull request but no commit**: the
lift's own commit, not a review fix's. Ruled by Truls on
[#335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371), and
for every lift by the brief of
[#336](https://github.com/trulsjo/grado-factorio-tools/issues/336#issuecomment-6698523446) and
its five siblings'.

Measured 2026-11-06 at each origin's `origin/main` (tools `e70669f`, the modpack `987e638`, rf
`9fd78b5`, tn `78486d2`), with `git -C <repo> show origin/main:<path> | wc -l`,
`git -C <repo> log -1 --format=%h origin/main -- <path>` and
`git -C <repo> rev-parse --short origin/main:<path>`. A section of a larger file gives the file's
figures. A page gathered from several pages gives none: the lift names what it took.

| What | Origin | Lines | Last changed | Blob | Ruling | Lift | Contraction |
|---|---|---|---|---|---|---|---|
| `docs/tracker-conventions.md`, ADR 0003, the *stub page* entry | the four `docs/agents/issue-tracker.md`: here `e70669f`, the modpack `987e638`, rf `9fd78b5`, tn `78486d2` | — | — | — | [#314](https://github.com/trulsjo/grado-factorio-tools/issues/314), [#325](https://github.com/trulsjo/grado-factorio-tools/issues/325), [#330](https://github.com/trulsjo/grado-factorio-tools/issues/330) item 4 | [#335](https://github.com/trulsjo/grado-factorio-tools/issues/335); expanded 2026-11-06 by [PR #367](https://github.com/trulsjo/grado-factorio-tools/pull/367), its commit on `main`, `6178061`, added by [#336](https://github.com/trulsjo/grado-factorio-tools/issues/336) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | the stubs: [grado-factorio-modpack#417](https://github.com/trulsjo/grado-factorio-modpack/issues/417) (landed 2026-11-14, its commit on the modpack's `main`, `0facd38`), [realistic-fusion-refreshed#864](https://github.com/trulsjo/realistic-fusion-refreshed/issues/864) (landed 2026-11-16, its commit on rf's `main`, `cf3efd9`), [true-nukes-refreshed#74](https://github.com/trulsjo/true-nukes-refreshed/issues/74) (landed 2026-11-21, its commit on tn's `main`, `d696d89`) |
| `docs/claim-grades.md`: its own row, missing since `75b4fd0` added it, and the ticket-evidence section | this repository, `docs/claim-grades.md`; the section from the tools and modpack tracker pages and rf's `code-review.md` | 62 | `0125895` | `f9624d5` | [#325](https://github.com/trulsjo/grado-factorio-tools/issues/325) ruling 7 | [#336](https://github.com/trulsjo/grado-factorio-tools/issues/336); expanded 2026-11-07 by [PR #368](https://github.com/trulsjo/grado-factorio-tools/pull/368), its commit on `main`, `c58764d`, added by [#342](https://github.com/trulsjo/grado-factorio-tools/issues/342) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | none: each repository keeps its incidents |
| `docs/pr-body-convention.md` | the tools, modpack and rf `docs/agents/issue-tracker.md`, and `pr-body-check.ps1`'s header | — | — | — | [#326](https://github.com/trulsjo/grado-factorio-tools/issues/326) | [#337](https://github.com/trulsjo/grado-factorio-tools/issues/337); expanded 2026-11-07 by [PR #368](https://github.com/trulsjo/grado-factorio-tools/pull/368), its commit on `main`, `481b865`, added by [#342](https://github.com/trulsjo/grado-factorio-tools/issues/342) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | [grado-factorio-modpack#417](https://github.com/trulsjo/grado-factorio-modpack/issues/417) (landed 2026-11-14, its commit on the modpack's `main`, `0facd38`), [realistic-fusion-refreshed#864](https://github.com/trulsjo/realistic-fusion-refreshed/issues/864) (landed 2026-11-16, its commit on rf's `main`, `cf3efd9`), [true-nukes-refreshed#74](https://github.com/trulsjo/true-nukes-refreshed/issues/74) (landed 2026-11-21, its commit on tn's `main`, `d696d89`) |
| `docs/code-review-rules.md` | the tools, modpack and rf `docs/agents/code-review.md`, and the tools `docs/agents/code-review-prose.md` | — | — | — | [#327](https://github.com/trulsjo/grado-factorio-tools/issues/327), [#332](https://github.com/trulsjo/grado-factorio-tools/issues/332) ruling 7 | [#338](https://github.com/trulsjo/grado-factorio-tools/issues/338); expanded 2026-11-07 by [PR #368](https://github.com/trulsjo/grado-factorio-tools/pull/368), its commit on `main`, `dd5d939`, added by [#342](https://github.com/trulsjo/grado-factorio-tools/issues/342) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | [grado-factorio-modpack#417](https://github.com/trulsjo/grado-factorio-modpack/issues/417) (landed 2026-11-14, its commit on the modpack's `main`, `0facd38`), [realistic-fusion-refreshed#864](https://github.com/trulsjo/realistic-fusion-refreshed/issues/864) (landed 2026-11-16, its commit on rf's `main`, `cf3efd9`), [true-nukes-refreshed#74](https://github.com/trulsjo/true-nukes-refreshed/issues/74) (landed 2026-11-21, its commit on tn's `main`, `d696d89`) |
| `docs/code-review-procedure.md` | tools `code-review.md`, `review-brief.md`; modpack `code-review.md`, `pre-pr-review-brief.md`; rf `code-review.md`, `plugin-pass.md` and its `pre-pr-review` and `plugin-pass` skills | — | — | — | [#332](https://github.com/trulsjo/grado-factorio-tools/issues/332), [#329](https://github.com/trulsjo/grado-factorio-tools/issues/329) ruling 1 | [#355](https://github.com/trulsjo/grado-factorio-tools/issues/355); expanded 2026-11-13 by [PR #437](https://github.com/trulsjo/grado-factorio-tools/pull/437), its commit on `main`, `0441535`, added by [#356](https://github.com/trulsjo/grado-factorio-tools/issues/356) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | [grado-factorio-modpack#417](https://github.com/trulsjo/grado-factorio-modpack/issues/417) (landed 2026-11-14, its commit on the modpack's `main`, `0facd38`), [realistic-fusion-refreshed#864](https://github.com/trulsjo/realistic-fusion-refreshed/issues/864) (landed 2026-11-16, its commit on rf's `main`, `cf3efd9`), [true-nukes-refreshed#74](https://github.com/trulsjo/true-nukes-refreshed/issues/74) (landed 2026-11-21, its commit on tn's `main`, `d696d89`) |
| `docs/factorio-facts.md` | the modpack, rf and tn `CLAUDE.md` *Factorio specifics*; this repository's *Factorio facts to check, not remember* | — | — | — | [#328](https://github.com/trulsjo/grado-factorio-tools/issues/328) ruling 1 | [#339](https://github.com/trulsjo/grado-factorio-tools/issues/339); expanded 2026-11-07 by [PR #368](https://github.com/trulsjo/grado-factorio-tools/pull/368), its commit on `main`, `8b948df`, added by [#342](https://github.com/trulsjo/grado-factorio-tools/issues/342) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | [grado-factorio-modpack#417](https://github.com/trulsjo/grado-factorio-modpack/issues/417) (landed 2026-11-14, its commit on the modpack's `main`, `0facd38`), [realistic-fusion-refreshed#864](https://github.com/trulsjo/realistic-fusion-refreshed/issues/864) (landed 2026-11-16, its commit on rf's `main`, `cf3efd9`), [true-nukes-refreshed#74](https://github.com/trulsjo/true-nukes-refreshed/issues/74) (landed 2026-11-21, its commit on tn's `main`, `d696d89`) |
| `docs/mod-portal.md` | the tools and modpack `CLAUDE.md` | — | — | — | [#328](https://github.com/trulsjo/grado-factorio-tools/issues/328) ruling 2 | [#340](https://github.com/trulsjo/grado-factorio-tools/issues/340); expanded 2026-11-07 by [PR #368](https://github.com/trulsjo/grado-factorio-tools/pull/368), its commit on `main`, `caca784`, added by [#342](https://github.com/trulsjo/grado-factorio-tools/issues/342) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | [grado-factorio-modpack#417](https://github.com/trulsjo/grado-factorio-modpack/issues/417) (landed 2026-11-14, its commit on the modpack's `main`, `0facd38`) |
| `docs/writing-agent-docs.md` | modpack `CLAUDE.md` *Conventions*, rf `docs/agents/state-detail.md`, tools `$PAGE_LIMITS`; the cite-by-symbol rule of the tools, rf and tn `CLAUDE.md` | — | — | — | [#328](https://github.com/trulsjo/grado-factorio-tools/issues/328) rulings 3 and 4 | [#341](https://github.com/trulsjo/grado-factorio-tools/issues/341); expanded 2026-11-07 by [PR #368](https://github.com/trulsjo/grado-factorio-tools/pull/368), its commit on `main`, `4b4d85f`, added by [#342](https://github.com/trulsjo/grado-factorio-tools/issues/342) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | [grado-factorio-modpack#434](https://github.com/trulsjo/grado-factorio-modpack/issues/434) (landed 2026-11-19, its commit on the modpack's `main`, `fa2ec33`), [realistic-fusion-refreshed#864](https://github.com/trulsjo/realistic-fusion-refreshed/issues/864) (landed 2026-11-16, its commit on rf's `main`, `cf3efd9`), [true-nukes-refreshed#74](https://github.com/trulsjo/true-nukes-refreshed/issues/74) (landed 2026-11-21, its commit on tn's `main`, `d696d89`); rf and tn each keep a cite-by-symbol line in `CLAUDE.md`, which links the shared rule |
| the script-help check | tn `scripts/tests/script-help.ps1`; rf `scripts/ship-check.ps1` section 5 | 91; 2,508 (the file) | `78486d2`; `4de346d` | `f1ffd5f`; `7a16156` | [#316](https://github.com/trulsjo/grado-factorio-tools/issues/316) ruling 1 | [#342](https://github.com/trulsjo/grado-factorio-tools/issues/342); expanded 2026-11-07 by [PR #374](https://github.com/trulsjo/grado-factorio-tools/pull/374), its commit on `main`, `c5e6cbb`, added by [#348](https://github.com/trulsjo/grado-factorio-tools/issues/348) | [realistic-fusion-refreshed#865](https://github.com/trulsjo/realistic-fusion-refreshed/issues/865) (not landed, 2026-12-24: its triage of 2026-12-07 kept `ship-check.ps1`'s section 5 until `help-check.ps1` runs on rf's whole tree, and no ticket removes it), [true-nukes-refreshed#75](https://github.com/trulsjo/true-nukes-refreshed/issues/75) (landed 2026-12-09, its commit on tn's `main`, `1e07406`) |
| the strict-list check | tn `scripts/tests/strict-lists.ps1` and `scripts/tests/strict-lists/` | 511 | `78486d2` | `87807c5` | [#316](https://github.com/trulsjo/grado-factorio-tools/issues/316) ruling 2 | [#343](https://github.com/trulsjo/grado-factorio-tools/issues/343); expanded 2026-11-07 by [PR #374](https://github.com/trulsjo/grado-factorio-tools/pull/374), its commit on `main`, `f4a9f38`, added by [#348](https://github.com/trulsjo/grado-factorio-tools/issues/348) | [true-nukes-refreshed#75](https://github.com/trulsjo/true-nukes-refreshed/issues/75); landed 2026-12-09, its commit on tn's `main`, `1e07406` |
| the comment-line check | this repository's `scripts/comment-line-lib.ps1`; modpack `scripts/header-length-check.ps1` | 66; 255 | `7906837`; `38d19a1` | `78d6ae3`; `c77053c` | [#316](https://github.com/trulsjo/grado-factorio-tools/issues/316) ruling 4 | [#344](https://github.com/trulsjo/grado-factorio-tools/issues/344); expanded 2026-11-07 by [PR #374](https://github.com/trulsjo/grado-factorio-tools/pull/374), its commit on `main`, `b15f277`, added by [#348](https://github.com/trulsjo/grado-factorio-tools/issues/348) | [grado-factorio-modpack#416](https://github.com/trulsjo/grado-factorio-modpack/issues/416), in place of grado-factorio-modpack#418 ([#475](https://github.com/trulsjo/grado-factorio-tools/issues/475)); landed 2026-11-14, its commit on the modpack's `main`, `33cb8d5` |
| the grouped-figure rule | rf `scripts/ship-check.ps1` section 12; rf `tools/rewrap.py` | 2,508 (the file); 259 | `4de346d`; `96fb873` | `7a16156`; `d711ed9` | [#319](https://github.com/trulsjo/grado-factorio-tools/issues/319) ruling 3 | [#345](https://github.com/trulsjo/grado-factorio-tools/issues/345); expanded 2026-11-07 by [PR #374](https://github.com/trulsjo/grado-factorio-tools/pull/374), its commit on `main`, `ae033ef`, added by [#348](https://github.com/trulsjo/grado-factorio-tools/issues/348) | [realistic-fusion-refreshed#917](https://github.com/trulsjo/realistic-fusion-refreshed/issues/917), in place of realistic-fusion-refreshed#865, whose triage moved both copies there; not landed, open on 2026-12-24 |
| commits cited are on `origin/main` | rf `scripts/ship-check.ps1` section 17 | 2,508 (the file) | `4de346d` | `7a16156` | [#319](https://github.com/trulsjo/grado-factorio-tools/issues/319) ruling 4 | [#346](https://github.com/trulsjo/grado-factorio-tools/issues/346); expanded 2026-11-07 by [PR #374](https://github.com/trulsjo/grado-factorio-tools/pull/374), its commit on `main`, `1ec850a`, added by [#348](https://github.com/trulsjo/grado-factorio-tools/issues/348) | [realistic-fusion-refreshed#865](https://github.com/trulsjo/realistic-fusion-refreshed/issues/865); landed 2026-12-08, its commit on rf's `main`, `010767c` |
| no line-number citation of our own code | rf `scripts/ship-check.ps1` section 7 | 2,508 (the file) | `4de346d` | `7a16156` | [#319](https://github.com/trulsjo/grado-factorio-tools/issues/319) ruling 5 | [#347](https://github.com/trulsjo/grado-factorio-tools/issues/347); expanded 2026-11-07 by [PR #374](https://github.com/trulsjo/grado-factorio-tools/pull/374), its commit on `main`, `f9632d3`, added by [#348](https://github.com/trulsjo/grado-factorio-tools/issues/348) | [realistic-fusion-refreshed#865](https://github.com/trulsjo/realistic-fusion-refreshed/issues/865); landed 2026-12-08, its commit on rf's `main`, `010767c` |
| `glossary-check.ps1` | modpack `scripts/glossary-check.ps1` | 292 | `bf4b121` | `00eb578` | [#319](https://github.com/trulsjo/grado-factorio-tools/issues/319) ruling 7 | [#348](https://github.com/trulsjo/grado-factorio-tools/issues/348); expanded 2026-11-11 by [PR #420](https://github.com/trulsjo/grado-factorio-tools/pull/420), its commit on `main`, `b199f15`, added by [#355](https://github.com/trulsjo/grado-factorio-tools/issues/355) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | [grado-factorio-modpack#416](https://github.com/trulsjo/grado-factorio-modpack/issues/416), in place of grado-factorio-modpack#418 ([#475](https://github.com/trulsjo/grado-factorio-tools/issues/475)); landed 2026-11-14, its commit on the modpack's `main`, `33cb8d5` |
| `Find-MissingAssets` † | rf `scripts/factorio-lib.ps1` | 1,327 (the file) | `20422ea` | `996d6f6` | [#321](https://github.com/trulsjo/grado-factorio-tools/issues/321) ruling 1 | [#349](https://github.com/trulsjo/grado-factorio-tools/issues/349); expanded 2026-11-11 by [PR #420](https://github.com/trulsjo/grado-factorio-tools/pull/420), its commit on `main`, `2086b96`, added by [#355](https://github.com/trulsjo/grado-factorio-tools/issues/355) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | [realistic-fusion-refreshed#863](https://github.com/trulsjo/realistic-fusion-refreshed/issues/863), in place of realistic-fusion-refreshed#865 (landed 2026-11-16, its commit on rf's `main`, `02de2f6`); tn's `asset-paths.ps1`, [true-nukes-refreshed#75](https://github.com/trulsjo/true-nukes-refreshed/issues/75) (landed 2026-12-09, its commit on tn's `main`, `1e07406`) |
| `dev-launch.ps1` † | rf `scripts/dev-launch.ps1` | 143 | `605b960` | `b3a9b14` | [#321](https://github.com/trulsjo/grado-factorio-tools/issues/321) ruling 3 | [#350](https://github.com/trulsjo/grado-factorio-tools/issues/350); expanded 2026-11-11 by [PR #420](https://github.com/trulsjo/grado-factorio-tools/pull/420), its commit on `main`, `22088e6`, added by [#355](https://github.com/trulsjo/grado-factorio-tools/issues/355) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | [realistic-fusion-refreshed#865](https://github.com/trulsjo/realistic-fusion-refreshed/issues/865); landed 2026-12-08, its commit on rf's `main`, `010767c` |
| `Stop-LaunchedGame` † | rf `scripts/factorio-lib.ps1`; tn `scripts/port-probe.ps1`'s cleanup and `scripts/tests/probe-runner-cleanup.ps1` | 1,327 (the file); 303; 321 | `20422ea`; `b0842be`; `916074c` | `996d6f6`; `206e63d`; `4c1e2f5` | [#321](https://github.com/trulsjo/grado-factorio-tools/issues/321) ruling 4 | [#351](https://github.com/trulsjo/grado-factorio-tools/issues/351); expanded 2026-11-11 by [PR #420](https://github.com/trulsjo/grado-factorio-tools/pull/420), its commit on `main`, `2086b96`, added by [#355](https://github.com/trulsjo/grado-factorio-tools/issues/355) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | [realistic-fusion-refreshed#863](https://github.com/trulsjo/realistic-fusion-refreshed/issues/863), in place of realistic-fusion-refreshed#865 (landed 2026-11-16, its commit on rf's `main`, `02de2f6`); tn's `port-probe.ps1`, [true-nukes-refreshed#73](https://github.com/trulsjo/true-nukes-refreshed/issues/73) (landed 2026-11-21, its commit on tn's `main`, `8549165`); `probe-runner-cleanup.ps1` stays, by Truls's decision at [true-nukes-refreshed#75](https://github.com/trulsjo/true-nukes-refreshed/issues/75)'s triage, which departs from ruling 4: the cases the shared self-test did not take test what stays in tn |
| `refuse-hanging-bash`, ported to PowerShell | rf `tools/refuse-hanging-bash.py` | 429 | `b8b6d89` | `ea6db0f` | [#322](https://github.com/trulsjo/grado-factorio-tools/issues/322) rulings 2 to 5 | [#352](https://github.com/trulsjo/grado-factorio-tools/issues/352); expanded 2026-11-11 by [PR #420](https://github.com/trulsjo/grado-factorio-tools/pull/420), its commit on `main`, `74cd2bd`, added by [#355](https://github.com/trulsjo/grado-factorio-tools/issues/355) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | [realistic-fusion-refreshed#865](https://github.com/trulsjo/realistic-fusion-refreshed/issues/865); landed 2026-12-08, its commit on rf's `main`, `010767c` |
| `ask-before-download.ps1` | modpack `scripts/ask-before-download.ps1` | 202 | `0653339` | `a89fd95` | [#323](https://github.com/trulsjo/grado-factorio-tools/issues/323) ruling 1 | [#353](https://github.com/trulsjo/grado-factorio-tools/issues/353); expanded 2026-11-11 by [PR #420](https://github.com/trulsjo/grado-factorio-tools/pull/420), its commit on `main`, `89a7d28`, added by [#355](https://github.com/trulsjo/grado-factorio-tools/issues/355) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | [grado-factorio-modpack#414](https://github.com/trulsjo/grado-factorio-modpack/issues/414), in place of grado-factorio-modpack#418 ([#475](https://github.com/trulsjo/grado-factorio-tools/issues/475)); landed 2026-11-14, its commit on the modpack's `main`, `8fea9fb` |
| `absolute-words.ps1` | modpack `scripts/absolute-words.ps1` | 188 | `e7a9586` | `84db46c` | [#329](https://github.com/trulsjo/grado-factorio-tools/issues/329) ruling 1 | [#354](https://github.com/trulsjo/grado-factorio-tools/issues/354); expanded 2026-11-11 by [PR #420](https://github.com/trulsjo/grado-factorio-tools/pull/420), its commit on `main`, `5f09624`, added by [#355](https://github.com/trulsjo/grado-factorio-tools/issues/355) ([ruled on #335](https://github.com/trulsjo/grado-factorio-tools/issues/335#issuecomment-6697515371)) | [grado-factorio-modpack#417](https://github.com/trulsjo/grado-factorio-modpack/issues/417), in place of grado-factorio-modpack#418 ([#475](https://github.com/trulsjo/grado-factorio-tools/issues/475)); landed 2026-11-14, its commit on the modpack's `main`, `0facd38` |
| `reword-commit.ps1` | modpack `scripts/reword-commit.ps1` | 219 | `233822d` | `b5a5cc2` | [#329](https://github.com/trulsjo/grado-factorio-tools/issues/329) ruling 2 | [#356](https://github.com/trulsjo/grado-factorio-tools/issues/356); expanded 2026-11-14 by [PR #460](https://github.com/trulsjo/grado-factorio-tools/pull/460), its commit on `main`, `27eec03`, added by [#475](https://github.com/trulsjo/grado-factorio-tools/issues/475) | [grado-factorio-modpack#418](https://github.com/trulsjo/grado-factorio-modpack/issues/418); landed 2026-11-15, its commit on the modpack's `main`, `8ffc096` |

† Runs the game. The harness keeps its Steam fallback for now ([#321](https://github.com/trulsjo/grado-factorio-tools/issues/321) ruling 7): Steam updates on
its own, so a run without `FACTORIO_EXE` set changes version silently. tn pins it in its tracked
settings ([true-nukes-refreshed#69](https://github.com/trulsjo/true-nukes-refreshed/issues/69)); whether rf does is rf's call.

### Ruled to stay, with the reason

Each recorded as ruled, so that a later survey does not propose it again without a new fact.

| What | Where | Ruling | Reason |
|---|---|---|---|
| `docs/agents/triage-labels.md`, `docs/agents/domain.md` | all four | [#324](https://github.com/trulsjo/grado-factorio-tools/issues/324) ruling 1 | the `setup-matt-pocock-skills` template is their source, and re-running setup rewrites a stub into a copy |
| `scripts/port-probe.ps1` | tn | [#321](https://github.com/trulsjo/grado-factorio-tools/issues/321) ruling 5 | rf's rigs are built differently and nobody has asked to share a runner. The record keeps that `--test-scenario`, new in 2.1.24, works for in-game probes |
| `scripts/dump-data.ps1` | rf | [#321](https://github.com/trulsjo/grado-factorio-tools/issues/321) ruling 6 | only if `get-dump.ps1` could not load rf's mods. It can: [realistic-fusion-refreshed#863](https://github.com/trulsjo/realistic-fusion-refreshed/issues/863) measured it on 2026-11-16, the dump byte for byte the same ([`docs/research/get-dump-for-rf.md`](https://github.com/trulsjo/realistic-fusion-refreshed/blob/02de2f6/docs/research/get-dump-for-rf.md)), and deleted the script that day, its commit on rf's `main`, `02de2f6` |
| `scripts/pr-body.ps1` | the modpack | [#329](https://github.com/trulsjo/grado-factorio-tools/issues/329) ruling 3 | where findings are recorded is a parameter of the shared procedure |
| `tools/review-coverage.py`, `tools/review-usage.py` | rf | [#329](https://github.com/trulsjo/grado-factorio-tools/issues/329) ruling 3 | cost records stay local, and they would be the first Python here |
| `scripts/revert-run.ps1` | this repository | [#329](https://github.com/trulsjo/grado-factorio-tools/issues/329) ruling 3 | already here: any repository names it as its test-claims parameter |
| `scripts/mentions.ps1` | the modpack | [#329](https://github.com/trulsjo/grado-factorio-tools/issues/329) ruling 4 | 25 of its 492 lines are the modpack's; calling `breaking-lib.ps1` is the modpack's own refactor |
| `scripts/probe-session.ps1`, and the criterion that a setting took effect names a newly started process | the modpack | [#329](https://github.com/trulsjo/grado-factorio-tools/issues/329) ruling 5, [#330](https://github.com/trulsjo/grado-factorio-tools/issues/330) ruling 1 | until a second repository has a ticket that needs it |
| cited `docs/` paths and scripts, `ship-check.ps1` section 6 | rf | [#319](https://github.com/trulsjo/grado-factorio-tools/issues/319) ruling 6 | the shared link check covers the part every repository has |
| the tracked-tree check, `ship-check.ps1` section 16 | rf | [#330](https://github.com/trulsjo/grado-factorio-tools/issues/330) ruling 2 | one repository's gate. Whether `check.ps1` here can pass over a tree edited mid-run is its own issue, filed when Truls asks |
| self-test halves cited by name; each gate runner; rf's Lua unit tests; each repository's own checks (scripts survey rows 14, 16, 29 and 32) | each | [#330](https://github.com/trulsjo/grado-factorio-tools/issues/330) ruling 1 | one repository's domain or gates |
| `scripts/hook-matcher.ps1` | this repository | [#330](https://github.com/trulsjo/grado-factorio-tools/issues/330) ruling 1 | a single consumer |
| `pre-push` with `-SkipIfPassed`; a second, repository-specific check in `commit-msg`; repository-specific `pre-commit` checks | each | [#330](https://github.com/trulsjo/grado-factorio-tools/issues/330) ruling 1, [#317](https://github.com/trulsjo/grado-factorio-tools/issues/317) ruling 1 | each repository's gates |
| the `enabledPlugins` switch-off | the modpack | [#323](https://github.com/trulsjo/grado-factorio-tools/issues/323) ruling 4 | a choice about the modpack's own sessions |
| `refuse-cd-into-mod-cache.ps1` in this repository and tn | — | [#323](https://github.com/trulsjo/grado-factorio-tools/issues/323) ruling 7 | neither keeps a mod cache |
| work on a `ready-for-agent` ticket, on a branch per ticket | each | [#330](https://github.com/trulsjo/grado-factorio-tools/issues/330) ruling 3 | each repository's branching serves its review timing |
| the glossary overlaps, *Pin move* and *Pin*, *Line* and *Declared line* | this repository, the modpack | [#330](https://github.com/trulsjo/grado-factorio-tools/issues/330) ruling 5 | the modpack's terms are narrower, defined for its own domain |
| the brief templates and review skills, the review grade, and the review steps left local | each | [#332](https://github.com/trulsjo/grado-factorio-tools/issues/332) rulings 1, 7 and 10 | parameters of the shared procedure |
| the `## Agent skills` block; tn's Antigravity wrappers | each; tn | [#324](https://github.com/trulsjo/grado-factorio-tools/issues/324) rulings 3 and 4 | they point at each repository's own pages; only tn runs Antigravity |
| the rule that matters most | each `CLAUDE.md` | [#328](https://github.com/trulsjo/grado-factorio-tools/issues/328) ruling 5 | it loads every turn, and its list of decisions is local |
| the criterion naming the self-test case that fails on revert; the default-branch, commit-email and `CLAUDE.local.md` lines; upstream material and licensing; state, checks, chains, code indexes and shared tooling; rf's nested `scripts/CLAUDE.md`; rf's `render-machine` skill; rf's untracked local tool config; `.mcp.json` | each | [#330](https://github.com/trulsjo/grado-factorio-tools/issues/330) ruling 1 | one repository's domain, or a single consumer |

## What has to be written, not moved

**A `SessionStart` hook that warns when a clone skipped an install step**: `core.hooksPath` not
`.githooks`, or the submodule not initialised. Ruled in *Rulings: the commit-msg hook, its scope
list, and hook hygiene* ([#317](https://github.com/trulsjo/grado-factorio-tools/issues/317),
ruling 6); written here by [#357](https://github.com/trulsjo/grado-factorio-tools/issues/357), and wired by each sibling's hooks ticket.
**Written 2026-11-14** as `scripts/warn-skipped-install.ps1`, by
[PR #460](https://github.com/trulsjo/grado-factorio-tools/pull/460); its commit on `main` is added
by the next lift's pull request, as *A lift's pull request cannot name its own commit on `main`*
above has it.

**Mod portal upload.** It does not exist in any repo. `pack-mods.ps1` is explicit in its own header:

> Build one distributable zip per mod, named the way the mod portal requires. […] It uploads nothing
> and it changes no version — the version is read out of the mod.

The portal has a publish API that needs an API key (distinct from the `player-data.json` token
`fetch-mods.ps1` uses for downloads). Writing it means deciding where the key lives and how a
release is gated — neither decided.

## Risks worth naming before anything moves

- **`realistic-fusion-refreshed` is actively developed and its gates depend on these scripts.**
  Extraction is a refactor of a working repo, not a copy. A move that breaks `ship-check` or
  `load-check` costs more than the duplication it removes.
- ~~**There is no dependency mechanism between the repos yet.**~~ **Settled 2026-09-21: a git
  submodule**, per [ADR 0001](adr/0001-siblings-consume-this-repo-as-a-submodule.md). A vendored
  copy was rejected on two grounds: its drift gate would need a network fetch on every commit to
  know it had drifted, and — the heavier one — a copy left behind in a sibling is the thing this
  repo exists to prevent. Cost was what ruled out the published module, not vendoring.
- **Copying is not extracting.** Two copies that drift are worse than one file in the wrong repo.
  Whatever moves should leave nothing behind.
- **The reference counts above are a proxy.** A low count does not prove a script is generic; it
  proves it does not say the project's name.
