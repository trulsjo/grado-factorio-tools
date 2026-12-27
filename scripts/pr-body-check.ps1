<#
.SYNOPSIS
    Checks a pull request body for five things: a commit it cites that is not on the main branch, a
    closing keyword that is not a `Closes #N` line, a format character, the pr template's three
    headings, and its four markers. Exit 0 means each word in the body that names a commit of this
    repository names one that is an ancestor of origin/main, no line holds a closing keyword before
    an issue reference unless the line is `Closes #N` alone, no line holds a character of Unicode
    category Cf but those A FORMAT CHARACTER below allows, `## Summary`, `## Evidence` and
    `## Merge Danger` each stand once, in that order, and **Before:** and **After:** stand under
    `## Evidence` and **Door:** and **Blast Radius:** under `## Merge Danger`; exit 1 names each
    commit, each line, each format character, each heading and each marker that fails that. With
    -CiteSiblings, a sixth: each statement about a sibling repository carries a commit and an ISO
    date, and exit 1 names each sentence that does not. With -RequireSummaryVisual, a seventh:
    `## Summary` holds a fenced or an indented code block, and exit 1 says so where it holds none.
    With -CheckRuns and -Head, an eighth: each run of the check workflow the body cites ran on the
    head and passed its check.ps1 step on every job, and exit 1 names each run that did not. With
    -CheckClosing, a ninth: no other open pull request of the repository closes an issue the body
    closes by a `Closes #N` line, and exit 1 names each that does, or says the open pull requests
    could not be listed. With -MaxLineLength, a tenth: no prose line of the body is longer than the
    limit, by markdown-check.ps1's rule, and exit 1 names each line that is, and
    markdown-rewrap.ps1. With -RequireRevertList, an eleventh: a body with a table of reverts holds
    a revert list, or a revert-run.ps1 command that writes its own, and exit 1 names each such
    table's line where it holds neither. With -CheckMarkdown, a twelfth: markdown-check.ps1 -Body
    has no finding on the body, a line's length aside, and exit 1 names each it has. With -Fragment,
    the template's headings, markers and Summary are not checked, and exit 0 says nothing of them.

.DESCRIPTION
    WHY (grado-factorio-tools#96). Pull requests here are rebase-merged, which rewrites every SHA on
    the branch, so a body that cites a branch commit cites something the merge deletes.
    docs/pr-body-convention.md says a branch commit is never cited by its hash, and a SHA only once
    it is on main. On PR #94 (2026-10-09) the body cited a commit of its own branch and a reviewer
    found it; a fixed pattern is a check's work.

    WHAT IT READS. Every word of 7 to 40 hexadecimal characters, in either case, with no letter,
    digit or underscore against it, wherever it stands: prose, a code span, a fenced block, an
    address. Each is asked of git as a commit. One that names a commit is on main when
    `git merge-base --is-ancestor` says so. A word of digits alone is read like any other, since an
    abbreviated SHA can be all digits; a count or a run id is passed over unless it happens to
    abbreviate a commit here. A run id is read as a run with -CheckRuns, below.

    WHICH REPOSITORY, AND WHICH main (#655). The one it is run in, whatever GIT_DIR or another of
    git's repository variables says: git-environment-lib.ps1 clears them for the run and puts them
    back after it. With no -Main, the remote-tracking branch, by its full name, so a tag named
    origin/main is not read in its place.

    A CLOSING KEYWORD THE AUTHOR DID NOT MEAN (grado-factorio-tools#112). GitHub closes an issue
    when a pull request merges with a closing keyword before a reference to it anywhere in the body.
    PR #105 (2026-10-11) said "No ticket is closed: #103" and GitHub listed #103 as an issue the
    merge would close. docs/pr-body-convention.md asks for one `Closes #N` line per ticket closed,
    so a keyword before a reference anywhere else is a mistake or a second way of saying that line.
    Reported, with its line: a closing keyword in any case, then a colon or a space or both, then
    `#N`, `OWNER/REPOSITORY#N` or the address of an issue on github.com. A line that is `Closes #N`
    and nothing else is passed over. The keywords, the colon and the first two forms are those of
    https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/linking-a-pull-request-to-an-issue
    as read on 2026-10-12. This reads wider than that page shows: a space before the colon, and none
    after it. The address is not on the page and GitHub closes on it: the merged
    zen-browser/desktop#15894 has four such lines and lists those four issues as closed by it
    (`closingIssuesReferences`, read 2026-10-12). The reading is closing-keyword-lib.ps1's, which
    commit-check.ps1 loads too (grado-factorio-tools#472). This half is a second job in one script,
    because CI and a session already hand this script every body; it reads the text alone and asks
    git nothing.

    A FORMAT CHARACTER (grado-factorio-tools#563). On PR #522 a U+FEFF typed as a regex escape
    landed as the character itself in the body's Commits line, and a reviewer found it a turn late:
    it reads as nothing. Reported, with its line, its column in UTF-16 code units and its code
    point, as `U+FEFF`: each character of Unicode category Cf, U+FEFF, U+200B to U+200F and U+2060
    among them, on any line, prose, a heading or a code block, with no switch and with -Fragment
    too. Allowed: U+200D, the joiner inside an emoji, only between two characters outside ASCII
    (Truls, 2026-12-06, PR #567's review, D); and U+FE0F, the variation selector in ♻️,
    which is no Cf. U+FEFF is refused first too: Get-Content takes a file's byte-order mark off
    before this reads it, so a U+FEFF left first is a character (Truls, 2026-12-06, PR #567's
    review, A). A body file that opens with a UTF-8 byte-order mark, EF BB BF, fails too, the mark
    named at line 1, column 1: whether gh sends it before the body is not shown (Truls, 2026-12-07,
    PR #567's review, K route 1). A file saved as UTF-16, with its own mark, is read and passes as
    any other, but that is this check's reading alone: what gh sends of such a file, its bytes as
    they are or the text read, is not shown, so the body posted may not be the text that passed
    (Truls, 2026-12-07, PR #567's review, P route 1). The reading is format-character-lib.ps1's,
    which commit-check.ps1 loads too (#562), by whole character and by code point, never a culture
    comparison, which skips U+FEFF. So a format character outside the Basic Multilingual Plane is
    seen too, as U+E0067, but for the tags of a subdivision flag (Truls, 2026-12-06, PR #567's
    review, B): just after U+1F3F4, one to six tag digits or small tag letters, then the cancel tag,
    U+E007F, as in England's flag; a tag after the cancel tag, or in a run with no cancel tag, is
    refused (Truls, 2026-12-07, PR #567's review, I, as #566's). The passing report says "No line
    holds a format character this rule refuses.", as an allowed one may stand there.

    THE PR TEMPLATE'S THREE HEADINGS (grado-factorio-tools#171). Truls ruled on 2026-10-19, in
    grado-factorio-modpack#320, that a pull request body carries the `mattpocock-skills:pr`
    template's `## Summary`, `## Evidence` and `## Merge Danger`, and that the ruling reaches
    realistic-fusion-refreshed too; on 2026-10-20, triaging #171, that it holds here as well. The
    rule is the modpack's, ported from its Get-DraftProblem (scripts/pr-body.ps1 at 0a58b02, read
    2026-10-20) so that the repositories read one definition. A heading is its line exactly, case
    and all, from the first column, with trailing whitespace allowed: spaces, tabs, and the carriage
    return of a CRLF line. A line inside a fenced block is not one. Each of the three stands once,
    and then in that order. Each missing one and each repeated one is reported by name, a repeat
    with its count; with none missing or repeated, a wrong order is reported as found. Other
    sections may stand before, between and after them. An empty body lacks all three and fails. This
    third job reads the text alone and asks git nothing.

    THE PR TEMPLATE'S FOUR MARKERS (grado-factorio-tools#185). A body written by hand to the three
    headings alone passed the third job: realistic-fusion-refreshed#743 and
    realistic-fusion-refreshed#747 held none of the template's markers (read 2026-10-21). Truls
    ruled on 2026-10-21, on #185, that the check reaches them, and that a change with nothing to
    show says none after **Before:** and **After:**. A marker is its text exactly, `**Before:**`,
    `**After:**`, `**Door:**` or `**Blast Radius:**`, case, asterisks and colon and all, anywhere in
    a line under its own heading: from that heading's line to the next line that begins `## `. A
    line in a fenced block, by the fence rule above, is not read. Each marker missing is reported
    with its heading; a heading that is missing has its markers reported missing too. A body written
    before #185 may fail it: merged #184's Evidence writes `**After, on the branch:**`, which is not
    the marker. A merged body is not checked again unless it is edited: body.yml runs on `edited`
    and does not ask whether the pull request is merged. This fourth job reads the text alone and
    asks git nothing.

    A STATEMENT ABOUT A SIBLING CARRIES ITS COMMIT AND ITS DATE, WITH -CiteSiblings
    (grado-factorio-tools#177). docs/agents/code-review-prose.md held a body to this, and only a
    review's prose lane read it, after the pull request was open: PR #174's body said "No sibling
    calls it until its pin moves", which that lane found. Truls ruled on 2026-10-20, on #177, what
    is read. A sentence is a statement when it names grado-factorio-modpack or
    realistic-fusion-refreshed, or holds the word "sibling" or "siblings" as a word of its own, in
    any case. So does one holding "modpack" as a word of its own, in any case, or "RFR" as one, in
    capitals (Truls, 2026-10-25, #229): PR #228's first body said "The modpack's staged sets all
    declare `2.0`" with no commit and no date. A letter, digit, - or _ on either side makes either
    part of another word, as in resolve-modpack. So "a modpack", about modpacks in general, is held
    too: it needs a commit and a date, or a rewording. Neither short spelling is read in a code
    span, a run of backticks to the next run of the same length (Truls, 2026-10-26, #234): PR #231's
    body, about this check, could not name the two spellings without a commit it had no source for.
    The full names and "sibling" are read in a code span too, so a sibling named only there is still
    seen. A bare reference to a sibling's ticket or pull request, `grado-factorio-modpack#337` with
    or without `trulsjo/` before it, is taken out first, so a sentence holding only that is none. A
    statement carries a commit and an ISO date: a word of 7 to 40 hexadecimal characters with a
    digit among them, and a YYYY-MM-DD. The rule is this repository's, so it is asked for: both
    siblings run this script on their pull request bodies, from their pin (grado-factorio-modpack's
    check.yml at dcb10df and realistic-fusion-refreshed's gates.yml at 9f3504f, read 2026-10-20),
    and a run there that does not ask checks what it did before (Truls, 2026-10-20). This
    repository's CI asks, and so does the command before `gh pr create` in
    docs/agents/issue-tracker.md. The reading is cite-lib.ps1's, which cite-check.ps1 loads too, to
    hold the Markdown lines a pull request adds to it (#583).

    `## Summary` HOLDS A VISUAL, WITH -RequireSummaryVisual (grado-factorio-tools#264). The
    `mattpocock-skills:pr` template's Summary is a diagram, a diff sketch or a tree, and each of the
    skill's examples is a code block. The Summaries of PRs #249 to #252 and #257 held none, 251 to
    438 words of prose each (2026-10-26). A visual is a fence that opens under the heading, by the
    fence rule below, or an indented code block there, by the rule the sibling statements are read
    by: a code span in a sentence is none, unless the line opens with one, which the fence rule
    takes for a fence; nor is a line indented under a list item, nor a block under another heading.
    A missing `## Summary` is the headings' job and is not reported again here. The rule is asked
    for, at Truls's word (2026-10-26, #264): on by default it would fail a consuming repository's
    body whose Summary holds no code block, a breaking change to that repository's interface. This
    repository's CI asks, and so does the command before `gh pr create` in
    docs/agents/issue-tracker.md. Whether the visual is the smallest one that makes the point is a
    reader's call.

    A CITED RUN OF THE CHECK WORKFLOW IS ON THE HEAD, WITH -CheckRuns AND -Head
    (grado-factorio-tools#455). docs/agents/issue-tracker.md asks a body to cite check.ps1 by CI's
    run on the pull request's tip; PR #452's body cited a local run, then a run on a tip that had
    since moved, and its review found each by hand. A cited run is a run id the body gives in one of
    two forms: the address of a run of this repository, github.com/<owner>/<name>/actions/runs/<id>
    with what origin names on github.com, in any case; or the word `run`, or `run id`, then nine
    digits or more, as "run 43513588892" or "CI's run 43513588892". Passed over: an address of
    another repository's run, a number alone, one of fewer than nine digits, `run` inside a longer
    word, as "rerun", and an id after `databaseId`, the form docs/pr-body-convention.md gives a run
    that shows something else than the check passing, as a failure the change mends (#638; Truls,
    2026-12-24, on PR #642's review, B). Each cited run is read with
    `gh run view <id> --json headSha,workflowName,jobs` and fails the body, named, where gh cannot
    read it, where it is not of the check workflow, where it ran on a commit other than -Head, or
    where the step that runs scripts/check.ps1 did not conclude success on every job. The workflow's
    name and that step's are read from .github/workflows/check.yml at the repository's top, so a
    rename is followed; that path is fixed, so a repository whose workflow is in another file, as
    realistic-fusion-refreshed's gates.yml at 9f3504f (read 2026-10-20), gets an error under
    -CheckRuns, naming the file it looked for. The self-test stands gh in; the read through gh
    itself is not in it. The run's other steps are not read, and nor is its conclusion (Truls,
    triage of #455): until #627 the body check was a step of the same run, so after a push it failed
    on the body citing the run before, and the run's conclusion would have held the body to its own
    verdict. Every cited run is held to the head, so a body that cites an earlier commit's run
    beside the head's fails (the same ruling). With no -Head, as on `gh pr create` before CI has
    run, no run is read, the run passes and says so. It is asked for: a consumer that does not ask
    checks what it did before (the same ruling). This repository's CI asks, with the event's head,
    and so does the refuse-pr-body.ps1 hook on `gh pr edit`, with the head gh names. The reading is
    cited-run-lib.ps1's, which push-body-check.ps1 loads too, to hold the body to the commit a push
    sends before it leaves (#487).

    NO OTHER OPEN PULL REQUEST CLOSES AN ISSUE THIS ONE CLOSES, WITH -CheckClosing
    (grado-factorio-tools#463). PR #460 was opened on 2026-11-14 with `Closes #362` while PR #459,
    open, closed #362 too and carried the same commit; neither body named the other, and its review
    found it. Two open pull requests that close one ticket carry its change twice, and whichever
    merges second conflicts with the first or closes the ticket again. The body's issues are its
    `Closes #N` lines: a closing keyword anywhere else already fails it, above. Each other open pull
    request's are read as GitHub reads them, its `Closes #N` lines and every closing keyword before
    a reference by Get-ClosingKeyword's rule, of which a reference to an issue here counts: `#N`, or
    `OWNER/NAME#N` and an issue's address where OWNER/NAME is what origin names on github.com. The
    open pull requests are listed with `gh pr list --state open --limit 1000 --json number,body`,
    which is taken to list drafts too: gh 2.104.0's `gh pr list --help` (read 2026-11-14) gives
    `-d, --draft` as "Filter by draft state", and no default that leaves drafts out. Not measured:
    no draft was open to list.
    Each issue the body closes that another closes fails it, naming both; so does a list gh cannot
    give, with gh's message, as a run gh cannot read does under -CheckRuns (Truls, 2026-11-14, on
    #463). A body that closes nothing lists nothing. -PullRequest names the pull request the body
    belongs to, which is left out; with none, as on `gh pr create`, every open one is compared. It
    is asked for, as -CheckRuns is: a consumer that does not ask checks what it did before. This
    repository's CI asks, with the event's number, and so does the refuse-pr-body.ps1 hook, with
    the number gh names on `gh pr edit`.

    NO LINE OVER THE LIMIT, WITH -MaxLineLength (grado-factorio-tools#483). PR #477's body went out
    twice with prose lines over 100 characters: its session chained markdown-check.ps1
    -MaxLineLength by hand, and the chain was missing the check once and gated on the wrong exit
    code once. The rule is markdown-check.ps1 -Body -MaxLineLength's, not a copy of it: the body's
    findings at the limit are asked of Test-Markdown in markdown-lib.ps1 and the long lines alone
    are this switch's, so what that check counts, passes over, and says of a line is said here, and
    the failure line names markdown-rewrap.ps1 as that check's does, through the same
    Get-RewrapHint. That check's other findings, as a relative link, are -CheckMarkdown's, below: a
    body that fails one passes this switch. A body given by -Body has no file, so the rewrap's
    command names none. A long line in the block a body opens with, from its first `---` to the next
    or to its end, is named as rewrapped by hand, as that check names it: the rewrap reads a file,
    and leaves the block as front matter. The rewrap's command is named for the other long lines
    alone.
    With no limit, no length is checked, so a consumer that does not ask checks what it did before.
    This repository's CI passes 100, and so does the refuse-pr-body.ps1 hook as wired here.

    MARKDOWN-CHECK.PS1'S OTHER FINDINGS, WITH -CheckMarkdown (grado-factorio-tools#639). PR #632's
    body held a command with a backtick in a code span of one backtick, so GitHub showed code and
    prose swapped to the end of the item: markdown-check.ps1 -Body fails that, and nothing ran it on
    a pull request's body. With this switch each finding that check has on the body, an open code
    span or emphasis, a broken table row, a figure split across a line end or a relative link among
    them, fails it, with the line and that check's own words, by the same Test-Markdown call as the
    long lines. A line's length is -MaxLineLength's alone: with both switches each finding is told
    once, and with this one alone no length is checked. The two read a body's text alike, but for a
    body with no text, or blank lines alone: markdown-check.ps1 refuses it as nothing checked, and
    here the template's headings fail it, or, with -Fragment, nothing does. What the rules see, and
    do not, is in that check's header, under WITH -Body. Truls ruled at the triage, 2026-12-23,
    changing his ruling 2 on #386, which left these rules off a pull request's body. It is asked
    for, by a switch of its own, as a consumer that gives -MaxLineLength has its checks unchanged.
    This repository's CI asks, and so does the refuse-pr-body.ps1 hook as wired here.

    A TABLE OF REVERTS HAS THEIR LIST, WITH -RequireRevertList (grado-factorio-tools#628). A body
    that shows what each revert did and leaves out the list cannot be run again by its reader. The
    review panel found it by hand on five of the eight PRs #617 to #624. A table of reverts is one
    whose header row's first cell is `Revert` or `Reverted` alone, in any case, as revert-run.ps1's
    own table opens. Its row is told by the delimiter row under it, which has as many cells and is
    more than a run of dashes: GitHub shows no table for unequal cells, and a heading for a line
    over dashes alone. What passes every such table of the body is a code block with a line holding
    `Reverts = @(`, its key quoted or not, the opening of the list revert-run.ps1 -List reads; or a
    revert-run.ps1 command with -Defaults or -Conditions, which write their own reverts, in a code
    span, over more than one line or not, or on one line of a code block. A code block is a fenced
    one or an indented one, by the rules the Summary's visual is read by, and a table inside one is
    text shown, not a table of the body. `Reverts =` in prose, a code span of it too, is no list.
    That one is there is checked, not that it covers each row (Truls, 2026-12-22, on #628). It is
    asked for, by the same ruling: a consumer that does not ask checks what it did before. This
    repository's CI asks, and so does the refuse-pr-body.ps1 hook as wired here.

    TEXT THAT IS NOT A WHOLE BODY, WITH -Fragment (grado-factorio-tools#509). A reviewer's report
    pasted into a body, or a comment, carries no template, so it failed on the headings and markers
    whatever else it held: in trulsjo/grado-factorio-modpack#437 a pre-PR reviewer's report named
    branch commits and quoted a closing keyword, and had no check to run on itself. With -Fragment
    the template's headings and markers are not read, nor -RequireSummaryVisual's Summary; every
    other job runs as without it, a format character's included, each switch given as asked. The
    summary line says the template was not checked. The refuse-pr-body.ps1 hook does not give it: a
    comment there is held to markdown-check.ps1 -Body alone, since a comment cites a branch commit
    by design, as a review panel's does before its IDs are switched, and a closing keyword in a
    comment closes nothing (Truls, 2026-11-20, on #509).

    A SHALLOW CLONE IS REFUSED, and nothing is checked: there an ancestor cannot be told from a
    commit whose history was cut off. CI therefore fetches the whole history for this. Whatever else
    git cannot answer fails the run too; nothing passes for not having been asked.

    WHAT IT CANNOT SEE. A word that names no commit in this clone is counted, said to be unchecked,
    and passes: a commit of a sibling repository, or one from before a rebase that a fresh clone no
    longer holds. Run locally, origin/main is as this clone last fetched it, so a commit that
    reached main since is reported. A commit cited by fewer than 7 characters is not read. Whether a
    commit on main is the one the prose means. Anything else a body says. Of closing keywords: one
    GitHub adds after that date. One in a commit message, which GitHub reads too: commit-check.ps1
    refuses it (#472). A
    keyword with its reference on the next line, or with markup or a link's bracket between the two;
    whether GitHub closes on those was not measured. Whether a `Closes #N` line names the ticket the
    pull request is for. And a keyword in a code span or a fenced block is reported like any other:
    the page does not say GitHub passes over one there. And a word is asked of git as a name, so a
    branch or a tag whose name is 7 to 40 hexadecimal characters answers for the commit it points
    at. Of the headings: what stands under each, and any section a repository names itself, such as
    where its review stands. An indented heading, one closed with `##`, or an underlined one is
    taken as missing, though GitHub renders each as a heading. One in an HTML comment is taken as a
    heading, though GitHub shows none. A fence is any line of optional spaces then three backticks
    or three tildes, at any indent, and the next such line closes it, whichever of the two it uses
    and however long. CommonMark reads an indent of four or more as code, closes a fence only with
    its own character at least as long, and reads a backtick line with a backtick after its opening
    run, such as a code span, as no fence. So the check can be wrong both ways. A fence line in an
    indented code block, or a line opening with a code span, hides every heading after it until the
    next fence line. A fence of one character inside one of the other, or a shorter fence inside a
    longer one, ends the outer fence early, and a heading inside it is counted. Of the markers: what
    follows each, so whether a marker says none or something true, and whether the line means it:
    one in a code span, or quoted in a sentence, counts. A section ends only at a level-2 heading,
    so a `# ` heading after `## Evidence` does not end it. A marker under a heading that stands
    twice counts under either. Of statements about a sibling: whether the commit and the date are
    the sibling's, or true. A sentence is cut where a . ! or ? is followed by a space and anything
    but a lower-case letter, so "e.g. A" ends one, and a commit cited in the next part is not
    counted, though not inside a code span; a paragraph's lines are joined, and a list item, a
    heading or a table row stands alone. A line in a fenced block is not read, by the fence rule
    above. Nor is an indented code block (#233): a line of four spaces or a tab and then text, after
    a blank line or at the start, with the indented and blank lines after it, a fence line among
    them. After a list item, an indented line is the item's and read, until a paragraph, heading,
    table row or fence starts at the margin. CommonMark asks instead whether the line is indented
    four past the item's content, so a code block in an item, six spaces in under `- `, is read here
    though GitHub shows it as code. So is an indented block in a block quote, one straight after a
    heading or a fence line with no blank line between, which CommonMark also reads as code, and one
    indented by a tab after fewer than four spaces. A sibling named by an address that holds its
    name is read as a statement. One named by its title is seen only through "modpack" in it, so
    "Realistic Fusion Refreshed" is not, nor is one named by any spelling but its name, the word,
    "modpack" and "RFR". A run id of 7 or more digits counts as a commit. Of cited runs: a run cited
    in any other form, as "runs 1 and 2" or a number alone, which is passed over; a sibling's run
    cited as `run` and its id, which is read as this repository's and fails as one gh cannot find,
    so cite it by its address; whether the run is the one the prose means, or what the prose says of
    it. A step that runs check.ps1 written over more than one line, or under no `name:`, is not
    found, and the run fails for it. Of issues another pull request closes: an issue closed by a
    commit message, which GitHub reads too; a reference to another repository, which is left out;
    two pull requests that share a commit but close no issue in common; a closing keyword GitHub
    reads that Get-ClosingKeyword does not, by the limits above; a pull request past the first 1000
    gh lists; and one opened after the check ran. Of tables of reverts: whether the list or the
    command is of the reverts the table shows, or lists any, as a code block that only mentions the
    command, `Reverts = @( )`, or a command given -List too, whose list is left out; one whose first
    header cell says more or other than the one word, markup round it too, as `**Reverted**`;
    reverts told with no table; a table in a block quote, on a list marker's own line or in HTML; a
    table shown in a fence inside another fence, as three backticks inside four, where the fence
    rule above reads the inner fence as the end of the outer, so the table is taken for one of the
    body and can fail it; a list whose `@(` stands on the line after `Reverts =`, which is not
    found; a list in an indented code block inside a list item, or in any code block inside a block
    quote, which is not found; and a revert-run.ps1 command in a code block continued on the next
    line, whose -Defaults or -Conditions stands there, which is not found, so the table fails.
    A tag that has the name -Main is given, as origin/main typed there, which git reads before the
    branch; or, with no -Main and no such branch, a tag spelled refs/remotes/origin/main, which git
    reads in its place.

.PARAMETER Path
    The file holding the body, as handed to `gh pr create --body-file`.

.PARAMETER Body
    The body itself. For CI, which has it in the environment: -Body "$env:PR_BODY". Under
    `pwsh -File` the quotes matter: with the variable unset, the unquoted form hands over no
    argument and the run fails. Called from a pwsh session, as CI calls it, either form passes.

.PARAMETER Main
    The branch a cited commit must be on, handed to git as typed. The remote-tracking branch
    origin/main unless said, by its full name, refs/remotes/origin/main.

.PARAMETER CiteSiblings
    Hold each statement about a sibling to a commit and an ISO date, as above. Off unless asked.

.PARAMETER RequireSummaryVisual
    Hold `## Summary` to a visual, as above. Off unless asked.

.PARAMETER CheckRuns
    Hold each cited run of the check workflow to -Head, as above. Needs gh, signed in to read the
    repository's runs. Off unless asked.

.PARAMETER Head
    The pull request's head commit, in full, for -CheckRuns. With none, no run is read.

.PARAMETER CheckClosing
    Fail the body for each issue it closes that another open pull request of this repository closes
    too, as above. Needs gh, signed in to read the repository's pull requests. Off unless asked.

.PARAMETER PullRequest
    The number of the pull request the body belongs to, for -CheckClosing, which leaves that one
    out. With none, as on `gh pr create`, every open pull request is compared.

.PARAMETER MaxLineLength
    Fail the body for each prose line longer than this many characters, 1 or more, as above.
    Without it, length is not checked. Below 1 a check is refused: exit 1, one FAILED line on
    stderr, and nothing read. -SelfTest does not read it.

.PARAMETER CheckMarkdown
    Fail the body for each finding markdown-check.ps1 -Body has on it, a line's length aside, as
    above. Off unless asked.

.PARAMETER RequireRevertList
    Fail a body that holds a table of reverts and neither their list nor a revert-run.ps1 command
    with -Defaults or -Conditions, as above. Off unless asked.

.PARAMETER Fragment
    Read the text as a fragment of a body, as a reviewer's report or a comment: the template's
    headings, markers and Summary are not checked, as above. Off unless asked.

.PARAMETER SelfTest
    Run the cases that hold the check to what this header says, naming each as it runs. Needs git,
    for fixture repositories in a temp directory. Their commits carry a fixed date, so the same
    script makes the same hashes and prints the same output on every run. Its git, and each process
    it starts, reads a global config of its own, empty (#544), so a value the machine's global
    config sets, as a core.hooksPath, is not seen by it.

    Most cases call the check in the self-test's own process, as starting the script takes about 3 s
    (#641). Such a case does not see how the command line binds a switch or the process's exit code,
    though its name may say the script is run: it reads the code the check gives, which the script
    exits with. Nor does it see a variable the check reads and never sets, where the self-test has
    one of that name. The cases that start the script hold each switch's way to the check, and an
    exit of 0 and of 1. No case sees which stream a line reaches, but for a refused -MaxLineLength.

.EXAMPLE
    pwsh -File scripts/pr-body-check.ps1 ../scratch/body.md

.EXAMPLE
    ./scripts/pr-body-check.ps1 -Body "$env:PR_BODY"

.EXAMPLE
    pwsh -File scripts/pr-body-check.ps1 ../scratch/body.md -MaxLineLength 100

.EXAMPLE
    pwsh -File scripts/pr-body-check.ps1 ../scratch/report.md -Fragment
#>

#Requires -Version 7
[CmdletBinding(DefaultParameterSetName = 'Path')]
param(
    [Parameter(ParameterSetName = 'Path', Mandatory, Position = 0)] [string] $Path,
    [Parameter(ParameterSetName = 'Body', Mandatory)] [AllowEmptyString()] [string] $Body,
    [Parameter(ParameterSetName = 'SelfTest', Mandatory)] [switch] $SelfTest,
    [string] $Main = 'refs/remotes/origin/main',
    [switch] $CiteSiblings,
    [switch] $RequireSummaryVisual,
    [switch] $CheckRuns,
    [string] $Head,
    [switch] $CheckClosing,
    [int] $PullRequest,
    [int] $MaxLineLength = 0,
    [switch] $CheckMarkdown,
    [switch] $RequireRevertList,
    [switch] $Fragment
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

. "$PSScriptRoot/git-environment-lib.ps1"

# It stands alone, calling no other function here: grado-factorio-modpack's pr-body.ps1 takes its
# text out of this file and runs it.
function Test-Body {
    <#  What the words of $Text that could be a SHA name in the repository at $Top, as @{ Off; On;
        Unknown }: the words naming a commit that is not on $Main, how many name one that is, and
        how many name no commit there.  #>
    param(
        [Parameter(Mandatory)] [AllowEmptyString()] [string] $Text,
        [Parameter(Mandatory)] [string] $Top,
        [Parameter(Mandatory)] [string] $Main
    )
    # The default is a full name, so that git reads the branch and never a tag origin/main, and
    # every reader knows it as origin/main (#655).
    $shown = $Main -replace '^refs/remotes/'
    if ((git -C $Top rev-parse --is-shallow-repository) -ne 'false') {
        throw "This clone is shallow, so a commit on $shown cannot be told from one whose history was cut off. Fetch the whole history (git fetch --unshallow)."
    }
    $null = git -C $Top rev-parse --verify --quiet "$Main^{commit}" 2>$null
    if ($LASTEXITCODE -ne 0) { throw "git cannot resolve $shown here, so nothing can be checked against it. Fetch it, or name the branch with -Main." }

    $result = @{ Off = @(); On = 0; Unknown = 0 }
    $words = [regex]::Matches($Text, '(?<![0-9A-Za-z_])[0-9a-fA-F]{7,40}(?![0-9A-Za-z_])') | ForEach-Object Value | Sort-Object -Unique
    foreach ($word in $words) {
        $commit = git -C $Top rev-parse --verify --quiet "$word^{commit}" 2>$null
        if ($LASTEXITCODE -ne 0) { $result.Unknown++; continue }
        git -C $Top merge-base --is-ancestor $commit $Main
        if ($LASTEXITCODE -eq 0) { $result.On++ }
        elseif ($LASTEXITCODE -eq 1) { $result.Off += $word }
        else { throw "git could not say whether $word is on $shown." }
    }
    $result
}

# What a closing keyword before an issue reference is, read the same way for a commit message by
# commit-check.ps1 (#472).
. "$PSScriptRoot/closing-keyword-lib.ps1"
# markdown-check.ps1's rules, the length's among them, read as that check reads a body (#483, #639).
. "$PSScriptRoot/markdown-lib.ps1"
# What a format character is, read the same way for a commit message by commit-check.ps1 (#563).
. "$PSScriptRoot/format-character-lib.ps1"
# What a statement about a sibling lacking a commit or a date is, read the same way for the
# Markdown lines a range adds by cite-check.ps1 (#583).
. "$PSScriptRoot/cite-lib.ps1"
# Which runs a body cites, and whether each ran on the head and passed, read the same way before a
# push by push-body-check.ps1 (#487).
. "$PSScriptRoot/cited-run-lib.ps1"

function Get-MarkdownFinding {
    <#  Each finding markdown-check.ps1 -Body has on $Text, as @{ Line; Message }, by line: a line
        over $Max characters among them, where $Max is not 0. Lines are split as that check splits
        them.  #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text, [Parameter(Mandatory)] [int] $Max)
    $reader = [IO.StringReader]::new($Text)
    $lines = @(while ($null -ne ($l = $reader.ReadLine())) { $l })
    Test-Markdown -Lines $lines -Path 'body' -Body -Exists { $false } -Anchors { $null } -MaxLineLength $Max |
        Sort-Object { $_.Line }
}

# A line that is `Closes #N` alone, the one form docs/pr-body-convention.md asks for.
$ClosesLine = '^Closes #(\d+)\s*$'

function Get-ClosingKeyword {
    <#  Each place in $Text where a closing keyword stands before an issue reference, but on a line
        that is `Closes #N` alone, as @{ Line; Found }: the line's number and the words.  #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text)
    $n = 0
    foreach ($line in $Text -split '\r?\n') {
        $n++
        if ($line -cmatch $ClosesLine) { continue }
        foreach ($found in Find-ClosingKeyword -Line $line) { @{ Line = $n; Found = $found } }
    }
}

function Get-FormatCharacter {
    <#  Each format character in $Text, as Find-FormatCharacter gives it, @{ Line; Column;
        CodePoint }, on every line: prose, headings and code blocks alike (#563).  #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text)
    Find-FormatCharacter -Line @($Text -split '\r?\n')
}

function Get-ClosedIssue {
    <#  The numbers of the issues of this repository $Text closes, once each, in ascending order:
        each `Closes #N` line's, and with -AnyKeyword each closing keyword's before a reference, as
        Get-ClosingKeyword finds one, that names an issue here: `#N`, or `OWNER/NAME#N` or an
        issue's address on github.com whose OWNER/NAME is $Repo, in any case. Another repository's
        references are left out, and with no $Repo every qualified one is.  #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text, [string] $Repo, [switch] $AnyKeyword)
    $numbers = @(foreach ($line in $Text -split '\r?\n') { if ($line -cmatch $ClosesLine) { [int] $Matches[1] } })
    if ($AnyKeyword) {
        $numbers += @(foreach ($c in Get-ClosingKeyword -Text $Text) {
                if ($c.Found -match '[\s:]#(\d+)$') { [int] $Matches[1] }
                elseif ($c.Found -match '(?:[\s:]|github\.com/)([\w.-]+/[\w.-]+)(?:#|/issues/)(\d+)$' -and $Repo -and $Matches[1] -ieq $Repo) { [int] $Matches[2] }
            })
    }
    @($numbers | Sort-Object -Unique)
}

function Get-ClosingOverlap {
    <#  What -CheckClosing finds, as @{ Closes; Listed; Problems }: the issues $Text closes by its
        `Closes #N` lines, how many other open pull requests were compared, and a sentence for each
        such issue another of them closes too, as Get-ClosedIssue -AnyKeyword reads its body, or
        one saying the list could not be read. $ListOpen gives the open pull requests, each with a
        number and a body, or a string of what went wrong; it is not asked where $Text closes
        nothing. $Own, the pull request the body belongs to, is left out; 0 is none.  #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text, [int] $Own, [string] $Repo,
        [Parameter(Mandatory)] [scriptblock] $ListOpen)
    $mine = @(Get-ClosedIssue -Text $Text -Repo $Repo)
    if (-not $mine) { return @{ Closes = $mine; Listed = 0; Problems = @() } }
    $open = @(& $ListOpen)
    if ($open.Count -eq 1 -and $open[0] -is [string]) {
        return @{ Closes = $mine; Listed = 0; Problems = @("the open pull requests could not be listed, so whether another closes an issue this body closes was NOT checked: $($open[0])") }
    }
    $others = @($open | Where-Object { [int] $_.number -ne $Own })
    $problems = @(foreach ($pr in $others) {
            $theirs = @(Get-ClosedIssue -Text "$($pr.body)" -Repo $Repo -AnyKeyword)
            foreach ($issue in $mine | Where-Object { $_ -in $theirs }) { "this body closes #$issue, which the open pull request #$($pr.number) closes too" }
        })
    @{ Closes = $mine; Listed = $others.Count; Problems = $problems }
}

$TemplateHeadings = 'Summary', 'Evidence', 'Merge Danger'

function Get-HeadingProblem {
    <#  What is wrong with the pr template's three headings in $Text, one line each: each one
        missing, each one standing more than once, or the order they stand in. Empty if nothing is.
        Ported from grado-factorio-modpack's Get-DraftProblem (scripts/pr-body.ps1 at 0a58b02).  #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text)
    $found = [System.Collections.Generic.List[string]]::new()
    $fenced = $false
    foreach ($line in $Text -split '\r?\n') {
        if ($line -match '^\s*(```|~~~)') { $fenced = -not $fenced; continue }
        if ($fenced) { continue }
        foreach ($h in $TemplateHeadings) { if ($line.TrimEnd() -ceq "## $h") { $found.Add($h) } }
    }
    $problems = @(foreach ($h in $TemplateHeadings) {
            $count = @($found | Where-Object { $_ -ceq $h }).Count
            if ($count -eq 0) { "``## $h`` is missing" }
            elseif ($count -gt 1) { "``## $h`` stands $count times" }
        })
    if (-not $problems -and ($found -join '|') -cne ($TemplateHeadings -join '|')) {
        $problems += "the headings stand in the order $($found -join ', ')"
    }
    $problems
}

$TemplateMarkers = [ordered]@{ 'Evidence' = 'Before', 'After'; 'Merge Danger' = 'Door', 'Blast Radius' }

function Get-MarkerProblem {
    <#  Each of the pr template's four markers that stands nowhere under its own heading in $Text,
        one line each. Empty if none is missing.  #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text)
    $found = [System.Collections.Generic.HashSet[string]]::new()
    $section = $null; $fenced = $false
    foreach ($line in $Text -split '\r?\n') {
        if ($line -match '^\s*(```|~~~)') { $fenced = -not $fenced; continue }
        if ($fenced) { continue }
        # Any level-2 heading ends a section; only one of the template's starts one.
        if ($line -match '^## ') { $section = $TemplateMarkers.Keys | Where-Object { $line.TrimEnd() -ceq "## $_" }; continue }
        if (-not $section) { continue }
        foreach ($m in $TemplateMarkers[$section]) { if ($line.Contains("**${m}:**")) { [void] $found.Add($m) } }
    }
    foreach ($h in $TemplateMarkers.Keys) {
        foreach ($m in $TemplateMarkers[$h]) { if (-not $found.Contains($m)) { "``**${m}:**`` is missing under ``## $h``" } }
    }
}

function Get-VisualProblem {
    <#  One line if `## Summary` stands in $Text and holds no visual: no fenced block opens under
        it, and no indented code block, by the rule Get-SiblingProblem skips one by. Empty
        otherwise, a missing `## Summary` included, which Get-HeadingProblem reports.  #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text)
    $summary = $false; $seen = $false; $fenced = $false; $blank = $true; $inList = $false
    foreach ($line in $Text -split '\r?\n') {
        if ($line -match '^\s*(```|~~~)') {
            if ($summary -and -not $fenced) { return }
            $fenced = -not $fenced; $blank = $false
            if ($line -match '^\S') { $inList = $false }
            continue
        }
        if ($fenced) { continue }
        if ($line -match '^## ') { $summary = $line.TrimEnd() -ceq '## Summary'; $seen = $seen -or $summary; $blank = $false; $inList = $false; continue }
        if ($blank -and -not $inList -and $line -match '^(?: {4}|\t)\s*\S') { if ($summary) { return }; continue }
        if ($line -match '^\s*$') { $blank = $true; continue }
        $blank = $false
        if ($line -match '^\s*(?:[-*+]|\d+[.)])\s') { $inList = $true }
        elseif ($line -match '^\S') { $inList = $false }
    }
    if ($seen) { '`## Summary` holds no visual: no fenced or indented code block stands under it' }
}

function Get-RevertTableProblem {
    <#  The line of the header row of each table of reverts in $Text, where $Text holds neither a
        revert list nor a revert-run.ps1 command that writes its own reverts; none where it holds
        either. Code blocks are told by the rules Get-VisualProblem reads them by.  #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text)
    $command = 'revert-run\.ps1\b.*\s-(?:Defaults|Conditions)\b'
    $list = '\bReverts[''"]?\s*=\s*@\('
    $header = '^\s*\|?\s*Revert(?:ed)?\s*(?:\||$)'
    $delimiter = '^\s*\|?\s*:?-+:?\s*(?:\|\s*:?-+:?\s*)*\|?\s*$'
    $tables = [System.Collections.Generic.List[int]]::new()
    # How many cells a row holds: an outer pipe is optional, and a `\|` stands inside a cell.
    $cells = { param([string] $Row) ($Row.Trim() -replace '^\|' -replace '\|$' -split '(?<!\\)\|').Count }
    # The lines of the block of prose being read, for its code spans, which may run over lines.
    $block = [System.Collections.Generic.List[string]]::new()
    # Ends that block: empties it, and says whether a code span of it held the command.
    $closeBlock = {
        $spans = @([regex]::Matches($block -join ' ', '(?<!`)(`+)(?!`).*?(?<!`)\1(?!`)') | ForEach-Object Value)
        $block.Clear()
        [bool] @($spans -match $command)
    }
    $fenced = $false; $blank = $true; $inList = $false; $last = ''; $n = 0
    foreach ($line in $Text -split '\r?\n') {
        $n++
        $fence = $line -match '^\s*(```|~~~)'
        if ($fence) {
            $fenced = -not $fenced; $blank = $false
            if ($line -match '^\S') { $inList = $false }
        }
        elseif ($fenced -or ($blank -and -not $inList -and $line -match '^(?: {4}|\t)\s*\S')) {
            if ($line -match $list -or $line -match $command) { return }
        }
        elseif ($line -match '^\s*$') { $blank = $true }
        else {
            $blank = $false
            $item = $line -match '^\s*(?:[-*+]|\d+[.)])\s'
            if ($item) { $inList = $true } elseif ($line -match '^\S') { $inList = $false }
            # As GitHub reads them: a run of dashes alone makes the line above a heading, and a
            # delimiter row with more or fewer cells than the header row makes no table.
            if ($last -match $header -and $line -match $delimiter -and $line -notmatch '^\s*-+\s*$' -and (& $cells $last) -eq (& $cells $line)) { $tables.Add($n - 1) }
            if ($item -and (& $closeBlock)) { return }
            $block.Add($line.Trim()); $last = $line
            continue
        }
        # Anything but a line of prose ends the block before it.
        $last = ''
        if (& $closeBlock) { return }
    }
    if (& $closeBlock) { return }
    $tables
}

function Invoke-BodyCheck {
    <#  The check of one body, as a run of the script and the self-test make it: each problem and
        the FAILED or the OK line printed by Write-Host, and the exit code, 1 or 0, its one output.
        The body is the file at $Path where one is given, $Body where none is, and the repository
        the one the current location is in. The rest are the script's parameters.  #>
    param([string] $Path, [string] $Body, [Parameter(Mandatory)] [string] $Main, [switch] $CiteSiblings, [switch] $RequireSummaryVisual,
        [switch] $CheckRuns, [string] $Head, [switch] $CheckClosing, [int] $PullRequest, [int] $MaxLineLength, [switch] $CheckMarkdown, [switch] $RequireRevertList, [switch] $Fragment)
    $shown = $Main -replace '^refs/remotes/' # as Test-Body has it
    $top = git rev-parse --show-toplevel
    if ($LASTEXITCODE -ne 0) { throw 'git found no repository here. Run it inside the repository.' }
    if ($Path) { $Body = Get-Content -LiteralPath $Path -Raw }

    $read = Test-Body -Text "$Body" -Top $top -Main $Main
    foreach ($word in $read.Off) {
        Write-Host "pr-body-check: $word is a commit that is not on $shown. A rebase-merge rewrites it: cite the pull request, or the commit once it is on main."
    }
    $closing = @(Get-ClosingKeyword -Text "$Body")
    foreach ($c in $closing) {
        Write-Host "pr-body-check: line $($c.Line) says `"$($c.Found)`", which GitHub reads as closing that issue when this merges. If it is meant, give it a line of its own, as Closes #N; if not, reword it."
    }
    # Every line, prose, heading and code block alike, and in a fragment too: the rule is about the
    # text, not the template (#563).
    $format = @(Get-FormatCharacter -Text "$Body")
    # Get-Content takes a body file's byte-order mark off, but whether gh sends it, as U+FEFF before
    # the body, is not shown: so a file that opens with one fails (PR #567's review, K).
    $firstBytes = @(if ($Path) { Get-Content -LiteralPath $Path -AsByteStream -TotalCount 3 })
    if ($firstBytes.Count -eq 3 -and $firstBytes[0] -eq 0xEF -and $firstBytes[1] -eq 0xBB -and $firstBytes[2] -eq 0xBF) {
        Write-Host 'pr-body-check: line 1, column 1 holds a byte-order mark, which may reach the body on GitHub as U+FEFF, a format character (Unicode category Cf) that reads as nothing. Save the file without one.'
        $format = @([pscustomobject] @{ Line = 1; Column = 1; CodePoint = 'a byte-order mark' }) + $format
    }
    foreach ($f in $format | Where-Object CodePoint -ne 'a byte-order mark') {
        Write-Host "pr-body-check: line $($f.Line), column $($f.Column) holds $($f.CodePoint), a format character (Unicode category Cf) that reads as nothing. Delete it."
    }
    # A fragment carries no template, so neither its headings, its markers nor its Summary is
    # read (#509).
    $headings = @(if (-not $Fragment) { Get-HeadingProblem -Text "$Body" })
    foreach ($h in $headings) {
        Write-Host "pr-body-check: $h. The body carries ## Summary, ## Evidence and ## Merge Danger, once each and in that order."
    }
    $markers = @(if (-not $Fragment) { Get-MarkerProblem -Text "$Body" })
    foreach ($m in $markers) {
        Write-Host "pr-body-check: $m. Under ## Evidence the body carries **Before:** and **After:**, each saying none where there is nothing to show, and under ## Merge Danger **Door:** and **Blast Radius:**."
    }
    $visual = @(if ($RequireSummaryVisual -and -not $Fragment) { Get-VisualProblem -Text "$Body" })
    foreach ($v in $visual) {
        Write-Host "pr-body-check: $v. The pr skill's Summary is the smallest diagram, diff sketch, tree or pseudocode that makes the point, in a code block."
    }
    $unlisted = @(if ($RequireRevertList) { Get-RevertTableProblem -Text "$Body" })
    foreach ($t in $unlisted) {
        Write-Host "pr-body-check: line $t opens a table of reverts, and the body holds nothing to run them again from. Give their list in a code block, the ``@{ Reverts = @( ... ) }`` that revert-run.ps1 -List reads, or, where the run wrote its own, the revert-run.ps1 command with its -Defaults or -Conditions, in a code span or a code block."
    }
    $siblings = @(if ($CiteSiblings) { Get-SiblingProblem -Text "$Body" })
    foreach ($s in $siblings) {
        Write-Host "pr-body-check: line $($s.Line) says `"$($s.Sentence)`", a statement about a sibling with no $($s.Missing -replace '^an? ' -replace ' and an? ', ' and no '). Give it the commit and the date it was read at."
    }
    $markdown = @(if ($MaxLineLength -or $CheckMarkdown) { Get-MarkdownFinding -Text "$Body" -Max $MaxLineLength })
    # Without -CheckMarkdown, what is not a line's length is not told (#639).
    $told = @($markdown | Where-Object { $CheckMarkdown -or (Test-LongLineFinding $_) })
    foreach ($m in $told) { Write-Host "pr-body-check: line $($m.Line): $($m.Message)." }
    $prose = @($told | Where-Object { -not (Test-LongLineFinding $_) })
    $long = @($told | Where-Object { Test-LongLineFinding $_ })
    # The rewrap, named as markdown-check.ps1 names it; a body given inline has no file to name. Its
    # long lines where a file has front matter are left to the hand, as there.
    $byHand = if ($long) { $reader = [IO.StringReader]::new("$Body"); Get-BodyHandWrapCount -Lines @(while ($null -ne ($l = $reader.ReadLine())) { $l }) -LongAt @($long | ForEach-Object { $_.Line }) }
    $rewrapHint = if (-not $long) { '' }
        elseif ($Path -match '\.md$') { Get-RewrapHint -Long $long.Count -Max $MaxLineLength -Reading " -Path $(ConvertTo-QuotedArgument $Path)" -ByHand $byHand }
        else { Get-RewrapHint -Long $long.Count -Max $MaxLineLength -Reading ' -Path <the body, saved as a .md file>' -ByHand $byHand }
    $runs = @()
    $runNote = ''
    # This repository, as origin names it on github.com, for the addresses of its runs and issues.
    $repo = ''
    if ($CheckRuns -or $CheckClosing) {
        $origin = git -C $top remote get-url origin 2>$null
        $repo = if ("$origin" -match 'github\.com[/:]([^/]+/[^/]+?)(?:\.git)?/?$') { $Matches[1] } else { '' }
    }
    $overlaps = @()
    $closingNote = ''
    if ($CheckClosing) {
        $listOpen = { Read-GhJson -Arguments @('pr', 'list', '--state', 'open', '--limit', '1000', '--json', 'number,body') }
        $closingCheck = Get-ClosingOverlap -Text "$Body" -Own $PullRequest -Repo $repo -ListOpen $listOpen
        $overlaps = @($closingCheck.Problems)
        foreach ($o in $overlaps) {
            Write-Host "pr-body-check: $o. Two open pull requests that close one issue carry its change twice: close it in one of them, or say in each why both stand."
        }
        $closingNote = if (-not $closingCheck.Closes) { ' It closes no issue, so no open pull request was compared.' }
            elseif (-not $overlaps) { " No other open pull request, of $($closingCheck.Listed) compared, closes an issue it closes." }
            else { '' }
    }
    if ($CheckRuns) {
        $readRun = { param([string] $Id) Read-GhJson -Arguments @('run', 'view', $Id, '--json', 'headSha,workflowName,jobs') }
        $check = Get-RunCheck -Text "$Body" -Head $Head -Top $top -Repo $repo -ReadRun $readRun
        $runs = @($check.Problems)
        foreach ($r in $runs) {
            Write-Host "pr-body-check: $r. A cited run of the check workflow is on the pull request's head, $Head, and its check.ps1 step passed on every job."
        }
        $cited = @($check.Ids).Count
        $runNote = if (-not $Head) { " No head was given, so the $cited cited run(s) were NOT read." }
            elseif (-not $runs) { " $cited cited run(s) of the check workflow, each on the head, with its check.ps1 step passed on every job." }
            else { '' }
    }
    $unchecked = if ($read.Unknown) { " $($read.Unknown) named no commit here and were NOT checked." } else { '' }
    $unchecked += $runNote + $closingNote
    if ($Fragment) { $unchecked += " Read as a fragment, so the pr template's headings, markers and Summary were NOT checked." }
    $found = @("$($read.Off.Count) word(s) of the body name a commit that is not on $shown", "$($closing.Count) closing keyword(s) stand outside a Closes #N line",
        "$($format.Count) format character(s)")
    if (-not $Fragment) { $found += "$($headings.Count) problem(s) with the pr template's three headings", "$($markers.Count) marker(s) of the pr template missing" }
    if ($RequireSummaryVisual -and -not $Fragment) { $found += "$($visual.Count) Summary with no visual" }
    if ($CiteSiblings) { $found += "$($siblings.Count) statement(s) about a sibling lack a commit or an ISO date" }
    if ($CheckRuns -and $Head) { $found += "$($runs.Count) problem(s) with the cited runs" }
    if ($CheckClosing) { $found += "$($overlaps.Count) problem(s) with the issues it closes and the other open pull requests" }
    if ($RequireRevertList) { $found += "$($unlisted.Count) table(s) of reverts with no revert list" }
    if ($CheckMarkdown) { $found += "$($prose.Count) finding(s) of markdown-check.ps1 -Body other than line length" }
    if ($MaxLineLength) { $found += "$($long.Count) line(s) over $MaxLineLength characters" }
    if ($read.Off -or $closing -or $format -or $headings -or $markers -or $visual -or $siblings -or $runs -or $overlaps -or $unlisted -or $prose -or $long) {
        Write-Host ''
        Write-Host "FAILED - pr-body-check: $(($found | Select-Object -SkipLast 1) -join ', '), and $($found[-1]).$unchecked$rewrapHint"
        return 1
    }
    $cited = if ($CiteSiblings) { ' Each statement about a sibling carries a commit and an ISO date.' } else { '' }
    $drawn = if ($RequireSummaryVisual -and -not $Fragment) { ' ## Summary holds a visual.' } else { '' }
    $listed = if ($RequireRevertList) { ' No table of reverts stands with no revert list or command that writes one.' } else { '' }
    # A blank fragment passes, and markdown-check.ps1 -Body fails it, so nothing is said of it.
    $sound = if ($CheckMarkdown -and "$Body".Trim()) { ' It has no finding of markdown-check.ps1 -Body other than line length.' } else { '' }
    $short = if ($MaxLineLength) { " No prose line is over $MaxLineLength characters." } else { '' }
    $template = if ($Fragment) { '' } else { ", and the pr template's three headings stand once each, in order, with ## Evidence and ## Merge Danger each carrying its markers" }
    Write-Host "OK - pr-body-check: $($read.On) word(s) of the body name a commit, each on $shown$(if ($Fragment) { ', and' } else { ',' }) no closing keyword stands outside a Closes #N line$template.$drawn$cited$listed$sound$short$unchecked No line holds a format character this rule refuses."
    return 0
}

function Invoke-SelfTest {
    $temp = Join-Path ([IO.Path]::GetTempPath()) "pr-body-check-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    $repo = Join-Path $temp 'repo'
    $shallow = Join-Path $temp 'shallow'
    New-Item -ItemType Directory -Path $repo -Force | Out-Null
    # The fixtures' git, and each process it starts, reads a global config of its own, empty, which
    # the call below the function puts back however the self-test ends: a global core.hooksPath
    # would run the machine's own hooks on each fixture commit, about 20 processes a commit on the
    # development machine (#544, as #536 for warn-skipped-install.ps1).
    $emptyGlobal = Join-Path $temp 'global.gitconfig'
    New-Item -ItemType File -Path $emptyGlobal | Out-Null
    $env:GIT_CONFIG_GLOBAL = $emptyGlobal
    git -C $repo init --quiet
    if ($LASTEXITCODE -ne 0) { throw 'git init failed; the self-test needs git.' }
    # A fixed author and committer date, so each run makes the same commits and prints the same
    # hashes (#288); the three differ by message and parent all the same.
    $commit = {
        $was = $env:GIT_AUTHOR_DATE, $env:GIT_COMMITTER_DATE
        $env:GIT_AUTHOR_DATE = $env:GIT_COMMITTER_DATE = '2026-01-01T00:00:00Z'
        try { git -C $repo -c user.name=self-test -c user.email=self-test@example.invalid -c commit.gpgsign=false commit --quiet --allow-empty -m $args[0] 2>&1 | Out-Null }
        finally { $env:GIT_AUTHOR_DATE, $env:GIT_COMMITTER_DATE = $was }
        if ($LASTEXITCODE -ne 0) { throw "git could not commit '$($args[0])' in the fixture repository." }
        git -C $repo rev-parse HEAD
    }
    # Two commits on main, so that a clone of depth 1 is shallow, and one on the branch after it.
    $root = & $commit 'the first on main'
    $onMain = & $commit 'the second on main'
    git -C $repo update-ref refs/remotes/origin/main $onMain
    $onBranch = & $commit 'on the branch'
    # The script's own default, so a case that gives no -Main holds the default it ships with.
    $defaultMain = $script:Main
    $check = { param([string] $text, [string] $top = $repo, [string] $main = $defaultMain) Test-Body -Text $text -Top $top -Main $main }
    # The two headings that carry markers, each with its markers, for a body that is to pass.
    $marked = "## Evidence`n`n**Before:** none`n**After:** none`n`n## Merge Danger`n`n**Door:** two-way`n`n**Blast Radius:** none"
    # The script started as a process of its own, in the fixture repository, for the cases about its
    # command line: about 3 s each on the development machine, so few cases use it (#641).
    $run = {
        param([string[]] $Arguments)
        Push-Location $repo
        try { $text = (& pwsh -NoProfile -File $PSCommandPath @Arguments 2>&1 | Out-String) } finally { Pop-Location }
        @{ Code = $LASTEXITCODE; Text = $text }
    }
    # The same check in this process, $Asked its parameters by name: what it prints and the code it
    # gives. An output that is not that one code fails the case, as `exit` would be handed it.
    $call = {
        param([hashtable] $Asked)
        $lines = [System.Collections.Generic.List[string]]::new()
        $codes = [System.Collections.Generic.List[object]]::new()
        Push-Location $repo
        try {
            foreach ($o in (Invoke-BodyCheck -Main $defaultMain @Asked 2>&1 6>&1)) {
                if ($o -is [System.Management.Automation.InformationRecord] -or $o -is [System.Management.Automation.ErrorRecord]) { $lines.Add("$o") } else { $codes.Add($o) }
            }
        }
        finally { Pop-Location }
        if ($codes.Count -ne 1 -or $codes[0] -isnot [int]) { throw "Invoke-BodyCheck gave $($codes.Count) output(s), not one exit code: $($codes -join ' | ')" }
        @{ Code = $codes[0]; Text = ($lines -join [Environment]::NewLine) + [Environment]::NewLine }
    }
    # Runs as `gh run view --json headSha,workflowName,jobs` gives them, by id, with gh stood in
    # (#455): each with two jobs, whose body step failed, as it did after a push until #627.
    $step = 'Parse every script and run the self-tests'
    $job = { param([string] $Os, [string] $Conclusion)
        [pscustomobject]@{ name = $Os; steps = @([pscustomobject]@{ name = $step; conclusion = $Conclusion },
                [pscustomobject]@{ name = 'Check the pull request body'; conclusion = 'failure' }) } }
    $fakeRun = { param([string] $Sha, [string] $Last = 'success', [string] $Workflow = 'check')
        [pscustomobject]@{ headSha = $Sha; workflowName = $Workflow; jobs = @((& $job 'windows-latest' 'success'), (& $job 'ubuntu-latest' $Last)) } }
    $fakeRuns = @{
        '111111111' = & $fakeRun $onBranch
        '222222222' = & $fakeRun $onMain
        '333333333' = & $fakeRun $onBranch 'failure'
        '444444444' = & $fakeRun $onBranch 'skipped'
        '555555555' = & $fakeRun $onBranch 'success' 'release'
        # No job; a job without the step; a step not yet concluded.
        '666666666' = [pscustomobject]@{ headSha = $onBranch; workflowName = 'check'; jobs = @() }
        '777777777' = [pscustomobject]@{ headSha = $onBranch; workflowName = 'check'; jobs = @((& $job 'windows-latest' 'success'),
                [pscustomobject]@{ name = 'ubuntu-latest'; steps = @([pscustomobject]@{ name = 'Set up job'; conclusion = 'success' }) }) }
        '888888888' = & $fakeRun $onBranch ''
    }
    $readRun = { param([string] $Id) if ($fakeRuns.ContainsKey($Id)) { $fakeRuns[$Id] } else { "could not find any workflow run with ID: $Id" } }
    $workflowDir = Join-Path $repo '.github/workflows'
    New-Item -ItemType Directory -Path $workflowDir -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $workflowDir 'check.yml') -Value "name: check`njobs:`n  check:`n    steps:`n      - name: $step`n        run: pwsh -NoProfile -File scripts/check.ps1"
    $runCheck = { param([string] $Text) Get-RunCheck -Text $Text -Head $onBranch -Top $repo -Repo 'octo/repo' -ReadRun $readRun }
    # A gh in a folder of its own, $Name under $temp, that writes $Out to stdout and the lines of
    # $Err to stderr and exits $Code, whatever it is asked (#511). No line holds a quote of the
    # shell's.
    $standIn = {
        param([string] $Name, [string] $Out, [string[]] $Err, [int] $Code = 0)
        $bin = Join-Path $temp $Name
        New-Item -ItemType Directory -Path $bin -Force | Out-Null
        $errLines = @($Err | Where-Object { $_ })
        if ($IsWindows) {
            # The redirection first: after the text, cmd keeps the space before it.
            $lines = @('@echo off') + @($errLines | ForEach-Object { ">&2 echo $_" }); if ($Out) { $lines += "echo $Out" }
            Set-Content -LiteralPath (Join-Path $bin 'gh.cmd') -Value (($lines + "exit /b $Code") -join "`r`n")
        }
        else {
            $lines = @('#!/bin/sh') + @($errLines | ForEach-Object { "printf '%s\n' '$_' >&2" }); if ($Out) { $lines += "printf '%s\n' '$Out'" }
            Set-Content -LiteralPath (Join-Path $bin 'gh') -Value (($lines + "exit $Code") -join "`n")
            chmod +x (Join-Path $bin 'gh')
        }
        $bin
    }
    # Runs the script with $Arguments and the gh in $Bin first on the path.
    $runWith = {
        param([string] $Bin, [string[]] $Arguments)
        $kept = $env:PATH
        $env:PATH = "$Bin$([IO.Path]::PathSeparator)$env:PATH"
        try { & $run $Arguments } finally { $env:PATH = $kept }
    }
    # The check in this process with $Asked, and the gh in $Bin first on the path.
    $callWith = {
        param([string] $Bin, [hashtable] $Asked)
        $kept = $env:PATH
        $env:PATH = "$Bin$([IO.Path]::PathSeparator)$env:PATH"
        try { & $call $Asked } finally { $env:PATH = $kept }
    }
    # The FAILED line of a body with these counts, and none of the other problems each run reads, as
    # a pattern; $Last is what the line says after them, up to its last period.
    $failedLine = {
        param([int] $Off, [int] $Closing, [int] $Headings, [string] $Last = '')
        "(?m)^FAILED - pr-body-check: $Off word\(s\) of the body name a commit that is not on origin/main, $Closing closing keyword\(s\) stand outside a Closes #N line, 0 format character\(s\), " +
        "$Headings problem\(s\) with the pr template's three headings,$(if (-not $Last) { ' and' }) 0 marker\(s\) of the pr template missing$Last\.\r?$"
    }
    # gh 2.105.0's block as #511's triage comment quotes it: only its first line opens hint:.
    $hint = @('hint: if you need to wait for the checks of this pull request to finish before continuing, use this instead of polling:',
        '    gh event listen --resource https://github.com/octo/repo/pull/12 --event com.github.pull_request.check_suite.status.changed.v1',
        '  - It prints the first event as a JSON line on stdout and exits; run it again to wait for the next one.')

    # A case passes on one output, $true (#419). Any other output fails it, saying
    # why: [bool] of two values or more is true whatever they are, so a case that
    # leaked a line passed on a false verdict.
    $judgeCase = {
        param([scriptblock] $CaseBlock)
        $caseOutput = @(& $CaseBlock)
        if ($caseOutput.Count -ne 1) { Write-Host "    gave $($caseOutput.Count) values, not one [bool]"; return $false }
        if ($caseOutput[0] -isnot [bool]) { Write-Host "    gave $($null -eq $caseOutput[0] ? '$null' : $caseOutput[0].GetType().Name), not a [bool]"; return $false }
        $caseOutput[0]
    }
    # A case that leaks a value, judged by the loop's own line, which must fail it:
    # so a loop put back to [bool] of the whole output fails the run (#419).
    $leakCase = 'the loop fails a case giving $null and then $false (#419); ok here means it was failed'
    $cases = @(
        @{ Name = $leakCase; Test = { $null; $false } }
        @{ Name = 'a case passes on one $true; two values, a string or none fail it, and say so (#419)'; Test = {
            (& $judgeCase { $true }) -eq $true -and (& $judgeCase { $false }) -eq $false -and
                "$(& $judgeCase { $null; $true } 6>&1)" -ceq '    gave 2 values, not one [bool] False' -and
                "$(& $judgeCase { 'x' } 6>&1)" -ceq '    gave String, not a [bool] False' -and "$(& $judgeCase { } 6>&1)" -ceq '    gave 0 values, not one [bool] False' }}
        @{ Name = 'a commit on the branch and not on main is refused, in full or abbreviated, and named once'; Test = {
            $r = & $check "Run at ``$($onBranch.Substring(0, 7))``, which is $onBranch, and again at $($onBranch.ToUpperInvariant())."
            $r.Off.Count -eq 2 -and $r.Off -contains $onBranch -and $r.Off -contains $onBranch.Substring(0, 7) -and $r.On -eq 0 } }
        @{ Name = 'a commit on main passes, in full, abbreviated, in capitals and at the end of an address; -Main names another branch to be on'; Test = {
            $r = & $check "At $onMain, at ``$($root.Substring(0, 9))``, at $($onMain.Substring(0, 12).ToUpperInvariant()) and https://example.com/commit/$($root.Substring(0, 7))"
            $other = & $check "At $onBranch." $repo 'HEAD'
            $r.Off.Count -eq 0 -and $r.On -eq 4 -and $r.Unknown -eq 0 -and $other.Off.Count -eq 0 -and $other.On -eq 1 } }
        @{ Name = 'a word that names no commit here is counted as unchecked and passes: a run id, a count, a commit of another repository, a tree'; Test = {
            $tree = git -C $repo rev-parse 'HEAD^{tree}'
            $r = & $check "Run 37917514429 took 1234567 ms; the modpack is at ``0123abc`` and defaced nothing. The tree is $tree."
            $r.Off.Count -eq 0 -and $r.On -eq 0 -and $r.Unknown -eq 5 } }
        @{ Name = 'a word that is not 7 to 40 hexadecimal characters standing alone is not read'; Test = {
            $six = $onBranch.Substring(0, 6)
            $r = & $check "Six, $six; inside a word, x$($onBranch.Substring(0, 8)), _$($onBranch.Substring(0, 8)) and $($onBranch.Substring(0, 8))_y; 41 of them, $($onBranch)0; and an empty body."
            $empty = & $check ''
            $r.Off.Count -eq 0 -and $r.On -eq 0 -and $r.Unknown -eq 0 -and $empty.Off.Count -eq 0 -and $empty.Unknown -eq 0 } }
        @{ Name = 'a shallow clone is refused, and so is a main branch git cannot resolve'; Test = {
            git clone --quiet --depth 1 "file:///$($repo -replace '\\', '/')" $shallow 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) { throw 'git could not make the shallow fixture.' }
            $atShallow = try { & $check 'nothing' $shallow; 'ran' } catch { $_.Exception.Message }
            $noMain = try { & $check 'nothing' $repo 'origin/nowhere'; 'ran' } catch { $_.Exception.Message }
            Write-Host "    $atShallow`n    $noMain"
            $atShallow -match 'shallow' -and $noMain -match 'origin/nowhere' } }
        @{ Name = 'Test-Body, taken alone from this file, names a branch commit, as a consumer that loads it so needs (#655)'; Test = {
            $ast = [Management.Automation.Language.Parser]::ParseFile($PSCommandPath, [ref] $null, [ref] $null)
            $alone = $ast.Find({ param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Test-Body' }, $true).Extent.Text
            $file = Join-Path $temp 'alone.ps1'
            Set-Content -LiteralPath $file -Value "param(`$Text, `$Top)`n`$ErrorActionPreference = 'Stop'`n$alone`n(Test-Body -Text `$Text -Top `$Top -Main 'origin/main').Off"
            $said = pwsh -NoProfile -File $file "See $onBranch." $repo 2>&1 | Out-String
            Write-Host "    $($said.Trim())"
            $said.Trim() -ceq $onBranch } }
        @{ Name = 'with GIT_DIR naming another repository that has an origin/main, the run reads its own and refuses the branch commit by name (#655)'; Test = {
            $foreign = Join-Path $temp 'foreign'
            git init --quiet $foreign
            git -C $foreign -c user.name=s -c user.email=s@example.invalid -c commit.gpgsign=false commit --quiet --allow-empty -m theirs
            git -C $foreign update-ref refs/remotes/origin/main HEAD
            $env:GIT_DIR = Join-Path $foreign '.git'
            try { $r = & $run @('-Body', "## Summary`n`nSee $($onBranch.Substring(0, 7)).`n`n$marked") } finally { Remove-Item Env:GIT_DIR }
            Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ')
            $r.Code -eq 1 -and $r.Text -match "(?m)^pr-body-check: $($onBranch.Substring(0, 7)) is a commit that is not on origin/main\." } }
        @{ Name = 'a tag named origin/main on the cited commit is not read for the branch, there or not: beside it the commit is refused, by the name origin/main, and without it the run fails (#655)'; Test = {
            $body = @{ Body = "## Summary`n`nSee $($onBranch.Substring(0, 7)).`n`n$marked" }
            git -C $repo tag origin/main $onBranch
            try {
                $beside = & $call $body
                git -C $repo update-ref -d refs/remotes/origin/main
                $alone = try { (& $call $body).Text } catch { "threw: $($_.Exception.Message)" }
            }
            finally { git -C $repo update-ref refs/remotes/origin/main $onMain; git -C $repo tag -d origin/main | Out-Null }
            Write-Host (($beside.Text + $alone).TrimEnd() -replace '(?m)^', '    ')
            $beside.Code -eq 1 -and $beside.Text -match "(?m)^pr-body-check: $($onBranch.Substring(0, 7)) is a commit that is not on origin/main\." -and
                $beside.Text -match '(?m)^FAILED - pr-body-check: 1 word\(s\) of the body name a commit that is not on origin/main,' -and
                $alone -clike 'threw: git cannot resolve origin/main here,*' } }
        @{ Name = 'run on a body file it exits 1 naming the branch commit, and 0 on a body that cites none'; Test = {
            $file = Join-Path $temp 'body.md'
            Set-Content -LiteralPath $file -Value "## Summary`n`n## Evidence`n`nRun at ``$($onBranch.Substring(0, 7))``, after $($onMain.Substring(0, 7)) and 0123abc.`n`n## Merge Danger"
            $refused = & $call @{ Path = $file }
            Set-Content -LiteralPath $file -Value "## Summary`n`nRun on PR #94, after $($onMain.Substring(0, 7)).`n`n$marked"
            $passed = & $call @{ Path = $file }
            Write-Host ($refused.Text.TrimEnd() -replace '(?m)^', '    ')
            Write-Host ($passed.Text.TrimEnd() -replace '(?m)^', '    ')
            $refused.Code -eq 1 -and $refused.Text -match "(?m)^pr-body-check: $($onBranch.Substring(0, 7)) is a commit that is not on origin/main" -and
                $refused.Text -match '1 named no commit here' -and $refused.Text -match '0 problem' -and
                $passed.Code -eq 0 -and $passed.Text -match '(?m)^OK - pr-body-check: 1 ' } }
        @{ Name = 'a closing keyword before an issue reference is found with its line: each keyword, in capitals, around a colon, in underscores, before another repository''s issue or an issue''s address, and in a code span'; Test = {
            $each = @('close', 'closes', 'closed', 'fix', 'fixes', 'fixed', 'resolve', 'resolves', 'resolved' | ForEach-Object { @(Get-ClosingKeyword "It $_ #7.").Count })
            $forms = @(Get-ClosingKeyword "Summary`n`nCLOSES #7 and Fixed: #8, with resolves:#9.`r`nIt fixes octo-org/octo-repo#100, and ``closes #10`` too.")
            $more = @(Get-ClosingKeyword "It fixes : #3, and _closes #4_, and resolves https://github.com/octo-org/octo-repo/issues/5.")
            -not ($each -ne 1) -and $each.Count -eq 9 -and $forms.Count -eq 5 -and -not ($forms[0..2].Line -ne 3) -and -not ($forms[3..4].Line -ne 4) -and
                $forms[1].Found -eq 'Fixed: #8' -and $forms[3].Found -eq 'fixes octo-org/octo-repo#100' -and
                $more.Count -eq 3 -and $more[0].Found -eq 'fixes : #3' -and $more[2].Found -eq 'resolves https://github.com/octo-org/octo-repo/issues/5' } }
        @{ Name = 'a line that is Closes #N alone passes; so do a keyword with no reference after it, a reference with no keyword before it, and a keyword that ends a longer or a hyphenated word'; Test = {
            $alone = @(Get-ClosingKeyword "Closes #7`nCloses #8  `r`n`nBody.")
            $none = @(Get-ClosingKeyword "This closes nothing. See #7, which was fixed in PR #9. A prefix #3, an unresolved #4, an auto-fix #6, and it closes the gap: #5 has more. Fixed at https://github.com/octo-org/octo-repo/pull/5.")
            $notAlone = @(Get-ClosingKeyword "Closes #7, closes #8`ncloses #9`n- Closes #10")
            $alone.Count -eq 0 -and $none.Count -eq 0 -and $notAlone.Count -eq 4 } }
        @{ Name = 'the opening of PR #105''s body as first posted is refused, naming line 4, and as reworded passes'; Test = {
            $file = Join-Path $temp 'body.md'
            $start = "## Summary`n`nTruls ruled on 2026-10-11 that ``name-check.ps1`` stays in ``realistic-fusion-refreshed`` for now.`n"
            Set-Content -LiteralPath $file -Value ($start + 'No ticket is closed: #103, the measurement, closed with #104.')
            $refused = & $call @{ Path = $file }
            Set-Content -LiteralPath $file -Value ($start + 'This pull request closes no ticket. The measurement''s ticket, #103, went with #104.' + "`n`n$marked")
            $passed = & $call @{ Path = $file }
            Write-Host ($refused.Text.TrimEnd() -replace '(?m)^', '    ')
            Write-Host ($passed.Text.TrimEnd() -replace '(?m)^', '    ')
            $refused.Code -eq 1 -and $refused.Text -match '(?m)^pr-body-check: line 4 says "closed: #103"' -and $refused.Text -match '(?m)^FAILED - pr-body-check: .*1 closing keyword' -and
                $passed.Code -eq 0 -and $passed.Text -match '(?m)^OK - pr-body-check: ' } }
        # Each character built from its code point, so none is typed here (#530).
        # U+FEFF first is found too: Get-Content takes a file's mark off before this reads
        # it (Truls, 2026-12-06, PR #567's review, A, as #566's B route 1).
        @{ Name = 'a format character is found on every line with its column and code point, in prose, a heading and a code block, and U+FEFF where the body starts too; U+FE0F and U+200D are not one (#563)'; Test = {
            $feff = [string] [char] 0xFEFF; $zwsp = [string] [char] 0x200B; $wj = [string] [char] 0x2060; $zwj = [string] [char] 0x200D
            $family = [char]::ConvertFromUtf32(0x1F468) + $zwj + [char]::ConvertFromUtf32(0x1F467)
            $found = @(Get-FormatCharacter "${feff}## Sum${zwsp}mary`n`nA word,$feff then another.`n`n    a ${wj}visual`n${feff}Fourth.")
            $said = @($found | ForEach-Object { "$($_.Line):$($_.Column):$($_.CodePoint)" }) -join ' '
            $allowed = @(Get-FormatCharacter "## Summary`n`n♻️ and ⏪️ and $family, in a body.")
            Write-Host "    found: $said; allowed: $(@($allowed).Count)"
            $said -ceq '1:1:U+FEFF 1:8:U+200B 3:8:U+FEFF 5:7:U+2060 6:1:U+FEFF' -and $allowed.Count -eq 0 } }
        @{ Name = 'a body file saved with a byte-order mark and a U+FEFF after it fails naming line 1, column 1 (PR #567''s review, A)'; Test = {
            $file = Join-Path $temp 'format-mark.md'
            [IO.File]::WriteAllText($file, "$([char] 0xFEFF)## Summary`n`n    a visual`n`n$marked`n", [Text.UTF8Encoding]::new($true))
            $two = & $run @($file)
            Write-Host ($two.Text.TrimEnd() -replace '(?m)^', '    ')
            $two.Code -eq 1 -and $two.Text -match '(?m)^pr-body-check: line 1, column 1 holds U\+FEFF, a format character' } }
        # A body file that opens with a byte-order mark fails, naming the mark: Get-Content takes
        # it off, but what gh sends is not shown (Truls, 2026-12-07, PR #567's review, K route 1).
        @{ Name = 'a body file saved with a byte-order mark, and no other fault, fails naming the mark at line 1, column 1 (PR #567''s review, K)'; Test = {
            $file = Join-Path $temp 'format-bom.md'
            [IO.File]::WriteAllText($file, "## Summary`n`n    a visual`n`nA word, then another.`n`n$marked`n", [Text.UTF8Encoding]::new($true))
            $mark = & $run @($file)
            Write-Host ($mark.Text.TrimEnd() -replace '(?m)^', '    ')
            $mark.Code -eq 1 -and $mark.Text -match '(?m)^pr-body-check: line 1, column 1 holds a byte-order mark' -and
                $mark.Text -match '(?m)^FAILED - pr-body-check: .*1 format character\(s\)' } }
        @{ Name = 'a body holding U+FEFF mid-line fails naming its line, column and code point, with -Fragment too; one holding ♻️ and an emoji joined by U+200D passes (#563)'; Test = {
            $file = Join-Path $temp 'format.md'
            $joined = [char]::ConvertFromUtf32(0x1F468) + [char] 0x200D + [char]::ConvertFromUtf32(0x1F467)
            $utf8 = [Text.UTF8Encoding]::new($false)
            [IO.File]::WriteAllText($file, "## Summary`n`n    a visual`n`nA word,$([char] 0xFEFF) then another.`n`n$marked`n", $utf8)
            $refused = & $call @{ Path = $file }
            $fragment = & $call @{ Path = $file; Fragment = $true }
            [IO.File]::WriteAllText($file, "## Summary`n`n    a visual`n`n♻️ and $joined, in a body.`n`n$marked`n", $utf8)
            $passed = & $call @{ Path = $file }
            ($refused, $fragment, $passed) | ForEach-Object { Write-Host ($_.Text.TrimEnd() -replace '(?m)^', '    ') }
            $refused.Code -eq 1 -and $refused.Text -match '(?m)^pr-body-check: line 5, column 8 holds U\+FEFF, a format character' -and
                $refused.Text -match '(?m)^FAILED - pr-body-check: .*1 format character\(s\)' -and
                $fragment.Code -eq 1 -and $fragment.Text -match '(?m)^pr-body-check: line 5, column 8 holds U\+FEFF' -and
                $passed.Code -eq 0 -and $passed.Text -match 'No line holds a format character this rule refuses\.' } }
        # Outside the Basic Multilingual Plane (Truls, 2026-12-06, PR #567's review, B): a tag
        # character refused, and England's flag, whose tags follow U+1F3F4, passing.
        @{ Name = 'a body holding U+E0067 fails naming line 5, column 6; one holding England''s flag passes (PR #567''s review, B)'; Test = {
            $file = Join-Path $temp 'format-tag.md'
            $utf8 = [Text.UTF8Encoding]::new($false)
            [IO.File]::WriteAllText($file, "## Summary`n`n    a visual`n`nA tag$([char]::ConvertFromUtf32(0xE0067)) here.`n`n$marked`n", $utf8)
            $tag = & $call @{ Path = $file }
            $england = -join (0x1F3F4, 0xE0067, 0xE0062, 0xE0065, 0xE006E, 0xE0067, 0xE007F | ForEach-Object { [char]::ConvertFromUtf32($_) })
            [IO.File]::WriteAllText($file, "## Summary`n`n    a visual`n`nA flag, $england, in a body.`n`n$marked`n", $utf8)
            $flag = & $call @{ Path = $file }
            ($tag, $flag) | ForEach-Object { Write-Host ($_.Text.TrimEnd() -replace '(?m)^', '    ') }
            $tag.Code -eq 1 -and $tag.Text -match '(?m)^pr-body-check: line 5, column 6 holds U\+E0067, a format character' -and
                $flag.Code -eq 0 } }
        # Just outside a flag's tags (PR #567's review, I, as #566's I route 1): a tag after
        # England's cancel tag, and tags after U+1F3F4 with no cancel tag.
        @{ Name = 'a body holding a tag after England''s flag fails at line 5, column 23, and one holding tags with no cancel tag at line 5, column 11 (PR #567''s review, I)'; Test = {
            $file = Join-Path $temp 'format-flag.md'
            $utf8 = [Text.UTF8Encoding]::new($false)
            $after = -join (0x1F3F4, 0xE0067, 0xE0062, 0xE0065, 0xE006E, 0xE0067, 0xE007F, 0xE0067 | ForEach-Object { [char]::ConvertFromUtf32($_) })
            [IO.File]::WriteAllText($file, "## Summary`n`n    a visual`n`nA flag, $after, in a body.`n`n$marked`n", $utf8)
            $extra = & $call @{ Path = $file }
            $open = -join (0x1F3F4, 0xE0067, 0xE0062 | ForEach-Object { [char]::ConvertFromUtf32($_) })
            [IO.File]::WriteAllText($file, "## Summary`n`n    a visual`n`nA flag, $open, in a body.`n`n$marked`n", $utf8)
            $uncancelled = & $call @{ Path = $file }
            ($extra, $uncancelled) | ForEach-Object { Write-Host ($_.Text.TrimEnd() -replace '(?m)^', '    ') }
            $extra.Code -eq 1 -and $extra.Text -match '(?m)^pr-body-check: line 5, column 23 holds U\+E0067, a format character' -and
                $uncancelled.Code -eq 1 -and $uncancelled.Text -match '(?m)^pr-body-check: line 5, column 11 holds U\+E0067, a format character' } }
        # U+200D between two ASCII letters, just outside an emoji (Truls, 2026-12-06, PR #567's
        # review, D, as #566's F route 2).
        @{ Name = 'a body holding U+200D between two letters fails naming line 5, column 6 (PR #567''s review, D)'; Test = {
            $file = Join-Path $temp 'format-zwj.md'
            [IO.File]::WriteAllText($file, "## Summary`n`n    a visual`n`nA sub$([char] 0x200D)ject here.`n`n$marked`n", [Text.UTF8Encoding]::new($false))
            $zwj = & $call @{ Path = $file }
            Write-Host ($zwj.Text.TrimEnd() -replace '(?m)^', '    ')
            $zwj.Code -eq 1 -and $zwj.Text -match '(?m)^pr-body-check: line 5, column 6 holds U\+200D, a format character' } }
        @{ Name = 'the three headings in order pass, with other sections before, between and after them, trailing whitespace, and CRLF line endings (whose carriage return the trim takes)'; Test = {
            $lf = @(Get-HeadingProblem "Closes #1`n`n## Why`n`n## Summary`n`nA change.`n`n## Notes`n`n## Evidence  `n`nRun.`n`n## Merge Danger`t`n`nNone.`n`n## Review`n")
            $crlf = @(Get-HeadingProblem "## Summary`r`n`r`n## Evidence`r`n`r`n## Merge Danger`r`n")
            $lf.Count -eq 0 -and $crlf.Count -eq 0 } }
        @{ Name = 'a heading missing, one twice and the three out of order are each refused by name; a run with problems reports them all'; Test = {
            $missing = @(Get-HeadingProblem "## Summary`n`n## Merge Danger`n")
            $twice = @(Get-HeadingProblem "## Summary`n## Evidence`n## Evidence`n## Merge Danger`n## Evidence`n")
            $order = @(Get-HeadingProblem "## Evidence`n## Summary`n## Merge Danger`n")
            $both = @(Get-HeadingProblem "## Summary`n## Summary`n")
            $missing.Count -eq 1 -and $missing[0] -match '`## Evidence` is missing' -and
                $twice.Count -eq 1 -and $twice[0] -match '`## Evidence` stands 3 times' -and
                $order.Count -eq 1 -and $order[0] -match 'in the order Evidence, Summary, Merge Danger' -and
                $both.Count -eq 3 -and $both[0] -match 'Summary` stands 2 times' } }
        @{ Name = 'a heading only inside a fenced block, indented, closed with ##, underlined, or in other case is taken as missing'; Test = {
            $rest = "`n## Evidence`n## Merge Danger`n"
            $forms = "``````text`n## Summary`n```````n", "~~~`n## Summary`n~~~`n", "  ``````md`n## Summary`n  ```````n",
                " ## Summary`n", "## Summary ##`n", "Summary`n-------`n", "Summary`n=======`n", "## summary`n", "##Summary`n"
            $missing = @($forms | ForEach-Object { @(Get-HeadingProblem ($_ + $rest)) | Where-Object { $_ -match '`## Summary` is missing' } })
            $missing.Count -eq $forms.Count } }
        @{ Name = 'run on a body without the headings, or an empty one, it exits 1 naming each heading missing'; Test = {
            $file = Join-Path $temp 'body.md'
            Set-Content -LiteralPath $file -Value 'Just prose, with no headings.'
            $refused = & $call @{ Path = $file }
            $empty = & $run @('-Body', '')
            Write-Host ($refused.Text.TrimEnd() -replace '(?m)^', '    ')
            $refused.Code -eq 1 -and $empty.Code -eq 1 -and
                @([regex]::Matches($refused.Text, '(?m)^pr-body-check: `## (Summary|Evidence|Merge Danger)` is missing')).Count -eq 3 -and
                $refused.Text -match '(?m)^FAILED - pr-body-check: .*3 problem' } }
        @{ Name = 'PR #174''s first-drafted sentence about a sibling is refused, naming it, and passes with a commit and an ISO date'; Test = {
            $bare = @(Get-SiblingProblem 'No sibling calls it until its pin moves.')
            $cited = @(Get-SiblingProblem 'No sibling calls it until its pin moves past 3e86514, merged 2026-10-20.')
            $bare.Count -eq 1 -and $bare[0].Missing -eq 'a commit and an ISO date' -and $bare[0].Sentence -eq 'No sibling calls it until its pin moves.' -and
                $cited.Count -eq 0 } }
        @{ Name = 'a sentence naming either sibling repository, or Siblings in capitals, with only one of the two is refused, and only that sentence of its paragraph'; Test = {
            $commitOnly = @(Get-SiblingProblem "Intro.`n`ngrado-factorio-modpack pins a882314. Its gate is fine.")
            $dateOnly = @(Get-SiblingProblem 'realistic-fusion-refreshed was read on 2026-10-20.')
            $capital = @(Get-SiblingProblem 'Siblings are untouched, read 2026-10-20.')
            $commitOnly.Count -eq 1 -and $commitOnly[0].Line -eq 3 -and $commitOnly[0].Missing -eq 'an ISO date' -and $commitOnly[0].Sentence -eq 'grado-factorio-modpack pins a882314.' -and
                $dateOnly.Count -eq 1 -and $dateOnly[0].Missing -eq 'a commit' -and $capital.Count -eq 1 } }
        @{ Name = 'a bare reference to a sibling''s ticket or pull request is no statement, nor is the word inside a longer one or a title without modpack; an address is read; a sentence in a fenced block is not read, and a hex word with no digit is no commit'; Test = {
            $refs = @(Get-SiblingProblem "Filed as grado-factorio-modpack#337, after trulsjo/realistic-fusion-refreshed#12.`n- Unblocks grado-factorio-modpack#331.")
            $fenced = @(Get-SiblingProblem "``````text`nThe sibling is grado-factorio-modpack.`n```````n")
            $word = @(Get-SiblingProblem 'The sibling defaced nothing on 2026-10-20.')
            $inName = @(Get-SiblingProblem 'Get-SiblingProblem and -CiteSiblings are new.')
            # Held to what the header says is not seen: a title without modpack. An address
            # holding the name is read.
            $title = @(Get-SiblingProblem 'The Realistic Fusion Refreshed pins this.')
            $address = @(Get-SiblingProblem 'See https://github.com/trulsjo/grado-factorio-modpack for it.')
            $refs.Count -eq 0 -and $fenced.Count -eq 0 -and $word.Count -eq 1 -and $word[0].Missing -eq 'a commit' -and $inName.Count -eq 0 -and
                $title.Count -eq 0 -and $address.Count -eq 1 } }
        @{ Name = 'the modpack and RFR, each a word of its own, are refused and pass with a commit and an ISO date, and so is the modpack''s title; inside a longer word on either side, or rfr in lower case, they are none (#229)'; Test = {
            $modpack = @(Get-SiblingProblem 'The modpack is at its pin.')
            $modpackCited = @(Get-SiblingProblem 'The modpack is at its pin, 6be6609, read 2026-10-25.')
            $rfr = @(Get-SiblingProblem 'RFR''s gate runs it.')
            $rfrCited = @(Get-SiblingProblem 'RFR''s gate runs it at ff59e79, read 2026-10-25.')
            $modpackTitle = @(Get-SiblingProblem 'The Grado Factorio Modpack pins this.')
            $inWord = @(Get-SiblingProblem '`resolve-modpack.ps1` reads it.')
            $after = @(Get-SiblingProblem 'modpack-check and RFRs read it.')
            $lower = @(Get-SiblingProblem 'rfr is a prefix.')
            $modpack.Count -eq 1 -and $modpack[0].Missing -eq 'a commit and an ISO date' -and $modpackCited.Count -eq 0 -and
                $rfr.Count -eq 1 -and $rfr[0].Missing -eq 'a commit and an ISO date' -and $rfrCited.Count -eq 0 -and
                $modpackTitle.Count -eq 1 -and $inWord.Count -eq 0 -and $after.Count -eq 0 -and $lower.Count -eq 0 } }
        @{ Name = 'an indented code block after a blank line is not read, nor after a list a fence at the margin ended; the same line under a list item, or a paragraph''s indented continuation, is (#233)'; Test = {
            $code = @(Get-SiblingProblem "Intro.`n`n    pr-body-check: line 9 says the modpack is old.`n`n    It still is.`nAfter.")
            $start = @(Get-SiblingProblem "`tThe sibling is old.")
            $item = @(Get-SiblingProblem "- An item.`n`n    pr-body-check: line 9 says the modpack is old.")
            $joined = @(Get-SiblingProblem "Intro says`n    the modpack is old.")
            $afterFence = @(Get-SiblingProblem "- An item.`n`n``````text`nx`n```````n`n    the modpack is old.")
            $code.Count -eq 0 -and $start.Count -eq 0 -and $item.Count -eq 1 -and $item[0].Line -eq 3 -and $afterFence.Count -eq 0 -and
                $joined.Count -eq 1 -and $joined[0].Sentence -eq 'Intro says the modpack is old.' } }
        @{ Name = 'the modpack and RFR in a code span are not read, nor in one holding a sentence break; a full name in one is, and so is a short spelling outside the span (#234)'; Test = {
            $spanned = @(Get-SiblingProblem 'Case 17 holds `modpack` as a word. `RFR` is a spelling. ``modpack`` too.')
            $fullName = @(Get-SiblingProblem '`grado-factorio-modpack` pins its pin.')
            $outside = @(Get-SiblingProblem 'The modpack pins `x`.')
            $cut = @(Get-SiblingProblem 'Quoted `the modpack is old. Add a commit` here.')
            $spanned.Count -eq 0 -and $cut.Count -eq 0 -and $fullName.Count -eq 1 -and $outside.Count -eq 1 } }
        @{ Name = 'run with -CiteSiblings on such a body it exits 1 naming the line; without it, as a sibling''s CI runs it, the same body passes'; Test = {
            $file = Join-Path $temp 'body.md'
            Set-Content -LiteralPath $file -Value "## Summary`n`nNo sibling calls it until its pin moves.`n`n$marked"
            $refused = & $call @{ Path = $file; CiteSiblings = $true }
            $passed = & $call @{ Path = $file }
            Write-Host ($refused.Text.TrimEnd() -replace '(?m)^', '    ')
            $refused.Code -eq 1 -and $refused.Text -match '(?m)^pr-body-check: line 3 says "No sibling calls it until its pin moves\.", a statement about a sibling with no commit and no ISO date' -and
                $refused.Text -match '(?m)^FAILED - pr-body-check: .*1 statement' -and $passed.Code -eq 0 } }
        @{ Name = 'the four markers each under its heading pass: in a list, after a ### heading or other lines, and with none after Before and After; run on such a body it exits 0'; Test = {
            $listed = @(Get-MarkerProblem "## Summary`n`n## Evidence`n`nRun.`n`n### Runs`n`n- **Before:** 3 failed`n- **After:** none failed`n`n## Merge Danger`n`n**Door:** one-way`n`nWhy.`n`n**Blast Radius:** consumers`n`n## Review")
            $file = Join-Path $temp 'body.md'
            Set-Content -LiteralPath $file -Value "## Summary`n`nA change.`n`n$marked"
            $passed = & $call @{ Path = $file }
            Write-Host ($passed.Text.TrimEnd() -replace '(?m)^', '    ')
            $listed.Count -eq 0 -and @(Get-MarkerProblem "## Summary`n`n$marked").Count -eq 0 -and
                $passed.Code -eq 0 -and $passed.Text -match '(?m)^OK - pr-body-check: .*, in order, with ## Evidence and ## Merge Danger each carrying its markers\.' } }
        @{ Name = 'a body with the three headings and no marker is refused, naming each of the four and its heading; one under the wrong heading, in other case, without its colon, or only in a fenced block is missing'; Test = {
            $file = Join-Path $temp 'body.md'
            Set-Content -LiteralPath $file -Value "## Summary`n`nA change.`n`n## Evidence`n`nIt works.`n`n## Merge Danger`n`nLow."
            $refused = & $call @{ Path = $file }
            Write-Host ($refused.Text.TrimEnd() -replace '(?m)^', '    ')
            $named = @('Before', 'After' | ForEach-Object { "\*\*${_}:\*\*`` is missing under ``## Evidence``" }) + @('Door', 'Blast Radius' | ForEach-Object { "\*\*${_}:\*\*`` is missing under ``## Merge Danger``" })
            $wrong = @(Get-MarkerProblem ("## Summary`n`n**Before:** none`n`n## Evidence`n`n**after:** none`n**Before** none`n**Door:** two-way`n`n" +
                "## Merge Danger`n`n**After:** none`n``````text`n**Door:** two-way`n```````n**Blast Radius:** none"))
            $refused.Code -eq 1 -and -not ($named | Where-Object { $refused.Text -notmatch "(?m)^pr-body-check: ``$_" }) -and
                $refused.Text -match '(?m)^FAILED - pr-body-check: .*4 marker' -and
                $refused.Text -match '\*\*Before:\*\* and \*\*After:\*\*, each saying none where there is nothing to show, and under ## Merge Danger \*\*Door:\*\* and \*\*Blast Radius:\*\*\.' -and
                ($wrong -join '|') -eq ('`**Before:**` is missing under `## Evidence`|`**After:**` is missing under `## Evidence`|' +
                    '`**Door:**` is missing under `## Merge Danger`') } }
        @{ Name = 'a Summary holding a fenced block, a tilde fence or an indented code block has a visual; one with no ## Summary is left to the headings (#264)'; Test = {
            $fenced = @(Get-VisualProblem "## Summary`n`nA change.`n`n``````diff`n+ a line`n```````n`n$marked")
            $tilde = @(Get-VisualProblem "## Summary`n`n~~~text`ntree`n~~~`n`n$marked")
            $indented = @(Get-VisualProblem "## Summary`n`nA change:`n`n    on(save)`n      write`n`n$marked")
            $none = @(Get-VisualProblem $marked)
            $fenced.Count -eq 0 -and $tilde.Count -eq 0 -and $indented.Count -eq 0 -and $none.Count -eq 0 } }
        @{ Name = 'a Summary of prose and code spans, one whose only code block is under another heading, or one whose indented line continues a list item, has none'; Test = {
            $prose = @(Get-VisualProblem "## Summary`n`nIt runs ``a * b`` and more.`n`n$marked")
            $elsewhere = @(Get-VisualProblem "## Summary`n`nA change.`n`n## Evidence`n`n``````text`nok`n```````n`n**Before:** x`n**After:** y`n`n## Merge Danger`n`n**Door:** two-way`n`n**Blast Radius:** none")
            $item = @(Get-VisualProblem "## Summary`n`n- an item`n`n    still the item`n`n$marked")
            $want = '`## Summary` holds no visual: no fenced or indented code block stands under it'
            ($prose -join '|') -eq $want -and ($elsewhere -join '|') -eq $want -and ($item -join '|') -eq $want } }
        @{ Name = 'run with -RequireSummaryVisual on a Summary with no visual it exits 1 saying so; without it the same body passes, and with it a body with one passes'; Test = {
            $file = Join-Path $temp 'body.md'
            Set-Content -LiteralPath $file -Value "## Summary`n`nA change.`n`n$marked"
            $refused = & $call @{ Path = $file; RequireSummaryVisual = $true }
            $passed = & $call @{ Path = $file }
            Set-Content -LiteralPath $file -Value "## Summary`n`n``````text`nscripts/`n```````n`n$marked"
            $drawn = & $call @{ Path = $file; RequireSummaryVisual = $true }
            Write-Host ($refused.Text.TrimEnd() -replace '(?m)^', '    ')
            $refused.Code -eq 1 -and $refused.Text -match '(?m)^pr-body-check: `## Summary` holds no visual' -and
                $refused.Text -match '(?m)^FAILED - pr-body-check: .*1 Summary with no visual' -and
                $passed.Code -eq 0 -and $passed.Text -notmatch 'Summary holds a visual' -and
                $drawn.Code -eq 0 -and $drawn.Text -match '## Summary holds a visual\.' } }
        @{ Name = 'any other ## heading ends a section: a marker after it is missing'; Test = {
            $after = @(Get-MarkerProblem ("## Evidence`n`n**Before:** none`n`n## Notes`n`n**After:** none`n`n" +
                "## Merge Danger`n`n**Door:** two-way`n`n## Review`n`n**Blast Radius:** none"))
            ($after -join '|') -eq '`**After:**` is missing under `## Evidence`|`**Blast Radius:**` is missing under `## Merge Danger`' } }
        @{ Name = 'the fixture''s commits carry a fixed author and committer date, so each run makes the same hashes (#288)'; Test = {
            # The dates, not a hash: a hash changes with the messages and with git's object format.
            # In Unix seconds, alike in every git; an ISO date ends Z or +00:00 by version.
            $dates = @($root, $onMain, $onBranch | ForEach-Object { git -C $repo log -1 --format='%at %ct' $_ })
            $at = [DateTimeOffset]::new(2026, 1, 1, 0, 0, 0, [TimeSpan]::Zero).ToUnixTimeSeconds()
            $want = "$at $at"
            if ($dates -ne $want) { Write-Host "    $($dates -join ' | ')" }
            $dates.Count -eq 3 -and -not ($dates -ne $want) } }
        @{ Name = 'a cited run is an address of this repository''s run, or run, run id or CI''s run before nine digits or more; another repository''s address, a bare number, a short one and one after databaseId are passed over (#455, #638)'; Test = {
            $ids = @(Get-CitedRun -Repo 'octo/repo' -Text ("CI's run 43513588892 passed, as run id 40596186420 did; Run`n42486073408 too. " +
                    'See https://github.com/octo/repo/actions/runs/123456789/job/5 and https://github.com/OCTO/REPO/actions/runs/123456789. ' +
                    'Not https://github.com/other/repo/actions/runs/987654321, nor 1234567890 alone, nor run 12345678, nor rerun 555555555, nor `databaseId` 666666666.'))
            ($ids -join ',') -eq '43513588892,40596186420,42486073408,123456789' } }
        @{ Name = 'the check workflow''s name and the name of the step that runs check.ps1 are read from the workflow (#455)'; Test = {
            $wf = Get-CheckWorkflow -Text ("# a comment`nname: check`n`njobs:`n  check:`n    steps:`n      - uses: actions/checkout@x`n" +
                "      - name: Parse every script`n        run: pwsh -NoProfile -File scripts/check.ps1`n      - name: Later`n        run: pwsh -File scripts/other.ps1")
            $none = try { Get-CheckWorkflow -Text "name: check`n"; 'read' } catch { $_.Exception.Message }
            $unnamed = try { (Get-CheckWorkflow -Text ("name: check`njobs:`n  check:`n    steps:`n      - name: Set up`n        run: echo`n" +
                        "      - shell: pwsh`n        run: pwsh -NoProfile -File scripts/check.ps1")).Step } catch { $_.Exception.Message }
            $wf.Workflow -ceq 'check' -and $wf.Step -ceq 'Parse every script' -and $none -match 'no step' -and $unnamed -match 'no step' } }
        @{ Name = 'a run on the head whose check.ps1 step passed on every job passes, though its body step failed (#455)'; Test = {
            $got = & $runCheck "CI's run 111111111 passed."
            @($got.Ids).Count -eq 1 -and @($got.Problems).Count -eq 0 } }
        @{ Name = 'a run on another commit fails, naming the run and the commit it ran on (#455)'; Test = {
            $got = @((& $runCheck 'run 222222222').Problems)
            $got.Count -eq 1 -and $got[0] -ceq "run 222222222 ran on $onMain, not on the head, $onBranch" } }
        @{ Name = 'a run whose check.ps1 step failed, or was skipped, on one job fails, naming the job (#455)'; Test = {
            $failed = @((& $runCheck 'run 333333333').Problems); $skipped = @((& $runCheck 'run 444444444').Problems)
            $failed.Count -eq 1 -and $failed[0] -ceq "run 333333333's step ""$step"" concluded failure on ubuntu-latest" -and
                $skipped.Count -eq 1 -and $skipped[0] -ceq "run 444444444's step ""$step"" concluded skipped on ubuntu-latest" } }
        @{ Name = 'a run with no job, one whose job has no check.ps1 step, and one whose step has not concluded each fail, named (#455)'; Test = {
            $jobless = @((& $runCheck 'run 666666666').Problems); $stepless = @((& $runCheck 'run 777777777').Problems)
            $pending = @((& $runCheck 'run 888888888').Problems)
            $jobless.Count -eq 1 -and $jobless[0] -ceq 'run 666666666 has no job' -and
                $stepless.Count -eq 1 -and $stepless[0] -ceq "run 777777777's step ""$step"" concluded nothing, having no such step, on ubuntu-latest" -and
                $pending.Count -eq 1 -and $pending[0] -ceq "run 888888888's step ""$step"" concluded nothing yet on ubuntu-latest" } }
        @{ Name = 'a run of another workflow fails, naming it (#455)'; Test = {
            $got = @((& $runCheck 'run 555555555').Problems)
            $got.Count -eq 1 -and $got[0] -ceq 'run 555555555 is of the workflow release, not check' } }
        @{ Name = 'an id gh cannot find fails, with what gh said (#455)'; Test = {
            $got = @((& $runCheck 'run 999999999').Problems)
            $got.Count -eq 1 -and $got[0] -ceq 'run 999999999 could not be read: could not find any workflow run with ID: 999999999' } }
        @{ Name = 'with -CheckRuns and no head the check passes and says it read no run; without -CheckRuns a run id passes as unchecked, as before (#455)'; Test = {
            $file = Join-Path $temp 'body.md'
            Set-Content -LiteralPath $file -Value "## Summary`n`nCI's run 43513588892 passed.`n`n$marked"
            $noHead = & $call @{ Path = $file; CheckRuns = $true }
            $off = & $call @{ Path = $file }
            Write-Host ($noHead.Text.TrimEnd() -replace '(?m)^', '    ')
            $noHead.Code -eq 0 -and $noHead.Text -match 'No head was given, so the 1 cited run\(s\) were NOT read\.' -and
                $off.Code -eq 0 -and $off.Text -match '1 named no commit here and were NOT checked\.' -and $off.Text -notmatch 'cited run' } }
        @{ Name = 'a body closing #7 fails where another open pull request closes #7, naming the issue and that pull request; one closing #8 alone passes (#463)'; Test = {
            $got = Get-ClosingOverlap -Text "Closes #7`nCloses #9`n`nBody." -Repo 'octo/repo' -ListOpen { @([pscustomobject]@{ number = 12; body = "Closes #7`n" }, [pscustomobject]@{ number = 13; body = 'Closes #8' }) }
            $problems = @($got.Problems)
            ($got.Closes -join ',') -ceq '7,9' -and $got.Listed -eq 2 -and $problems.Count -eq 1 -and $problems[0] -ceq 'this body closes #7, which the open pull request #12 closes too' } }
        @{ Name = 'the body''s own pull request is left out of the comparison; with no number, it is compared (#463)'; Test = {
            $list = { @([pscustomobject]@{ number = 12; body = 'Closes #7' }) }
            $own = Get-ClosingOverlap -Text 'Closes #7' -Own 12 -ListOpen $list
            $none = Get-ClosingOverlap -Text 'Closes #7' -ListOpen $list
            @($own.Problems).Count -eq 0 -and $own.Listed -eq 0 -and @($none.Problems).Count -eq 1 } }
        @{ Name = 'another pull request''s closing keyword in a sentence counts, by Get-ClosingKeyword''s rule, and so does this repository''s qualified reference and address; another repository''s, and a keyword-less mention, do not (#463)'; Test = {
            $fixes = Get-ClosingOverlap -Text 'Closes #7' -Repo 'octo/repo' -ListOpen { @([pscustomobject]@{ number = 12; body = 'This fixes #7 in passing.' }) }
            $theirs = @(Get-ClosedIssue -Repo 'Octo/Repo' -AnyKeyword -Text ('It resolves octo/repo#3, fixes: https://github.com/OCTO/repo/issues/4, closes other/repo#5 ' +
                    'and https://github.com/other/repo/issues/6, and mentions #8.'))
            $noRepo = @(Get-ClosedIssue -AnyKeyword -Text 'It fixes octo/repo#3 and closes #4.')
            $lines = @(Get-ClosedIssue -Text "Closes #2`nIt fixes #4.`nCloses #2")
            @($fixes.Problems).Count -eq 1 -and $fixes.Problems[0] -match '#7, which the open pull request #12' -and
                ($theirs -join ',') -ceq '3,4' -and ($noRepo -join ',') -ceq '4' -and ($lines -join ',') -ceq '2' } }
        @{ Name = 'a list gh cannot give fails the body with what gh said; a body that closes nothing asks for no list (#463)'; Test = {
            # A list, not a counter: the stand-in runs in a scope of its own.
            $asked = [System.Collections.Generic.List[string]]::new()
            $failed = Get-ClosingOverlap -Text 'Closes #7' -ListOpen { 'HTTP 403: Resource not accessible by integration' }
            $nothing = Get-ClosingOverlap -Text 'It fixes nothing.' -ListOpen { $asked.Add('listed'); @() }
            $problems = @($failed.Problems)
            $problems.Count -eq 1 -and $problems[0] -ceq 'the open pull requests could not be listed, so whether another closes an issue this body closes was NOT checked: HTTP 403: Resource not accessible by integration' -and
                @($nothing.Problems).Count -eq 0 -and $asked.Count -eq 0 } }
        @{ Name = 'run with -CheckClosing, a gh on the path listing #12 closing #7 fails the body naming both, and -PullRequest 12 passes it; without the switch it passes and gh is never run (#463)'; Test = {
            $file = Join-Path $temp 'body.md'
            Set-Content -LiteralPath $file -Value "Closes #7`n`n## Summary`n`nA change.`n`n$marked"
            # A gh that records each call and lists one open pull request.
            $bin = Join-Path $temp 'fake-gh'
            New-Item -ItemType Directory -Path $bin -Force | Out-Null
            $calls = Join-Path $bin 'calls.txt'
            if ($IsWindows) { Set-Content -LiteralPath (Join-Path $bin 'gh.cmd') -Value "@echo off`r`necho %* >> `"%~dp0calls.txt`"`r`necho [{`"number`":12,`"body`":`"Closes #7`"}]" }
            else {
                Set-Content -LiteralPath (Join-Path $bin 'gh') -Value "#!/bin/sh`necho `"`$*`" >> `"`$(dirname `"`$0`")/calls.txt`"`necho '[{`"number`":12,`"body`":`"Closes #7`"}]'"
                chmod +x (Join-Path $bin 'gh')
            }
            $kept = $env:PATH
            $env:PATH = "$bin$([IO.Path]::PathSeparator)$env:PATH"
            try {
                $off = & $call @{ Path = $file }
                $offCalls = Test-Path -LiteralPath $calls
                $refused = & $call @{ Path = $file; CheckClosing = $true }
                $own = & $call @{ Path = $file; CheckClosing = $true; PullRequest = 12 }
            }
            finally { $env:PATH = $kept }
            $said = @(if (Test-Path -LiteralPath $calls) { Get-Content -LiteralPath $calls })
            Write-Host ($refused.Text.TrimEnd() -replace '(?m)^', '    ')
            $off.Code -eq 0 -and -not $offCalls -and $off.Text -notmatch 'open pull request' -and
                $refused.Code -eq 1 -and $refused.Text -match '(?m)^pr-body-check: this body closes #7, which the open pull request #12 closes too\.' -and
                $refused.Text -match '(?m)^FAILED - pr-body-check: .*1 problem\(s\) with the issues it closes' -and
                $own.Code -eq 0 -and $own.Text -match 'No other open pull request, of 0 compared, closes an issue it closes\.' -and
                $said.Count -eq 2 -and -not ($said | Where-Object { $_.Trim() -cne 'pr list --state open --limit 1000 --json number,body' }) } }
        @{ Name = 'a gh that exits 0 with a hint: on stderr and the JSON on stdout is read from stdout: with -CheckRuns the cited run passes, and with -CheckClosing the open pull request closing #7 is named (#511)'; Test = {
            $file = Join-Path $temp 'hinted.md'
            Set-Content -LiteralPath $file -Value "Closes #7`n`n## Summary`n`nCI's run 111111111 passed.`n`n$marked"
            $runJson = '{"headSha":"' + $onBranch + '","workflowName":"check","jobs":[{"name":"ubuntu-latest","steps":[{"name":"' + $step + '","conclusion":"success"}]}]}'
            $runs = & $callWith (& $standIn 'hinted-run' $runJson $hint) @{ Path = $file; CheckRuns = $true; Head = $onBranch }
            $open = & $callWith (& $standIn 'hinted-list' '[{"number":12,"body":"Closes #7"}]' $hint) @{ Path = $file; CheckClosing = $true }
            ($runs, $open) | ForEach-Object { Write-Host ($_.Text.TrimEnd() -replace '(?m)^', '    ') }
            $runs.Code -eq 0 -and $runs.Text -match '1 cited run\(s\) of the check workflow, each on the head' -and
                $open.Code -eq 1 -and $open.Text -match '(?m)^pr-body-check: this body closes #7, which the open pull request #12 closes too\.' -and
                ($runs.Text + $open.Text) -notmatch 'ConvertFrom-Json|Conversion from JSON' } }
        @{ Name = 'a body whose one problem is a commit not on main exits 1, its FAILED line counting that alone (#500)'; Test = {
            $file = Join-Path $temp 'gate-off.md'
            Set-Content -LiteralPath $file -Value "## Summary`n`nMade in ``$($onBranch.Substring(0, 7))``.`n`n$marked"
            $r = & $call @{ Path = $file }
            Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ')
            $r.Code -eq 1 -and $r.Text -match (& $failedLine 1 0 0) } }
        @{ Name = 'a body whose one problem is a closing keyword outside a Closes #N line exits 1, its FAILED line counting that alone (#500)'; Test = {
            $file = Join-Path $temp 'gate-closing.md'
            Set-Content -LiteralPath $file -Value "## Summary`n`nIt fixes #4 in passing.`n`n$marked"
            $r = & $call @{ Path = $file }
            Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ')
            $r.Code -eq 1 -and $r.Text -match (& $failedLine 0 1 0) } }
        @{ Name = 'a body whose one problem is a missing template heading exits 1, its FAILED line counting that alone (#500)'; Test = {
            $file = Join-Path $temp 'gate-headings.md'
            Set-Content -LiteralPath $file -Value "A change.`n`n$marked"
            $r = & $call @{ Path = $file }
            Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ')
            $r.Code -eq 1 -and $r.Text -match '`## Summary` is missing' -and $r.Text -match (& $failedLine 0 0 1) } }
        @{ Name = 'with -CheckRuns, a body whose one problem is a cited run off the head exits 1, its FAILED line counting that alone (#500)'; Test = {
            $file = Join-Path $temp 'gate-runs.md'
            Set-Content -LiteralPath $file -Value "## Summary`n`nCI's run 111111111 passed.`n`n$marked"
            $offHead = '{"headSha":"' + $onMain + '","workflowName":"check","jobs":[{"name":"ubuntu-latest","steps":[{"name":"' + $step + '","conclusion":"success"}]}]}'
            $r = & $callWith (& $standIn 'gate-runs' $offHead) @{ Path = $file; CheckRuns = $true; Head = $onBranch }
            Write-Host ($r.Text.TrimEnd() -replace '(?m)^', '    ')
            $r.Code -eq 1 -and $r.Text -match "(?m)^pr-body-check: run 111111111 ran on $onMain, not on the head" -and
                $r.Text -match (& $failedLine 0 0 0 ', and 1 problem\(s\) with the cited runs\. 1 named no commit here and were NOT checked') } }
        @{ Name = 'with -Fragment, a fragment naming a branch commit fails naming it, and one with a closing keyword outside a Closes #N line fails naming its line, though neither carries the template (#509)'; Test = {
            $branch = Join-Path $temp 'fragment-branch.md'
            Set-Content -LiteralPath $branch -Value "The reviewer read ``$($onBranch.Substring(0, 7))``."
            $closes = Join-Path $temp 'fragment-closes.md'
            Set-Content -LiteralPath $closes -Value "A plain report.`nIt fixes #4 in passing."
            $named = & $call @{ Path = $branch; Fragment = $true }
            $keyword = & $call @{ Path = $closes; Fragment = $true }
            ($named, $keyword) | ForEach-Object { Write-Host ($_.Text.TrimEnd() -replace '(?m)^', '    ') }
            $named.Code -eq 1 -and $named.Text -match "(?m)^pr-body-check: $($onBranch.Substring(0, 7)) is a commit that is not on origin/main\." -and
                $keyword.Code -eq 1 -and $keyword.Text -match '(?m)^pr-body-check: line 2 says "fixes #4"' -and
                ($named.Text + $keyword.Text) -notmatch 'is missing|pr template''s three headings' } }
        @{ Name = 'with -Fragment, a fragment with no template, no branch commit and no stray closing keyword passes, saying the template was NOT checked, though -RequireSummaryVisual is given; without it the same file fails on the template (#509)'; Test = {
            $file = Join-Path $temp 'fragment-clean.md'
            # A Summary with no code block, which -RequireSummaryVisual would fail were it read.
            Set-Content -LiteralPath $file -Value "## Summary`n`nA plain report naming PR #499 and ``$($onMain.Substring(0, 7))``, on main."
            $fragment = & $call @{ Path = $file; Fragment = $true; RequireSummaryVisual = $true }
            $whole = & $call @{ Path = $file }
            Write-Host ($fragment.Text.TrimEnd() -replace '(?m)^', '    ')
            $fragment.Code -eq 0 -and $fragment.Text -match '(?m)^OK - pr-body-check: 1 word\(s\) of the body name a commit, each on origin/main, and no closing keyword stands outside a Closes #N line\. Read as a fragment, so the pr template''s headings, markers and Summary were NOT checked\.' -and
                $whole.Code -eq 1 -and $whole.Text -match '`## Evidence` is missing' } }
        @{ Name = 'with -Fragment, every other switch runs as asked: -CiteSiblings, -MaxLineLength and -CheckClosing each fail a fragment, and so does -CheckRuns; each FAILED line says the template was NOT checked and counts no template problem, though -RequireSummaryVisual is given and the Summary holds no visual (#509)'; Test = {
            $file = Join-Path $temp 'fragment-switches.md'
            Set-Content -LiteralPath $file -Value "Closes #7`n`n## Summary`n`nThe sibling repository does this too, in a line over forty.`n`nCI's run 111111111 passed."
            $offHead = '{"headSha":"' + $onMain + '","workflowName":"check","jobs":[{"name":"ubuntu-latest","steps":[{"name":"' + $step + '","conclusion":"success"}]}]}'
            $prose = & $callWith (& $standIn 'fragment-list' '[{"number":12,"body":"Closes #7"}]' '') @{ Path = $file; Fragment = $true; RequireSummaryVisual = $true; CiteSiblings = $true; MaxLineLength = 40; CheckClosing = $true }
            $runs = & $callWith (& $standIn 'fragment-run' $offHead '') @{ Path = $file; Fragment = $true; RequireSummaryVisual = $true; CheckRuns = $true; Head = $onBranch }
            ($prose, $runs) | ForEach-Object { Write-Host ($_.Text.TrimEnd() -replace '(?m)^', '    ') }
            $failed = { param([string] $Text) ($Text -split '\r?\n' | Where-Object { $_ -match '^FAILED - pr-body-check:' }) -join '' }
            $proseLine = & $failed $prose.Text; $runsLine = & $failed $runs.Text
            $prose.Code -eq 1 -and $prose.Text -match '(?m)^pr-body-check: line 5 says "The sibling repository' -and
                $prose.Text -match '(?m)^pr-body-check: line 5: the line is \d+ characters, over the limit of 40' -and
                $prose.Text -match '(?m)^pr-body-check: this body closes #7, which the open pull request #12 closes too\.' -and
                $proseLine -match '1 statement\(s\) about a sibling' -and $proseLine -match 'line\(s\) over 40 characters' -and
                $proseLine -match '1 problem\(s\) with the issues it closes' -and
                $runs.Code -eq 1 -and $runs.Text -match "(?m)^pr-body-check: run 111111111 ran on $onMain, not on the head" -and
                $runsLine -match '1 problem\(s\) with the cited runs' -and
                -not (@($proseLine, $runsLine) | Where-Object { $_ -notmatch 'Read as a fragment, so the pr template''s headings, markers and Summary were NOT checked\.' -or $_ -match 'Summary with no visual|pr template''s three headings|marker\(s\) of the pr template' }) } }
        @{ Name = 'a gh that exits 1 has what it wrote on stderr in the check''s output: the run could not be read, and the open pull requests could not be listed (#511)'; Test = {
            $file = Join-Path $temp 'refused.md'
            Set-Content -LiteralPath $file -Value "Closes #7`n`n## Summary`n`nCI's run 111111111 passed.`n`n$marked"
            $bin = & $standIn 'refusing' '' 'HTTP 404: Not Found' 1
            $runs = & $callWith $bin @{ Path = $file; CheckRuns = $true; Head = $onBranch }
            $open = & $callWith $bin @{ Path = $file; CheckClosing = $true }
            ($runs, $open) | ForEach-Object { Write-Host ($_.Text.TrimEnd() -replace '(?m)^', '    ') }
            $runs.Code -eq 1 -and $runs.Text -match 'run 111111111 could not be read: HTTP 404: Not Found' -and
                $open.Code -eq 1 -and $open.Text -match 'the open pull requests could not be listed, .*: HTTP 404: Not Found' } }
        @{ Name = 'with -MaxLineLength 40, a prose line over 40 fails the body, named with its length, and the failure line names markdown-rewrap.ps1 with the body''s file, or with none for -Body; a link''s target is not counted, as markdown-check.ps1 counts (#483)'; Test = {
            $file = Join-Path $temp "body-long's.md"
            $text = "## Summary`n`nThis prose line runs well past the forty character limit.`n`nSee [it](https://example.com/a/very/long/address/not/counted/at/all) now.`n`n$marked"
            Set-Content -LiteralPath $file -Value $text
            $byPath = & $call @{ Path = $file; MaxLineLength = 40 }
            $byBody = & $call @{ Body = $text; MaxLineLength = 40 }
            Write-Host ($byPath.Text.TrimEnd() -replace '(?m)^', '    ')
            $named = '(?m)^pr-body-check: line 3: the line is 57 characters, over the limit of 40, link targets and addresses not counted\.\r?$'
            # The rewrap beside this script, from the directory $call runs in, and the body's own
            # file, each whole and quoted as a command line takes it, the file's apostrophe doubled:
            # a hint naming another folder's rewrap or another file, or quoting it so, fails.
            $rewrap = [regex]::Escape("pwsh -File $(ConvertTo-QuotedArgument ([IO.Path]::GetRelativePath($repo, (Join-Path $PSScriptRoot 'markdown-rewrap.ps1')) -replace '\\', '/'))")
            $quotedFile = [regex]::Escape("'" + $file.Replace("'", "''") + "'")
            $byPath.Code -eq 1 -and $byPath.Text -match $named -and @([regex]::Matches($byPath.Text, '(?m)^pr-body-check: line ')).Count -eq 1 -and
                $byPath.Text -match "(?m)^FAILED - pr-body-check: .*, and 1 line\(s\) over 40 characters\. 1 line\(s\) over 40 are rewrapped by markdown-rewrap\.ps1: $rewrap -Path $quotedFile -MaxLineLength 40\r?$" -and
                $byBody.Code -eq 1 -and $byBody.Text -match $named -and
                $byBody.Text -match "(?m)rewrapped by markdown-rewrap\.ps1: $rewrap -Path <the body, saved as a \.md file> -MaxLineLength 40\r?$" } }
        @{ Name = 'a -MaxLineLength of 0 or less is refused, not taken as no limit: exit 1, and one FAILED line of its own on stderr, with no error view (#501)'; Test = {
            $file = Join-Path $temp 'zero.md'
            Set-Content -LiteralPath $file -Value "## Summary`n`nA change.`n`n$marked"
            # One process a limit, its stdout and stderr read apart and as written.
            $refused = foreach ($limit in '0', '-1') {
                $start = [Diagnostics.ProcessStartInfo]::new((Get-Command pwsh -CommandType Application | Select-Object -First 1).Source)
                foreach ($a in '-NoProfile', '-File', $PSCommandPath, $file, '-MaxLineLength', $limit) { $start.ArgumentList.Add($a) }
                $start.RedirectStandardOutput = $true; $start.RedirectStandardError = $true; $start.UseShellExecute = $false; $start.WorkingDirectory = $temp
                $child = [Diagnostics.Process]::Start($start)
                $out = $child.StandardOutput.ReadToEndAsync(); $err = $child.StandardError.ReadToEnd(); $child.WaitForExit()
                Write-Host ("$($out.Result)$err".TrimEnd() -replace '(?m)^', '    ')
                $child.ExitCode -eq 1 -and $out.Result -ceq '' -and $err -cmatch '\AFAILED - pr-body-check: -MaxLineLength must be 1 or more\. Leave it out for no limit\.\r?\n\z'
            }
            $refused -notcontains $false } }
        @{ Name = 'with -MaxLineLength 40, a long line where a file has front matter is named as rewrapped by hand, by file or by -Body, as the rewrap reads a file and leaves it; one after that block is not (PR #522''s panel review)'; Test = {
            $file = Join-Path $temp 'body-hand.md'
            $line = 'This prose line runs well past the forty character limit.'
            # A blank line before the closing ---, so the long line is no setext heading's text.
            $text = "---`n$line`n`n---`n`n## Summary`n`n$line`n`n$marked"
            Set-Content -LiteralPath $file -Value $text
            $byPath = & $call @{ Path = $file; MaxLineLength = 40 }
            $byBody = & $call @{ Body = $text; MaxLineLength = 40 }
            ($byPath, $byBody) | ForEach-Object { Write-Host ($_.Text.TrimEnd() -replace '(?m)^', '    ') }
            # The command for the line after the block alone, then the one in it by hand.
            $hand = '1 line\(s\) over 40 are rewrapped by markdown-rewrap\.ps1: .* -MaxLineLength 40\. 1 line\(s\) over 40, in the block the body opens with from its first --- to the next or to its end, are rewrapped by hand'
            $byPath.Code -eq 1 -and $byPath.Text -match $hand -and $byBody.Code -eq 1 -and $byBody.Text -match $hand } }
        @{ Name = 'with no -MaxLineLength, the same long line passes, and the OK line names no limit; with one, a body with no long line passes and says so (#483)'; Test = {
            $file = Join-Path $temp 'body-free.md'
            Set-Content -LiteralPath $file -Value "## Summary`n`nThis prose line runs well past the forty character limit.`n`n$marked"
            $free = & $call @{ Path = $file }
            $short = Join-Path $temp 'body-short.md'
            Set-Content -LiteralPath $short -Value "## Summary`n`nA short line.`n`n$marked"
            $held = & $call @{ Path = $short; MaxLineLength = 40 }
            $free.Code -eq 0 -and $free.Text -match '(?m)^OK - pr-body-check: ' -and $free.Text -notmatch 'characters' -and
                $held.Code -eq 0 -and $held.Text -match ' No prose line is over 40 characters\.' } }
        @{ Name = 'with -MaxLineLength alone, markdown-check.ps1''s other findings are not told: a body with a relative link and no long line passes (#483)'; Test = {
            $linked = Join-Path $temp 'body-linked.md'
            Set-Content -LiteralPath $linked -Value "## Summary`n`nSee [the page](docs/page.md).`n`n$marked"
            $got = & $call @{ Path = $linked; MaxLineLength = 40 }
            Write-Host ($got.Text.TrimEnd() -replace '(?m)^', '    ')
            $got.Code -eq 0 -and $got.Text -match ' No prose line is over 40 characters\.' } }
        @{ Name = 'with -CheckMarkdown, a body with an open code span fails, its line named in markdown-check.ps1''s words, counted in the FAILED line; without the switch the same body passes and nothing is said of it (#639)'; Test = {
            $file = Join-Path $temp 'body-span.md'
            Set-Content -LiteralPath $file -Value "## Summary`n`nRun ``git grep -n x and read it.`n`n$marked"
            $refused = & $call @{ Path = $file; CheckMarkdown = $true }
            $unasked = & $call @{ Path = $file }
            Write-Host ($refused.Text.TrimEnd() -replace '(?m)^', '    ')
            $refused.Code -eq 1 -and $refused.Text -match '(?m)^pr-body-check: line 3: a code span opened with ` is not closed in its paragraph\.\r?$' -and
                $refused.Text -match '(?m)^FAILED - pr-body-check: .*, and 1 finding\(s\) of markdown-check\.ps1 -Body other than line length\.\r?$' -and
                $unasked.Code -eq 0 -and $unasked.Text -notmatch 'markdown-check' } }
        @{ Name = 'with -CheckMarkdown, a body with a relative link fails, its line named, and so do one with a broken table row and one with an open emphasis; one with none of them passes, saying it has no such finding; two findings are told by line (#639)'; Test = {
            $given = [ordered]@{ 'link' = 'See [the page](docs/page.md).'; 'row' = "| a | b |`n|---|---|`n| x |"; 'emphasis' = 'An *open emphasis.'; 'two' = "An open ``span.`n`nSee [the page](docs/page.md)."; 'none' = 'See [it](https://example.com/), *read* as ``*.ps1``.' }
            $got = @{}
            foreach ($k in $given.Keys) { $got[$k] = & $call @{ Body = "## Summary`n`n$($given[$k])`n`n$marked"; CheckMarkdown = $true }; Write-Host ($got[$k].Text.TrimEnd() -replace '(?m)^', '    ') }
            $got.link.Code -eq 1 -and $got.link.Text -match '(?m)^pr-body-check: line 3: .*docs/page\.md' -and
                $got.row.Code -eq 1 -and $got.row.Text -match '(?m)^pr-body-check: line 5: ' -and
                $got.emphasis.Code -eq 1 -and $got.emphasis.Text -match '(?m)^pr-body-check: line 3: ' -and
                $got.two.Text -match '(?s)pr-body-check: line 3: .*pr-body-check: line 5: .*, and 2 finding\(s\) of' -and
                $got.none.Code -eq 0 -and $got.none.Text -match ' It has no finding of markdown-check\.ps1 -Body other than line length\.' } }
        @{ Name = 'a body with a long line and an open code span is told of each once, by line, with -MaxLineLength and -CheckMarkdown both, the FAILED line counting each apart; with -CheckMarkdown alone a long line passes (#639)'; Test = {
            $long = 'This prose line runs well past the forty character limit.'
            $both = & $call @{ Body = "## Summary`n`n$long`n`nAn open ``span.`n`n$marked"; CheckMarkdown = $true; MaxLineLength = 40 }
            $alone = & $call @{ Body = "## Summary`n`n$long`n`n$marked"; CheckMarkdown = $true }
            ($both, $alone) | ForEach-Object { Write-Host ($_.Text.TrimEnd() -replace '(?m)^', '    ') }
            $both.Code -eq 1 -and @([regex]::Matches($both.Text, '(?m)^pr-body-check: ')).Count -eq 2 -and
                @([regex]::Matches($both.Text, '(?m)^pr-body-check: line 3: the line is 57 characters')).Count -eq 1 -and
                @([regex]::Matches($both.Text, '(?m)^pr-body-check: line 5: a code span')).Count -eq 1 -and
                $both.Text -match '(?s)pr-body-check: line 3: .*pr-body-check: line 5: ' -and
                $both.Text -match '(?m)^FAILED - pr-body-check: .*, 1 finding\(s\) of markdown-check\.ps1 -Body other than line length, and 1 line\(s\) over 40 characters\.' -and
                $alone.Code -eq 0 -and $alone.Text -notmatch 'characters' } }
        @{ Name = 'with -Fragment, -CheckMarkdown runs as asked: a fragment with an open code span fails, its line named, one with none passes, and a blank one passes with nothing said of markdown-check.ps1 (#639)'; Test = {
            $refused = & $call @{ Body = 'A report, with an open `span.'; Fragment = $true; CheckMarkdown = $true }
            $passed = & $call @{ Body = 'A report, with a `span`.'; Fragment = $true; CheckMarkdown = $true }
            $blank = & $call @{ Body = " `n"; Fragment = $true; CheckMarkdown = $true }
            Write-Host ($refused.Text.TrimEnd() -replace '(?m)^', '    ')
            $refused.Code -eq 1 -and $refused.Text -match '(?m)^pr-body-check: line 1: a code span' -and $refused.Text -match 'Read as a fragment' -and
                $blank.Code -eq 0 -and $blank.Text -match '(?m)^OK - ' -and $blank.Text -notmatch 'markdown-check' -and
                $passed.Code -eq 0 -and $passed.Text -match ' It has no finding of markdown-check\.ps1 -Body other than line length\.' } }
        @{ Name = 'a table of reverts with no list is found by its header row''s line, under Reverted or Revert, in any case, in a list item and with no outer pipes; a cell of more words, a second cell, a row with no delimiter row under it, one with more or fewer cells than it, and a heading over a run of dashes, a pipe in it or not, are none (#628)'; Test = {
            $at = { param([string] $Text) @(Get-RevertTableProblem $Text) -join ',' }
            $tables = [ordered]@{
                'Reverted' = "Text.`n`n| Reverted | Result |`n|---|---|`n| x | fails |"
                'Revert' = "Text.`n`n| Revert | Result |`n|:---|---:|`n| x | fails |"
                'small' = "Text.`r`n`r`n| reverted | Result |`r`n| - | - |`r`n"
                'in an item' = "- Text:`n`n  | Reverted | Result |`n  |---|---|"
                'no outer pipes' = "Text.`n`nReverted | Result`n---|---"
                'one cell' = "Text.`n`n| Reverted |`n|---|"
                'one cell, colon' = "Text.`n`nReverted`n:---"
                'one outer pipe each' = "Text.`n`n| Reverted | Result`n---|---|"
                'an escaped pipe' = "Text.`n`n| Reverted | a \| b |`n|---|---|"
            }
            $none = [ordered]@{
                'none' = 'No table at all.'
                'more words' = "| Reverted line | Result |`n|---|---|"
                'second cell' = "| Name | Reverted |`n|---|---|"
                'no delimiter' = "| Reverted | Result |`n| x | fails |"
                'a heading' = "Reverted`n---"
                'a heading with a pipe' = "Reverted | something`n---"
                'a heading in pipes' = "| Reverted |`n---"
                'a cell too few' = "| Reverted | Result |`n|---|"
                'a cell too many' = "| Reverted | Result |`n|---|---|---|"
            }
            $two = & $at "| Reverted | a |`n|---|---|`n`n| Revert | b |`n|---|---|"
            $wrong = @($tables.Keys | Where-Object { (& $at $tables[$_]) -cne '3' }) + @($none.Keys | Where-Object { (& $at $none[$_]) -cne '' })
            Write-Host "    wrong: $($wrong -join ', '); two tables: $two"
            $wrong.Count -eq 0 -and $two -ceq '1,4' } }
        @{ Name = 'a table of reverts passes with a Reverts = list in a fenced or an indented code block, before the table or after; in prose, in a code span, under another name, with no @( or indented with no code block it does not (#628)'; Test = {
            $table = "| Reverted | Result |`n|---|---|`n| x | fails |"
            $list = "@{ Reverts = @(`n    @{ Name = 'x' }`n) }"
            $passes = @("$table`n`n``````powershell`n$list`n``````", "~~~`n$list`n~~~`n`n$table", "$table`n`n    @{ Reverts = @( @{ Name = 'x' } ) }",
                "$table`n`n``````powershell`n@{ 'Reverts'=@(`n``````")
            $fails = @("$table`n`nIts Reverts = list is in the scratch folder.", "$table`n`nIts ``Reverts = @(...)`` is in the scratch folder.",
                "$table`n`n``````powershell`n@{ NoReverts = @() }`n``````", "$table`n`n``````text`nReverts all of it`n``````",
                "$table`n`n``````text`na code block with Reverts =`n``````", "$table`n`n``````powershell`nif (`$data.Reverts == 0) { }`n``````",
                # Indented, and no code block: a paragraph's second line, and a list item's
                # paragraph.
                "$table`n`nThe list:`n    @{ Reverts = @( @{ Name = 'x' } ) }", "$table`n`n- The list:`n`n    @{ Reverts = @( @{ Name = 'x' } ) }")
            $said = (@($passes | ForEach-Object { @(Get-RevertTableProblem $_).Count }) -join '') + ' ' + (@($fails | ForEach-Object { @(Get-RevertTableProblem $_).Count }) -join '')
            Write-Host "    $said"
            $said -ceq '0000 11111111' } }
        @{ Name = 'a table of reverts passes with a revert-run.ps1 command and -Defaults, in a code span or a code block (#628)'; Test = {
            $table = "| Revert | Result |`n|---|---|`n| x | fails |"
            $said = @("- Run by ``pwsh -File scripts/revert-run.ps1 -List <the list>`n  -Defaults scripts/x.ps1``:`n`n$table", "$table`n`n``````sh`npwsh -File scripts/revert-run.ps1 -Defaults scripts/x.ps1`n``````",
                "$table`n`nRun by ``scripts/revert-run.ps1 -Defaults x.ps1``") | ForEach-Object { @(Get-RevertTableProblem $_).Count }
            ($said -join '') -ceq '000' } }
        @{ Name = 'a table of reverts passes with a revert-run.ps1 command and -Conditions, in a code span or a code block (#628)'; Test = {
            $table = "| Revert | Result |`n|---|---|`n| x | fails |"
            $said = @("- Run by ``pwsh -File scripts/revert-run.ps1`n  -Conditions scripts/x.ps1 -Base main``:`n`n$table", "$table`n`n    pwsh -File scripts/revert-run.ps1 -Conditions scripts/x.ps1") |
                ForEach-Object { @(Get-RevertTableProblem $_).Count }
            ($said -join '') -ceq '00' } }
        @{ Name = 'a revert-run.ps1 command with -List alone, one told in prose, one whose switch is in another code span, list item or paragraph, and another script''s -Defaults, do not pass a table of reverts (#628)'; Test = {
            $table = "| Reverted | Result |`n|---|---|`n| x | fails |"
            $said = @("Run by ``scripts/revert-run.ps1 -List x.psd1``.", 'Run by scripts/revert-run.ps1 -Defaults x.ps1.', "Run by ``scripts/revert-run.ps1`` with ``-Defaults``.",
                "- Run ``scripts/revert-run.ps1 -List x`n- and -Defaults y`` too.", "Run ``scripts/revert-run.ps1 -List x`n`nand -Defaults y`` too.", "Run ``scripts/other.ps1 -Defaults x``.",
                "``````sh`nscripts/revert-run.ps1 -List x`nscripts/other.ps1 -Defaults x`n``````", "Run ``scripts/revert-run.ps1 -DefaultsOnly x``.") |
                ForEach-Object { @(Get-RevertTableProblem "$_`n`n$table").Count }
            Write-Host "    $($said -join '')"
            ($said -join '') -ceq '11111111' } }
        @{ Name = 'a table of reverts inside a fenced or an indented code block is text shown, and no table of the body (#628)'; Test = {
            $table = "| Reverted | Result |`n|---|---|"
            $said = @("``````text`n$table`n``````", "~~~`n$table`n~~~", "Text.`n`n    | Reverted | Result |`n    |---|---|") | ForEach-Object { @(Get-RevertTableProblem $_).Count }
            ($said -join '') -ceq '000' } }
        @{ Name = 'run with -RequireRevertList, a body with a table of reverts alone exits 1 naming its line and what would pass, with -Fragment too; with the list it passes and says so; without the switch the table alone passes and nothing is said of it (#628)'; Test = {
            $file = Join-Path $temp 'body-reverts.md'
            $table = "| Reverted | Result |`n|---|---|`n| x | fails |"
            Set-Content -LiteralPath $file -Value "## Summary`n`nA change.`n`n$table`n`n$marked"
            $refused = & $call @{ Path = $file; RequireRevertList = $true }
            $fragment = & $call @{ Path = $file; RequireRevertList = $true; Fragment = $true }
            $unasked = & $call @{ Path = $file }
            Set-Content -LiteralPath $file -Value "## Summary`n`nA change.`n`n$table`n`n``````powershell`n@{ Reverts = @( ) }`n```````n`n$marked"
            $passed = & $call @{ Path = $file; RequireRevertList = $true }
            ($refused, $passed) | ForEach-Object { Write-Host ($_.Text.TrimEnd() -replace '(?m)^', '    ') }
            $named = '(?m)^pr-body-check: line 5 opens a table of reverts, .*Reverts = @\(.*-Defaults or -Conditions, in a code span or a code block\.\r?$'
            $refused.Code -eq 1 -and $refused.Text -match $named -and $refused.Text -match '(?m)^FAILED - pr-body-check: .*, and 1 table\(s\) of reverts with no revert list\.\r?$' -and
                $fragment.Code -eq 1 -and $fragment.Text -match $named -and
                $passed.Code -eq 0 -and $passed.Text -match ' No table of reverts stands with no revert list' -and
                $unasked.Code -eq 0 -and $unasked.Text -notmatch 'revert' } }
        @{ Name = 'started as a process, each switch reaches the check: one body, given every switch but -Fragment, is told of a problem by each, against the -Main, -Head and -PullRequest given; given none, of its branch commit alone, against origin/main; given -Fragment, that the template was not read; a sound body given by -Body exits 0, its one commit counted (#641)'; Test = {
            $file = Join-Path $temp 'command-line.md'
            Set-Content -LiteralPath $file -Value "Closes #7`n`n## Summary`n`nThe sibling repository does this too, in a line over forty.`n`nRun 111111111, ``$($onBranch.Substring(0, 7))``.`n`nAn open ``span.`n`n| Reverted | Result |`n|---|---|`n| x | fails |`n`n$marked"
            # One answer for both questions gh is asked: the run, off the head, and the list of open
            # pull requests, whose one entry is the body's own, left out by its number.
            $answer = '[{"headSha":"' + $onMain + '","workflowName":"check","jobs":[{"name":"ubuntu-latest","steps":[{"name":"' + $step + '","conclusion":"success"}]}],"number":12,"body":"Closes #7"}]'
            $every = & $runWith (& $standIn 'command-line' $answer) @($file, '-Main', 'HEAD', '-CiteSiblings', '-RequireSummaryVisual', '-CheckRuns', '-Head', $onBranch,
                '-CheckClosing', '-PullRequest', '12', '-RequireRevertList', '-CheckMarkdown', '-MaxLineLength', '40')
            $none = & $run @($file)
            $fragment = & $run @($file, '-Fragment')
            $sound = & $run @('-Body', "## Summary`n`nRun after $($onMain.Substring(0, 7)).`n`n$marked")
            ($every, $none, $fragment, $sound) | ForEach-Object { Write-Host ($_.Text.TrimEnd() -replace '(?m)^', '    ') }
            $every.Code -eq 1 -and $every.Text -match "(?m)^pr-body-check: run 111111111 ran on $onMain, not on the head, $onBranch\." -and
                $every.Text -match ('(?m)^FAILED - pr-body-check: 0 word\(s\) of the body name a commit that is not on HEAD, .* 1 Summary with no visual, 1 statement\(s\) about a sibling .*, ' +
                    '1 problem\(s\) with the cited runs, 0 problem\(s\) with the issues it closes .*, 1 table\(s\) of reverts with no revert list, 1 finding\(s\) of markdown-check\.ps1 -Body other than line length, and 1 line\(s\) over 40 characters\.') -and
                $none.Code -eq 1 -and $none.Text -notmatch 'not one exit code' -and $none.Text -match ('(?m)^FAILED - pr-body-check: 1 word\(s\) of the body name a commit that is not on origin/main, .*, and 0 marker\(s\) of the pr template missing\. 1 named no commit here and were NOT checked\.\r?$') -and
                $fragment.Code -eq 1 -and $fragment.Text -match '(?m)^FAILED - pr-body-check: 1 word.* Read as a fragment, so the pr template''s headings, markers and Summary were NOT checked\.\r?$' -and
                $sound.Code -eq 0 -and $sound.Text -match '(?m)^OK - pr-body-check: 1 word\(s\) of the body name a commit, each on origin/main,' } }
        @{ Name = 'a body that fails for another reason, with or without -MaxLineLength, and has no long line, names no rewrap (#483)'; Test = {
            $bare = Join-Path $temp 'body-bare.md'
            Set-Content -LiteralPath $bare -Value 'No headings at all.'
            $limited = & $call @{ Path = $bare; MaxLineLength = 40 }
            $unlimited = & $call @{ Path = $bare }
            Write-Host ($limited.Text.TrimEnd() -replace '(?m)^', '    ')
            $limited.Code -eq 1 -and $limited.Text -match '(?m)^FAILED - pr-body-check: .*, and 0 line\(s\) over 40 characters\.\r?$' -and
                $unlimited.Code -eq 1 -and $unlimited.Text -match '(?m)^FAILED - pr-body-check: ' -and
                $limited.Text -notmatch 'markdown-rewrap' -and $unlimited.Text -notmatch 'markdown-rewrap' } }
        @{ Name = 'started as a process, a copy whose check gives a stray 0 beside its 1 on a failing body exits 1, and says that the check gave no one exit code (PR #644''s review, A)'; Test = {
            $copy = New-Item -ItemType Directory -Path (Join-Path $temp 'stray') -Force
            Copy-Item -Path (Join-Path $PSScriptRoot '*.ps1') -Destination $copy
            $script = Join-Path $copy (Split-Path $PSCommandPath -Leaf)
            $text = Get-Content -LiteralPath $PSCommandPath -Raw
            $stray = $text -creplace '(?m)^ {8}return 1(?=\r?$)', '        0; return 1'
            Set-Content -LiteralPath $script -NoNewline -Value $stray
            Push-Location $repo
            try { $said = (& pwsh -NoProfile -File $script -Body 'No headings at all.' 2>&1 | Out-String); $exit = $LASTEXITCODE } finally { Pop-Location }
            Write-Host ($said.TrimEnd() -replace '(?m)^', '    ')
            $stray -cne $text -and $exit -eq 1 -and $said -match '(?m)^FAILED - pr-body-check: 0 word' -and $said -match 'the check gave "0 1" and not one exit code' } }
    )

    $failures = 0
    $n = 0
    try {
        foreach ($c in $cases) {
            $n++
            $ok = try { & $judgeCase $c.Test } catch { Write-Host "    threw: $($_.Exception.Message)"; $false }
            if ($c.Name -ceq $leakCase) { $ok = -not $ok }
            Write-Host ("self-test {0}/{1}: {2} -- {3}" -f $n, $cases.Count, $c.Name, $(if ($ok) { 'ok' } else { 'FAILED' }))
            if (-not $ok) { $failures++ }
        }
    }
    finally { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
    Write-Host ''
    if ($failures) { Write-Host "FAILED - self-test: $failures of $($cases.Count) case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $($cases.Count) cases."
    exit 0
}

$cleared = Clear-GitEnvironment
try {
    # The caller's GIT_CONFIG_GLOBAL, put back however the self-test ends: by its exit, which runs
    # the finally, or by a throw at any step of its setup (PR #549's review, findings G and O).
    if ($SelfTest) {
        $callerGlobal = $env:GIT_CONFIG_GLOBAL
        try { Invoke-SelfTest } finally { $env:GIT_CONFIG_GLOBAL = $callerGlobal }
    }

    # A limit that came out as 0 must not pass for a limit that was never asked for, as in
    # markdown-check.ps1.
    if ($PSBoundParameters.ContainsKey('MaxLineLength') -and $MaxLineLength -lt 1) {
        [Console]::Error.WriteLine('FAILED - pr-body-check: -MaxLineLength must be 1 or more. Leave it out for no limit.')
        exit 1
    }
    # `exit` handed an array gives 0, so a stray output beside a failing body's 1 would pass it: a
    # pass is 0 and nothing else (PR #644's review, A).
    $code = "$(Invoke-BodyCheck -Path $Path -Body $Body -Main $Main -CiteSiblings:$CiteSiblings -RequireSummaryVisual:$RequireSummaryVisual `
            -CheckRuns:$CheckRuns -Head $Head -CheckClosing:$CheckClosing -PullRequest $PullRequest -MaxLineLength $MaxLineLength `
            -CheckMarkdown:$CheckMarkdown -RequireRevertList:$RequireRevertList -Fragment:$Fragment)"
    if ($code -notin '0', '1') { [Console]::Error.WriteLine("FAILED - pr-body-check: the check gave `"$code`" and not one exit code, so the body is not passed.") }
    exit $(if ($code -ceq '0') { 0 } else { 1 })
}
finally { Restore-GitEnvironment $cleared }
