# Pull request body convention

**This page declares what `scripts/pr-body-check.ps1` checks in a pull request body**, for the
repositories that link to it, on
[ADR 0002](adr/0002-the-commit-convention-is-declared-in-one-document.md)'s pattern: the check and
the page that declares it live in one repository. The script's header says how each rule is read,
and what it cannot see. That check does not read which of three ways names a branch commit, under
*Naming a branch commit*, nor what a claim carries, under *A claim offered as evidence*. Each
repository's `docs/agents/issue-tracker.md` links this page and keeps its own additions beside the
link.

Ruled by Truls on 2026-11-06 in
[*Rulings: pull request body rules*](https://github.com/trulsjo/grado-factorio-tools/issues/326),
rulings 1, 2 and 4. Gathered from three tracker pages, read 2026-11-06:
trulsjo/grado-factorio-tools at `e70669f`, trulsjo/grado-factorio-modpack at `987e638` and
trulsjo/realistic-fusion-refreshed at `9fd78b5`. *A claim offered as evidence* was ruled by Truls on
2026-12-23, at the triage of [#638](https://github.com/trulsjo/grado-factorio-tools/issues/638).

## The five rules every run checks

A run with `-Fragment`, below, checks the first three alone.

1. **A commit the body cites is on `main`.** Pull requests are rebase-merged, which rewrites every
   commit on the branch, so a branch commit's hash names something the merge deletes. A hash may
   be cited once it is on `main`. The check asks git whether each word that names a commit is an
   ancestor of `origin/main`.
2. **A closing keyword stands only in a bare `Closes #N` line**, one ticket to a line. GitHub
   closes an issue on a closing keyword before a reference anywhere in the body, whether the
   author meant it or not: trulsjo/grado-factorio-tools's PR #105 said "No ticket is closed:
   #103" on 2026-10-11, and GitHub listed that issue as one the merge would close.
3. **No line holds a format character**, a character of Unicode category Cf, as U+FEFF, U+200B to
   U+200F or U+2060, in prose, a heading or a code block alike (#563). Each reads as nothing:
   trulsjo/grado-factorio-tools's PR #522 held a U+FEFF in its Commits line until a reviewer read
   it closely. Allowed are U+200D, the joiner inside an emoji, only between two characters outside
   ASCII, and U+FE0F, the variation selector in ♻️, which is no Cf. U+FEFF is refused as the first
   character too (Truls, 2026-12-06, on #563), and a body file that opens with a UTF-8 byte-order
   mark, EF BB BF, fails, the mark named at line 1, column 1: the check takes the mark off when it
   reads the file, but whether gh sends it is not shown (Truls, 2026-12-07, PR #567's review, K). A
   tag character, as U+E0067, is refused, but for the tags of a subdivision flag: just after
   U+1F3F4, one to six tag digits or small tag letters, then the cancel tag, U+E007F, as in
   England's flag. The failure names the line, the column and the code point.
4. **The `mattpocock-skills:pr` template's three headings**, `## Summary`, `## Evidence` and
   `## Merge Danger`, stand once each and in that order. Other sections may stand before, between
   and after them.
5. **The template's four markers**: `**Before:**` and `**After:**` under `## Evidence`, and
   `**Door:**` and `**Blast Radius:**` under `## Merge Danger`.

## What each switch adds

- **`-CiteSiblings`**: a statement about a sibling repository carries a commit and an ISO date.
  The script's header says which words make a sentence such a statement.
- **`-RequireSummaryVisual`**: `## Summary` holds a fenced or an indented code block.
- **`-CheckRuns`**, with `-Head` and the pull request's head commit: each run of the repository's
  `check` workflow the body cites ran on the head, and its step that runs `scripts/check.ps1`
  passed on every job. With no `-Head`, no run is read. The script's header says which words make
  a number a cited run.
- **`-CheckClosing`**, with `-PullRequest` and the pull request's number: no other open pull
  request of the repository closes an issue the body closes by a `Closes #N` line (#463). The
  other bodies are read for any closing keyword, as GitHub reads them. Where gh cannot list the
  open pull requests, the body fails. With no `-PullRequest`, as on `gh pr create`, every open one
  is compared.
- **`-MaxLineLength`**, with a limit: no prose line of the body is longer than it, by
  `markdown-check.ps1 -Body -MaxLineLength`'s rule, and a failure names `markdown-rewrap.ps1`
  (#483).
- **`-CheckMarkdown`**: `markdown-check.ps1 -Body` has no finding on the body, as an open code span,
  an open emphasis, a broken table row or a relative link (#639; Truls, 2026-12-23, at its triage).
  A line's length is `-MaxLineLength`'s alone.
- **`-RequireRevertList`**: a body with a table whose first header cell is `Revert` or `Reverted`
  holds the reverts' list, a code block with `Reverts = @(`, or a `scripts/revert-run.ps1` command
  with `-Defaults` or `-Conditions`, which write their own, in a code span or a code block (#628;
  Truls, 2026-12-22, at its triage). That one is there is checked, not that it covers each row.
- **`-Fragment`**, for text that is not a whole body, as a reviewer's report that goes into one:
  the template's headings and markers, rules 4 and 5, are not checked, nor is
  `-RequireSummaryVisual`; the rest run as asked, and the summary line says the template was not
  checked (#509).

**The switches are each repository's choice** (ruling 4). A repository turns one on in its own CI
line and its own hook line.

## The check.ps1 evidence item

**One line under `## Evidence` says where `scripts/check.ps1` passed**, in one of two forms, so
that a script finds it without reading prose (#486; Truls, 2026-12-20, at its triage). It may be a
list item, and nothing else stands on the line:

```markdown
- **`check.ps1`:** CI's run <id> passed on every job.
- **`check.ps1`:** passed locally, on Windows, in the pre-push hook.
```

The first cites CI's run, its id nine digits or more, in words `-CheckRuns` reads as a cited run.
The second stands until CI has passed on the head, and names the platform the check ran on:
`Windows`, `Linux` or `macOS`.

`scripts/set-check-evidence.ps1 <body file>` rewrites the item to the second form, for the platform
it runs on, and with `-Run <id>` to the first. A body with no such item, or with more than one, it
refuses and leaves as it was. It edits that line alone: any other run the body cites, in a fenced
block too, `-CheckRuns` still holds to the head, but for one written with `databaseId`, as *A claim
offered as evidence* has it. `pr-body-check.ps1` does not ask for the item: a body without one
passes. When each form is due is each repository's own rule, in its `docs/agents/issue-tracker.md`.

## Naming a branch commit

**Never by its hash; by its hash once it is on `main`.** Any of three ways names a branch commit,
and a repository may use any of them (ruling 2):

- **the pull request**, as "PR #367";
- **its role**, as "the fix commit" or "the ticket commit for #N";
- **its subject, in quotes**.

The check cannot tell these apart, and they do not conflict.

## A claim offered as evidence

**A claim a body offers as evidence, in any section of it, follows the four rules of
[`claim-grades.md`](claim-grades.md#tickets-and-ruling-comments)'s *Tickets and ruling comments***
(#638), so that a reader can check it. Four things are a pull request's own:

- **A CI run is cited by its ID.** One offered for the check passing is `run <id>`, which
  `-CheckRuns` holds to the head. One that shows something else, as a failure the change mends, is
  written `` `databaseId` <id> ``, which that switch passes over (Truls, 2026-12-24, on PR #642's
  review, B).
- **A commit of the branch is named by its subject, in quotes, or by a command that prints it.** Of
  the three ways of *Naming a branch commit*, that leaves out the pull request and the role, which
  do not lead a reader to the commit, and it adds the command. As there, a commit is never named by
  its hash.
- **A command is given so that it runs as it stands**, with the text of a script it runs that the
  repository does not hold. A placeholder stands only for the pull request's own base or head.
- **A comparison names a base that does not move**, as a commit on `main`, or the parent of a commit
  of the branch named as above, and not "the head of the pull request below": a push to that one
  moves its head, and not the parent, until the branch itself is rebased. `<base>` alone does for
  the pull request's own diff.

**A script checks two parts of this**: `-CheckRuns` holds a run cited as `run <id>` to the head, and
rule 1 refuses a branch commit's hash. The author follows the rest, and the reviewer reads the body
against it.

## Before a create

The body is checked before it is sent, joined with `&&` so that a failure stops the create:

```sh
pwsh -File <scripts>/pr-body-check.ps1 <body file> [switches] && gh pr create ... --body-file <body file>
```

`<scripts>` is `scripts` in this repository and `vendor/grado-factorio-tools/scripts` in a
sibling. The same holds for `gh pr edit --body-file`. A check joined with `;`, or piped to another
command, does not stop the create on a failure.
