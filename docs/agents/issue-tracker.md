> **Re-running `/setup-matt-pocock-skills` rewrites this stub page in place** and drops its links
> to [`docs/tracker-conventions.md`](../tracker-conventions.md) and to the evidence page below:
> restore the page and both links from git.

# Issue tracker: GitHub

Issues and specs for this repo live as GitHub issues. Use the `gh` CLI for all operations.

**The conventions shared with the siblings are on
[`docs/tracker-conventions.md`](../tracker-conventions.md)**: reading an issue with `--json`,
multi-line bodies through `--body-file`, searching before filing, blocked-by, closing, and the bar
for a follow-up ticket. Read it before filing, blocking or closing an issue. This page holds the
setup template's core and this repository's own parts.

**The accounts of what showed these rules are in
[issue-tracker-evidence.md](issue-tracker-evidence.md)**, each under its rule's section; not every
rule has one. Open it before changing a rule, or to ask why one stands; no rule needs it to be
followed.

## Conventions

- **Create an issue**: `gh issue create --title "..." --body-file <path>`, after searching the open
  issues as the shared page says. This repository names no other tracker to search.
- **A ticket's evidence**: the four rules for a ticket, a ruling comment and a body's evidence, a
  figure carries its command, a statement is read or marked as an account, a quantifier carries its
  search, and a command that printed nothing is run again, are
  [`docs/claim-grades.md`](../claim-grades.md)'s *Tickets and ruling comments*.
- **A ruling that replaces or removes a rule lists each case the old rule covered** (#446). The
  session that writes the agent brief makes the list at triage, from the page that holds the old
  rule as it stands, not from the ruling's text. Each case is named in the old rule's words or by
  the page that held it, and has a destination: a ruling, a page, or "open, ask Truls". A brief
  that names a rule as what changes and has no such list fails the bar.
- **An acceptance criterion on what a script does names the self-test case that fails when that
  behaviour is reverted**, or says the behaviour is held by a manual run only. The second is a
  decision recorded in the ticket, not a gap a review finds. The rule is for criteria on a
  script's behaviour, not on prose, a label or a page; how a revert is made and shown is
  [`review-brief.md`](review-brief.md)'s *The reverts*.
  **A criterion over all the guards of a script or a function, not over guards it names,
  cites a `-Conditions` run** of `scripts/revert-run.ps1` on that script, **and a `-List` run** of
  the conditions it writes no revert for, as `review-brief.md`'s *The reverts* lists them, whose
  tables show each revert within that script or function failing (#402).
- **Each revert a criterion names is run at triage** (#504): the session writing the brief runs it
  with `scripts/revert-run.ps1 -List`, and the brief cites the run: `main`'s commit, each revert's
  edit, the line the script printed for it and, as that line counts the failed cases and names none,
  the self-test's own line for the case that failed. The self-test is run at that commit with no
  revert too, which `revert-run.ps1` does not do, and the brief cites its line for that case, which
  passes. A revert fails only where that case then fails: one that is refused, crashes or times out
  does not. One that does not fail is replaced in the brief by one that does, before the ticket is
  labelled `ready-for-agent`. Where the case, or the code the revert undoes, is the ticket's to
  write, the revert cannot be run at triage, and the brief says the pull request runs it.
- **Read an issue**:
  `gh issue view <number> --json title,body,labels,comments --jq '{title, body, labels: [.labels[].name], comments: [.comments[].body]}'`,
  not `--comments`, for the shared page's reason.
- **List issues**:
  `gh issue list --state open --json number,title,body,labels,comments --jq '[.[] | {number, title, body, labels: [.labels[].name], comments: [.comments[].body]}]'`
  with appropriate `--label` and `--state` filters.
- **Comment on an issue**: `gh issue comment <number> --body "..."`
- **The `refuse-pr-body.ps1` hook checks `gh issue create`, `gh issue comment` and
  `gh pr comment` too**: it runs `markdown-check.ps1 -Body` on the `--body-file` or `-F` and
  refuses the command where that fails, or where it cannot read the file: standard input, no
  path, a path through the shell, as `$S/body.md`, or one not there (#386). An inline `--body`
  it lets through unseen: run the check on that yourself.
- **Apply / remove labels**: `gh issue edit <number> --add-label "..."` / `--remove-label "..."`
- **Close**: `gh issue close <number> --comment "..."`, after the shared page's *Before closing*.

Infer the repo from `git remote -v`; `gh` does this automatically when run inside a clone.

## Branches, pull requests and follow-up tickets

- **Work starts on a ticket labelled `ready-for-agent`.** On one without it, the session names
  what in the ticket is still open and waits for Truls, before it creates a branch: triage is
  Truls's (#137).
- **A session does what each acceptance criterion asks, or asks Truls first.** Where it means to
  do otherwise, it stops before building the other form. Where the asked form can be run, it
  runs it and asks Truls with the criterion, the command and what it printed; a reason with no
  run is not grounds to ask. Where it cannot, as for "the page cites PR #151", it asks with the
  criterion and what it read, naming each place. Truls's answer is a comment on the ticket, and
  the pull request cites it where it does other than the criterion says.
- **Work happens on a branch named `<issue>-<slug>`, never on `main`.**
- **What a pull request body must hold, and how a branch commit is named, are on
  [`docs/pr-body-convention.md`](../pr-body-convention.md)**, the page that declares what
  `scripts/pr-body-check.ps1` checks. Here CI and the `refuse-pr-body.ps1` hook run the check
  with seven of its switches, `-CiteSiblings`, `-RequireSummaryVisual`, `-CheckRuns`,
  `-CheckClosing`, `-RequireRevertList`, `-CheckMarkdown` and `-MaxLineLength 100`, and not
  `-Fragment`; the hook gives `-CheckRuns` a head, and `-CheckClosing` the pull request's number,
  on `gh pr edit` only, and CI on every run.
- **The title and the body are checked before the create, in one command joined with `&&`**, so
  that a failure of either stops it. The body file is drafted first, by the pr skill, as
  *Pull request body* below says:

      pwsh -File scripts/commit-check.ps1 -ScopeFile commit-scopes.txt -Title "<title>" && pwsh -File scripts/pr-body-check.ps1 <body file> -CiteSiblings -RequireSummaryVisual -RequireRevertList -CheckMarkdown -MaxLineLength 100 && gh pr create --title "<title>" --body-file <body file>

  `scripts/refuse-pr-body.ps1`, a session hook, refuses a `gh pr create` or `gh pr edit` whose
  body the check fails, or whose body is not a file named in full (#259). The chain is still
  written out, because the hook checks the body only, not the title, and a person's terminal and
  a consumer without the hook have no hook.
  Under `-CiteSiblings`, a statement about consumers in general, or about a fixture a self-test
  builds, says *consumer*, [GLOSSARY.md](../../GLOSSARY.md)'s word for a repository that resolves
  a tool from here; one about a sibling names it, with its commit and the date it was read (#287),
  as grado-factorio-modpack at `2cd7936`, read 2026-10-26; the check reads *sibling* as naming one.
- **A pull request's title is checked** too; see *Pull request titles* in
  [`docs/commit-convention.md`](../commit-convention.md).
- **Pull request body: load the `mattpocock-skills:pr` skill with the Skill tool, then draft the
  body by its template**, before the create command above runs. The skill fills `## Summary`
  with the smallest visual that makes the point, a diagram, a diff sketch, a tree or pseudocode,
  and brief prose beside it; `## Evidence` with a run before and after; and `## Merge Danger`.
  Where the plugin is not installed, the template is filled by hand (#263).
  The headings and markers the check holds a body to are on the shared page: the three headings
  ruled by Truls on 2026-10-19 (grado-factorio-modpack#320; for this repository, 2026-10-20,
  #171), the markers on 2026-10-21 (#185), and the Summary's visual on 2026-10-26 (#264). A
  change with nothing to show says none after **Before:** and **After:** (Truls, 2026-10-21,
  #185), this repository's one departure from the template, which asks for a before and after.
  Among what this repository adds to the template: above it, a `Closes #N` line for each ticket
  the branch closes; inside it, what `-CiteSiblings` and the
  *Blast Radius* rule below ask of its prose; below it, nothing.
  *Evidence* cites `scripts/check.ps1` by CI's run id once that run has passed on every job on
  the pull request's tip; until then it names the platform of the run it cites, as "passed
  locally, on Windows, in the pre-push hook", and a body edited after CI passes replaces the
  second with the first (#286). `-CheckRuns` fails a body whose cited
  run is not on the head, or whose `check.ps1` step did not pass on every job, so after a push
  the body is edited to cite the new run once its `check.ps1` steps have passed (#455). A run of
  an earlier commit is cited beside it only in the shared page's `databaseId` form, which is not
  held to the head.
  Both are written as the one line the shared page's
  [*The check.ps1 evidence item*](../pr-body-convention.md#the-checkps1-evidence-item) declares,
  which `scripts/set-check-evidence.ps1` rewrites (#486): `<body file>` alone gives the local-run
  form, before a push, and `<body file> -Run <id>` cites the run, once it has passed. The pre-push
  hook refuses a push while the body cites a run of another commit than the one pushed (#487).
  The body does not recount the review on the pull request, which posts its findings as one
  comment there, by the rule in [`code-review.md`](code-review.md). The one exception is the
  review inside `/implement` and `/implement-spec`: the body lists the findings of that review
  the session left unfixed (#585, ruling 3).
- **The Blast Radius of a change to a script names each place a sibling uses it**, found by two
  greps of the whole sibling at a cited commit, documents included, not its gates alone. The
  first, `git -C <sibling> grep -n vendor/grado-factorio-tools/scripts/<script> <commit>`, lists
  each line that spells the script's path. The second lists each line where the tools path ends,
  as a path held to name a script apart from it does:

  ```sh
  git -C <sibling> grep -n -E "vendor/grado-factorio-tools/scripts/?['\"]?\)?[[:space:]]*$" <commit>
  ```

  Each of its hits is read, and each script the sibling runs through the path it holds is named:
  grado-factorio-modpack's `scripts/stage-pack.ps1` at `2cd7936` (read 2026-10-26) sets
  `$TOOLS = Join-Path $ROOT 'vendor/grado-factorio-tools/scripts'` on line 151 and runs
  `pack-mods.ps1`, `game-mods.ps1`, `load-harness-lib.ps1`, `resolve-modpack.ps1` and
  `fetch-mods.ps1` through it, where the first grep for `pack-mods.ps1` prints nothing (PR #250's
  review, finding 1). The second grep cannot see a path built in more than one step, as
  `Join-Path $ROOT 'vendor/grado-factorio-tools'` and then `'scripts'`. The body cites the commit
  and the date, as `pr-body-check.ps1 -CiteSiblings` asks.

  **`scripts/blast-radius.ps1 -Base <base>` runs both** (#503), over each consumer cloned beside
  this repository, at its `origin/main` once fetched, `<base>` being the pull request's base by its
  full name: `refs/remotes/origin/main`, or for one stacked on another
  `refs/remotes/origin/<the branch below it>`. The body holds the list it prints, and what each hit
  means, which the script does not say. It sees no script named by a variable after the path, as
  `scripts/$hook.ps1` in a loop; its header says what else it cannot see.

  **A predicted break in a consumer is measured, not read** (#502): the greps find where a
  consumer names a script, not whether the change breaks it there. The consumer's form or gate that
  runs the script is run at the branch's `scripts/`, and the body cites the command and what it
  printed. Either of two ways, each in Git Bash and in a clone made for it. In both, `<consumer>` is
  the consumer's repository name, `<branch>` the branch here, `<scratch>` a folder outside every
  repository, and `<tools>` this repository's checkout. The last two are absolute paths, as
  `C:/src/x`, since each recipe changes folder. Each recipe is one subshell, which ends at the first
  step that fails: a step run after a failed clone would act on the checkout it was started in. By
  `pin-measure.ps1`, which runs every form of the consumer's forms file, at the consumer's `main`,
  with the branch as the new pin:

  ```sh
  (
    set -euo pipefail
    git clone -q https://github.com/trulsjo/<consumer> "<scratch>/by-pin"
    cd "<scratch>/by-pin"
    git submodule update --init vendor/grado-factorio-tools
    git -C vendor/grado-factorio-tools fetch -q "<tools>" "<branch>"
    git -C vendor/grado-factorio-tools checkout -q --detach FETCH_HEAD
    old=$(git rev-parse HEAD:vendor/grado-factorio-tools)
    pwsh -NoProfile -File vendor/grado-factorio-tools/scripts/pin-measure.ps1 -Old "$old" -New HEAD -Out "<scratch>/measured"
  )
  ```

  Or by hand, for one form or gate, `<commit>` being the commit of the consumer the greps read:

  ```sh
  (
    set -euo pipefail
    git clone -q https://github.com/trulsjo/<consumer> "<scratch>/by-hand"
    cd "<scratch>/by-hand"
    git checkout -q --detach <commit>
    mkdir -p vendor/grado-factorio-tools
    git -C "<tools>" archive "<branch>" scripts | tar -x -C vendor/grado-factorio-tools
    pwsh -NoProfile -File <the form's or gate's script> <its arguments>
  )
  ```

  `pin-measure.ps1` runs nothing but the forms file's forms, so `table.md` must hold a row for the
  form that reaches the changed script; where none does, measure by hand. By hand, give the script
  the stdin and the environment its form or gate gives it.

  A break that cannot be run is named as unmeasured, and no ticket, ruling or `BREAKING CHANGE:`
  footer rests on it until it is run.
- **A revert a pull request cites as evidence shows that its copy differs**, with
  `git -C <copy> diff --stat -- <file>`, which `scripts/revert-run.ps1` prints for each revert it
  runs on a copy it checked clean before (#422), as
  [`review-brief.md`](review-brief.md)'s *The reverts* asks of a review lane (Truls, 2026-10-21,
  #183; #284).
- **The bar for a follow-up ticket** is on the shared page.

## Pin tickets

A pin ticket asks a consumer to move its `vendor/grado-factorio-tools` pin, and measures what the
move changes for the consumer's gates. **The measurement is made in a copy of the
consumer at GitHub's `main` that no other session uses, never in the consumer's checkout**,
where another session's branch or staging can change a run (#195).
A `git worktree` is not an option: a hook blocks
it.

**`scripts/pin-measure.ps1` makes the measurement**, in one command, run as its header's *WHERE IT
RUNS* says (#247). It clones the consumer twice at GitHub's `main`, fills each clone's `vendor/`
with one pin's copy of `scripts/`, runs each form the consumer's forms file lists at both pins, and
writes each output and exit code, a table that compares them and the move's breaking commits to the
directory it is given. Its
header holds the commands, the forms file's shape and what each output file is.

**What is run** is the sibling's forms file, which it keeps and extends. A script the range
changes counts with every script here that dot-sources or loads it, as the harness's scripts load
`load-harness-lib.ps1`; `git grep -l <changed file> <new> -- scripts` in this repository names
them. The forms file lists the `-SelfTest` of each script the range changes, and of each script
here that loads one, as a form run from the pin's copy, so each runs at both pins.
Three things hold for such a form
(PR #257's review, findings 1 to 3, 2026-10-26):

- **A self-test that reads outside `scripts/`** is given the argument its header names for it,
  or is run in this repository at each pin instead: the pin's copy holds `scripts/` alone, so
  `refuse-git-hook-skip.ps1 -SelfTest` and `refuse-python-heredoc.ps1 -SelfTest`, which default
  `-Settings` to `.claude/settings.json` beside `scripts/`, exit 1 from it at both pins.
- **Its exit codes are what is compared**, not its output: `param-check.ps1 -SelfTest` prints its
  temp directory and `pr-body-check.ps1 -SelfTest` a scratch commit's hash, which differ on every
  run, so the table can read a self-test as differing where nothing changed.
- **A self-test that needs the game**, as one of `check.ps1`'s `$NEEDS_GAME` does, is the
  sibling's to list or leave out; `trace-definitions.ps1 -SelfTest -NoGame` runs the cases of
  that script that need none.

The forms are read from the whole sibling, not from its gate files alone: a
sibling's gate scripts run ours too, as realistic-fusion-refreshed's `scripts/ship-check.ps1` runs
`markdown-check.ps1` and its `scripts/factorio-lib.ps1` dot-sources `load-harness-lib.ps1` (both
at `34f5ebe`, read 2026-10-23; PR #197's review). The script lists, under its table, each place
the sibling names `vendor/grado-factorio-tools/scripts` that no form runs; a hit in a sibling
script counts where a gate runs that script, which its `.github/workflows/`, `.githooks/` or
`.claude/settings.json` says, and is then added as a form. **A form added on the pin ticket's
branch is measured by running with `-Forms` given as that file's absolute path in the consumer's
working tree**: a relative `-Forms` is read in the clone of GitHub's `main`, which lacks it (#464).
Each form still runs in the clones of `main`,
so a form whose script, one of the consumer's own, only the branch adds fails at both pins; it is
measured in the next move. The ticket records the consumer's commit, and each command with
what it printed, as *Conventions* asks.

**A branch measurement, `pin-measure.ps1 -Ref <commit-ish>`, is cited only by the sibling pull
request whose branch it measured**, at its head or saying what came after; a pin move's pull
request cites a run without `-Ref`, at GitHub's `main` (Truls, #476's triage, ruling 6). With
`-Ref`, both clones are at that commit of the consumer's checkout, so a pull request that adds a
form, or a script a form runs, is measured on its branch; commit the forms file and give `-Forms`
relative, which is then read as committed there.
The script's header, *A BRANCH MEASUREMENT*, says what `table.md` then names.

**Each form that differs is named in the sibling's pull request**, with what the difference is:
the script reports and does not judge, and exits 0 whatever it found. Its table goes in
*Evidence*.

**Each breaking commit of the move is named too** (#244, #255). The script writes them to its
`breaking.txt`, by the one rule, in `scripts/breaking-lib.ps1`, whose header states it: the
breaking commits the move brings in, and those a pin moved back drops, marked `dropped`; `none`
where there is none.
The consumer's pull request names each, a dropped one included, under *Merge Danger*, with
what it changes for the consumer, or that it changes nothing there and why; of a dropped one,
that the move undoes it. The list goes to the consumer's pre-PR reviewer with the rest of the
measurement.

What the copy cannot see: the sibling's own submodule is not initialised, so `vendor/` holds
only the pin's `scripts/`, and a link to anything else there is reported as not checked; its
index matches `HEAD`, so a no-argument form reads no staged file; and without `-Ref` a form over
`origin/main...HEAD` reads nothing at `main`, so a range of the sibling's own history, as
`HEAD~20...HEAD`, stands in for a pull request's and is named as such. With `-Ref`, each clone's
`origin/main` is GitHub's `main` and its `HEAD` the measured commit, so such a form reads the
measured branch's commits since `main`.

## Pull requests as a triage surface

**PRs as a request surface: no.** _(Set to `yes` if this repo treats external PRs as feature
requests; `/triage` reads this flag.)_

When set to `yes`, PRs run through the same labels and states as issues, using the `gh pr`
equivalents:

- **Read a PR**:
  `gh pr view <number> --json title,body,comments --jq '{title, body, comments: [.comments[].body]}'`,
  not `--comments`, which leaves the body out as on an issue, and `gh pr diff <number>` for the
  diff.
- **List external PRs for triage**:
  `gh pr list --state open --json number,title,body,labels,author,authorAssociation,comments` then
  keep only `authorAssociation` of `CONTRIBUTOR`, `FIRST_TIME_CONTRIBUTOR`, or `NONE` (drop
  `OWNER`/`MEMBER`/`COLLABORATOR`).
- **Comment / label / close**: `gh pr comment`, `gh pr edit --add-label`/`--remove-label`,
  `gh pr close`.

GitHub shares one number space across issues and PRs, so a bare `#42` may be either: resolve with
`gh pr view 42` and fall back to `gh issue view 42`.

## When a skill says "publish to the issue tracker"

Create a GitHub issue.

## When a skill says "fetch the relevant ticket"

Read it as *Read an issue* says, above.

## Wayfinding operations

Used by `/wayfinder`. The **map** is a single issue with **child** issues as tickets.

- **Map**: a single issue labelled `wayfinder:map`, holding the Notes / Decisions-so-far / Fog body.
  `gh issue create --label wayfinder:map`.
- **Child ticket**: an issue linked to the map as a GitHub sub-issue (`gh api` on the sub-issues
  endpoint). Where sub-issues aren't enabled, add the child to a task list in the map body and put
  `Part of #<map>` at the top of the child body. Labels: `wayfinder:<type>`
  (`research`/`prototype`/`grilling`/`task`). Once claimed, the ticket is assigned to the driving
  dev.
- **Blocking**: as the shared page's *Blocked by* says. Here the POST is spelt
  `gh api --method POST repos/trulsjo/grado-factorio-tools/issues/<child>/dependencies/blocked_by -F issue_id=<blocker-db-id>`,
  or the same with `grado-factorio-modpack`, `realistic-fusion-refreshed` or
  `true-nukes-refreshed` for a child there. A ticket is unblocked when every blocker is closed.

  **Run the POST with the Bash tool: a `Bash(...)` rule in the tracked `.claude/settings.json`
  allows it there, in this spelling, for a ticket of this repository, of
  `grado-factorio-modpack`, of `realistic-fusion-refreshed` or of `true-nukes-refreshed`, one
  rule for each, the four every repository holds (#363, #323 ruling 2), and the file has no
  `PowerShell(...)` rule** (#135, after trulsjo/grado-factorio-modpack#267). `-X POST` for
  `--method POST`, and the DELETE that removes an edge, are not covered. Not measured: that
  Claude Code honours the rule. If the POST
  in this spelling, run with the Bash tool as a command of its own, is refused, the rule is not
  honoured: file a ticket with the transcript's lines and the client's version.
- **Frontier query**: list the map's open children (`gh issue list --state open`, scoped to the
  map's sub-issues / task list), drop any with an open blocker
  (`issue_dependencies_summary.blocked_by > 0`, or an open issue in the `## Blocked by` section) or
  an assignee; first in map order wins.
- **Claim**: `gh issue edit <n> --add-assignee @me`, the session's first write.
- **Resolve**: `gh issue comment <n> --body "<answer>"`, then `gh issue close <n>`, then append a
  context pointer (gist + link) to the map's Decisions-so-far.
