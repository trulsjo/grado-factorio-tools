# Code review — this repository's values

**The procedure is [`docs/code-review-procedure.md`](../code-review-procedure.md), and the shared
rules [`docs/code-review-rules.md`](../code-review-rules.md).** The evidence is in [code-review-evidence.md](code-review-evidence.md).

## How a review is run

- **`/code-review` runs this page, not the plugin's steps**, for the review on the pull request;
  no argument of it changes when or how the review is recorded.
- **When: on the pull request, and inside `/implement` and `/implement-spec`.** There it is
  `/mattpocock-skills:code-review`, no other `/code-review` skill, on work committed first, by its
  own steps but four: each pull request is reviewed alone, from its base to its own head, against
  the tickets it closes; one touching a script gets two agents, Standards and Spec, any other gets
  one for both; an answer has no word limit; and the body is drafted first and handed over. Findings
  the session agrees with are fixed before the first push, under `/implement-spec` before its draft
  is marked ready, the rest listed in the body. Any other skill skips its review step. Before the
  first push the session walks the absolute-words list, and before each it runs whatever its diff or
  message says a script or a command does, prints, refuses or exits with.
- **Second pass: `on request`**, the [panel](review-panel.md), when Truls asks.
- **Trigger page:** this page. **Brief template:** [review-brief.md](review-brief.md).
  **Reviewer's copy:** a clone. **Raw output:** none. **Merge workflow:** `check.yml`
  and `body.yml`.
- **Two lanes.** A bug scan; and a prose lane, which takes in the `/code-review` plugin's
  `CLAUDE.md` and code-comment lanes and alone loads the **further reading**,
  [code-review-prose.md](code-review-prose.md).
- **Check run: the bug scan runs `scripts/check.ps1` unless CI's check passes on the commit the
  review reads.** The session looks before the lane starts, with
  `gh run list --workflow check.yml --commit <full SHA> --json databaseId,headSha,status,conclusion`.
  Either way the bug scan runs each self-test that script's header says the change calls for and CI
  does not run, those that need the game among them.
- **Test claims: `scripts/revert-run.ps1`.** The bug scan reverts each claim of a script on a
  copy, and each condition on a line the diff adds or changes that the claims leave out; a
  revert that fails nothing is a finding.
- **One fresh agent runs both lanes** when the change touches no script; otherwise an agent
  per lane. It touches one when its diff changes a line of code in `scripts/`,
  `.githooks/` or `.github/workflows`; help text and message strings alone do not.
- **The working tree stays on the branch the lanes read until every lane has reported.**
- **The reviewing session scores each finding**, on the plugin's rubric. Where a rule on a
  review page sets a finding's score, the session gives it, which is not re-grading.
- **A check fails when the rules it reads, or the set it must cover, come back empty, and its
  self-test covers that run.** A run that has nothing to check this time may pass, and says it
  read nothing. A lister that does not fail is outside it.

## What is reported

- **Where recorded: one comment on the pull request**, posted once each fix is confirmed or
  recorded as left, with each finding's score and whether it was verified. It and the fix commits
  name each finding as the brief's *Findings* does. A review with no finding says so. Its bug
  scan section names the check it stands on: CI's run, by its id, or a run here. Once posted it
  is not edited; a later turn posts a follow-up. The plugin's comment format is not used.
- **A statement about a sibling repository, a lane's or the session's:** the session opens the
  place itself before the statement goes into the comment; unopened, it is left out and told to
  Truls in the report.
- **The threshold is a score of 80 or more**: such a finding is fixed; the rest are recorded.
- **A change that does other than an acceptance criterion, the *Asked*, or a ruling of Truls's,
  on a ticket it closes asks is a finding scored 80**, in either lane, shown by a read of the
  change or an input that was run, unless the pull request cites Truls's comment allowing it.
- **A pull request that closes a ticket while its own evidence shows the goal that ticket's body
  states as its own, not a parent's it names, unmet is a finding scored 80**, in either lane, even
  with every acceptance criterion met, shown by a read of its body and the ticket.
  Any of three fixes settles it: `Refs #N` in place of `Closes #N`; a follow-up ticket naming
  the closed one, named in the pull request; or the pull request saying why the goal no longer
  holds.
- **A pushed commit is not rewritten, with one exception**: a finding about the tip commit's
  body may be fixed by one amend and one force-push, on the session's own branch, its pull
  request unmerged, before any fix commit. The outcome names the
  commit by subject as amended. A body below the tip is recorded.
