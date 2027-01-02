# The brief for a review's agents

The words a review's session hands each lane, written once so that every lane is briefed alike
(#140). How a review is run is in [code-review.md](code-review.md) and the shared page it
links, and the prose rules in
[code-review-prose.md](code-review-prose.md). **Where a rule here is changed:** one that
`code-review.md` states too is carried here to the lane, and is changed there first, or on the
shared page where it is a shared step; any other is this page's, and is changed here. How a lane
runs a command a rule names, and what of its output it reports, is the brief's
(Truls, 2026-10-26, #232). The session fills the blanks, written `<like this>`, with what is
particular to the change, and sends the rest as it stands. A lane that runs both reviews is sent
both *Reads first* lines.

This page is the brief template
[`docs/code-review-procedure.md`](../code-review-procedure.md) asks this repository to name, and
it holds that page's steps for a lane (#355), and, below the brief, the turn that confirms a fix.

---

You are the `<bug scan | prose lane | both>` of the review of pull request `#<number>`,
`<title>`, at `<full SHA>`, in `C:\src\factorio\grado-factorio-tools`. The change:
`<what it does, and the tickets it closes>`. Not under review:
`<each decision of Truls's that the change records, with where he made it | "nothing">`.

**Reads first.** `CLAUDE.md`, `docs/code-review-rules.md`, `docs/agents/code-review.md`, and the
tickets the change closes, each with
`gh issue view <number> --json title,body,labels,comments --jq '{title, body, labels: [.labels[].name], comments: [.comments[].body]}'`.

- The bug scan: the diff, `git diff origin/main...<full SHA>`, and each file it touches, whole.
  It does not load `docs/agents/code-review-prose.md`.
- The prose lane: `docs/agents/code-review-prose.md`, then the diff, the commit messages
  (`git log origin/main..<full SHA>`) and the pull request body (`gh pr view <number>`). It reads
  whole each agent-facing file the diff changes, a `CLAUDE.md`, a page under `docs/agents/`, a
  page under `docs/` that a stub page links, or a skill file: a sentence the change made false
  and did not touch is in no hunk. It runs the earlier code where a sentence says what the code did
  before, as the shared rules' *Prose* asks, in a clone outside the repository, made as *The
  reverts* below says, and never in the session's checkout (Truls, 2027-01-01, in
  [a comment on PR #695](https://github.com/trulsjo/grado-factorio-tools/pull/695#issuecomment-8281800158)).
  The rulings the change writes in, for the prose page's check of a rule no ruling carries:
  `<each ruling's link, from the tickets and the body | "none">`.

**The check.** `<CI's run <id> passed on this commit: name it and do not run the check again |
CI's run <id> has not finished on this commit: in the Bash tool, run gh run watch <id>
--exit-status > <your scratch folder>/watch.txt 2>&1 and keep the watch's exit code, then report
that code and the run's closing line, grep -E '<id>$|\(<id>\) has already completed' <your scratch
folder>/watch.txt | tail -1, not the whole file; if the watch exited 0, name the run and do not
run the check, and if not, run pwsh -File scripts/check.ps1 and report what it printed | CI
has not passed on this commit: run pwsh -File scripts/check.ps1 and report what it printed>`.
That a lane waits on a CI run not yet finished, and names one that passed, is this page's rule
since the stub of #355.

**The self-tests CI does not run.** `<each, as pwsh -File scripts/<script> -SelfTest, or "none">`.
Run each and report its last line.

**The reverts.** `<each claim the change makes of a script, with the self-test that covers it |
"none: the change touches no script">`. A claim of a library with no self-test of its own names
its caller's. The bug scan reverts each claim, and each condition on a line the diff adds or
changes that the claims leave out: a script the change adds, on every line. It makes one copy
of the commit for each `revert-run.ps1` run it has going at once, up to four, outside the
repository, a clone, since a self-test may ask git for `origin/main` as GitHub has it, and
`revert-run.ps1` refuses a copy another run has left changed:
`git clone -q https://github.com/trulsjo/grado-factorio-tools <empty scratch folder>`, then
`git -C <copy> checkout -q <full SHA>`. It writes the reverts as a list and runs them with
`pwsh -File scripts/revert-run.ps1 -Copy <copy> -List <list>` (#284). Run from a checkout at
that commit with nothing uncommitted, `pwsh -File scripts/revert-run.ps1 -List <list>`, with
`-Copy` left out, makes the clone itself, of the checkout's HEAD, and names it (#467); its
`origin/main` is the checkout's `main`, not GitHub's. The list's shape and what
each result means are in that script's header. For each script whose `param()` block the change
adds, or whose defaults it edits, it also runs
`pwsh -File scripts/revert-run.ps1 -Copy <copy> -Defaults <scripts>`, which writes those
scripts' default reverts itself (#382, #390); what a default revert is, and which defaults it
writes none for, are in that script's header too. For each script the change touches whose
`-SelfTest` runs with no Args and without the game, one script to a run, it runs
`pwsh -File scripts/revert-run.ps1 -Copy <copy> -Conditions <script> -Base <base>`, with `<base>`
the pull request's base, `git -C <copy> merge-base refs/remotes/origin/main <full SHA>` (#402). That
run writes a revert per operand of each `-and` or `-or` chain and per element of each `-in`,
`-notin` or type list on a line the diff adds or changes, each run against the script's own
self-test, and none for a self-test's `-and` verdict (#407), what counts as one being in
`revert-run.ps1`'s header, *THE CONDITION REVERTS*. It names each chain it skips so on a line of its
own, `revert-run: <file>, skipped as a verdict: line <n>, <k> operand(s)`, and the lane reports
those lines with the run's table. **Every other changed condition goes in the lane's list**, beside
the claims: a lone test in an `if`, `elseif` or `while`, as `Get-DefaultRevert`'s
`if ($ast.ParamBlock)`; a `-not`, a comparison, an `-is` or `-isnot`; the shapes the header's *WHAT
IT CANNOT SEE* lists under "Of -Conditions"; and those the run reports as not written. The list
leaves out a self-test's verdicts, skipped or kept, whose reverts pass by construction (#407, #411).
A library with no `-SelfTest`, as `scripts/game-mods.ps1`, has its changed conditions in the list
with its caller's self-test. A script whose self-test needs Args has them in the list with its
`Args`, as `-NoGame` for `trace-definitions.ps1`; one whose self-test needs the game, as the others
in `check.ps1`'s `$NEEDS_GAME`, is not run, and the lane names its changed conditions as not run. A
script with no condition on a changed line fails the run, exit 1, with `-Conditions names
<script>, for which no condition revert could be written on lines changed since <base>, so no
revert was run.`: the lane reports that line, and it is nothing to revert, not a finding. Where
a ticket the change closes has a criterion over all the guards of a script or a function, not
over guards it names, it runs `-Conditions` on that whole script without `-Base`, adds the list
for that script or function as above, and reads the rows within that script or function: a row
outside it is no finding of that run. Each run gives each self-test 600 s unless
`-TimeoutSeconds <s>` is added to the command, and reports one still running then as *timed out*,
which a loop under the revert and a self-test merely slower than the limit both give: a lead to
check, as a crash is, not a verdict (#424). It runs at most four `revert-run.ps1` runs at once,
each on a clone of its own, as `check.ps1` runs at most four self-tests at once, and runs a
*timed out* revert again alone before it reports it: PR #428's bug scan ran eight at once, and
three walk-guard reverts timed out at 120 s (#435); run alone, one of them failed in 106 s (the
review comment on PR #428, finding A). Each revert runs the script's whole self-test: on `main`
at `4534a44`, `-Conditions` writes 133 reverts for `revert-run.ps1`, whose self-test took about
100 s on PR #412's branch, close to 3.7 hours (#402's brief). It reports each run's table. A
revert that fails nothing is a finding, unless it is a default revert the pull request lists
with why it passes, as PR #389 listed `line-cite-check.ps1 -Foreign` (#390), or a condition
revert of a self-test's verdict that the run keeps, a verdict of another shape as that header's
*WHAT IT CANNOT SEE* names, which the lane reports with its line and why it passes by
construction (#490): each an exception to `code-review.md`'s rule. With "none", it reverts
nothing. The session answering a review's findings runs its reverts the same way.

**What reads nothing.** The bug scan applies `code-review.md`'s
[read-nothing rule](code-review.md#how-a-review-is-run) step by step, not to the whole set at
once (#383). It names each step between what a check is given and what it reads: a pathspec, the
files on disk, the exempt ones, an extension, a marker it looks for, a scope parameter. For each,
the run where that step alone leaves nothing must fail, and a self-test case must hold that run; one
that passes, or that no case holds, is a finding. The rule's own exception stands: a run that only
has nothing to check this time, as a commit that stages none of the files, may pass, and says it
read nothing. PR #374's checks passed on nothing five times, each at one such step, and no one
review found them all (#383's table).

**What a thrown message looks like to a case.** The bug scan reads each case the diff adds or
changes that starts a script in a child `pwsh` and reads its merged output (`2>&1`) for text the
script throws, and each case reading a throw the diff adds or changes. The error view wraps a
thrown message at the console's width, so such a case passes or fails by the width and the
length of what the message holds, as a path: each one is a finding. The script writes the
message whole itself, to stderr, and exits, and the case looks for it whole. PR #428's
`dev-launch.ps1` case passed locally and failed CI's run 43290205684 on both runners (#435). An
older case of that shape, in a file the diff touches elsewhere, is no finding of the review.

**A ticket or commit a table cell names is checked against git.** The prose lane reads every row
of each table the diff adds a row to or changes, not only the rows it touches. For each cell that
names a ticket or a commit for something done, such as a lift, a contraction or a deletion, it
checks the name against git in the repository where the thing was done. A lift was done in this
repository, and a contraction or a deletion in the sibling the row names, read in its clone
beside this one under `C:\src\factorio` after `git -C <clone> fetch -q origin`. Below, `<repo>`
is `.` or that clone.

- `git -C <repo> log origin/main --format='%h %s' -E --grep='^(Refs|Closes) #<n>$'` lists the
  commits whose footer names the cell's ticket. The cell's commit is one of them, and the one
  that does what the row says, as editing a page into a stub. A lift or a contraction that adds
  or deletes no path is found this way, and not by the next.
- Where the thing added or deleted a path, `git -C <repo> log --diff-filter=<A | D>
  --format='%h %s' origin/main -- <path>` gives the same commit, `A` for a path added and `D` for
  one deleted. A lift's path is the one it added here, which the row may not name.
- A cell for something not yet done names no commit. Its ticket is read with `gh issue view`,
  to check it is open and still covers that path. In a table of `docs/extraction-plan.md`, a
  cell for something done names its commit.

A cell git does not bear out is a finding, in any table, and so is a commit not on that
repository's `origin/main`. In a table of `docs/extraction-plan.md`, so is a done cell with no
commit: a reviewer can check a done cell against git only through its commit (Truls,
2026-11-16, [#481's ruling](https://github.com/trulsjo/grado-factorio-tools/issues/481#issuecomment-6931598258)).
In another table, a done cell is checked for the ticket and the commit it does name. A cell can
go stale without being edited, which is why the whole table is read. On
2026-11-15 five `docs/extraction-plan.md` rows named trulsjo/grado-factorio-modpack#418 as their
contraction. That ticket was filed to delete all five copies, but four were deleted under
trulsjo/grado-factorio-modpack#414, trulsjo/grado-factorio-modpack#416 and
trulsjo/grado-factorio-modpack#417, and the ticket's triage then scoped it to the fifth.
No cell was changed to match. It was found by chance, while filing a ticket on another row
(#475).

**Read-only.** Edit no file in the repository, commit nothing, push nothing, and post nothing to
GitHub: the session acts on the findings and posts the review.

**The answer is a file.** Write it to `<a scratch folder outside the repository>/<lane>.md` with
the file tool, and end your turn on at most three lines: how many findings, which one matters
most, and the file's path. It has three sections.

**Findings.** Each is named by the review that raised it, `B<n>` for the bug scan and `P<n>` for the
prose lane, numbered from 1 within that review (#506). A lane that runs both reviews names each by
the one that raised it, and a panel reviewer puts its own letter in front, from
[the panel's table](review-panel.md), as `cB1`. The session calls a finding by that name in its
messages, its list of findings to Truls among them, as in the fix commits and the review comment.
For a panel's findings their row's letter stands in those places for now, as
[the panel's page](review-panel.md) says under *Letter*.
Each is reported as:

- **Place:** file and line, or the commit by subject, or the pull request body.
- **Text:** the words or code in question, quoted.
- **Failure:** what goes wrong, for whom, with the run or read that shows it.
- **Right:** what would be right.
- **Score:** a suggested score, 0 to 100, on the plugin's rubric.

Nothing found is said plainly there, as "Nothing found".

**Checked and found right.** A line for each thing read or run that held, with how it was
checked, and each file read whole.

**Not checked.** A line for each thing this brief or a rule asks for that the lane did not
check, with why: the session answers each one.

`<anything particular to this change: a claim to check, a sibling to open, a case to run>`

---

**The confirmation turn** is sent to the lane that raised a finding, continued, once its fix is
committed, or made in the pull request's body. It holds the turn's sentences and no account of how a
finding was fixed, on a first turn and on each later one: to a panel reviewer, the ones
`panel.py turn` fills; to a lane outside the panel, the lines at the end of this page. A
confirmation reads the diff and runs nothing, whoever makes it (Truls, 2026-11-13, #355): the
session's reverts and CI's run on the fix commit cover a fix to a script. A `not fixed` gets another
fix and another turn, or is recorded as left. The review's comment is posted once each fix is
confirmed or recorded as left, and **a turn after that comment posts a follow-up comment**
([Truls, 2026-11-13](https://github.com/trulsjo/grado-factorio-tools/issues/355#issuecomment-6854219710)).

**A commit added after the review that fixes no finding is sent the same way, to each lane that
reviewed the change**
([Truls, 2026-11-13](https://github.com/trulsjo/grado-factorio-tools/issues/355#issuecomment-6852734986),
and for each lane the comment linked above): the turn names it among the commits, with a
sentence on what it does, and the lane reads the diff since the commit it last read. **Where
such a commit changes a line of code in a script, the bug scan runs its reverts on it**
([Truls, the same day](https://github.com/trulsjo/grado-factorio-tools/issues/355#issuecomment-6852998339)):
the bug scan's run text is the brief's *The reverts* paragraph, filled for that commit, and no
other paragraph of the brief goes with it. The prose lane's says to run nothing: of a sentence on
what the code did earlier, it reads the runs the commit's body gives, as the shared rules' *Prose*
says.

**A later edit to the pull request's body that fixes no finding is sent to each of those lanes
too**, where it changes more than which CI run the body cites. The turn names the passage, and the
lane reads it with the runs the body gives for it.

**To a panel reviewer, the turn is sent by the `review-panel` skill's `panel.py turn`**, which
fills the skill's `turn-template.md`, beside its `SKILL.md` (#458). It fills the blanks the
session filled by hand: each SHA from git, the turn number as one past the answer file's last
`Turn` section, and each commit as "a fix" unless an `--other` names it; the session gives
what is not fixed, what is not under review and what to run, by option. Its options are on the
skill's page; the [panel](review-panel.md) names the reviewers. Each case:

- **After a fix to the reviewer's finding:**
  `panel.py turn --pr <n> --agent <agent> --from <the full SHA it last read>`, with
  `--not-fixed "<name>, its <n>: <why>"` and `--not-under-review "<decision, and where>"` where they
  apply. `<name>` has the reviewer's letter, as `cB2`: the item goes to each reviewer of the turn,
  and the letter alone says whose it is. `<n>` is the number its answer gives the finding, as
  [the panel's page](review-panel.md) says under *Letter*. Not written as `codex:<name>`:
  `panel.py` takes digits alone after an agent's name and a colon.
- **A fix made in the pull request's body alone:** the same command, with
  `--fixed-elsewhere "<agent>:<n>: <the passage of the body to read>"`. `<n>` is the number its
  answer gives the finding: `panel.py` takes no name there. The range may then hold no commit.
- **A commit that fixes no finding:** an `--agent` for each panel reviewer of the change, and
  `--other "<sha>: <what it does>"`.
- **The reverts on such a commit:** for a reviewer that ran the bug scan,
  `--run "<the brief's *The reverts* paragraph, filled for that commit>"`. Without `--run`, the
  command sends "Run no check and no revert.", which the prose lane takes.
- **An edit to the body that fixes no finding:** an `--agent` for each panel reviewer of the change,
  and for each `--ask "<agent>:<n>: <the passage of the body to read>, which is new: is each
  sentence right, by the runs the body gives? Number this turn's new findings from <m> on, and a
  later turn's from the number after the highest your answer then holds, an answered question's
  among them"`. `<n>` is the number after the highest its answer holds, an answered question's
  among them, or 1 where it holds none, as `--ask` needs one; a further question to the same
  reviewer in the same turn takes the next number. `<m>`, the same in each of the turn's
  questions, is the number after the last question's. Without that sentence the reviewer can give a
  new finding a question's number (#699). With an `--ask`, the range may hold no commit.

**To a lane outside the panel, the session sends the lines below and fills their blanks** (Truls,
2026-11-14, #458): a first-pass lane the session started, whose answer is in the scratch folder
the brief names, in no Herdr space, so `panel.py turn` refuses it; and a fresh agent, where a
lane cannot be continued, which is sent the brief's *Reads first* paragraph, its diff refilled as
the turn's range in place of the change's, the *Read-only* paragraph, and the lines below. The
lines were taken from the template's sentences, with a blank of this page's where the template has
a placeholder, and call a finding by its name (#506); the template is the panel's copy.

This is turn `<2 for the first turn after the review, and so on>` of the review of pull request
`#<number>`, in `<the repository's path>`, whose answer is `<the answer file's full path>`. The
change was last read at `<the full SHA the lane last read: the reviewed one, on turn 2>`. The
commits since are
`<each, by full SHA: "a fix", or one sentence on what a commit that fixes no finding does | "none">`:
read `git diff <the last-read full SHA>..<the tip's full SHA>` and each commit's message. Not
under review:
`<each decision of Truls's that the commits record, with where he made it | "nothing">`. Fixed
in the pull request's body: `<each finding's name and the passage to read | "none">`. Edited there,
fixing no finding: `<each passage to read | "none">`. Not
fixed, and why: `<each finding's name and the reason, as "B2: it waits on Truls" | "none">`. Read
the diff, and each passage of the body named here, as new: against the answer's findings, and by
each rule a review here reads by.
`<"Run no check and no revert." | "Run no check, and no revert but these:" and the brief's The reverts paragraph, filled for each commit that fixes no finding and changes a script's code>`
Do not review the change again. Still read-only. Add a section **Turn `<the turn's number>`** at the
end of the answer file: a line for each finding the commits or the body's fixes answer, by its name,
`fixed`, `not fixed: <what is left>` or `left unfixed, as said`, and one for each passage edited,
`right` or the finding it gives, then each new finding, named as the answer's are, `B<n>` or `P<n>`
with the letter in front where they have one, and numbered on from that review's last, in the
answer's form. End your turn on at most three lines: how many are fixed, what is left, and the
file's path.
