# Code review — the evidence behind the rules

The rules are in [code-review.md](code-review.md), which is what a review loads and since
2026-11-13 a stub page of [`docs/code-review-procedure.md`](../code-review-procedure.md), and since
2026-10-12 the prose rules are in [code-review-prose.md](code-review-prose.md), which its prose
lane loads. This page holds what was measured and what was found, so those pages can stay short
and nothing measured is lost.
Moved here from the rules page on 2026-10-06
([#65](https://github.com/trulsjo/grado-factorio-tools/issues/65)). The tables are as they stood
there. The prose around them was edited to stand without the rules it sat beside, and the first
section is new.

## How a review is run

Decided 2026-10-06, settling
[#62](https://github.com/trulsjo/grado-factorio-tools/issues/62). The figures are that ticket's,
from a retro of the ten sessions of 2026-10-01 to 2026-10-06, and were not measured again when
this page was written.

- Each session ran the review twice, once inside `/implement` and once on the pull request.
- A review ran 8 to 14 subagents and 8 to 27 million cache-read tokens, for diffs of 16 to 115
  added lines.
- Across eight pull request reviews, two comments were posted.
- The history lane and the earlier-pull-request-comments lane came back empty in nearly every
  review.

**What was dropped, so the choice can be revisited.** The plugin runs five review lanes: `CLAUDE.md`
compliance, a bug scan, the git history of the touched code, comments on earlier pull requests
that touched the same files, and compliance with comments in the code. It then scores each finding
with an agent of its own. This repository keeps the bug scan, folds the `CLAUDE.md` and
code-comment lanes into one prose lane, drops the history and earlier-comments lanes, and has the
reviewing session score. If a defect is ever found that only one of the dropped lanes would have
caught, that is the evidence for bringing it back.

**The review inside `/implement` came back, as a different skill.** Changed 2026-12-11, settling
[#585](https://github.com/trulsjo/grado-factorio-tools/issues/585), after `/implement #582` ended
with no review under `code-review.md`'s rule since #62, "Skip the review step inside `/implement`
or any skill". Truls asked that the review step inside `/implement` run again, as
`/mattpocock-skills:code-review` and no other `/code-review` skill. Truls ruled the rest at #585's
triage: the skill follows its own steps, not that page's; the session fixes the findings it
agrees with before the first push and lists the rest in the pull request's body; the fixed point
is `main`, so the skill does not stop to ask for one; `/implement-spec` takes the same rule; and
the review on the pull request stays. The reason it stays: the skill, read on 2026-12-11 at
version 1.3.2 of the `mattpocock-skills` plugin, sends two sub-agents, one reading the diff
against the repository's written standards and a list of code smells and one against the ticket.
It has no bug scan, though its ticket reader reports a requirement that looks implemented wrongly,
and runs no `check.ps1`, no reverts, no prose lane and no scoring, so it cannot stand in for that
review. Its two sub-agents are fewer than the 8 to 14 of #62's figures;
its cost was not measured.

**That review reads one pull request at a time, with no word limit and the drafted body.** Changed
2026-12-22, settling [#629](https://github.com/trulsjo/grado-factorio-tools/issues/629), by Truls's
rulings at its triage, which replace #585's in part: the fixed point is `main` only for a pull
request based on it, and the skill's own steps no longer set the number of agents, the length of an
answer or what the agents are handed. The rest of #585's rulings stand, `/implement-spec`'s among
them. The diff ends at the pull request's own head, as the skill reads up to `HEAD`, which from the
tip of a stack is all of it (panel finding A on PR #634, 2026-12-23). On 2026-12-22 the session
building PRs #617 to #624 ran the review once over all eight tickets: one Standards agent and one
Spec agent, each given the stack's whole diff and told to answer in under 500 words, before any body
was written; the skill says under 400. The panel's first turn on the eight then raised 47 findings,
of 60 over all its turns (counted from the eight combined comments). Those 47 are not all that
review's misses: the panel is three reviewers who read more, and 11 of the 60 are about the bodies,
which it could not have seen. By the new rule that stack takes 13 agents, two for each of the five
pull requests that touch a script and one for each of the other three; what they would have found
was not measured.

The room on the rules page came from four passages that gave a reason or an example, or said what
the title says, and bound nobody, each as it stood:

- of the page itself, "This page gives this repository's values and its own steps."
- of the arguments of `/code-review`, none of which changes how the review is recorded, "`--comment`
  among them".
- of the working tree that stays on the branch the lanes read, "a check run across a switch reads
  two branches' files."
- of a run that has nothing to check this time, "as a commit that stages no Markdown".

The rest came from fewer words, with the meaning kept: "The session looks before the lane starts" to
"Look first"; "in the pull request's body" to "in the body"; and the two sentences on the prose
lane, made one.

The rule against a header listing what the code lists was added 2026-10-06, settling
[#61](https://github.com/trulsjo/grado-factorio-tools/issues/61): most findings across the reviews
of #31 to #56 were such a list gone stale, and #48 and #52 were tickets for exactly that.

**A fix commit is run, not only read.** Changed 2026-10-09, settling
[#84](https://github.com/trulsjo/grado-factorio-tools/issues/84): the rule had been that the
session reads its own fix commit before pushing it. In one session two commits, the commit on
PR #78 that answered its review and the first commit of PR #81, each carried a sentence about
behaviour that was not written from a run, and reading the commit caught neither. The ticket
calls both fix commits; the history shows PR #81's was its first.

| pull request | date | what the commit said | what a run showed |
|---|---|---|---|
| [PR #78](https://github.com/trulsjo/grado-factorio-tools/pull/78) | 2026-10-08 | in the Markdown check's header, that from a directory below the root "files are missed and links misread" | no file is missed in any mode: two modes misreport links and the third throws. A second review found it, and a further commit corrected it |
| [PR #81](https://github.com/trulsjo/grado-factorio-tools/pull/81) | 2026-10-08 | in its first commit and on the tracker page, that a failed command was "writing the bodies" of three tickets | it was a parse error and wrote nothing. The prose review found it |

**Widened the same day, 2026-10-09**, settling
[#86](https://github.com/trulsjo/grado-factorio-tools/issues/86). As #84 wrote it, the rule bound
a fix commit and what it says of a script, and the second row above was outside both limits: a
pull request's first commit, about a shell command. The rule now binds any commit the session
pushes, and a command as well as a script, so both rows are inside it. It does not say "to a pull
request", as the ticket did: PR #81's first commit was made about five minutes before that pull
request was opened.

The room came from three sentences the rules page carried beside its rules, each a figure the
list at the head of this section already held: that each session had run the review twice, that
up to 14 subagents a review had posted two comments across eight pull requests, and that the two
dropped lanes came back empty in nearly every review. Nothing had to move here.

**Changed 2026-11-13** (#355, by #332's ruling 5): the lane that raised a finding confirms its
fix, and the rule of the next paragraph left the rules page; *The rules page became a stub page*,
below, has the change. The paragraph stands as it was written.

**A second review of review fixes is run by one agent.** Ruled by Truls on 2026-10-09, settling
[#87](https://github.com/trulsjo/grado-factorio-tools/issues/87): when each commit since the last
review answers one of its findings, whatever the size, one fresh agent runs both lanes. On
[PR #85](https://github.com/trulsjo/grado-factorio-tools/pull/85) the second review cost about as
much as the first and found nothing above 25 in the commit it read. The token counts and
durations are that ticket's, as the session's harness reported them for each lane on 2026-10-09,
and were not measured again when this was written. The ticket gave the first review 79 lines
added and 27 deleted, which is the pull request as merged, fix commit included; the row below
has what was on the branch when that review ran.

| review | what it read | bug scan | prose lane |
|---|---|---|---|
| first | the three commits then on the branch: 8 files, 73 lines added and 24 deleted | 80,284 tokens, 352 s | 106,510 tokens, 463 s |
| second | the fix commit, 4 files, 18 lines added and 15 deleted, and the pull request body | 59,769 tokens, 811 s | 80,555 tokens, 920 s |

The second review's four findings scored 50, 25, 25 and 25, and the 50 was a sentence in the pull
request body, "ran once", that the second review itself made false. One agent is kept, and not
none, because of PR #78's row in the table before this one: there a second review, of the fix
commit only, found a real defect. ~~Not ruled: whether a review's agent runs
`scripts/check.ps1` again when CI has passed on the same commit.~~ **Settled 2026-10-12** (#119):
it does not, as the next paragraph says. Both lanes of that second review did.

**The bug scan does not run the check again when CI has passed on the commit.** Asked for by
Truls on 2026-10-12, settling
[#119](https://github.com/trulsjo/grado-factorio-tools/issues/119). On
[PR #114](https://github.com/trulsjo/grado-factorio-tools/pull/114) that day CI had passed on
the reviewed commit before either lane reported, and the bug scan ran the check again.

| | Time | Tokens |
|---|---|---|
| CI's `check` job on the reviewed commit | 50 s | |
| Bug scan agent | 956 s | 103,224 |
| Prose lane agent | 579 s | 128,209 |

The table is that ticket's. The agents' figures are what the harness reported to the session,
956,075 ms and 579,082 ms, with no command behind them. CI's 50 seconds is run 38214800677,
whose one job ran from 06:53:44Z to 06:54:34Z
(`gh run view 38214800677 --json jobs`, run again 2026-10-12). By the ticket's account of the
review comment there, none of the bug scan's five findings came from `scripts/check.ps1`, which
passed: they came from inputs of its own and from mutants of the two scripts, which CI does not
run. So the rule takes from the lane only what CI has already done on that commit. It still
runs the check where CI's run failed, ~~or has not finished~~ and waits on one that has not
finished (2026-10-25, below), and it still runs each self-test the
change calls for that CI does not, the ones that need the game among them. The rule had been
half of the sentence on the two lanes and is a bullet of its own on the rules page, which the
split of #116 made room for. How the session knows, run 2026-10-12 for `main`'s tip:

    gh run list --workflow check.yml --commit $(git rev-parse main) --json databaseId,headSha,status,conclusion

It printed one run, 38217674510, `completed` and `success`, with a `headSha` beginning
`e4e255f`. Given the short SHA, `--commit e4e255f`, the same command printed `[]`, so the rule
asks for the full one. With the rule the rules page is 2,556 bytes of its 3,000.

**A run in progress is waited on, not run again** (Truls, 2026-10-25, settling
[#230](https://github.com/trulsjo/grado-factorio-tools/issues/230)). PR #228's bug scan was briefed
while CI's run 40198350111 was `in_progress`, and so ran the check itself; CI finished in 78
seconds, by that ticket's figures. The lane now runs `gh run watch <id> --exit-status`, which waits,
and by `gh run watch --help` exits non-zero if the run fails. With gh 2.103.1 on 2026-10-25, on runs
already finished, `gh run watch 40198350111 --exit-status` printed `Run check (40198350111) has
already completed with 'success'` and exited 0, and `gh run watch 40176673959 --exit-status` printed
the same with `'failure'` and exited 1. What it printed on a run in progress, 40239476582, which
passed, is in PR #231's body; a run that fails while watched was not seen. The watch writes to
a file in the lane's scratch folder, and the lane reports its exit code and the run's closing
line (Truls, 2026-10-26, settling [#232](https://github.com/trulsjo/grado-factorio-tools/issues/232)):
the watch redraws every 3 seconds, the `-i` default by `gh run watch --help`, and
`gh run watch 40239476582 --exit-status > watch.txt 2>&1`, from 22:17:25Z to 22:18:58Z on
2026-10-25 by #232's account, wrote 557 lines and 21,417 bytes by `wc -l` and `wc -c`, all of which
a lane would have taken into its context. The closing line is not the file's last: on PR #236's
run, 40247854855, on 2026-10-26, `grep -n '40247854855$' watch.txt` put
`✓ 232-watch-to-file check trulsjo/grado-factorio-tools#236 · 40247854855` at line 343, and
`wc -l` counted 373, with the jobs and the annotations after it; so the brief names a `grep`. Its
pattern takes the one line gh prints for a run that finished before the watch, `Run check (<id>)
has already completed with 'success'`, too.

**A departure from an acceptance criterion is a finding scored 80** (Truls, 2026-10-26, settling
[#239](https://github.com/trulsjo/grado-factorio-tools/issues/239)). #232's brief asked a lane to
report "the file's last lines", and PR #236 had it grep for the closing line instead, without
asking Truls first, as `issue-tracker.md` requires. The review of `3ea6d2f` posted 8 findings, the
highest 75, and none of them named the departure. Its finding 5 found the body's "last lines"
and had it fixed to match the diff, not raised as a departure. A side agent raised it after the
comment was posted, and Truls ruled on #232 that day. The lanes read the closed tickets, but no rule
asked them to hold the change to the criteria. The rule sets the score, not the rubric, so that a
departure always stops for Truls's answer. `code-review.md` did not say so, and PR #241's own
review scored the gap 40 and recorded it; since
[#243](https://github.com/trulsjo/grado-factorio-tools/issues/243) it says that a score a rule
sets is the score the session gives, and that this is not re-scoring.

**A closed ticket's stated goal is held, not only its criteria** (Truls, 2026-12-04, settling
[#552](https://github.com/trulsjo/grado-factorio-tools/issues/552)). PR #549's body carried
`Closes #539`, a ticket whose body asks that "a push takes under a minute on a machine that is not
busy", while the pull request's Evidence said "the minute is not reached on this one". #539's body
left its criteria to a ruling comment and the brief, and the brief's one criterion on the minute
said "The minute is the goal of this ticket together with #540 to #545, so this one is not held to
it alone" (issuecomment-7394287600), so no criterion was unmet, and no reviewer raised the closing
line in the review's four turns (the combined review comment, issuecomment-7411173668, findings A
to T). A side session raised it, by #552's account; the body's line became `Refs #539` before the
merge, and #550 and #551 were filed under #539, which stays open.

**A change that touches no script is reviewed by one agent.** Ruled by Truls on 2026-10-11,
settling [#109](https://github.com/trulsjo/grado-factorio-tools/issues/109): such a change gets
one agent running both lanes, on a first review too. Until then a first review had an agent for
each lane whatever the change. Two pull requests of 2026-10-11 show the cost. The token counts
and durations are that ticket's, as the session's harness reported them for each agent, with no
command behind them; the files are `gh pr view <n> --json files`, run 2026-10-12.

| pull request | files changed | bug scan | prose lane |
|---|---|---|---|
| [PR #105](https://github.com/trulsjo/grado-factorio-tools/pull/105) | `README.md` and `docs/extraction-plan.md` | 56,263 tokens, 713 s | 72,571 tokens, 703 s |
| [PR #107](https://github.com/trulsjo/grado-factorio-tools/pull/107) | `README.md` and `scripts/markdown-check.ps1` | 57,438 tokens, 611 s | 64,834 tokens, 382 s |

PR #105's review comment gives its bug scan as "No finding", and what that scan ran,
`scripts/check.ps1`, the pre-push hook and CI run too. What touching a script means was ruled
the same day, on the ticket: the diff changes a line of code in `scripts/`, `.githooks/` or
`.github/workflows`, and help text and message strings alone do not. So the rule reads what
changed and not only the paths. PR #107 is the case it was decided by: it changed comment-based
help and one message string inside a script, and by the rule touches none. ~~With the rule of #87
above there is one sentence on the rules page for both, joined by "or": one agent when no script
is touched, one agent when each commit since the last review answers a finding of it, and an
agent for each lane otherwise. No case falls outside the three.~~ **Changed 2026-11-13** (#355):
#87's half left the page, so the sentence has two cases, one agent when no script is touched and
an agent for each lane otherwise.

**The body of the tip commit may be amended.** Ruled by Truls on 2026-10-11, settling
[#108](https://github.com/trulsjo/grado-factorio-tools/issues/108). The review runs on the pull
request, after the push, and nothing allowed a pushed commit to be rewritten, so a body the
review found wrong stayed wrong on `main`. Read from the review comments on 2026-10-12:

| pull request | finding | what the commit body said | outcome as posted |
|---|---|---|---|
| [PR #104](https://github.com/trulsjo/grado-factorio-tools/pull/104) | P7 | that all three scripts use the five functions that moved | "recorded, not rewritten" |
| [PR #105](https://github.com/trulsjo/grado-factorio-tools/pull/105) | P5 | "half the rule is that repository's own reasoning", an overstatement | "Recorded. The plan and the body have it right; the commit is pushed and not rewritten." |
| [PR #105](https://github.com/trulsjo/grado-factorio-tools/pull/105) | P7 | what the README had wrong, and not what it says now | "Recorded, as P5." |

The allowance is one amend and one force-push, on the session's own branch, while its pull
request is unmerged. A second ruling the same day, on the ticket, keeps it to the tip: a body
below the tip is still only recorded, which is what PR #104's finding was, on the first of five
commits. The review comment is posted once and a rebase-merge rewrites every SHA, so the outcome
names the amended commit by its subject. A body below the tip that scores 80 or more meets two
rules, that it must be fixed and that it is recorded. The ruling is the later and the narrower,
and the rules page has no room to say which wins; that is not ruled.

**A statement about a sibling repository is opened before it is posted.** Settling
[#111](https://github.com/trulsjo/grado-factorio-tools/issues/111). The review comment on
[PR #107](https://github.com/trulsjo/grado-factorio-tools/pull/107) (2026-10-11) carries a note
from outside the findings: that `grado-factorio-modpack`'s `docs/agents/code-review-why.md`
"still shows this check with a two-dot range in a quoted block, by the prose agent's reading of
that repository's `origin/main`". By #111's account the session had not opened the page. Read
on 2026-10-12 with
`git show 329ab3d:docs/agents/code-review-why.md` in the modpack's checkout: the line is one of
two quotations under "the two ranges that had two dots until 2026-10-09, when #204 gave the
Markdown check's and the glossary check's three", and the modpack's #204 says of that page "It
is a trail and is left as it is." So the note was a false alarm, and a comment is not edited once
posted. The rule this replaced on the rules page bound the prose under review: "A measurement
of a sibling repository is a measurement: that checkout moves, so an undated one is a finding."
The new one names the diff beside the lane and the session, so that is still inside it.

**What made room on the rules page, 2026-10-12.** It stood at 2,948 bytes of its 3,000 and the
three rules above did not fit; it is 2,998 with them:

    tr -d '\r' < docs/agents/code-review.md | wc -c

Most of the room came from words that gave a reason and bound nobody, each quoted here as it
stood so that none is lost. The rest came from saying the same in fewer words, which the last
item lists:

- of the plugin, "which is not this repository's to edit": the last section of this page says so.
- "Its history and earlier-pull-request-comments lanes are dropped" and "with no scoring
  agents": the first section of this page says what was dropped. The rules page still says two
  lanes and that the session scores.
- of re-scoring, "an inflated score destroys the only signal the score carries".
- "A wrong sentence here has no gate to fail, and most defects found here were prose that was
  wrong about a correct artefact. These bind the reviewer, not only the author."
- of a quantifier, "never by agreeing with the tone".
- of a superseded figure, "A correction that misses one place makes the survivor read as
  deliberate."
- of the reference count, "which undercounts".
- of a header that lists what the code lists, "Each went stale when the code changed;
  `-SelfTest` prints the cases."
- shortened, with the meaning kept: "Conventions on top of" to "On top of"; "What was measured,
  and the past findings behind each rule, are in" to "The evidence is in"; "any other skill" to
  "any skill"; "open the pull request, then review it" to "open the pull request first".

**The prose rules moved to a page of their own on 2026-10-12**, asked for by Truls and settling
[#116](https://github.com/trulsjo/grado-factorio-tools/issues/116). The rules page ~~is held
under 3,000 bytes~~ was held under 3,000 bytes then (the limit's series is below), and room had
been made on it three times: for #86, where "The room came from three
sentences"; for #97, where "The room came from one sentence"; and for the three rules of #108,
#109 and #111, in the paragraph above this one. Each time a rule was ready and the page could
not take it until something else left. The section that moved is "Review the prose, not only
the code", 1,066 bytes of the 2,998 the page stood at:

    git show e4e255f:docs/agents/code-review.md | awk '/^## Review the prose/{f=1} f' | wc -c

It is now [code-review-prose.md](code-review-prose.md), which the prose lane loads and the bug
scan does not. Two rules were reworded. A superseded figure was looked for in "these two
pages", which meant the rules page and this one, and the rule now names those two and the new
page. And the rule on the two lanes had the prose lane "applying the rules below"; it now
links the new page and says which lane loads it. `scripts/check.ps1` holds each page to a
limit of its own, ~~3,000 bytes for the rules page as before~~ for the rules page 3,000 bytes
then, as before, and 2,000 for the prose page. As the split left them the rules page was 2,021
bytes and the prose page 1,366, each from `tr -d '\r' < <page> | wc -c`.

**The rules page's limit since, in `scripts/check.ps1`'s `$PAGE_LIMITS`** (#451): 3,000 from
`90d1777` (2026-10-06), 3,300 from `ee6bf00` (2026-10-23), 3,400 from `9fcfcaf` and 3,683 from
`e0044ea` (both 2026-10-26), 3,779 from `5f671d9` (2026-10-27), 4,200 from `bfbadfd`
(2026-11-13, PR #450), 4,700 from PR #554 (2026-12-05, Truls's ruling on #552) and 5,100 from
PR #586 (2026-12-11, Truls's ruling in #585's implementing session). The commits are
those `git log --format='%h %ad' --date=short -G"code-review.md' = [0-9]+" -- scripts/check.ps1`
lists where the figure in `git show <commit>:scripts/check.ps1` changed; the other three it lists
changed another entry on that line.

**The rules page became a stub page on 2026-11-13**, for
[#355](https://github.com/trulsjo/grado-factorio-tools/issues/355): the steps the repositories
share are on [`docs/code-review-procedure.md`](../code-review-procedure.md), and
[code-review.md](code-review.md) gives this repository's value for each of that page's
parameters, each under the parameter's name, and keeps this repository's own steps. Truls ruled
the second pass `on request` at that ticket's triage
([its brief](https://github.com/trulsjo/grado-factorio-tools/issues/355#issuecomment-6851050659)):
the survey's `none` was read before the review panel was defined here. The stub opens with no
warning about `/setup-matt-pocock-skills`, since that skill does not write the page
([read 2026-11-13](https://github.com/trulsjo/grado-factorio-tools/issues/355#issuecomment-6851088596)).

Two of this repository's steps changed with it, by
[#332](https://github.com/trulsjo/grado-factorio-tools/issues/332)'s rulings 5 and 6:

- **A fix is confirmed by the lane that raised the finding, from the fix diff.** The rule had
  been a fresh review, "Asked to review again, review only the commits since", and one fresh
  agent ran both lanes "when each commit since the last review answers one of its findings".
  Both left the page, and [review-brief.md](review-brief.md) gained the confirmation turn.
- **A lane's report is a file outside the repository.** It had been the lane's reply.

Truls ruled six more things in the session that built it, on 2026-11-13
([his rulings](https://github.com/trulsjo/grado-factorio-tools/issues/355#issuecomment-6852591475)):

- **A confirmation of a fix reads the fix diff and runs no check and no revert**, whether the
  lane that raised the finding makes it or a fresh agent. #332's ruling 5 says who confirms, not
  what the confirmer runs.
- **The absolute-words list is walked before the first push here**, where the shared page says
  before the reviewer is started: the review runs after the push, and a pushed commit message
  below the tip is not rewritten.
- **A commit added after the review, fix or not, goes to the lane that reviewed the change, as
  a turn**, by
  [a third ruling](https://github.com/trulsjo/grado-factorio-tools/issues/355#issuecomment-6852734986)
  of the same day: with "review only the commits since" gone, a commit that fixes no finding
  had no rule, where the shared page has every commit reviewed before the merge.
- **A commit added after the review that fixes no finding and changes a line of code in a
  script gets the bug scan's reverts**, by
  [a fourth](https://github.com/trulsjo/grado-factorio-tools/issues/355#issuecomment-6852998339):
  the first ruling covered a fix, and new script code would have been read and not tested.
- **A turn after the review's comment posts a follow-up comment, and the comment is posted once
  each fix is confirmed or recorded as left**, by
  [a fifth](https://github.com/trulsjo/grado-factorio-tools/issues/355#issuecomment-6854219710),
  from the panel's review of PR #437, which had itself posted a second comment for its turn 5.
- **A later commit goes to each lane that reviewed the change, and the reverts are the bug
  scan's**, by a sixth, in the same comment: the third said "the lane", and a change that
  touches a script has two.

The stub is 3,775 bytes of its ~~3,779~~ ~~4,200~~ ~~4,700~~ 5,100, from
`wc -c docs/agents/code-review.md`, where the page stood at 3,751. Under the limit of 3,779 the
room for the values came from these, each quoted as it stood:

- "On top of the `/code-review` plugin", which the page no longer says: it names the plugin
  where the prose lane takes in two of its lanes.
- "Once per change", which left with the fresh review of the commits since: a change has one
  review, and each fix a confirmation turn.
- "open the pull request first", which "on the pull request" says.
- shortened, with the meaning kept: "anything else gets an agent per lane" to "otherwise an
  agent per lane"; "such as a commit" to "as a commit"; "says so there" to "says so";
  "scores each finding itself" to "scores each finding"; "is outside this" to "is outside it";
  "that only has nothing to check" to "that has nothing to check".
- of a run not yet finished, "It waits on a run not yet finished with
  `gh run watch <id> --exit-status`, and names a run that passed instead of running the check":
  the brief's *The check* holds the command and the three cases.
- of the reverts, "as the brief says" and "of either kind".
- "The session hands each lane [review-brief.md](review-brief.md), filled in with the change's
  particulars": the brief template's value, and the shared page's step 2.
- of the threshold, "by [`docs/code-review-rules.md`](../code-review-rules.md)", which the
  page's opening links.
- of the comment, "Each review posts one comment on the pull request once its findings are
  acted on" became the *Where recorded* value, posted once each fix is confirmed, and "every
  finding" and "and its outcome" left it, which the shared page's step 9 says.

**The limit was raised to 4,200 on 2026-11-13**
([#449](https://github.com/trulsjo/grado-factorio-tools/issues/449), the figure Truls's, which
is `CLAUDE.md`'s too). Five of PR #437's eight commits changed the stub, each leaving it within
18 bytes of 3,779, and the review's finding 21 was left for want of room; #449 has the sizes.

**What the stub and the prose page gained after, 2026-11-13.** For
[#448](https://github.com/trulsjo/grado-factorio-tools/issues/448), the stub's *Where recorded*
says a turn after the review's comment posts a follow-up comment, the first half of finding 21,
which the brief alone had said; the brief's opening, the second half, no longer counts or lists
its rules. For [#447](https://github.com/trulsjo/grado-factorio-tools/issues/447), the prose
page gained the check of a rule no cited ruling carries, at 1,919 bytes of its 2,000. The room
came from its opening, "How a review is run and what it reports are in
[code-review.md](code-review.md)", now that the lane loads it after that page; from
"`pr-body-check.ps1 -CiteSiblings` holds a pull request body to this, not a commit or a page", which
says what a script checks and binds no lane, as that script's header does; and from "The session
opens the place itself before the statement goes into the comment; unopened, it is left out and told
to Truls in the report", a step of the session's, not the lane's, moved to the stub's *What is
reported* with its subject, "A statement about a sibling repository", named there as a lane's or
the session's. PR #452's first form named it as a lane's alone, and called the move unchanged,
which narrowed it: the session's own statements go into the comment too (its review, finding 5).
The prose page's incident, PR #437's two rules no ruling carried, is in #447's
body: "runs no check and no revert" for a confirmer, which ruling 1 above later carried, and one set
of lines for a fix's turn and a later commit's, which the fourth did. The stub is then ~~4,006~~
4,028 bytes and the prose page ~~1,978~~ 1,990, after the review's findings 5 and 8, each from
`tr -d '\r' < <page> | wc -c`.

The brief has the prose lane read whole one kind of file the shared page's step 4 does not
list, a page under `docs/` that a stub page links: this repository's own addition, since its
changes edit the shared pages.

## Where the first two rules came from

Both were decided by Truls in the sibling
[realistic-fusion-refreshed](https://github.com/trulsjo/realistic-fusion-refreshed), and adopted here
on 2026-09-21 because this repository hit the first of them on its first pull request, exactly as
the modpack did on its own.

1. **The threshold gates the comment, not the report** — decided 2026-08-26, settling
   [realistic-fusion-refreshed#128](https://github.com/trulsjo/realistic-fusion-refreshed/issues/128).
   Changed here on 2026-10-09; see below the list.
2. **Review the prose, not only the code** — decided 2026-09-03, widened 2026-09-14 settling
   [realistic-fusion-refreshed#331](https://github.com/trulsjo/realistic-fusion-refreshed/issues/331).

**The first of them changed here on 2026-10-09**, ruled by Truls and settling
[#91](https://github.com/trulsjo/grado-factorio-tools/issues/91). The threshold no longer gates
the comment. Each review posts one comment on the pull request with every finding that survived
verification, and 80 decides what must be fixed. This repository departs from
`realistic-fusion-refreshed` in that; neither sibling's rules were read for the change, and
neither changes. The comment is posted once the findings are acted on, so that it carries each
outcome. Below, the section on the threshold and the last section argue for the rule as it was
adopted; each sentence there that the change overtook is struck through and dated.

Why: the report a filtered finding went into was the session's, and that is not kept. Measured
on 2026-10-09 across the four reviews of PR #85 and PR #90:

- No finding reached 80, so nothing was posted. `gh pr view <n> --json comments,reviews` held no
  comment and no review for either.
- This page cites that record, "four findings scored 50, 25, 25 and 25", and the second review of
  PR #90 could not check it against the repository or GitHub.
- Both pull request bodies carried a paragraph saying the review "ran once". A second review made
  that false each time, and each time it was that review's highest finding, at 50. So the body
  no longer recounts the review; the tracker page says so.

**Two rules moved to the rules page on 2026-10-10**, settling
[#97](https://github.com/trulsjo/grado-factorio-tools/issues/97): that the comment is not edited
once posted, and that the plugin's own comment, "No issues found", is not used, the table
standing in its place. Until then both were said on this page only, which a review does not
load, because the rules page had no room for them; PR #94's second review recorded that. The
room came from one sentence the rules page carried as the reason for the 80 bar, that the rubric
has no value between 75 and 100. That argument is the next section's and was already made there,
so nothing had to move here.

## Why the threshold cannot be read as "these findings do not matter"

The `/code-review` workflow scores each candidate finding and drops anything below 80. The rubric
offers exactly five values — **0, 25, 50, 75, 100** — and the filter admits 80 or more. So it
admits exactly one of them. The effective rule is *score exactly 100*, and the 75 band, which the
rubric itself defines as

> Highly confident. The agent double checked the issue, and verified that it is very likely it is a
> real issue that will be hit in practice … The issue is very important

is discarded by construction. A finding can be verified, important, and dropped.

The threshold is deliberately conservative and stays where it is, ~~which is why the rule is to
report a filtered finding and not to re-score it~~. **Changed 2026-10-09** (#91): every finding
is on the pull request, 80 decides what must be fixed, and the rule is still not to re-score.

**Measured here, on the first pull request this repository ever had.**
[PR #5](https://github.com/trulsjo/grado-factorio-tools/pull/5): five review lanes, eight findings,
**zero posted**. Three scored 75, all three were real, and all three were fixed by rewriting the
branch:

| finding | score | what it was |
|---|---|---|
| the rejection rationale | 75 | `docs/extraction-plan.md` said the vendored copy "was rejected partly on cost". ADR 0001, added in the same PR, rejects it on the no-network constraint and on principle — cost is what ruled out the *published module*. Two documents in one changeset disagreed about their own decision |
| the banned word | 75 | `CLAUDE.md` wrote "one checker" in the same commit that added `GLOSSARY.md` listing `checker` under `_Avoid_`, for the concept `GLOSSARY.md` uses as its worked example |
| the situational count | 75 | the commit message and PR body claimed the sibling has "seven" situational emoji. It lists six. The seventh, 🔀, existed only in `commit-check.ps1` — **declared 2026-09-21** in `docs/commit-convention.md`, and recharacterised by ADR 0002 as undetected drift rather than a deliberate omission |

A fourth, `CLAUDE.md` still enumerating the repository as three files in the section that then
recorded its state, scored 60, was partly pre-existing, and was fixed 2026-09-21. The siblings
measured the same shape: ten findings and zero posted across realistic-fusion-refreshed's PRs #124,
#126 and #127, nine of them real; nine findings and zero posted on the modpack's first PR, the two
highest both real.

**Note the pattern in all three of this repository's 75s: the shipped artefact was correct and the
prose describing it was wrong.** The emoji table was right and the sentence counting it was wrong.

## Why the prose is reviewed

**This repository is almost entirely prose.** ~~Nothing has been extracted, so there is no script
here to run, no gate to fail.~~ **Changed 2026-09-21:** `scripts/commit-check.ps1` is here and
gates every commit. Nothing can still be loaded in Factorio to contradict a claim, and the one gate
there is reads the *shape* of a commit message and says so in its own header — so the point is
undiminished. A wrong sentence in this repository has no natural enemy.

An old figure is struck through and not erased because that is the house style: the old reading
stays, beside what settled it, with a date and usually an ADR or issue number.

Three quantified claims — "the check exists exactly once", "nothing has been extracted", "that repo
was never ungated" — were each written in this repository, and each was false.

The reference count that `docs/extraction-plan.md` uses for entanglement is a proxy its own method
section admits is an undercount, and its best case was wrong: see the table below.

### Measured, not assumed

Every defect this repository has produced has been prose, and none was catchable by the machinery
it has. There is a gate now — `scripts/commit-check.ps1`, since 2026-09-21 — and it reads the shape
of a commit message, not the truth of a sentence. It would have caught none of these:

| what escaped | where it was |
|---|---|
| **the extraction spec argued from a false premise** — that moving the commit check removes duplication. Caught by a grilling pass, not a review. ~~It removes none: the check exists exactly once, and the two repositories without it had shipped 135 pull requests between them.~~ **The correction was itself wrong, 2026-09-21**, and in the opposite direction: `grado-factorio-modpack` held a byte-identical copy, so the check existed twice; only one repository was ungated, and only for its first three commits; and 135 is `realistic-fusion-refreshed`'s own PR count, never a total for the two. The duplication is real | issue #1, rewritten twice |
| **"0 project references" was read as "portable"** and the inference was the thing to watch. The plan's own method section warns the count undercounts; the verdict column ignored its own warning | `docs/extraction-plan.md` |
| ~~the emoji table is what couples `commit-check.ps1` to one repository~~ — the worked example of the row above, and **it did not survive measurement (2026-09-21)**: all three type tables are identical, so the table coupled the check to nothing. The coupling is real but elsewhere — the script's header names `CLAUDE.md` as the authority and carries the sibling's own measurements into a repository where they are false | `docs/extraction-plan.md`, ADR 0002, issue #10 |
| **a blocking edge that was simply wrong** — ticket #3 was marked blocked by the consumption decision. A repository that *holds* a check consumes it through no mechanism at all; it has the file | the tracker, corrected |
| **the worked example broke the rule it demonstrates** — the commit-message example in `CLAUDE.md` exceeded 72 characters by one and by two. Found only by running the sibling's check against it | `CLAUDE.md`, fixed |

Three of those four are a claim stated more confidently than its evidence allowed, and the fourth is
a document failing its own stated rule. **Two documents written in one session agree with each other
by construction**, which is why the two defects that were caught cleanly were caught by something
outside the session: a script that had never read them, and a reader with no memory of writing them.

## Why it is written here rather than fixed at source

The workflow is a plugin, at `~/.claude/plugins/cache/claude-plugins-official/code-review/`. It is
not this repository's to edit, and editing a cache would be undone by the next plugin update. So
this is a convention, and `CLAUDE.md` points at the rules page so a review session loads it before
running.

Nothing about the rubric or the 80 is changed. ~~The reporting rule drops one assumption — that a
filtered finding is a discarded one.~~ **Changed 2026-10-09** (#91): no finding is filtered from
the pull request, and 80 decides what must be fixed. The prose rules add one obligation the rubric
never mentions, because a plugin that reviews code cannot know that here there was once no code at
all. Since 2026-10-06 the lanes and who scores are changed too, as the first section says.
