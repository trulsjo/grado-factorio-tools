# Code review rules

**This page holds the review rules the repositories that link to it share**: what the threshold
does, the prose checks every review makes, and the states of git a reviewer tries on a script or a
recipe that calls it. How and when a review runs is on
[`docs/code-review-procedure.md`](code-review-procedure.md), not on this page.
Each repository's `docs/agents/code-review.md` links this page and names its threshold.

Ruled by Truls on 2026-11-06 in
[*Rulings: code review rules*](https://github.com/trulsjo/grado-factorio-tools/issues/327),
rulings 1 and 2, with the threshold worded by
[*Rulings: a shared code review procedure*](https://github.com/trulsjo/grado-factorio-tools/issues/332),
ruling 7. Gathered from four review pages, read 2026-11-06: trulsjo/grado-factorio-tools's
*What is reported* and its `docs/agents/code-review-prose.md` (the quantifier check) at
`e70669f`, trulsjo/grado-factorio-modpack's *The threshold gates the comment, not the report*
and *Review the prose, not only the code* at `987e638`, and trulsjo/realistic-fusion-refreshed's
*The verdict sorts the comment, not the report* and *Review the prose, not only the code* at
`9fd78b5`. Two checks under *Prose* were ruled by Truls at triage on 2026-11-07: the stub check
at [#369](https://github.com/trulsjo/grado-factorio-tools/issues/369#issuecomment-6704506057),
with a sibling read at a commit of its own `main` by
[a later comment](https://github.com/trulsjo/grado-factorio-tools/issues/369#issuecomment-6706987161),
its trigger widened to a change that writes or rewrites a stub by
[#468](https://github.com/trulsjo/grado-factorio-tools/issues/468), ruled at triage on 2026-11-16,
and the question of whether a cited check could have failed at
[#370](https://github.com/trulsjo/grado-factorio-tools/issues/370#issuecomment-6704506905). The
rule on a guard deleted as dead was ruled by Truls's filing of
[#401](https://github.com/trulsjo/grado-factorio-tools/issues/401) on 2026-11-08. *A script or a
recipe that calls git* was ruled by Truls at the triage of
[#630](https://github.com/trulsjo/grado-factorio-tools/issues/630) on 2026-12-22, and the check of a
sentence about earlier behaviour, under *Prose*, at the triage of
[#521](https://github.com/trulsjo/grado-factorio-tools/issues/521) on 2026-12-28,
with what a turn after the review does for it on 2027-01-01, recorded in
[a comment on PR #695](https://github.com/trulsjo/grado-factorio-tools/pull/695#issuecomment-8280027875).

## The threshold sorts the comment, not the report

**The threshold is the grade at which a finding must be fixed.** Each repository names its own
value beside its link to this page: a score, a verdict, or every finding.

- **Every finding is reported, whatever its grade**, a verifier's verdict included. The threshold
  decides what must be fixed, and where a review posts more than one comment, which comment lists
  the finding. It does not decide what the person who ran the review is told, nor what reaches the
  pull request.
- **A review that posts nothing must still say what it set aside**: each finding, its grade, and
  whether it was verified. A silent pass and a filtered pass must never look the same.
- **A finding is not re-graded to move it across the threshold.** Where it matters more than its
  grade says, the review says so beside it, and a human decides. A grade raised to route around
  the threshold destroys the only signal the grade carries.

## Prose

Whether the sentence beside a number says what the number says is a review's job. Each repository
keeps its own prose checks beside its link to this page; these are shared.

- **Check every number in prose against a number in the diff, and do the arithmetic.** Not "does
  this look plausible": add it up, multiply it out. A count, a percentage, a tally of kept,
  replaced and dropped: each is a claim with an arithmetic answer.
- **Treat a quantifier as an instruction to list every case.** "Every", "none", "the only one", "no
  replacement was found": a claim about all or none of a set is checked by walking the set, never
  by agreeing with its tone. A fix that adds a figure walks again every quantifier that covers the
  place it lands, and a fix that rewrites a sentence about a set walks the set again. A sentence
  with no quantifier word can still speak of every member: "the uncommitted files are not in the
  clones" is about each state a file can be in.
- **Test a sentence about what the code did before by running the earlier code**, not by reading
  the new. It covers any such sentence, a fix's or not, in the change, in its commit messages or in
  the pull request's body: each case the sentence covers is run on the code from before the change
  it speaks of, and on the new code too where the sentence compares the two, as one with "still" in
  it does. Each case that cannot be run is reported as not run, with the reason, and
  not as confirmed. **A turn after the review runs nothing for this check**, whether it confirms a
  fix or reads a later commit that fixes no finding: it reads, in the commit's body, or in the pull
  request's body where a fix or a later edit is made there, what each run showed, and reports each
  case with neither a result nor a "not run" and its reason, and each result the sentence does not
  agree with. The body of trulsjo/grado-factorio-tools's PR #587 said "A command the hook refused
  before is still refused"; a reviewer ran both versions and found a command that `main` refused and
  the branch let through
  ([its comment](https://github.com/trulsjo/grado-factorio-tools/pull/587#issuecomment-7648616795),
  finding A).
- **When the change edits a shared page, read every stub page that links it against it.** The
  stubs are the hits of `git grep -l <the page's file name>`, run in this repository on the
  change and in each sibling at a commit of its `main` cited with its date, whose stubs link
  the page through the pin. A stub sentence that narrows, widens or repeats the shared page is
  a finding: no gate can read it. On trulsjo/grado-factorio-tools's PR #368 two stubs narrowed
  the pages they link, one naming a single way to name a branch commit where three are allowed,
  and one reporting only the findings that survived verification. The PR's own review missed
  both, and the review panel found them
  ([its comment](https://github.com/trulsjo/grado-factorio-tools/pull/368#issuecomment-6703616741),
  findings A and B).
- **When the change writes or rewrites a stub page, read that stub against each shared page it
  links**, at the pin the stub links through, for the same finding: a stub sentence that
  narrows, widens or repeats the shared page. On trulsjo/grado-factorio-modpack's PR #428, which
  wrote two stubs and edited no shared page, a sentence carried word for word into the review
  stub, "Every other surviving finding goes in a second comment", had stood on the old page
  under "Report every finding that survived verification". In the stub it narrowed this page's
  "Every finding is reported, whatever its grade". The PR's pre-PR review missed it; the plugin
  pass found it and its verifier graded it 72, short of 80, because the check above opens "When
  the change edits a shared page"
  ([its record](https://github.com/trulsjo/grado-factorio-modpack/pull/428#issuecomment-6884289030)
  and [the class](https://github.com/trulsjo/grado-factorio-modpack/pull/428#issuecomment-6884347765),
  both read 2026-11-16).
- **For every check the pull request cites as passing, ask whether it could have failed on this
  change.** A check that reads none of what the change touched passes whatever the change does,
  and citing it is a finding, even with its passing run shown. For code a revert answers the
  question. For help text, prose or configuration no revert applies, so the reviewer names what
  the check reads, whether that includes the change, and what in the change it would have
  refused: a check that reads the file and refuses nothing the edit could break is no evidence.
  On trulsjo/grado-factorio-tools's PR #368 the body cited `pr-body-check.ps1 -SelfTest` for an
  edit to that script's help text, and the self-test reads no help text. All three panel
  reviewers found it
  ([their comment](https://github.com/trulsjo/grado-factorio-tools/pull/368#issuecomment-6703616741),
  finding G), and the PR's own review did not.
- **A guard or branch the change deletes as dead carries two things**: a reason no input reaches
  it, read from the code, and a run of the same check or script before and after the deletion,
  over the same inputs, with the same output. A deletion lacking either is a finding. A
  revert that passes the self-test is no evidence of either: a live guard with no case passes
  the same way. Fixing trulsjo/grado-factorio-tools's PR #395's panel finding I
  ([its comment](https://github.com/trulsjo/grado-factorio-tools/pull/395#issuecomment-6725858356)),
  the session first meant to delete four guards of `strict-list-check.ps1` on their passing
  reverts alone, until a side agent raised it.

## A script or a recipe that calls git

**Where the change adds or alters a script that calls git, or a recipe on a page that does, the
reviewer runs it against each input below**, or says why one does not apply. This is the reviewer's
work, and not asked of the session that wrote the change. It is done once in a review: where lanes
share the change, by the one that looks for bugs, and not in a turn that confirms a fix. Each run is
on repositories made for it in a scratch folder, never in a checkout someone works in. A git setting
to try stands in a file there, which `GIT_CONFIG_GLOBAL` names for that run, and a variable is set
for that run alone: the reviewer's own settings and environment are left as they are. Of the review
panel's 60 findings on trulsjo/grado-factorio-tools's PRs #617 to #624, 11 were shown by one of
these inputs (#630's count); each input names the findings that showed it, by pull request and by
letter in its combined review comment.

- **The user's own git settings**, as an attributes file or `submodule.recurse`: what the script
  writes or lists must not change with one it does not mean to read (#617 A, #623 E).
- **Git's environment variables**, as `GIT_ATTR_SOURCE`: a run must neither fail nor answer
  otherwise for one the script does not mean to read (#617 C).
- **A git that crashes or fails**: its exit code must not read as an ordinary answer (#617 B,
  #623 D).
- **A step that fails**: nothing that rests on it may run (#622 A).
- **A folder inside another repository, a bare repository, and a clone with a broken `.git`**: the
  first two must not be taken for a checkout of their own, and the third must be named, not left out
  with no word (#623 A, K and M).
- **A tag that has the branch's name, and no such branch**: the run must fail, and not read the tag
  as the branch (#623 B).
- **A file git cannot parse**, as a broken `.gitmodules`: the run must name it, and not exit as if
  all was read (#623 C).

The report names each input run, with what it gave, and each that does not apply, with why. What is
found is graded as the repository grades any finding, so a case no one is likely to meet can be
left, with the reason.
