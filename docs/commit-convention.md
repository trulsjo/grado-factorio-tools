# Commit convention

**This is the canonical declaration of the commit-message convention** for this repository and for
both repositories that consume it. [Conventional Commits](https://www.conventionalcommits.org/)
with a [gitmoji](https://gitmoji.dev/) prefix. One format, no exceptions:

```
<emoji> <type>(<scope>): <subject>

<body>

<footer>
```

`scripts/commit-check.ps1` enforces what is written here. Two things stay with the consuming
repository, because both are its own domain rather than shared mechanics: its **scope vocabulary**,
and **what counts as a breaking change**. Everything else on this page is shared.

## Subject line

- Imperative mood, lowercase after the colon, no trailing period, whole line ≤ 72 characters.
- `<scope>` is optional but preferred. Each repository declares its own scope vocabulary, and one
  that hands the check its list (`-ScopeFile`) has a scope outside it refused. This repository's
  list is [`commit-scopes.txt`](../commit-scopes.txt), and it is listed nowhere else.
- The emoji is the *rendered* character, not the `:shortcode:`.

## Types, and the emoji that goes with each

| Type | Emoji | Use for |
|---|---|---|
| `feat` | ✨ | a new capability |
| `fix` | 🐛 | a bug fix |
| `docs` | 📝 | documentation only |
| `refactor` | ♻️ | restructuring with no behaviour change |
| `perf` | ⚡️ | performance |
| `test` | ✅ | tests |
| `build` | 📦 | packaging, dependencies |
| `chore` | 🔧 | tooling and config |
| `style` | 🎨 | formatting and code structure only |
| `revert` | ⏪️ | reverting a previous commit |

A type takes its own emoji, or one of the situational emoji below. It never takes another type's.

## Situational emoji

These are accepted **with any type**, rather than having a type of their own: 🎉 to begin a
project, 🚚 to move or rename files, 🔥 to remove code or files, 🌐 for localisation, 💄 for icons
and other visual assets, 🚧 for work in progress, 🔀 for a merge commit written by hand.

🔀 is declared here because the check has always accepted it and no document said so — a drift
found on 2026-09-21 while extracting the check. `realistic-fusion-refreshed` had eight hand-written
merge commits depending on it at `8a4fb90` (2026-09-21).

## Pull request titles

A pull request title is a subject line, with one difference: **the scope is required**.
`scripts/commit-check.ps1 -Title '<title>'` checks it, against the repository's vocabulary when
`-ScopeFile` is given too. A title has no body, so a `!` needs no footer there.

## Body

Say what changed and why, and cite the ticket where there is one. *What changed* is the change in
a sentence, not a walk through what the diff already shows; the *why* is what the diff cannot
show. Two lists are not such a walk. Step 8 of
[`code-review-procedure.md`](code-review-procedure.md) asks a commit of any type that fixes a
review finding for each of them where it applies, and a commit made after a review that fixes none
for the second. One that rewrites a sentence about a set lists the set's members in its body, each
with what the sentence now says of it (grado-factorio-tools#533). One whose sentence says what the
code did earlier lists each case that sentence covers, with the commit of the code from before the
change it speaks of and what a run there showed, or "not run" and why, and, where the sentence
compares two versions, the same for the other (grado-factorio-tools#521). A body may cite an earlier
pull request or the session as its reason, in a sentence, read from the source or marked as an
account. The account of what happened, step by step, is the ticket's.

Wrap at 72 — with two exemptions the check makes on purpose, both listed under *What the check is
blind to*.

## One subject, one commit

**Two commits in one range, git's merges and reverts aside, never have the same subject**, character
for character: with `-Range`, the check refuses the later one and names both by short hash
([#519](https://github.com/trulsjo/grado-factorio-tools/issues/519)). By that ticket's account, on
trulsjo/realistic-fusion-refreshed#894 a commit made with `git commit -F .git/COMMIT_EDITMSG`, after
`pre-commit` had refused the one before it, took the message of the commit before that, as git
writes that file only after `pre-commit` has run. Two that share a subject on purpose each say what
they alone do, or are squashed. A `Merge …` and a `Revert "…"` subject are exempt: git gives two
merges of one branch into another the same one, and so two reverts of a commit that was applied
again between them (Truls, 2027-01-01, PR #693).

## Invisible characters

**No format character**, a character of Unicode category Cf, as U+FEFF, U+200B to U+200F or
U+2060, on any line of the message, the subject included, and in a pull request's title (#562).
Each reads as nothing, so only a close reader finds it, and a commit below the tip keeps it on
`main`: on PR #522 a U+FEFF typed as a regex escape landed as the character itself in `23796ec`'s
message, and no check saw it (#530). Allowed are U+200D, the joiner inside an emoji, only between
two characters outside ASCII, and U+FE0F, the variation selector in ♻️, which is no Cf. U+FEFF is
refused as the first character too (Truls, 2026-12-06, on #562), and so is a message file that
opens with a UTF-8 byte-order mark, EF BB BF: the check takes the mark off when it reads the file,
but git stores it as the message's first character, U+FEFF, which `-Range` then refuses (Truls,
2026-12-07, PR #566's review, J). The check reads a format character as `scripts/pr-body-check.ps1`
reads one in a body, from `scripts/format-character-lib.ps1`.

## Citing a ticket

**A ticket is cited with a `Refs #N` footer**, `Refs OWNER/REPOSITORY#N` for another
repository's. A closing keyword before an issue reference, as `Closes #N`, `Fixes: #N` or
`resolved OWNER/REPOSITORY#N`, is refused on any line of the message, the subject included, and
in a pull request's title (#472). Every repository here merges by rebase, so each commit reaches
`main` with its message as written, and GitHub closes the issue a closing keyword in it names,
whatever the pull request's body decided. What a merge closes is said by the `Closes #N` lines
of the pull request's body alone. The check reads a closing keyword as `scripts/pr-body-check.ps1`
reads one in a body, from `scripts/closing-keyword-lib.ps1`.

On trulsjo/grado-factorio-modpack's PR #431 (2026-11-15), a review finding offered Truls the
choice to hold that body's `Closes` line for trulsjo/grado-factorio-modpack#430 until he ruled on
it. Had that ticket's commit kept the `Closes #430` footer its session first wrote, holding the
body's line would not have kept the ticket open (grado-factorio-tools#472, by that session's
account).

## Breaking changes

Put `!` before the colon *and* a `BREAKING CHANGE:` footer explaining the migration.

The check asks for both or neither (#282). A footer is a body line opening `BREAKING CHANGE:` or
`BREAKING-CHANGE:` in upper case, as `scripts/breaking-lib.ps1` reads one, and that library lists
a commit with either half as breaking. So a body line that only names the token must not open
with it: wrap the line around it, or the check refuses the commit for its missing `!`. A subject
the check skips, below, is not asked: git's `Revert "…"` of a `!` commit carries the `!` with no
footer, and the library lists it.

**What counts as a breaking change is each repository's own**, and stays in its `CLAUDE.md`.
This page owns the mechanism; the definition is domain knowledge, and this repository's rule is
that one mod's domain does not live here. A mod repository's answer is save compatibility; a
modpack's is a dependency change an existing save cannot survive; this repository's is a
consuming repository's interface. Three different rules, one `!` and one footer.

## Example

Illustrative. The SHA is a placeholder, not a commit in any repository.

```
🚚 refactor(pack): adopt pack-mods.ps1 from the mod repo

Moved from realistic-fusion-refreshed at 4fc73cf, so the modpack can
pack through it too. Removed there in the same change; no copy is
left behind.
```

## What the check is blind to

A gate that overstates its coverage is worse than no gate, so:

- **No PowerShell, no gate at all.** The hook reports that the message was not checked and lets the
  commit through. Same when the check cannot be resolved — a renamed script, or an uninitialised
  submodule in a consuming repository. This is the largest blind spot and it is deliberate: a
  machine that was never going to run the gates is not blocked by them.
- **Imperative mood.** Not mechanically checkable, and not checked. "adds a gate" passes.
- **Whether the type is the right one.** `feat` on a bug fix is accepted.
- **Whether the scope means anything.** With no `-ScopeFile`, any non-empty text without
  parentheses in it is accepted; `()` and a scope containing parentheses are rejected, but by the
  format rule rather than by anything that knows what a scope is. With one, the scope has to be
  listed and nothing more: `pack` on a commit that touches only the resolver is accepted.
- **What a body says.** The check asks a body for the blank line above it, for lines that wrap,
  under *Citing a ticket* above for no closing keyword before an issue reference, under *Invisible
  characters* for no format character, and for the `!` and a footer together or neither, as the
  section after it says. It does not
  read what the body tells: one that cites no ticket passes, and so does one that cites an earlier
  pull request or the session from memory, unmarked, or walks through what happened step by step.
  Nor what a footer says, nor a footer in lower case, which is prose to the check and to the
  library alike.
- **Trailer lines are exempt from the 72-character body rule.** A `Key: value` block at the end of
  the message is skipped, because `Co-Authored-By:` and `Claude-Session:` end in an address or a
  URL that cannot be broken, and git parses that block by position.
- **A line whose longest single word exceeds the limit passes.** No wrapping makes it fit, and
  flagging it would only teach people to ignore the gate. A bare long URL is the real case.
- **`fixup!`, `squash!`, `amend!`, `Merge …` and `Revert "…"` subjects skip every rule but
  three**, because git writes or rewrites them rather than a person. A closing keyword before an
  issue reference is refused in such a message too: it closes the issue all the same. So is a
  format character, which reaches `main` all the same. And so, with `-Range`, is a subject that
  repeats an earlier one's: two fixups of one commit are refused until they are squashed. A
  `Merge …` and a `Revert "…"` subject skip this third rule too.
- **A repeated subject outside one `-Range`.** A message file and a title are checked alone, so the
  `commit-msg` hook lets a repeat through, and `-Range` does not compare its commits with those
  before it. Nor is a subject that differs in case, punctuation or emoji taken for a repeat.
- **An invisible character that is not Cf**, as a no-break space. The tag characters of a
  subdivision flag are allowed: just after U+1F3F4, one to six tag digits or small tag letters,
  then the cancel tag, U+E007F (Truls, 2026-12-07, PR #566's review, I). A tag character anywhere
  else, and U+1D173 to U+1D17A, are refused (Truls, 2026-12-06, on #562).
- **Comment lines are skipped, with the repository's comment character.** That is
  `core.commentChar`, or `core.commentString`, read where the check runs, and `#` when neither is
  set. With `auto` it is read off git's own instruction or scissors line, and is `#` where the
  message has neither, as in a stored one. With `;` a `#` line is the
  author's and is measured. Lines from a scissors line written with that character down are
  skipped too. Git keeps comment lines when it does not strip them, as in `git commit -F` with no
  editor, so there a comment line is stored that the check did not read
  (grado-factorio-tools#145). One rule reads it all the same: with `-Range`, a stored message is
  read whole for a format character, every line git kept (#562).
- **This page.** The type table and the situational list are literals in `scripts/commit-check.ps1`,
  and the script's header restates several of these rules in prose — so this convention has three
  homes, not two, and none is compared against another. Deliberate, and reasoned in
  [ADR 0002](adr/0002-the-commit-convention-is-declared-in-one-document.md).
