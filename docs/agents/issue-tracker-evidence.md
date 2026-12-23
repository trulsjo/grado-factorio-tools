# Issue tracker: the evidence behind the rules

The rules are in [issue-tracker.md](issue-tracker.md), which a session reads before it starts a
ticket. This page holds the accounts of past pull requests and tickets that showed them, so that
page can stay short. It need not be read to follow a rule: read it before changing one, or to ask
why it stands. Moved here from the rules page by
[#631](https://github.com/trulsjo/grado-factorio-tools/issues/631), word for word but for words that
leaned on the page or the sentence they left, a commit or a date added where a statement lacked it,
and one repository now named by its ticket. Each account stands under the section its rule has
there, and opens with the rule. A later account is added here, and the rule there.

## Conventions

**A ticket's evidence.** This repository's incidents:

- **A figure.** On 2026-10-09 #87's ticket gave PR #85's first review the merged pull request's line
  counts, 79 added and 27 deleted, where `git diff --shortstat 49b0332~1 ac1108d` gives 73 and 24,
  and the figure reached a page before a review caught it.
- **A statement.** #89 marks one as "by its #195's account and not re-read here". On 2026-10-11 #106
  said, "read from source, not run for this ticket", that with a two-dot range the files `main`
  changed since are listed too. The first run, on PR #107, showed that false for a file the base
  added.
- **A command that printed nothing.** #148 ran `gh issue view <number> --comments` on #145, which
  has no comments, and recorded "printed nothing"; what the command does is on the shared tracker
  page, *Read an issue with `--json`*.

**A ruling that replaces or removes a rule lists each case the old rule covered.** #355's brief
named "Fix confirmation is a fresh review" as what changes, with no list; five cases the old rule
also covered were each put to Truls during PR #437's review and each went in a later commit:
[ruling 1](https://github.com/trulsjo/grado-factorio-tools/issues/355#issuecomment-6852591475),
[ruling 3](https://github.com/trulsjo/grado-factorio-tools/issues/355#issuecomment-6852734986),
[ruling 4](https://github.com/trulsjo/grado-factorio-tools/issues/355#issuecomment-6852998339), and
rulings 5 and 6
([one comment](https://github.com/trulsjo/grado-factorio-tools/issues/355#issuecomment-6854219710)).

**An acceptance criterion names the self-test case that fails.** #221's brief held one half of its
ruling to the self-test and the other, a type with no `stack_size` still refused, to a manual stub
run. On PR #223, on 2026-10-25, the bug scan reverted the `Test-Stackable` condition and `-SelfTest`
still passed (its review comment, bug finding 1, score 75), and a third half was added in a fix
round.

**A criterion over all the guards of a script or a function cites a `-Conditions` run.** A revert
per line, not per operand, missed four guards PR #395 added, which its panel found
(issuecomment-6725858356), by #402's account. A `-Conditions` table alone did not hold
`Get-DefaultRevert`'s `if ($ast.ParamBlock)`, a lone test, on PR #418, whose bug scan wrote 25
reverts by hand beside 36 written.

**Each revert a criterion names is run at triage.** #474's brief asked that dropping the lower check
of a kill's time bound fail its case. The kill comes only after the whole wait, so the case passed
by construction, which a run on 2026-11-17 showed once PR #499 was built; settling it took a second
run, a question that quotes both and
[Truls's ruling](https://github.com/trulsjo/grado-factorio-tools/issues/474#issuecomment-6945959923).

**Read an issue.** All five review lanes of #148's session met the failure of `--comments` on
2026-10-14, by their own accounts, and fell back to `--json`.

## Branches, pull requests and follow-up tickets

**Work starts on a ticket labelled `ready-for-agent`.** On 2026-10-14 `/implement #135` was run on a
ticket with no state label, and a branch was made before Truls stopped it (by #137's account).

**A session does what each acceptance criterion asks, or asks Truls first.** PR #151's brief first
had the bug scan revert in the working tree where #150 asked for a copy, on the reason that a
reverted copy of a library is never loaded. In a copy with `game-mods.ps1` changed,
`resolve-modpack.ps1 -SelfTest` failed 4 of 19 cases (the review comment on PR #151, finding 2,
2026-10-14): the copy's library was loaded.

**The title and the body are checked before the create.** PR #104 was opened with a 76-character
title, by the session's account of 2026-10-11: the check ran in a command joined with `;`, which
does not stop on a failure.

**The `refuse-pr-body.ps1` hook refuses a body the check fails.** PR #252 was opened with a failing
body, its check piped to `tail`, whose 0 let `&&` go on.

**A statement about consumers in general says *consumer*.** PR #283's first body was refused for
five generic statements that said, in place of *consumer*, the word `-CiteSiblings` looks for, by
that session's account (2026-10-28).

**The pr skill is loaded before the body is drafted.** The session of PRs #249 to #252 and #257
drafted without loading it, and their Summaries held no visual (#263).

***Evidence* cites CI's run once it has passed on every job.** PR #283's first body cited the
pre-push run as passing, and CI's run 40596186420 on that commit failed on ubuntu-latest.

**The Blast Radius names each place a sibling uses the script.** The line of
grado-factorio-modpack's `scripts/stage-pack.ps1` at `2cd7936` (read 2026-10-26) the tracker page
shows is the second grep's one hit in that sibling, and realistic-fusion-refreshed at `07bb886` has
none, where *Pin tickets*' grep for `vendor/grado-factorio-tools/scripts` lists 73 lines in the
modpack and 48 in realistic-fusion-refreshed (2026-10-26).

**What the second grep cannot see.** A path built in more than one step is in neither
grado-factorio-modpack at `2cd7936` nor realistic-fusion-refreshed at `07bb886` (2026-10-26): the
one line in each that ends at `vendor/grado-factorio-tools` is its `.gitmodules` path.

**Both greps read the whole sibling, not its gates alone.** PR #223's first body grepped
realistic-fusion-refreshed's gates only, and missed its `docs/agents/shipping.md`, which at
`ff59e79` (read 2026-10-25) runs `locale-check.ps1 -Prefix rf-` by hand before shipping; the
review's prose lane found it (finding 2, score 40).

**`scripts/blast-radius.ps1` runs both.** PR #223, PR #250 and PR #499 each missed hits in a list
written by hand.

**A predicted break in a consumer is measured, not read.** On 2026-11-17
trulsjo/grado-factorio-modpack#435 and PR #499's first body said, read from the code, that a copy of
`pr-body-check.ps1` with no library beside it would fail a self-test at the next pin move, and Truls
ruled on it. The hand recipe, run the same day with grado-factorio-modpack at `3e5a055`
(2026-11-17), showed it false: its `scripts/pr-body.ps1 -SelfTest` passed all 21 cases. The ruling
was withdrawn and the ticket closed as not planned.

**A revert a pull request cites as evidence shows that its copy differs.** Until PR #276, the
tracker page and `review-brief.md` both compared the copy's file with the working tree's,
`git diff --no-index --stat <file> <copy>/<file>`, which on a working tree on another branch showed
that branch's lines and hid the revert (PR #276's review, bug finding 1, 2026-10-27). On 2026-10-20,
fixing PR #178's review findings, a `perl` revert of the changed-tree guard matched nothing, and the
copy's self-test passed 5 of 5 on an unchanged file, which reads as "this fix is not tested". An
empty diff showed it; with the pattern fixed, the revert failed case 3, by that session's account.

## Pin tickets

**The measurement is made in a copy of the consumer at GitHub's `main`.** On 2026-10-23 the
modpack's checkout was on another session's branch, at `af11685`, whose staging changed a run
between two reads (#195, from grado-factorio-modpack#353).

**`scripts/pin-measure.ps1` makes the measurement.** Each sibling hand-wrote this from the prose
that stood on the tracker page, and got it wrong first: on grado-factorio-modpack's PR #387
(`9cfad9a` on its `main`, 2026-10-26) the first run had three bugs and was discarded.

**The forms file lists the `-SelfTest` of each script the range changes.** The measurement made by
hand ran each copy's `-SelfTest`, and PR #251's rewrite dropped that step without saying so (its
review, prose finding 6, 2026-10-26).

**A form added on the pin ticket's branch is measured with an absolute `-Forms`.** On 2026-11-14
grado-factorio-modpack#413's run did not see the `follow-pin-selftest` form its branch added at
`1454b20` (on `main` as `6f0e3bd`) (#464).

**A branch measurement, `pin-measure.ps1 -Ref`.** `-Ref` replaces the setup two sibling pull
requests built by hand, a bare clone at a path ending `github.com\trulsjo\<repository>.git` with the
branch as its `main`: realistic-fusion-refreshed PR #868 (`a41fd3e`, 2026-11-14) and
true-nukes-refreshed PR #78 (`08795c3`, 2026-11-15). The setup is by #476's account; each commit and
its date were read from that repository's `main` on 2026-12-23.

**Each breaking commit of the move is named.** The tracker page held a shell command of its own for
the list until #255, whose triage grill (Truls, 2026-10-26) reversed #244's asking for it there, so
that the rule has one home.

**Each breaking commit of the move is named, with what it changes.** On grado-factorio-modpack's PR
#387 (2026-10-26), moving the pin from `8189e45` to `2c13393`, the range's one breaking commit,
`67c7e60`, made `-With space-age` enable `quality` too. No gate runs the harness, so the
measurement, the pre-PR review and the first body all missed it; the plugin pass found it (PR #387's
comment `issuecomment-6413089659`, finding 2, read 2026-10-26).

## Wayfinding operations

**The POST is run with the Bash tool.** trulsjo/grado-factorio-modpack#233's run on a branch with
the rule was not made, by Truls's decision (#135's first comment), and
trulsjo/grado-factorio-modpack#267 left the rule unmeasured because the refusal of the write on
2026-10-12 was one event, so a run on a commit without the rule might be allowed as well, and a run
with the rule would then show nothing (both read 2026-10-14). One tool keeps one unmeasured rule
set, and a `PowerShell(...)` pair would need an edit to the settings file, which the auto-mode check
refused in a session of
trulsjo/grado-factorio-modpack#269's repository on 2026-10-13 until Truls allowed it in that
session: ruled on trulsjo/grado-factorio-modpack#269, which gives the date, and the refusal is
recorded in trulsjo/grado-factorio-modpack#266's body, *Seen and said* (both read 2026-10-14).
