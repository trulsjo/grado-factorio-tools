<#
.SYNOPSIS
    Parses every script under scripts/, holds their comment lines to a width, reads their list
    parameters with param-check.ps1, their variables' spelling with variable-case-check.ps1, their
    help with help-check.ps1 and their strict-mode reads with strict-list-check.ps1, holds README.md
    to naming each of their parameters, runs every self-test that needs neither the game nor the
    network, holds the agent pages to their size limits, and runs markdown-check.ps1 over the
    tracked Markdown. Exit 0 means all of that held, on a tree that did not change while it was
    read, or one git could write no tree of, which it says. With -SkipIfPassed, as the pre-push hook
    runs it, exit 0 may instead mean that only the steps that read commits ran, because a run
    recorded that this same tree passed it; that only what reads the index, and the commits, ran,
    because only the index differs from a tree that passed; that the self-tests ran none, because
    the tree differs from one that passed only in whitespace between a script's tokens; or that only
    the changed scripts' own self-tests ran, because only scripts and Markdown changed since a pass,
    or, with no pass recorded, since origin/main, and the four checks of a script's own text read
    the changed scripts alone. The run then says so. CI runs without the switch, and so runs all of
    it.

.DESCRIPTION
    THE ONE COMMAND BEFORE A PUSH (grado-factorio-tools#60). The only gate here was commit-msg,
    which reads a message and no script. Each -SelfTest was run by hand, session by session, and
    review lanes reported more than once that no lane had run them. .githooks/pre-push runs this,
    and so does .github/workflows/check.yml on every pull request and on main, on Windows and
    on Linux (grado-factorio-tools#117). Nothing here is left out on either: a self-test that cannot
    pass on one of them fails this check there. What a self-test itself skips off Windows, it names.
    A local run covers the platform it runs on, as the pre-push hook's covers the development
    machine's Windows; CI's two jobs are where it runs on the other (grado-factorio-tools#286).

    WHAT IT RUNS. A parse of each script beside it, which finds a syntax error on a line no
    self-test reaches, and in the libraries that have no self-test. Then param-check.ps1 over the
    same scripts, for a list parameter that `pwsh -File` would hand over as one string
    (grado-factorio-tools#163), and variable-case-check.ps1, for one scope spelling a variable two
    ways that differ only in case (grado-factorio-tools#285), and help-check.ps1, for a help block
    PowerShell does not read (grado-factorio-tools#342), and strict-list-check.ps1, for a read of
    .Count, .Id or .Name that strict mode can throw on (grado-factorio-tools#373), and
    line-cite-check.ps1 over the tracked files with CI's floors, -MinCitations 50 -MinContinuations
    4, for prose that cites our own code by line number: #319 ruling 8 had it in CI alone, and on PR
    #403 the pre-push run passed what CI then refused, so Truls amended the ruling for it
    (grado-factorio-tools#404). Each of these is a step of $TOOL_STEPS. Then -SelfTest of each
    script in $SELF_TESTS, each in a pwsh of its own, so one script's `exit` does not end the run,
    and -SelfTest -NoGame of each in $NO_GAME_CASES: the cases of a script that needs the game which
    read no game's output but a log written for them (grado-factorio-tools#175). They run four at a
    time, or as many as the machine has processors where that is fewer, and at least two
    (grado-factorio-tools#296): twelve at a time ended no sooner and took the self-tests twice as
    long in all. They are printed in list order once all have finished, each with its own time. Two
    self-tests that collide when run together, over a shared path or setting, fail only on a run
    that happens to overlap them: fifteen full runs on Windows passed when this was made. A
    self-test that passes prints one line here; one that fails prints everything it said. One that
    exits 0 fails where its last summary line, a line opening `OK - self-test` or
    `FAILED - self-test`, which revert-run.ps1 reads too, is missing or is FAILED
    (grado-factorio-tools#297); or where it says it passed with 0 cases, all of them or 0 of some,
    as a -NoGame broken to run nothing would (grado-factorio-tools#181). It reads the output, so a
    self-test that counts a case it did not run is not seen.

    A COMMENT OR HEADER LINE OF A SCRIPT HERE IS HELD TO $COMMENT_LINE_LIMIT, the Markdown's limit
    (grado-factorio-tools#181): this header had a line of 147 characters, from
    grado-factorio-tools#179. A line counts when it is in a block comment or begins with #, as the
    parser's comment tokens give them, so a # line in a here-string is not one. A line in a help
    block's .EXAMPLE section, from that keyword to the next help keyword, with or without an
    argument, is not counted, as an example is copied whole; nor is a line of one word after its
    indent and comment marker, as an address is, which cannot be broken (Truls, 2026-10-21, on
    grado-factorio-tools#181). Not read: a code line, and a # comment after code on one, however
    long; a block comment opened after code is read from its first line, code and all; and
    characters are counted as UTF-16 units, so a character outside the Basic Multilingual Plane
    counts as two. The rule is in comment-line-lib.ps1, which comment-line-check.ps1 loads too, and
    the pre-commit hook runs that on the staged scripts, hooks and workflows before a commit
    (grado-factorio-tools#225, #344, #640).

    README.MD NAMES EVERY SCRIPT PARAMETER (grado-factorio-tools#194). CLAUDE.md says README says
    what each script does, and PR #192 added markdown-check.ps1 -Path with no line there. Each
    parameter of a script's own param block, read with the parser, has to appear in README.md as
    -<Name>, in case and up to a word boundary; one that does not fails, named as <script> -<Name>,
    and so does a README.md that is not there. Not seen: where README names it, so a parameter named
    only under another script's section, or one -Name shared by several scripts, passes; what README
    says of it; a function's parameters; and a script outside scripts/.

    THE PAGES AN AGENT ALWAYS LOADS HAVE A SIZE LIMIT (grado-factorio-tools#69). CLAUDE.md loads on
    every turn and the code-review rules before every review; grado-factorio-tools#65 cut both, and
    the next edit took CLAUDE.md back over its limit before anyone looked. The prose rules are a
    page of their own, which a review's prose lane loads, with a limit of its own
    (grado-factorio-tools#116). So has the tracker page, which CLAUDE.md has a session read before
    it starts a ticket (grado-factorio-tools#631). The limits are in $PAGE_LIMITS and
    nowhere else. A page is measured with LF line endings, which is how the repository stores it, so
    a checkout with CRLF gets the same answer. A page not there fails, and so does a $PAGE_LIMITS
    that names none (grado-factorio-tools#451).

    THE TRACKED MARKDOWN IS READ BY markdown-check.ps1 -All (grado-factorio-tools#74). A page that
    moves leaves its links behind, and nothing else reads them. This script had a link check of its
    own until that one moved here; it asked the disk, in any case, and read no `[x]: path` line.
    What is checked now, and what is not, is in that script's header. It is handed
    $MARKDOWN_LINE_LIMIT, so a prose line left unwrapped fails here (grado-factorio-tools#93); that
    check is silent on length for a repository that hands it none.

    WHAT IT DOES NOT RUN. The self-tests in $NEEDS_GAME, because each starts Factorio, and a CI
    runner has no game: of one in $NO_GAME_CASES too, the cases that start it. Every script named
    there loads its mods through the harness, and the harness reads through mod-info.ps1. So after a
    change to either of those run all of them by hand, and after a change to one of the others, its
    own:

        pwsh -File scripts/load-harness.ps1 -SelfTest

    A script that declares a -SelfTest the way these do and is named in neither list below fails
    this check, so a new one is not left out in silence. So does one whose own param block declares
    $NoGame and that is not in $NO_GAME_CASES, whose no-game cases would otherwise not run
    (grado-factorio-tools#181). A -SelfTest declared some other way is missed, and so is a -NoGame
    read from $args.

    WHAT IT CANNOT SEE. A parse proves syntax and nothing else: a misspelled cmdlet or variable
    parses. No linter runs. It reads the working tree, so through the pre-push hook it checks what
    is on disk, which is not the commits being pushed when the tree has uncommitted edits. The
    Markdown is the exception: it is read as staged, so an edit not yet staged is not seen, and a
    link to a file not yet added is reported. A file with such an edit is named, as
    markdown-check.ps1 names it, and the check still passes. And fetch-mods.ps1's self-test listens
    on a loopback port, so it fails where that is refused.

    THE GLOSSARY STEP READS COMMITS, NOT THE TREE (grado-factorio-tools#443). It runs
    glossary-check.ps1 over origin/main...HEAD with glossary-left.txt, as CI does, since PR #437 and
    PR #438 passed the pre-push hook and failed CI's step on an avoided word. It reads what the
    branch's commits add, so an edit not committed is not seen, and origin/main as last fetched:
    this makes no fetch, so a stale origin/main widens the range past CI's. On main itself the range
    is empty, and the step passes saying it read nothing; where origin/main is not there, as in a
    clone with no remote, it fails, naming it. A record for -SkipIfPassed is of the working tree and
    the index, never of HEAD, so committing what was staged changes neither: the step is marked
    Commits, and runs on every run, a skipped one and one of only what reads the index too. The main
    block's run of it on a skip is held by a read only, as the main block is.

    A PASS IS RECORDED, AND -SkipIfPassed READS IT (grado-factorio-tools#176). The pre-push hook ran
    this again on a tree it had just passed, minutes each time. A pass records the tree it read in
    the repository's git directory, in check-passed, never in a tracked file: the working tree's
    tracked and unignored files, written as a git tree, and the index's tree, since the Markdown is
    read as staged. A tree that is not the same at the end of the run as at the start fails the run,
    record or none, and the run names each path that changed in either tree
    (grado-factorio-tools#366): no one tree passed. The tree ids decide; where git cannot diff them,
    as after a prune of the start tree's objects, the run still fails and says it could not name the
    paths. A changed file git cannot read makes no tree, so nothing is compared or skipped, the
    record is deleted, an earlier pass's too, and the run says so before its last line. A run that
    ends in FAILED deletes the record; one cut short, by an error or Ctrl-C, leaves it. A record
    that does not hold both trees and a time, such as an empty file, is no record. With
    -SkipIfPassed, as the hook runs it, a tree that matches the record runs nothing but the steps
    marked Commits, which read commits no record holds (#443), and the run says so, naming both
    trees and when they passed. A skip shows that this same tree passed once; it cannot see what is
    outside the tree: an ignored file, the pwsh or git in use, the loopback port fetch-mods.ps1
    needs, or a self-test that passes only sometimes. CI runs without the switch.

    A SKIP OF THE SELF-TESTS ON A CHANGE OF WHITESPACE BETWEEN TOKENS (grado-factorio-tools#405). On
    PR #403 one space put back in one line ran the whole check, follow-pin.ps1's self-test alone for
    313 s. With -SkipIfPassed, where the record's trees and this tree's differ only in .ps1 files
    changed in place, and each such file's tokens, read by the parser with comments and line breaks,
    are the same in both by kind and text and parse to the same node types, in order, the run names
    those files and the passed tree, and runs no self-test, none of $TOOL_STEPS marked Parsed, and
    not README's reading of the parameters. It still runs the parse and the width check, which a
    space can fail (an indent counts), line-cite-check.ps1, the page limits and the Markdown check,
    and a pass is recorded for this tree. Any other changed file, a .ps1 added, deleted or changing
    mode, a blob git cannot read, a change to a token's text, a comment's included, or a space that
    changes what the parser makes of the tokens runs the whole check. No self-test was found that
    reads a tracked script by column or width, searched with grep for each read of a file from
    $PSScriptRoot or $PSCommandPath and for each column, offset and Get-LongCommentLine in scripts/:
    strict-list-check.ps1's reads its fixtures by line and by offset order, which such a change
    keeps. It cannot see a self-test that reads a script by column, as a parse error's message names
    one, or one written after that search.

    A RUN OF WHAT READS THE INDEX, WHERE ONLY THE INDEX CHANGED (grado-factorio-tools#426). On PR
    #425 a pass was recorded with README.md edited and not staged; staging it changed the index
    tree, and the push ran the whole check for ten minutes, where the one step that reads the index
    took 10.7 s. With -SkipIfPassed, where the record's working tree is this working tree and the
    index trees differ, the run names the working tree and both index trees and runs only what reads
    the index, and each step marked Commits: each of $TOOL_STEPS marked Index, line-cite-check.ps1,
    which lists its files with git ls-files; each self-test in $INDEX_SELF_TESTS,
    refuse-hanging-bash.ps1's, which asks git check-ignore of a path, which a tracked file answers
    otherwise; and the Markdown check, which reads the staged blobs. A pass is recorded for this
    tree. The parse, the width check, the steps that read the scripts, README's reading, the page
    limits and every other self-test read the working tree, which is the one that passed. Found by a
    search of scripts/ for git calls that read the index (ls-files, --cached, --staged, cat-file,
    :0:, write-tree, GIT_INDEX_FILE), for git -C on a path built from $PSScriptRoot, and for git
    with no -C, which runs in this repository, on 2026-11-12. It cannot see a step or a self-test
    that reads the index otherwise, or one written after that search, which then runs on a tree that
    passed on another index.

    A RUN OF THE CHANGED SCRIPTS' OWN SELF-TESTS, WHERE ONLY SCRIPTS AND MARKDOWN CHANGED
    (grado-factorio-tools#427, #539; Truls ruled for each in triage, 2026-11-12 and 2026-12-03, with
    CI running all). PR #425's push changed one script and three pages, and ran every self-test for
    ten minutes, the three longest of scripts it did not touch; on 2026-12-02 a change to one script
    still ran eleven, 4 min 43 s, as the scripts that name it, in turn, ran too (#538). With
    -SkipIfPassed, where every path that differs between the record's trees and this tree, in either
    pair, is a .ps1 directly in scripts/ or a Markdown file, this script among them, the run runs
    the self-tests of the changed scripts alone, this script's only where it changed. A PASSING PUSH
    WAS NOT CHECKED FOR A SCRIPT THAT THE CHANGE BREAKS THROUGH ANOTHER: the self-tests of each
    script whose code, its comments left out, names a changed file by its file name, then of each
    whose code names one of those, and so on, are left to CI, and the run names each, with what
    would have chosen it, `names <file>`, the first chosen file found that its code names, the
    scripts read in name order (grado-factorio-tools#538). A changed library with no self-test, as
    markdown-lib.ps1, runs none: the scripts that load it are left to CI, and named. The run names
    each changed path, the self-tests it runs, those it leaves to CI and the rest it does not run,
    and runs every other part of the check as a whole run does, but for the four checks the next
    section names. A pass is recorded for this tree, so
    the next push is compared with it. Naming a file in code, as a dot-source, a run or a string the
    script reads, is how a self-test says it depends on that file: one that depends on a file it
    does not name names it there, as a string. No self-test was found that depends on a script or a
    page it does not name in its code, searched on 2026-11-12 for a script name or path built at run
    time (`$x.ps1`, `-File $x`, Join-Path or a string on $PSScriptRoot with a variable) and for
    Get-ChildItem over $PSScriptRoot; the files self-tests read that are neither, as
    .claude/settings.json, commit-scopes.txt and the fixtures beside the scripts, make a run whole.
    It cannot see a dependency in no file's text, as a name built at run time, or a self-test that
    depends on a script by a name it holds in a comment only, which Truls ruled is no load (#427);
    such a self-test passing at the last full run then stands for this tree too.

    WITH NO PASS RECORDED, THE TREE IS COMPARED WITH origin/main (grado-factorio-tools#539; Truls,
    2026-12-03). With -SkipIfPassed and no record, as on a new clone or after a failed run, which
    deletes it, the run compares the working tree and the index with origin/main's tree, as last
    fetched, and chooses as it does against a record: the changed scripts' own self-tests where only
    scripts and Markdown differ, none where nothing does, and the whole check where any other path
    differs, or git cannot diff the two. Its notice names origin/main and its commit. Where the
    repository has no origin/main, as a clone with no remote, the whole check runs, and the run says
    it had neither to compare with. It makes no fetch, so a stale origin/main widens the change past
    the branch's own, as the glossary step's range does; a commit on main that the branch has not
    taken shows as a change too. It never compares with a commit when it has a record.

    ON THAT RUN, THE FOUR CHECKS THAT JUDGE A SCRIPT BY ITS OWN TEXT READ THE CHANGED SCRIPTS ALONE
    (grado-factorio-tools#550; Truls, in its triage, 2026-12-04). A push changing one script took
    101.8 s in param-check.ps1, variable-case-check.ps1, help-check.ps1 and strict-list-check.ps1,
    each over the whole folder (#550's account, 2026-12-04). Each judges one script by its own text,
    as its header says, so on the run of the changed scripts' own self-tests, whether against a
    record or origin/main, each is given the changed .ps1 files directly in scripts/ that are on
    disk, as one comma list, in place of the folder: those steps are marked Changed in $TOOL_STEPS.
    A FINDING IN A SCRIPT NOT CHANGED WAITS FOR CI, which reads the folder, as does every run that
    is not that one. Where no such file changed, as when only Markdown changed or the one changed
    script was deleted, none of the four runs; where none of them calls Set-StrictMode, as
    strict-list-check.ps1 chooses the scripts it reads, strict-list-check.ps1 does not run, since it
    fails where it reads no strict-mode script; the notice names each not run, and why. Where a
    changed script's name holds a comma, which the list cannot carry, each of the four reads the
    folder, as a whole run does, and the notice says why (PR #556's review). So does one of the four
    whose own script changed: a changed rule judges every script anew, and what it newly finds in
    one not changed would else wait for CI (PR #556's review). A changed library is read alone too,
    as any changed script is, but where a changed script's name holds a comma, or by one of the four
    whose own script changed. What that skip of strict-list-check.ps1 cannot see is a changed script
    that does not parse: the parse step names it.

    -SelfTest holds the record and its reading, Get-TokenOnlyChange, Get-RunPlan, Get-ChangedPath,
    Get-SelfTestSubset, Get-ChangedScriptStep, and Get-RunStart and Invoke-RunPlan, which decide the
    skip and follow the plan, against a scratch repository, and this check runs it like the others
    (grado-factorio-tools#176's review); a file made unreadable off Windows needs a user other than
    root.

    HOW LONG IT TAKES ON THE DEVELOPMENT MACHINE DEPENDS ON WHAT ELSE IS RUNNING THERE
    (grado-factorio-tools#70). On a quiet machine it is under twice CI's time; it was reported as
    ten times slower while review lanes and the game were running beside it. No step here carries
    that. Each line prints its seconds so two runs can be compared; the measurement is in
    docs/measurements.md. Run at once, a self-test takes longer than alone, as the others share the
    processors: the slowest, follow-pin.ps1's, about 73 s alone and 124 s here four at a time, so
    the run ends no sooner than it does (grado-factorio-tools#296). On 2026-11-09 it took 152 to 181
    s alone, three runs, and 93 to 94 s once its setup stopped running `git submodule update`
    (grado-factorio-tools#406).

    WHAT A STEP COSTS IN PROCESSES (grado-factorio-tools#538). On the development machine a process
    start took a median 655 ms for git and 683 ms for pwsh on 2026-12-02, so a step's line names,
    beside its seconds, how many processes it started. Each step run in a pwsh of its own, each tool
    step, each self-test and the Markdown check, is started in a Windows job object of its own, and
    its count is the job's TotalProcesses: its own pwsh and every process started under it, ended or
    still running. The parse, README's reading and the page limits run in this script's process and
    start none, so their lines name no count. The job's type is made once a run with Add-Type, 673
    to 1370 ms there, five fresh pwsh on 2026-12-02, each timing Add-Type of $COUNTED_RUN as this
    script holds it (review of grado-factorio-tools#546). The step's output and errors are read into
    one text as `2>&1 | Out-String` read them before: as plain text, NO_COLOR set for the step and
    each process it starts, so pwsh writes no colour escape; each line ending in the platform's
    newline; in the order the lines arrive, which, across output and errors, need not be the order
    the step wrote them, as it need not be with `2>&1`. What the count cannot see: a process the
    step started before Windows put it in the job, in the instant after it starts, before pwsh has
    read the script; one started outside the job on the step's behalf, as by a service it asks or a
    daemon already running; and the git calls this script makes itself, to read the tree and the
    record, which are no step's. Off Windows the line says the count was not read, as it does, with
    the error, where Windows makes no job or will not put the step in one. A count is of that step
    alone: what ran beside it changes its time, not its count. It is of the git config the run
    reads, though. A self-test here that commits in a fixture repository, which has no hooks folder
    of its own, either gives git a global config of its own or turns hooks off for its commits, so
    the commit hooks a global core.hooksPath names do not run and are not counted (#698). One that
    does the second alone still runs a post-checkout hook named there, and that is counted. One
    `git init`, `add` and `commit` in a pwsh counted 24 processes with such hooks named and 5 with
    GIT_CONFIG_GLOBAL=/dev/null, three runs each on 2026-12-02 (review of grado-factorio-tools#546).

.PARAMETER SkipIfPassed
    Run only the steps marked Commits, the glossary step, when the record says this tree passed;
    less than all of it when the tree differs from the one that passed only in its index, in
    whitespace between a script's tokens, or in scripts and Markdown; with no record, compare the
    tree with origin/main instead; as above. The glossary step, which reads commits and not the
    tree, runs whatever the record says.

.PARAMETER SelfTest
    Run the cases that hold the record and its reading, in a scratch repository, and those that hold
    the functions each script and each self-test's run are judged by, on strings and on files
    outside it, and those that hold the two loops, Test-ScriptFolder and Invoke-SelfTestRun, over a
    folder of fixture scripts outside it with lists of their own, some of them run as self-tests,
    and the one that holds Get-ReadmeProblem over a fixture script and README there, those that hold
    $TOOL_STEPS's line-cite-check.ps1 step and Invoke-ToolStep over fixture scripts, and its
    glossary step over a scratch repository with an origin/main of its own (#443), and
    Get-TokenOnlyChange, Get-RunPlan, Get-ChangedPath, Get-RunStart and, through it,
    Get-SelfTestSubset, Set-SubsetStart and Get-ChangedScriptStep in the scratch repository (#550),
    Get-BaseTree, Get-RunBase and Get-RunStart given its result in others with an origin/main of
    their own (#539), and given a base git cannot diff, Get-RunStart also called with the lists the
    run leaves to its defaults, and Invoke-RunPlan with blocks of its own; the run's own SelfTests
    block in $runBlocks, through Invoke-RunPlan with Invoke-SelfTestRun stood in, for a plan naming
    a subset, which it must hand on with this folder (#432); its Pages block, through
    Invoke-RunPlan, over pages in a scratch folder and a $PAGE_LIMITS each case gives it (#451);
    Complete-Run on a folder with no .git, and .githooks/pre-push run by sh in one (#445); and those
    that hold this runner's own verdict on a case, $judgeCase, and the loop's line, by a case giving
    two values that the loop must fail (#419); and nothing else. Of the Pages block, no case holds
    the figures in $PAGE_LIMITS themselves, which a read of the diff or the run's printed line
    holds. The run's other blocks, Scripts, Step, Readme and Markdown, with their call of each loop
    and of Get-ReadmeProblem with this folder, this README and this script's lists, are not run, nor
    its run of param-check.ps1, variable-case-check.ps1, help-check.ps1 and strict-list-check.ps1
    over this folder or the changed scripts: a run that stopped making a call, or passed it a list
    less, would still pass. The #550 case reads each of those four steps in the plan Get-RunStart
    gives, with its Args, not what Invoke-RunPlan hands the linter: a dispatch that handed a step
    other Args than its plan's would still pass (PR #556's review). Nor is the main block's handing
    of $runBlocks to Invoke-RunPlan, its reading of the record for -SkipIfPassed, its handing of
    that switch, the tree and the record to Get-RunBase, and of the base that returns to
    Get-RunStart as -Base, its exit where Get-RunStart says skip, its call of Complete-Run, or its
    exit with the code that returns: the cases hold the record, the base, the skip and the code, not
    that the run reads the one, hands on the base or exits with the others (PR #549's review,
    finding N). Needs git, and sh, as Git for Windows has it, and no game. Two cases read beside
    scripts/, the glossary step's glossary-left.txt and the hook: run from a copy of scripts/ alone,
    as a pin's, they fail.

.EXAMPLE
    pwsh -File scripts/check.ps1
#>

#Requires -Version 7
param([switch] $SkipIfPassed, [switch] $SelfTest)
$ErrorActionPreference = 'Stop'

$SELF_TESTS = @('absolute-words.ps1', 'ask-before-download.ps1', 'blast-radius.ps1', 'check.ps1', 'check-input-lib.ps1', 'cite-check.ps1', 'cited-commit-check.ps1', 'comment-line-check.ps1', 'commit-check.ps1', 'compare-resource-counts.ps1', 'dev-launch.ps1', 'dump-diff.ps1', 'dump-keys.ps1', 'dump-planets.ps1', 'dump-shared-names.ps1', 'fetch-mods.ps1',
    'follow-pin.ps1', 'form-check.ps1', 'get-dump.ps1', 'git-environment-lib.ps1', 'glossary-check.ps1', 'help-check.ps1', 'hook-matcher.ps1', 'line-cite-check.ps1', 'markdown-check.ps1', 'markdown-rewrap.ps1', 'mod-info.ps1', 'pack-mods.ps1', 'param-check.ps1', 'pin-measure.ps1', 'pr-body-check.ps1', 'prune-mod-store.ps1', 'push-body-check.ps1',
    'refuse-backtick-substitution.ps1', 'refuse-cd-into-mod-cache.ps1', 'refuse-git-discard.ps1', 'refuse-git-hook-skip.ps1', 'refuse-hanging-bash.ps1', 'refuse-non-ancestor-reset.ps1', 'refuse-pr-body.ps1', 'refuse-python-heredoc.ps1', 'refuse-settings-write.ps1', 'resolve-modpack.ps1', 'revert-run.ps1', 'reword-commit.ps1', 'self-test-halves.ps1', 'set-check-evidence.ps1', 'strict-list-check.ps1',
    'variable-case-check.ps1', 'warn-skipped-install.ps1')
# Has a self-test this does not run, and why: it needs Factorio installed.
$NEEDS_GAME = @('dump-walk.ps1', 'load-harness.ps1', 'locale-check.ps1', 'trace-definitions.ps1', 'tree-viewer.ps1')
# Of those, each whose -SelfTest -NoGame runs the cases that need no game. This runs them.
$NO_GAME_CASES = @('trace-definitions.ps1')
# Bytes, with LF line endings; a page must be under its limit. Paths are from the repository root.
$PAGE_LIMITS = [ordered]@{ 'CLAUDE.md' = 4200; 'docs/agents/code-review.md' = 5100; 'docs/agents/code-review-prose.md' = 2000; 'docs/agents/issue-tracker.md' = 23700 }
# Characters a line of tracked Markdown prose may run to. What counts is in markdown-check.ps1's
# header.
$MARKDOWN_LINE_LIMIT = 100
# Characters a comment or header line of a script here may run to: the Markdown's, as above.
$COMMENT_LINE_LIMIT = $MARKDOWN_LINE_LIMIT
# The checks run as scripts of their own, from the repository root, in this order: each passes
# where it exits 0 and prints a line opening OK - <its name>:. Parsed, a check that reads the
# parsed scripts, which a change of whitespace between tokens alone leaves as they were (#405).
# line-cite-check.ps1 has CI's floors, so the pre-push hook refuses what CI would (#404). Index, a
# check that reads the index, as line-cite-check.ps1 lists its files with git ls-files (#426).
# Commits, a check that reads commits, which no record of a tree holds, so it runs on every run,
# a skipped one too (#443). Changed, a check that judges each script by its own text, so a run of
# the changed scripts' own self-tests gives it the changed scripts in place of its Args (#550);
# Strict, one of those that fails where no script it reads sets strict mode, so it is not run
# where none of the changed ones does.
$TOOL_STEPS = @(
    @{ Script = 'param-check.ps1'; Args = @('scripts'); Parsed = $true; Changed = $true; Failure = 'param-check.ps1 found a list parameter never split on a comma' }
    @{ Script = 'variable-case-check.ps1'; Args = @('scripts'); Parsed = $true; Changed = $true; Failure = 'variable-case-check.ps1 found a variable spelt two ways in one scope' }
    @{ Script = 'help-check.ps1'; Args = @('scripts'); Parsed = $true; Changed = $true; Failure = 'help-check.ps1 found help PowerShell does not read, or a script that does not parse' }
    @{ Script = 'strict-list-check.ps1'; Args = @('scripts'); Parsed = $true; Changed = $true; Strict = $true
       Failure = 'strict-list-check.ps1 found a read strict mode can throw on, or read no strict-mode script' }
    @{ Script = 'line-cite-check.ps1'; Args = @('-MinCitations', '50', '-MinContinuations', '4'); Parsed = $false; Index = $true
       Failure = 'line-cite-check.ps1 found prose citing our own code by line number, or fewer citations than its floors' }
    @{ Script = 'glossary-check.ps1'; Args = @('-Range', 'origin/main...HEAD', '-LeftFile', 'glossary-left.txt'); Parsed = $false; Commits = $true
       Failure = 'glossary-check.ps1 found an unmarked avoided word in a Markdown line the branch adds, or could not read the range' }
)
# Of $SELF_TESTS, each that reads this repository's index (#426): refuse-hanging-bash.ps1 asks
# git check-ignore of a path, which a tracked file answers otherwise.
$INDEX_SELF_TESTS = @('refuse-hanging-bash.ps1')

$root = Split-Path $PSScriptRoot -Parent
$failed = [System.Collections.Generic.List[string]]::new()
$clock = [Diagnostics.Stopwatch]::new()
# What a step took, for the end of its line: its seconds, and for a step run in a pwsh of its own,
# $Run, how many processes it started or why they were not counted (#538). Invariant, so a log
# reads the same on every machine.
function Format-Took {
    param([double] $Seconds, $Run)
    $t = $Seconds.ToString('0.0', [cultureinfo]::InvariantCulture)
    if (-not $Run) { "(${t}s)" }
    elseif ($Run.Processes -ge 0) { "(${t}s, $($Run.Processes) process(es))" }
    else { "(${t}s, processes not counted$($Run.NotCounted))" }
}
$took = { param($Run) Format-Took -Seconds $clock.Elapsed.TotalSeconds -Run $Run }
# What Format-Took writes where Windows refused the job, made no job, would not put the step in it
# or would not read it, with access denied, error 5, the error Windows gives a process it will not
# put in a job: the counted self-test cases pass on it, and say so. Another error, as 6 for a bad
# handle or 87 for a bad argument, is more likely this script's fault than Windows' refusal, and
# fails them.
$REFUSED_JOB = 'processes not counted: Windows (made no job or would not put the step in it|would not read the job) \(error 5\)'

# Starts a step's pwsh and, on Windows, puts it in a job object of its own straight after, so the
# job's accounting counts each process the step starts: its own pwsh and every descendant, ended or
# still running, in the job's TotalProcesses (#538). Its output and its errors are read into one
# text as `2>&1 | Out-String` read them: plain, with NO_COLOR set for the step and what it starts,
# and each line ending in the platform's newline; in the order the lines arrive, which, across
# the two streams, need not be the order the step wrote them, as with `2>&1`. Off Windows, or where
# Windows makes no job or will not put the step in one, NotCounted says why and Processes is -1.
$COUNTED_RUN = @'
using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;

public sealed class CheckCountedRun {
    public int Code;
    public string Said = "";
    public long Processes = -1;
    public string NotCounted = "";

    [StructLayout(LayoutKind.Sequential)]
    struct Accounting {
        public long TotalUserTime, TotalKernelTime, ThisPeriodTotalUserTime, ThisPeriodTotalKernelTime;
        public uint TotalPageFaultCount, TotalProcesses, ActiveProcesses, TotalTerminatedProcesses;
    }

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern IntPtr CreateJobObject(IntPtr attributes, string name);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool QueryInformationJobObject(IntPtr job, int infoClass, out Accounting info, int length, IntPtr returned);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool CloseHandle(IntPtr handle);

    public static CheckCountedRun Start(string file, string[] arguments, string directory) {
        var start = new ProcessStartInfo(file) {
            UseShellExecute = false, RedirectStandardOutput = true, RedirectStandardError = true, WorkingDirectory = directory,
            StandardOutputEncoding = Console.OutputEncoding, StandardErrorEncoding = Console.OutputEncoding };
        foreach (var a in arguments) start.ArgumentList.Add(a);
        // pwsh writes its errors in colour to a pipe; `2>&1 | Out-String` read them plain.
        start.Environment["NO_COLOR"] = "1";
        var said = new StringBuilder();
        var gate = new object();
        var run = new CheckCountedRun();
        bool windows = OperatingSystem.IsWindows();
        IntPtr job = windows ? CreateJobObject(IntPtr.Zero, null) : IntPtr.Zero;
        int jobError = windows && job == IntPtr.Zero ? Marshal.GetLastWin32Error() : 0;
        try {
            using (var process = new Process { StartInfo = start }) {
                DataReceivedEventHandler take = (sender, e) => { if (e.Data != null) lock (gate) said.Append(e.Data).Append(Environment.NewLine); };
                process.OutputDataReceived += take;
                process.ErrorDataReceived += take;
                process.Start();
                bool inJob = job != IntPtr.Zero && AssignProcessToJobObject(job, process.Handle);
                if (job != IntPtr.Zero && !inJob) jobError = Marshal.GetLastWin32Error();
                process.BeginOutputReadLine();
                process.BeginErrorReadLine();
                process.WaitForExit();
                run.Code = process.ExitCode;
                lock (gate) run.Said = said.ToString();
                if (!windows) run.NotCounted = " off Windows";
                else if (!inJob) run.NotCounted = ": Windows made no job or would not put the step in it (error " + jobError + ")";
                else {
                    Accounting a;
                    if (QueryInformationJobObject(job, 1, out a, Marshal.SizeOf(typeof(Accounting)), IntPtr.Zero)) run.Processes = a.TotalProcesses;
                    else run.NotCounted = ": Windows would not read the job (error " + Marshal.GetLastWin32Error() + ")";
                }
            }
        }
        finally { if (job != IntPtr.Zero) CloseHandle(job); }
        return run;
    }
}
'@

# Makes CheckCountedRun once a process, on the first step that needs it: Add-Type took 673 to
# 1370 ms on the development machine, five fresh processes (#538; the header says how).
function Initialize-CountedRun { if (-not ('CheckCountedRun' -as [type])) { Add-Type -TypeDefinition $COUNTED_RUN } }

# The pwsh a step runs in: the first on PATH, as `& pwsh` finds it.
function Get-PwshPath { (Get-Command pwsh -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source }

# pwsh -NoProfile with $Arguments, run in $Directory by CheckCountedRun: Code, Said, Processes and
# NotCounted.
function Start-CountedPwsh {
    param([string] $Directory, [string[]] $Arguments)
    Initialize-CountedRun
    [CheckCountedRun]::Start((Get-PwshPath), [string[]] (@('-NoProfile') + $Arguments), $Directory)
}

# The tree as this check reads it: the working tree's tracked and unignored files, written as a
# tree from a copy of the index, then the index itself, which the Markdown is read from. Empty
# where git cannot say, as outside a repository or with a changed file it cannot read, and then
# no pass is recorded or skipped.
function Get-CheckedTree {
    param([Parameter(Mandatory)] [string] $Root)
    $index = git -C $Root rev-parse --path-format=absolute --git-path index 2>$null
    if ($LASTEXITCODE) { return '' }
    $copy = New-TemporaryFile
    $was = $env:GIT_INDEX_FILE
    try {
        # With no index yet, git makes one; an empty file it would refuse.
        if (Test-Path -LiteralPath $index) { Copy-Item -LiteralPath $index -Destination $copy -Force } else { Remove-Item -LiteralPath $copy }
        $env:GIT_INDEX_FILE = $copy.FullName
        git -C $Root add -A 2>$null
        if ($LASTEXITCODE) { return '' }
        $work = git -C $Root write-tree 2>$null
        if ($LASTEXITCODE) { return '' }
        $env:GIT_INDEX_FILE = $was
        $staged = git -C $Root write-tree 2>$null
        if ($LASTEXITCODE) { return '' }
        "$work $staged"
    }
    finally { $env:GIT_INDEX_FILE = $was; Remove-Item -LiteralPath $copy -Force -ErrorAction SilentlyContinue }
}

# The record's trees and time, or nothing: no file, or one that does not hold all three, such as
# the empty file a cut-off write leaves, is no record.
function Read-PassRecord {
    param([string] $Record)
    if (-not $Record -or -not (Test-Path -LiteralPath $Record)) { return $null }
    $parts = @("$(Get-Content -LiteralPath $Record -Raw)".Trim() -split ' ', 3)
    if ($parts.Count -lt 3) { return $null }
    @{ Tree = "$($parts[0]) $($parts[1])"; Working = $parts[0]; Index = $parts[1]; At = $parts[2] }
}

# Whether the tree now differs from $Tree, taken at the start of a run, and the paths that differ:
# the working tree pair and the index pair, each path once. The tree ids decide; the paths only
# name the change, and are none where git cannot diff the trees, as when the start tree's objects
# were pruned. Compared is false where either tree is empty, as git could write none.
function Get-TreeChange {
    param([string] $Root, [string] $Tree)
    $now = if ($Tree) { Get-CheckedTree -Root $Root }
    if (-not $now) { return @{ Compared = $false; Changed = $false; Paths = @() } }
    if ($now -eq $Tree) { return @{ Compared = $true; Changed = $false; Paths = @() } }
    $was = $Tree.Split(' '); $is = $now.Split(' ')
    $paths = foreach ($i in 0, 1) { git -C $Root -c core.quotePath=false diff-tree -r --name-only $was[$i] $is[$i] 2>$null }
    @{ Compared = $true; Changed = $true; Paths = @($paths | Where-Object { $_ } | Sort-Object -Unique) }
}

# The end of a run, as its exit code and the lines it prints. A tree changed since $Tree, the tree
# at the start, is a failure beside $Failed, naming each changed path. A failed run deletes the
# record, and so does one where no tree could be compared, which says so; a pass records $Tree.
function Complete-Run {
    param([string] $Root, [string] $Record, [string] $Tree, [string[]] $Failed, [string] $Pass)
    $failures = @($Failed | Where-Object { $_ })
    # A tree gone during the run is named first: every other failure follows from it (#445).
    if (-not (Test-Path -LiteralPath (Join-Path $Root '.git'))) { $failures = @("$Root has no .git, so the working tree is gone or was never one; what follows is read from it") + $failures }
    $lines = @()
    $change = Get-TreeChange -Root $Root -Tree $Tree
    if (-not $change.Compared) {
        $lines += 'check: git could write no tree at the start or the end of the run, so the tree was not compared and nothing is recorded for -SkipIfPassed.'
    }
    elseif ($change.Changed) {
        $failures += $change.Paths ? "the tree changed while it was read: $($change.Paths -join ', ')" : 'the tree changed while it was read, and git could not name the paths'
    }
    # A failed run, and one that compared nothing, leave no record, not even an earlier pass's.
    if ($Record -and ($failures -or -not $change.Compared)) { Remove-Item -LiteralPath $Record -Force -ErrorAction SilentlyContinue }
    if ($failures) { return @{ Code = 1; Lines = $lines + "FAILED - check: $($failures -join '; ')." } }
    if ($Record -and $change.Compared) {
        Set-Content -LiteralPath $Record -Value "$Tree $([DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ', [cultureinfo]::InvariantCulture))"
    }
    @{ Code = 0; Lines = $lines + $Pass }
}

# A blob's text exactly as git stores it, line endings and all, or $null where git cannot read it.
function Read-Blob {
    param([string] $Root, [string] $Id)
    $start = [Diagnostics.ProcessStartInfo]::new('git')
    foreach ($a in '-C', $Root, 'cat-file', 'blob', $Id) { $start.ArgumentList.Add($a) }
    $start.RedirectStandardOutput = $true; $start.RedirectStandardError = $true; $start.UseShellExecute = $false
    $start.StandardOutputEncoding = [Text.UTF8Encoding]::new($false)
    $git = [Diagnostics.Process]::Start($start)
    $errors = $git.StandardError.ReadToEndAsync()
    $text = $git.StandardOutput.ReadToEnd()
    $git.WaitForExit(); [void] $errors.Result
    if ($git.ExitCode) { $null } else { $text }
}

# A script's tokens as the parser gives them, comments and line breaks included, each by its kind
# and its text, and the type of each node of the tree the parser makes of them, in its order:
# two scripts whose keys are equal differ at most in the whitespace between tokens on a line, as
# every line break is a NewLine token or inside one's text. The types are needed because a space
# can change what the same tokens parse to: in a command's argument, `$s.Substring(1)` is a method
# call and `$s.Substring (1)` a property read and a second argument (PR #408's review panel). It
# cannot see a space that keeps every type in order but moves a node, which no one has found.
function Get-TokenKey {
    param([AllowEmptyString()] [string] $Text)
    $tokens = $null; $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseInput($Text, [ref] $tokens, [ref] $errors)
    $nodes = foreach ($node in $ast.FindAll({ $true }, $true)) { $node.GetType().Name }
    (@($tokens | ForEach-Object { "$($_.Kind) $($_.Text)" }) + '' + @($nodes)) -join "`n"
}

# The scripts that differ between the tree pairs $From, the recorded pass's, and $To, this run's,
# where each differs only in whitespace between its tokens (#405): a .ps1 modified in place in
# the working tree pair, the index pair or both, with the same token key before and after. None
# where the pairs are the same, or where any other path differs, a .ps1 is added, deleted or
# changes mode, or git cannot read a tree or a blob: then the whole check runs.
function Get-TokenOnlyChange {
    param([string] $Root, [string] $From, [string] $To)
    if (-not $From -or -not $To -or $From -eq $To) { return @() }
    $was = $From.Split(' '); $is = $To.Split(' ')
    $files = [System.Collections.Generic.List[string]]::new()
    foreach ($i in 0, 1) {
        if ($was[$i] -eq $is[$i]) { continue }
        $raw = @(git -C $Root -c core.quotePath=false diff-tree -r --no-renames $was[$i] $is[$i] 2>$null)
        if ($LASTEXITCODE) { return @() }
        foreach ($line in $raw) {
            # An added or deleted .ps1 has mode 000000 on one side, so it is refused here as a mode
            # change is; a blob git cannot read, as after a prune, is refused below.
            if ($line -cnotmatch '^:(\d+) (\d+) ([0-9a-f]+) ([0-9a-f]+) [A-Z]\t(.+\.ps1)$' -or $Matches[1] -ne $Matches[2]) { return @() }
            $path = $Matches[5]
            $before = Read-Blob -Root $Root -Id $Matches[3]; $after = Read-Blob -Root $Root -Id $Matches[4]
            if ($null -eq $before -or $null -eq $after -or (Get-TokenKey $before) -cne (Get-TokenKey $after)) { return @() }
            if (-not $files.Contains($path)) { $files.Add($path) }
        }
    }
    @($files | Sort-Object { $_ })
}

# What a run runs: Scripts, the parse and the width check; Steps, of $Steps; Readme, README's
# reading of the parameters; SelfTests and NoGameCases, the names whose self-tests run; Pages,
# the page limits; Markdown, the Markdown check. All of it, with $SelfTests and $NoGameCases.
# On a tree whose only change since the recorded pass is whitespace between tokens (#405), no
# step that reads the parsed scripts, no README reading and no self-test. On one whose working
# tree is the one that passed (#426), only what reads the index: the steps marked Index, the
# self-tests in $INDEX_SELF_TESTS, and the Markdown check. A step marked Commits reads commits,
# which no record of a tree holds, so it is in every plan, and with -CommitsOnly, the plan of a
# skipped run, it is all there is (#443).
function Get-RunPlan {
    param([object[]] $Steps, [switch] $TokensOnly, [switch] $IndexOnly, [switch] $CommitsOnly, [string[]] $SelfTests = $SELF_TESTS,
          [string[]] $NoGameCases = $NO_GAME_CASES)
    if ($CommitsOnly) {
        return @{ Scripts = $false; Steps = @($Steps | Where-Object { $_.Commits }); Readme = $false; SelfTests = @(); NoGameCases = @(); Pages = $false; Markdown = $false }
    }
    if ($IndexOnly) {
        return @{ Scripts = $false; Steps = @($Steps | Where-Object { $_.Index -or $_.Commits }); Readme = $false; SelfTests = @($SelfTests | Where-Object { $_ -in $INDEX_SELF_TESTS })
                  NoGameCases = @($NoGameCases | Where-Object { $_ -in $INDEX_SELF_TESTS }); Pages = $false; Markdown = $true }
    }
    @{ Scripts = $true; Steps = @($Steps | Where-Object { -not ($TokensOnly -and $_.Parsed) }); Readme = -not $TokensOnly
       SelfTests = @(if (-not $TokensOnly) { $SelfTests }); NoGameCases = @(if (-not $TokensOnly) { $NoGameCases }); Pages = $true; Markdown = $true }
}

# The paths that differ between the tree pairs $From, the recorded pass's, and $To, this run's, in
# either the working tree pair or the index pair, each once, as Paths; Read is false where git
# could not diff a pair, as after a prune.
function Get-ChangedPath {
    param([string] $Root, [string] $From, [string] $To)
    $was = $From.Split(' '); $is = $To.Split(' ')
    $paths = [System.Collections.Generic.List[string]]::new()
    foreach ($i in 0, 1) {
        if ($was[$i] -eq $is[$i]) { continue }
        $out = @(git -C $Root -c core.quotePath=false diff-tree -r --no-renames --name-only $was[$i] $is[$i] 2>$null)
        if ($LASTEXITCODE) { return @{ Read = $false; Paths = @() } }
        foreach ($p in $out) { if ($p -and -not $paths.Contains($p)) { $paths.Add($p) } }
    }
    @{ Read = $true; Paths = @($paths | Sort-Object { $_ }) }
}

# The scripts whose self-tests a change of $Paths runs (#427, #539), read from $Folder, the
# scripts' folder on disk, as Names: each changed script. Dependents: each script whose code, its
# comments left out, names a changed file by its file name, then each whose code names one of
# those, and so on, which CI runs and this run leaves to it. Why, for each of either, `changed` or
# `names <file>`, the first file found that chose it, the scripts read in name order (#538).
# Naming a file in code is how a self-test says it depends on it: a dot-source, a run, a read. All,
# where a path is neither a .ps1 directly in scripts/ nor Markdown: then every self-test runs.
function Get-SelfTestSubset {
    param([string] $Folder, [string[]] $Paths)
    foreach ($p in $Paths) {
        if ($p -cnotmatch '^scripts/[^/]+\.ps1$' -and $p -notmatch '\.md$') { return @{ All = $true; Names = @(); Dependents = @() } }
    }
    # Ordered by name, so the first chosen file found that a script names is the same in every run.
    $code = [ordered]@{}
    foreach ($s in @(if (Test-Path -LiteralPath $Folder -PathType Container) { Get-ChildItem -LiteralPath $Folder -Filter *.ps1 -File | Sort-Object Name })) {
        $tokens = $null
        [void] [Management.Automation.Language.Parser]::ParseFile($s.FullName, [ref] $tokens, [ref] $null)
        $code[$s.Name] = @($tokens | Where-Object { $_.Kind -ne 'Comment' } | ForEach-Object { $_.Text }) -join "`n"
    }
    $needed = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $changed = [System.Collections.Generic.List[string]]::new()
    $why = [System.Collections.Generic.Dictionary[string, string]]::new([StringComparer]::OrdinalIgnoreCase)
    $todo = [System.Collections.Generic.Queue[string]]::new()
    foreach ($p in $Paths) {
        $leaf = Split-Path -Leaf $p
        $todo.Enqueue($leaf)
        if ($p -match '\.ps1$' -and $needed.Add($leaf)) { $why[$leaf] = 'changed'; $changed.Add($leaf) }
    }
    while ($todo.Count) {
        $name = $todo.Dequeue()
        # The name whole: check.ps1 is not named by pr-body-check.ps1.
        $named = '(?<![\w.-])' + [regex]::Escape($name) + '(?![\w-])'
        foreach ($s in $code.Keys) {
            if ($s -ne $name -and $code[$s] -match $named -and $needed.Add($s)) { $why[$s] = "names $name"; $todo.Enqueue($s) }
        }
    }
    @{ All = $false; Names = @($changed); Dependents = @($needed | Where-Object { $_ -notin $changed }); Why = $why }
}

# What a run with no pass record compares this tree with (#539): origin/main as last fetched, its
# commit as Commit and its tree, twice, as Tree, the shape of a record's; Commit '' where the
# repository has no origin/main, or git could not read it as a commit.
function Get-BaseTree {
    param([Parameter(Mandatory)] [string] $Root)
    $commit = git -C $Root rev-parse --verify --quiet 'refs/remotes/origin/main^{commit}' 2>$null
    if ($LASTEXITCODE) { return @{ Commit = ''; Tree = '' } }
    # A commit has a tree, so this read fails only where the one above did (PR #549's review,
    # finding E).
    $tree = git -C $Root rev-parse "$commit^{tree}"
    @{ Commit = "$commit"; Tree = "$tree $tree" }
}

# The base Get-RunStart is given (#539): Get-BaseTree's, for a run with -SkipIfPassed, a tree and
# no record; else none, as for CI's run, which has no switch, and a run git could write no tree for.
function Get-RunBase {
    param([string] $Root, [switch] $SkipIfPassed, [string] $Tree, [hashtable] $Passed)
    if ($SkipIfPassed -and $Tree -and -not $Passed) { Get-BaseTree -Root $Root }
}

# What a run does, from $Passed, the record -SkipIfPassed read or nothing, and $Tree, this tree:
# Skip, the line of a run that runs nothing, where the tree is the one that passed. Else Index,
# where the working tree is the one that passed and only the index differs (#426); Files, the
# .ps1 files whose only change since the pass is whitespace between tokens (#405); Subset, the
# self-tests run where only scripts and Markdown changed, the changed scripts' own (#427, #539),
# LeftToCi, those of the scripts that name a changed file, in turn, and Skipped, the rest not run;
# Linted, Whole and Unlinted, the steps marked Changed that read the changed scripts alone, those
# that read the folder all the same, and those not run (#550);
# Notice, the line saying which, Plan, by Get-RunPlan, and Pass, the line a pass ends with.
# $SelfTests and $NoGameCases are the lists a whole run runs. $Base, by Get-BaseTree, is what a
# run with no record compares this tree with, as -SkipIfPassed gives it (#539); with none, as a
# run without the switch, no record runs the whole check and says nothing.
function Get-RunStart {
    param([string] $Root, [hashtable] $Passed, [string] $Tree, [object[]] $Steps, [string[]] $SelfTests = $SELF_TESTS,
          [string[]] $NoGameCases = $NO_GAME_CASES, [hashtable] $Base)
    # No record reads as no tree: $null.Tree is $null, never equal to a tree.
    if ($Passed.Tree -eq $Tree) {
        $plan = Get-RunPlan -Steps $Steps -CommitsOnly
        $ran = if ($plan.Steps) { "Only what reads the commits, which a record of a tree cannot vouch for, is run: $(@($plan.Steps | ForEach-Object { $_.Script }) -join ', ')." } else { 'Nothing was run.' }
        return @{ Skip = "OK - check skipped: this tree (working $($Passed.Working), index $($Passed.Index)) passed it at $($Passed.At). $ran"; Plan = $plan }
    }
    $lists = @{ SelfTests = $SelfTests; NoGameCases = $NoGameCases }
    $game = "Not run, because each needs the game: -SelfTest of $($NEEDS_GAME -join ', '); of $($NO_GAME_CASES -join ', '), only the cases that need no game ran."
    $start = @{ Skip = $null; Index = $false; Files = @(); Subset = $null; LeftToCi = @(); Skipped = @(); Linted = @(); Whole = @(); Unlinted = @(); Notice = $null; Plan = Get-RunPlan -Steps $Steps @lists
                Pass = "OK - check passed. $game" }
    if (-not $Passed) {
        if ($null -eq $Base) { return $start }
        if (-not $Base.Commit) {
            $start.Notice = 'check: no pass is recorded, and there is no origin/main to compare this tree with, so the whole check runs.'
            return $start
        }
        $change = Get-ChangedPath -Root $Root -From $Base.Tree -To $Tree
        $subset = if ($change.Read) { Get-SelfTestSubset -Folder (Join-Path $Root 'scripts') -Paths $change.Paths }
        if (-not $subset -or $subset.All) {
            $what = if ($change.Read) { 'a path other than a script or Markdown differs from it' } else { 'git could not diff the two' }
            $start.Notice = "check: no pass is recorded, so this tree was compared with origin/main ($($Base.Commit)), and $what, so the whole check runs."
            return $start
        }
        return Set-SubsetStart -Root $Root -Start $start -Subset $subset -Paths $change.Paths -Steps $Steps @lists -Since "origin/main ($($Base.Commit)), as no pass is recorded," `
            -SincePass "origin/main ($($Base.Commit.Substring(0, 7)))"
    }
    $is = $Tree.Split(' ')
    if ($Passed.Working -eq $is[0]) {
        $plan = Get-RunPlan -Steps $Steps -IndexOnly @lists
        $runs = @($plan.Steps | ForEach-Object { $_.Script }) + @($plan.SelfTests | ForEach-Object { "$_ -SelfTest" }) + @($plan.NoGameCases | ForEach-Object { "$_ -SelfTest -NoGame" }) + 'markdown-check.ps1 -All'
        $start.Index = $true; $start.Plan = $plan
        $start.Notice = "check: the working tree (working $($is[0])) is the one that passed at $($Passed.At), and only the index changed, from $($Passed.Index) " +
            "to $($is[1]). Only what reads the index or the commits is run: $($runs -join ', ')."
        $start.Pass = "OK - check passed, running only what reads the index: the working tree is the one that passed at $($Passed.At)."
        return $start
    }
    $files = @(Get-TokenOnlyChange -Root $Root -From $Passed.Tree -To $Tree)
    if ($files) {
        $start.Files = $files; $start.Plan = Get-RunPlan -Steps $Steps -TokensOnly @lists
        $start.Notice = "check: since the tree that passed at $($Passed.At) (working $($Passed.Working), index $($Passed.Index)), only whitespace between " +
            "tokens changed, in $($files -join ', '). The self-tests, the checks that read the parsed scripts and README's reading of their " +
            'parameters are not run; the rest is.'
        $start.Pass = "OK - check passed, with no self-test run: only whitespace between tokens changed since the tree that passed at $($Passed.At)."
        return $start
    }
    $change = Get-ChangedPath -Root $Root -From $Passed.Tree -To $Tree
    $subset = if ($change.Read) { Get-SelfTestSubset -Folder (Join-Path $Root 'scripts') -Paths $change.Paths }
    if (-not $subset -or $subset.All) { return $start }
    Set-SubsetStart -Root $Root -Start $start -Subset $subset -Paths $change.Paths -Steps $Steps @lists -SincePass "the tree that passed at $($Passed.At)" `
        -Since "the tree that passed at $($Passed.At) (working $($Passed.Working), index $($Passed.Index)),"
}

# Whether the script at $Path calls Set-StrictMode, as strict-list-check.ps1 reads it to choose the
# scripts it checks (#550).
function Test-StrictModeScript {
    param([string] $Path)
    $ast = [Management.Automation.Language.Parser]::ParseFile($Path, [ref] $null, [ref] $null)
    $null -ne $ast.Find({ param($n) $n -is [Management.Automation.Language.CommandAst] -and $n.GetCommandName() -eq 'Set-StrictMode' }, $true)
}

# Of $Steps, as a run of the changed scripts' own self-tests runs them (#550): each marked Changed
# given, in place of its Args, the changed paths of $Paths that are a .ps1 directly in scripts/ and
# on disk under $Root, as Files, one comma list, since a list handed through pwsh -File arrives as
# one string; not run where there is none, nor, where it is marked Strict, where none of them sets
# strict mode. Where a name among them holds a comma, which the list cannot carry, each keeps its
# Args, the folder, and so does a step whose own script is among them (PR #556's review). Steps, the
# steps run; Linted, the names of those given Files; Whole, each that keeps its Args, with why;
# Unlinted, each not run, with why.
function Get-ChangedScriptStep {
    param([string] $Root, [string[]] $Paths, [object[]] $Steps)
    $files = @($Paths | Where-Object { $_ -cmatch '^scripts/[^/]+\.ps1$' -and (Test-Path -LiteralPath (Join-Path $Root $_) -PathType Leaf) })
    $strict = @($files | Where-Object { Test-StrictModeScript -Path (Join-Path $Root $_) })
    $comma = @($files | Where-Object { $_.Contains(',') })
    $linted = [System.Collections.Generic.List[string]]::new(); $unlinted = [System.Collections.Generic.List[string]]::new()
    $whole = [System.Collections.Generic.List[string]]::new()
    $kept = foreach ($step in $Steps) {
        if (-not $step.Changed) { $step; continue }
        if (-not $files.Count) { $unlinted.Add("$($step.Script) (no changed script remains on disk)"); continue }
        if ($comma.Count) { $whole.Add("$($step.Script) (a changed script's name holds a comma)"); $step; continue }
        if ("scripts/$($step.Script)" -cin $files) { $whole.Add("$($step.Script) (its own script changed)"); $step; continue }
        if ($step.Strict -and -not $strict.Count) { $unlinted.Add("$($step.Script) (none of the changed scripts sets strict mode)"); continue }
        $linted.Add($step.Script)
        $copy = $step.Clone(); $copy.Args = @($files -join ','); $copy
    }
    @{ Steps = @($kept); Files = $files; Linted = @($linted); Whole = @($whole); Unlinted = @($unlinted) }
}

# $Start, Get-RunStart's, made the start of a run of the changed scripts' own self-tests, by
# $Subset, Get-SelfTestSubset's of $Paths: Subset, those run; LeftToCi, the dependents' (#539);
# Skipped, the rest; Plan, whose steps are Get-ChangedScriptStep's of $Steps, the files under $Root
# (#550), with Linted, Whole and Unlinted as it gives them; Notice, which opens "since $Since";
# and Pass, which names $SincePass.
function Set-SubsetStart {
    param([string] $Root, [hashtable] $Start, [hashtable] $Subset, [string[]] $Paths, [object[]] $Steps, [string[]] $SelfTests, [string[]] $NoGameCases,
          [string] $Since, [string] $SincePass)
    $run = @($SelfTests | Where-Object { $_ -in $Subset.Names }); $runNoGame = @($NoGameCases | Where-Object { $_ -in $Subset.Names })
    $left = @($SelfTests | Where-Object { $_ -in $Subset.Dependents }); $leftNoGame = @($NoGameCases | Where-Object { $_ -in $Subset.Dependents })
    $reached = @($Subset.Names) + @($Subset.Dependents)
    $Start.Subset = @($run) + @($runNoGame | ForEach-Object { "$_ -NoGame" })
    $Start.LeftToCi = @($left) + @($leftNoGame | ForEach-Object { "$_ -NoGame" })
    $Start.Skipped = @($SelfTests | Where-Object { $_ -notin $reached }) + @($NoGameCases | Where-Object { $_ -notin $reached } | ForEach-Object { "$_ -NoGame" })
    $lint = Get-ChangedScriptStep -Root $Root -Paths $Paths -Steps $Steps
    $Start.Linted = $lint.Linted; $Start.Whole = $lint.Whole; $Start.Unlinted = $lint.Unlinted
    $Start.Plan = Get-RunPlan -Steps $lint.Steps -SelfTests $run -NoGameCases $runNoGame
    $with = { param([string[]] $names, [string[]] $noGame) @($names | ForEach-Object { "$_ ($($Subset.Why[$_]))" }) + @($noGame | ForEach-Object { "$_ -NoGame ($($Subset.Why[$_]))" }) }
    $list = { param([object[]] $items) if (@($items | Where-Object { $_ }).Count) { $items -join ', ' } else { 'none' } }
    # What waits for CI, only where a step reads the changed scripts alone (PR #556's review).
    $alone = if (@($lint.Linted).Count) {
        " read the changed scripts alone, not the folder, so a finding in a script not changed waits for CI: $(& $list $lint.Linted), over " +
            "$(& $list $lint.Files); read the folder instead: "
    } else { ' read the folder: ' }
    $Start.Notice = "check: since $Since only scripts and Markdown changed: $(& $list $Paths). The self-tests run are each changed script's own: " +
        "$(& $list (& $with $run $runNoGame)). Left to CI, each naming a changed file, in turn: $(& $list (& $with $left $leftNoGame)). " +
        "Not run, as no changed file reaches it: $(& $list $Start.Skipped). The checks that judge a script by its own text$alone" +
        "$(& $list $lint.Whole); not run: $(& $list $lint.Unlinted). The rest runs."
    $total = @($SelfTests).Count + @($NoGameCases).Count
    $Start.Pass = "OK - check passed, with $(@($Start.Subset).Count) of $total self-tests run, the changed scripts' own: only scripts and Markdown changed since " +
        "$SincePass, and CI runs every one. Never run here, because each needs the game: -SelfTest of $($NEEDS_GAME -join ', ')."
    $Start
}

# Runs what $Plan names, in a run's order, each part by its block in $Do: Scripts, the parse and
# the width check; Step, given each of the plan's steps; Readme; SelfTests, given the plan's
# SelfTests and NoGameCases, where either names one; Pages; Markdown. What a block returns is its
# failures, each added to $Failed.
function Invoke-RunPlan {
    param([hashtable] $Plan, [hashtable] $Do, [System.Collections.Generic.List[string]] $Failed)
    if ($Plan.Scripts) { foreach ($f in & $Do.Scripts) { $Failed.Add($f) } }
    foreach ($step in $Plan.Steps) { foreach ($f in & $Do.Step $step) { $Failed.Add($f) } }
    if ($Plan.Readme) { foreach ($f in & $Do.Readme) { $Failed.Add($f) } }
    if (@($Plan.SelfTests).Count -or @($Plan.NoGameCases).Count) { foreach ($f in & $Do.SelfTests $Plan.SelfTests $Plan.NoGameCases) { $Failed.Add($f) } }
    if ($Plan.Pages) { foreach ($f in & $Do.Pages) { $Failed.Add($f) } }
    if ($Plan.Markdown) { foreach ($f in & $Do.Markdown) { $Failed.Add($f) } }
}

# One of $TOOL_STEPS run from $Root, with $Folder its scripts' folder, its line printed with $Took
# after it; returns its failure, or nothing.
function Invoke-ToolStep {
    param([string] $Root, [string] $Folder, [hashtable] $Step, [scriptblock] $Took = { '' })
    $name = [IO.Path]::GetFileNameWithoutExtension($Step.Script)
    $run = Start-CountedPwsh -Directory $Root -Arguments (@('-File', (Join-Path $Folder $Step.Script)) + @($Step.Args | ForEach-Object { "$_" }))
    $said = $run.Said
    $bad = $run.Code -or $said -notmatch "(?m)^OK - $([regex]::Escape($name)): "
    Write-Host "check: $($Step.Script) $($Step.Args -join ' ') -- $($bad ? 'FAILED' : 'ok') $(& $Took $run)"
    if ($bad) {
        $said.TrimEnd() -split "`n" | ForEach-Object { Write-Host "    $_" }
        $Step.Failure
    }
}

# Get-LongCommentLine, the width rule, lives where comment-line-check.ps1 loads it too.
. "$PSScriptRoot/comment-line-lib.ps1"

# Whether a self-test's output says it ran no case: it never says `self-test`, or it passed
# with 0 cases, all of them or 0 of some.
function Test-RanNoCase {
    param([string] $Said)
    $Said -notmatch 'self-test' -or $Said -match '(?m)^OK - self-test passed: (all )?0 (of \d+ )?cases?\b'
}

# What is wrong with how a script stands in the lists: a -SelfTest in none of them, read from the
# text, or a -NoGame in the script's own param block that $NO_GAME_CASES does not name.
function Get-ListProblem {
    param([string] $Name, [string] $Text, [string[]] $SelfTests, [string[]] $NeedsGame, [string[]] $NoGameCases)
    if ($Text -match '\[switch\]\s*\$SelfTest|\$args -contains ''-SelfTest''' -and $Name -notin $SelfTests + $NeedsGame) {
        "$Name has a -SelfTest that is neither run here nor named as needing the game"
    }
    # The script's own param block, so the name in a string or a function's block is not read.
    $own = [Management.Automation.Language.Parser]::ParseInput($Text, [ref] $null, [ref] $null).ParamBlock
    if ($own -and $own.Parameters.Name.VariablePath.UserPath -contains 'NoGame' -and $Name -notin $NoGameCases) {
        "$Name declares -NoGame and is not in `$NO_GAME_CASES, so its no-game cases are not run"
    }
}

# What is wrong with one script: how it stands in the lists, and its comment lines over the limit.
function Get-ScriptProblem {
    param([string] $Path, [int] $Limit, [string[]] $SelfTests, [string[]] $NeedsGame, [string[]] $NoGameCases)
    $name = Split-Path -Leaf $Path
    Get-ListProblem -Name $name -Text (Get-Content -LiteralPath $Path -Raw) -SelfTests $SelfTests -NeedsGame $NeedsGame -NoGameCases $NoGameCases
    $long = @(Get-LongCommentLine -Path $Path -Limit $Limit)
    if ($long) { "$name has comment lines over $Limit characters, line $($long -join ', ')" }
}

# What is wrong with one self-test's run: it exited other than 0; its last summary line, one
# opening `OK - self-test` or `FAILED - self-test` as revert-run.ps1 reads it, is missing or is
# FAILED (#297); or it said it ran no case.
function Get-RunProblem {
    param([string] $Run, [int] $ExitCode, [string] $Said)
    $summary = @([regex]::Matches($Said, '(?m)^(OK|FAILED) - self-test') | ForEach-Object { $_.Groups[1].Value })
    if ($ExitCode) { "$Run exited $ExitCode" }
    elseif (-not $summary) { "$Run printed no OK - self-test or FAILED - self-test line" }
    elseif ($summary[-1] -eq 'FAILED') { "$Run said FAILED - self-test and exited 0" }
    elseif (Test-RanNoCase $Said) { "$Run ran no case" }
}

# Each script in $Folder parsed and judged by Get-ScriptProblem, a line printed for each; returns
# what failed.
function Test-ScriptFolder {
    param([string] $Folder, [int] $Limit, [string[]] $SelfTests, [string[]] $NeedsGame, [string[]] $NoGameCases)
    foreach ($script in Get-ChildItem -LiteralPath $Folder -Filter *.ps1 | Sort-Object Name) {
        $errors = $null
        [void] [System.Management.Automation.Language.Parser]::ParseFile($script.FullName, [ref] $null, [ref] $errors)
        Write-Host "check: $($script.Name) parses -- $($errors ? 'FAILED' : 'ok')"
        foreach ($e in $errors) { Write-Host "    line $($e.Extent.StartLineNumber): $($e.Message)" }
        if ($errors) { "$($script.Name) does not parse" }

        foreach ($problem in Get-ScriptProblem -Path $script.FullName -Limit $Limit -SelfTests $SelfTests -NeedsGame $NeedsGame -NoGameCases $NoGameCases) {
            Write-Host "check: $problem -- FAILED"
            $problem
        }
    }
}

# Each top-level parameter of a script in $Folder that $Readme never names as -<Name>, in case and
# up to a word boundary, as "<script> -<Name> is not named in README.md"; a README not there is one.
function Get-ReadmeProblem {
    param([string] $Folder, [string] $Readme)
    if (-not (Test-Path -LiteralPath $Readme -PathType Leaf)) { return "$Readme is not there, so no script parameter was checked against it" }
    $text = Get-Content -LiteralPath $Readme -Raw
    foreach ($script in Get-ChildItem -LiteralPath $Folder -Filter *.ps1 | Sort-Object Name) {
        $block = [Management.Automation.Language.Parser]::ParseFile($script.FullName, [ref] $null, [ref] $null).ParamBlock
        foreach ($name in @($block.Parameters.Name.VariablePath.UserPath | Where-Object { $_ })) {
            if ($text -cnotmatch ('-' + [regex]::Escape($name) + '\b')) { "$($script.Name) -$name is not named in $(Split-Path -Leaf $Readme)" }
        }
    }
}

# -SelfTest of each of $SelfTests and -SelfTest -NoGame of each of $NoGameCases in $Folder, each in
# a pwsh of its own and all at once (#296), judged by Get-RunProblem; once all have finished, a
# line for each, with its own time, in list order; returns what failed.
function Invoke-SelfTestRun {
    param([string] $Folder, [string[]] $SelfTests, [string[]] $NoGameCases,
          [int] $ThrottleLimit = [Math]::Max(2, [Math]::Min(4, [Environment]::ProcessorCount)))
    $runs = @(@($SelfTests | Where-Object { $_ } | ForEach-Object { , @($_, '-SelfTest') }) +
              @($NoGameCases | Where-Object { $_ } | ForEach-Object { , @($_, '-SelfTest', '-NoGame') }))
    if (-not $runs) { return }
    # A runspace of the loop has no function of this script, so it takes the type and the paths.
    Initialize-CountedRun
    $pwsh = Get-PwshPath; $here = (Get-Location).ProviderPath
    $done = @(0..($runs.Count - 1) | ForEach-Object -ThrottleLimit $ThrottleLimit -Parallel {
        $name = ($using:runs)[$_][0]; $switches = @(($using:runs)[$_] | Select-Object -Skip 1)
        $clock = [Diagnostics.Stopwatch]::StartNew()
        $run = [CheckCountedRun]::Start($using:pwsh, [string[]] (@('-NoProfile', '-File', (Join-Path $using:Folder $name)) + $switches), $using:here)
        @{ Index = $_; Run = "$name $switches"; Code = $run.Code; Said = $run.Said; Seconds = $clock.Elapsed.TotalSeconds; Counted = $run }
    }) | Sort-Object { $_.Index }
    foreach ($run in $done) {
        # Exit 0 having run no case is not a pass: mod-info.ps1 has no param block, so it would
        # take a -SelfTest it no longer answers in silence, and a broken -NoGame passed with all 0
        # cases.
        $problem = Get-RunProblem -Run $run.Run -ExitCode $run.Code -Said $run.Said
        $time = Format-Took -Seconds $run.Seconds -Run $run.Counted
        Write-Host "check: $($run.Run) -- $($problem ? 'FAILED' : 'ok') $time"
        if ($problem) {
            $run.Said.TrimEnd() -split "`n" | ForEach-Object { Write-Host "    $_" }
            $problem
        }
    }
}

# The run's blocks for Invoke-RunPlan, defined here and not in the main block, so that a case runs
# them as the run does (#432).
$runBlocks = @{
    Scripts = {
        $clock.Restart()
        Test-ScriptFolder -Folder $PSScriptRoot -Limit $COMMENT_LINE_LIMIT -SelfTests $SELF_TESTS -NeedsGame $NEEDS_GAME -NoGameCases $NO_GAME_CASES
        Write-Host "check: every script parsed $(& $took)"
    }
    # From the root, so each script is named by its path from there.
    Step = { param($step) $clock.Restart(); Invoke-ToolStep -Root $root -Folder $PSScriptRoot -Step $step -Took $took }
    Readme = {
        $clock.Restart()
        $unnamed = @(Get-ReadmeProblem -Folder $PSScriptRoot -Readme (Join-Path $root 'README.md'))
        Write-Host "check: README.md names every script parameter -- $($unnamed ? 'FAILED' : 'ok') $(& $took)"
        foreach ($f in $unnamed) { Write-Host "    $f" }
        $unnamed
    }
    SelfTests = { param($names, $noGame) Invoke-SelfTestRun -Folder $PSScriptRoot -SelfTests $names -NoGameCases $noGame }
    # Reads $root and $PAGE_LIMITS when it runs, so a case gives it a folder and a table of its own.
    Pages = {
        $clock.Restart()
        # No page measured is no pass: a table emptied would otherwise pass in silence (#451).
        if (-not $PAGE_LIMITS.Count) {
            Write-Host 'check: $PAGE_LIMITS names no page, so no page was measured -- FAILED'
            return '$PAGE_LIMITS names no page, so no page was measured'
        }
        foreach ($page in $PAGE_LIMITS.Keys) {
            $path = Join-Path $root $page
            # A page that is not there fails too: renamed, its limit would otherwise lapse in
            # silence.
            if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
                Write-Host "check: $page is not there to measure -- FAILED"
                "$page, which has a size limit, was not found"
                continue
            }
            # Decoded from the bytes, not with ReadAllText, which drops a byte-order mark the
            # file stores.
            $text = [Text.Encoding]::UTF8.GetString([IO.File]::ReadAllBytes($path))
            $bytes = [Text.Encoding]::UTF8.GetByteCount(($text -replace "`r`n", "`n"))
            $over = $bytes -ge $PAGE_LIMITS[$page]
            Write-Host "check: $page is $bytes bytes, limit $($PAGE_LIMITS[$page]) -- $($over ? 'FAILED' : 'ok')"
            if ($over) { "$page is $bytes bytes and must be under $($PAGE_LIMITS[$page])" }
        }
    }
    # In the repository root, because the Markdown check reads the repository it stands in. No
    # file read is a failure too: a run outside a repository must not pass for having had nothing
    # to read.
    Markdown = {
        $clock.Restart()
        $run = Start-CountedPwsh -Directory $root -Arguments '-File', (Join-Path $PSScriptRoot 'markdown-check.ps1'), '-All', '-MaxLineLength', "$MARKDOWN_LINE_LIMIT"
        $said = $run.Said
        $bad = $run.Code -or $said -notmatch 'markdown-check: [1-9]\d* Markdown file'
        Write-Host "check: markdown-check.ps1 -All -MaxLineLength $MARKDOWN_LINE_LIMIT -- $($bad ? 'FAILED' : 'ok') $(& $took $run)"
        if ($bad) {
            $said.TrimEnd() -split "`n" | ForEach-Object { Write-Host "    $_" }
            "markdown-check.ps1 -All -MaxLineLength $MARKDOWN_LINE_LIMIT found something, or read no file"
        }
        # Shown on a pass too: a pass says nothing of an edit that was not read.
        elseif ($said -match '(?ms)^markdown-check: \d+ file\(s\) have unstaged edits.*?(?=^OK - )') { $Matches[0].TrimEnd() -split "`n" | ForEach-Object { Write-Host "    $_" } }
    }
}

if ($SelfTest) {
    $temp = Join-Path ([IO.Path]::GetTempPath()) "check-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    $repo = Join-Path $temp 'repo'; $outside = Join-Path $temp 'outside'; $rec = Join-Path $temp 'check-passed'
    New-Item -ItemType Directory -Path $repo, $outside -Force | Out-Null
    $file = { param($name, $text) Set-Content -LiteralPath (Join-Path $repo $name) -Value $text }
    # An empty global git config, for each git call here and in a process started from here, so that
    # no hook or setting of the user's global config reaches a fixture (#698).
    $callerGlobal = $env:GIT_CONFIG_GLOBAL
    $env:GIT_CONFIG_GLOBAL = Join-Path $temp 'global.gitconfig'
    try {
        New-Item -ItemType File -Path $env:GIT_CONFIG_GLOBAL | Out-Null
        git -C $repo init --quiet; if ($LASTEXITCODE) { throw 'git init failed; the self-test needs git.' }
        & $file '.gitignore' 'ignored.txt'; & $file 'a.txt' 'one'
        git -C $repo add -A
        $base = Get-CheckedTree -Root $repo
        $changed = {
            param([scriptblock] $Change, [scriptblock] $Undo)
            & $Change; $t = Get-CheckedTree -Root $repo; & $Undo
            $t -and $t -ne $base
        }
        # git in $repo with $In written to its standard input byte for byte, since a pipe
        # from PowerShell would end each line in CRLF; its output, trimmed. Throws where git fails.
        $gitIn = {
            param([string] $In, [string[]] $Arguments)
            $start = [Diagnostics.ProcessStartInfo]::new('git')
            foreach ($a in @('-C', $repo) + $Arguments) { $start.ArgumentList.Add($a) }
            $start.RedirectStandardInput = $true; $start.RedirectStandardOutput = $true; $start.RedirectStandardError = $true
            $start.UseShellExecute = $false; $start.StandardInputEncoding = [Text.UTF8Encoding]::new($false)
            $process = [Diagnostics.Process]::Start($start)
            $errors = $process.StandardError.ReadToEndAsync()
            $process.StandardInput.Write($In); $process.StandardInput.Close()
            $out = $process.StandardOutput.ReadToEnd(); $process.WaitForExit()
            if ($process.ExitCode) { throw "git $Arguments failed: $($errors.Result)" }
            $out.Trim()
        }
        # The tree of $Entries, each `<mode> blob <id>`, a tab and a path, by one git process.
        $mktree = { param([string[]] $Entries, [string[]] $Options = @()) & $gitIn (@($Entries | ForEach-Object { "$_`n" }) -join '') (@('mktree') + $Options) }
        # The index's entries as mktree reads them: the files every tree below is built on, as
        # Get-CheckedTree would find them in the index and the working tree.
        $baseEntries = @(git -C $repo ls-files -s | ForEach-Object { $_ -replace '^(\d+) ([0-9a-f]+) \d\t', "`$1 blob `$2`t" })
        # The trees Get-CheckedTree would give, built from blobs and not from the working tree and
        # index (#410): from the one with $Before's files to the one where each file in $Stage is
        # spaced anew and staged, as git add leaves it, and $After's are then written over the
        # working tree's, as `<working> <index>` pairs, compared by Get-TokenOnlyChange; with
        # -Trees, the second pair itself (#413). Every text is hashed by one git process, and each
        # tree built by one more.
        $tokenRun = {
            param([hashtable] $Before, [hashtable] $After, [string[]] $Stage = @(), [switch] $Trees)
            $staged = @{}; foreach ($k in $Stage) { $staged[$k] = $Before[$k].Replace('{ ', '{    ') }
            $texts = @(@($Before.Values) + @($After.Values) + @($staged.Values) | Sort-Object -Unique -CaseSensitive)
            $paths = for ($i = 0; $i -lt $texts.Count; $i++) {
                $p = Join-Path $outside "blob-$i"; [IO.File]::WriteAllText($p, $texts[$i]); $p
            }
            # Where git cannot write a blob, an id is missing, and mktree throws on the entry.
            $ids = @(git -C $repo hash-object -w -- @($paths) 2>$null)
            $id = [hashtable]::new([StringComparer]::Ordinal); for ($i = 0; $i -lt $texts.Count; $i++) { $id[$texts[$i]] = $ids[$i] }
            # Each argument a hashtable of files, a later one's written over an earlier one's.
            $tree = {
                $files = @{}; foreach ($l in $args) { foreach ($k in $l.Keys) { $files[$k] = $id[$l[$k]] } }
                & $mktree (@($baseEntries) + @($files.Keys | ForEach-Object { "100644 blob $($files[$_])`t$_" })) }
            $from = & $tree $Before
            $index = if ($Stage) { & $tree $Before $staged } else { $from }
            $to = "$(& $tree $Before $staged $After) $index"
            if ($Trees) { return $to }
            @(Get-TokenOnlyChange -Root $repo -From "$from $from" -To $to)
        }
        # The run's own Pages block, through Invoke-RunPlan, over $Pages, names to bytes, written
        # to a new folder, and $Limits for $PAGE_LIMITS; each set here, where the block reads
        # them when it runs (#451). Returns its failures; its lines are not shown.
        $pageRun = {
            param([System.Collections.IDictionary] $Limits, [hashtable] $Pages)
            $root = Join-Path $temp "pages-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
            New-Item -ItemType Directory -Path $root -Force | Out-Null
            foreach ($p in $Pages.Keys) { [IO.File]::WriteAllBytes((Join-Path $root $p), [byte[]] $Pages[$p]) }
            $PAGE_LIMITS = $Limits
            $failed = [System.Collections.Generic.List[string]]::new()
            $plan = @{ Scripts = $false; Steps = @(); Readme = $false; SelfTests = @(); NoGameCases = @(); Pages = $true; Markdown = $false }
            Invoke-RunPlan -Plan $plan -Do @{ Pages = $runBlocks.Pages } -Failed $failed 6>$null
            , @($failed)
        }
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
        $cases = [ordered]@{
            $leakCase = { $null; $false }
            'a case passes on one $true; two values, a string or none fail it, and say so (#419)' = {
                (& $judgeCase { $true }) -eq $true -and (& $judgeCase { $false }) -eq $false -and
                    "$(& $judgeCase { $null; $true } 6>&1)" -ceq '    gave 2 values, not one [bool] False' -and
                    "$(& $judgeCase { 'x' } 6>&1)" -ceq '    gave String, not a [bool] False' -and "$(& $judgeCase { } 6>&1)" -ceq '    gave 0 values, not one [bool] False' }
            'a pass over an unchanged tree exits 0 and records the tree, which reads back as that tree' = {
                $end = Complete-Run -Root $repo -Record $rec -Tree $base -Pass 'OK - passed'
                $base -and $end.Code -eq 0 -and ($end.Lines -join '|') -eq 'OK - passed' -and
                    (Read-PassRecord $rec).Tree -eq $base -and (Get-CheckedTree -Root $repo) -eq $base }
            'an unstaged edit, an untracked file and a staged-only change each make another tree; an ignored file does not' = {
                $edit = & $changed { & $file 'a.txt' 'two' } { & $file 'a.txt' 'one' }
                $new = & $changed { & $file 'b.txt' 'new' } { Remove-Item -LiteralPath (Join-Path $repo 'b.txt') }
                $staged = & $changed { & $file 'a.txt' 'two'; git -C $repo add a.txt; & $file 'a.txt' 'one' } { git -C $repo add a.txt }
                & $file 'ignored.txt' 'x'; $ignored = (Get-CheckedTree -Root $repo) -eq $base; Remove-Item -LiteralPath (Join-Path $repo 'ignored.txt')
                $edit -and $new -and $staged -and $ignored -and (Get-CheckedTree -Root $repo) -eq $base }
            'a failed run exits 1, names its failure and deletes the record' = {
                Complete-Run -Root $repo -Record $rec -Tree $base -Pass 'OK' | Out-Null
                $end = Complete-Run -Root $repo -Record $rec -Tree $base -Failed 'x broke' -Pass 'OK'
                $end.Code -eq 1 -and $end.Lines[-1] -eq 'FAILED - check: x broke.' -and -not (Test-Path -LiteralPath $rec) }
            'a tree changed while it was read fails the run and names each changed path once (#366)' = {
                Complete-Run -Root $repo -Record $rec -Tree $base -Pass 'OK' | Out-Null
                # a.txt differs in the working tree and in the index; b.txt is new in the working
                # tree only; c.txt is staged and gone from the working tree, so in the index only.
                & $file 'a.txt' 'two'; git -C $repo add a.txt; & $file 'a.txt' 'three'; & $file 'b.txt' 'new'
                & $file 'c.txt' 'staged'; git -C $repo add c.txt; Remove-Item -LiteralPath (Join-Path $repo 'c.txt')
                try {
                    $alone = Complete-Run -Root $repo -Record $rec -Tree $base -Pass 'OK'
                    $also = Complete-Run -Root $repo -Record $rec -Tree $base -Failed 'x broke' -Pass 'OK'
                    # The old guard compared only where there was a record path (#366).
                    $none = Complete-Run -Root $repo -Record '' -Tree $base -Pass 'OK'
                }
                finally {
                    & $file 'a.txt' 'one'; git -C $repo add a.txt; git -C $repo rm --cached --quiet c.txt
                    Remove-Item -LiteralPath (Join-Path $repo 'b.txt')
                }
                $said = 'the tree changed while it was read: a.txt, b.txt, c.txt'
                $alone.Code -eq 1 -and $alone.Lines[-1] -eq "FAILED - check: $said." -and
                    $also.Code -eq 1 -and $also.Lines[-1] -eq "FAILED - check: x broke; $said." -and
                    $none.Code -eq 1 -and $none.Lines[-1] -eq "FAILED - check: $said." -and
                    -not (Test-Path -LiteralPath $rec) -and (Get-CheckedTree -Root $repo) -eq $base }
            'a start tree git cannot read back still fails the run, which says the paths could not be named' = {
                # As after a prune of the start tree's objects mid-run.
                $end = Complete-Run -Root $repo -Record $rec -Tree "$('1' * 40) $('2' * 40)" -Pass 'OK'
                $end.Code -eq 1 -and $end.Lines[-1] -eq 'FAILED - check: the tree changed while it was read, and git could not name the paths.' -and
                    -not (Test-Path -LiteralPath $rec) }
            'an empty record, or one cut short, is no record, and reading it throws nothing' = {
                Set-Content -LiteralPath $rec -Value '' -NoNewline; $empty = Read-PassRecord $rec
                Set-Content -LiteralPath $rec -Value $base.Split(' ')[0]; $short = Read-PassRecord $rec
                Remove-Item -LiteralPath $rec
                $null -eq $empty -and $null -eq $short -and $null -eq (Read-PassRecord $rec) }
            'a changed file git cannot read, and a directory outside a repository, make no tree; a run with none, at its start or its end, is not compared and keeps no record' = {
                # A record of an earlier pass, each time, so that one kept or written is seen.
                $seed = { Set-Content -LiteralPath $rec -Value "$base 2026-01-01T00:00:00Z" }
                $path = Join-Path $repo 'a.txt'; & $file 'a.txt' 'two'
                # Locked on Windows; unreadable elsewhere, which needs a user other than root.
                $lock = if ($IsWindows) { [IO.File]::Open($path, 'Open', 'Read', 'None') } else { chmod 000 $path; $null }
                try {
                    $unread = Get-CheckedTree -Root $repo
                    & $seed; $atEnd = Complete-Run -Root $repo -Record $rec -Tree $base -Pass 'OK'
                    $keptAtEnd = Test-Path -LiteralPath $rec
                }
                finally { if ($lock) { $lock.Dispose() } else { chmod 644 $path } }
                & $file 'a.txt' 'one'
                & $seed; $atStart = Complete-Run -Root $repo -Record $rec -Tree '' -Pass 'OK'
                $keptAtStart = Test-Path -LiteralPath $rec
                $notCompared = { param($end) $end.Code -eq 0 -and ($end.Lines -join '|') -match '^check: [^|]*not compared[^|]*\|OK$' }
                # Said once, and of the run, not of a pass, where the run failed too.
                $failedToo = Complete-Run -Root $repo -Record $rec -Tree '' -Failed 'x broke' -Pass 'OK'
                $unread -eq '' -and (Get-CheckedTree -Root $outside) -eq '' -and
                    (& $notCompared $atEnd) -and (& $notCompared $atStart) -and -not $keptAtEnd -and -not $keptAtStart -and
                    $failedToo.Code -eq 1 -and $failedToo.Lines[0] -match 'not compared' -and $failedToo.Lines[0] -notmatch 'this pass' -and $failedToo.Lines[-1] -eq 'FAILED - check: x broke.' }
            'a run whose working tree is gone at its end fails, its closing line saying so first; the pre-push hook, started in a folder with no .git, says so on one line and exits 1 without starting the check (#445)' = {
                $gone = Join-Path $temp 'gone'; New-Item -ItemType Directory -Path $gone | Out-Null
                $end = Complete-Run -Root $gone -Record '' -Tree $base -Failed 'x broke' -Pass 'OK'
                $alone = Complete-Run -Root $gone -Record '' -Tree $base -Pass 'OK'
                # Git for Windows' sh where none is on the PATH, as ask-before-download.ps1 finds
                # it.
                $sh = (Get-Command sh -ErrorAction SilentlyContinue)?.Source ?? (Join-Path (git --exec-path) '../../../usr/bin/sh.exe')
                Push-Location $gone
                try { $said = @(& $sh (Join-Path (Split-Path $PSScriptRoot -Parent) '.githooks/pre-push') 2>&1 | ForEach-Object { "$_" }); $code = $LASTEXITCODE } finally { Pop-Location }
                $first = "FAILED - check: $gone has no .git, so the working tree is gone or was never one; what follows is read from it"
                if ($code -ne 1 -or $said.Count -ne 1) { $said | ForEach-Object { Write-Host "    hook: $_" } }
                $end.Code -eq 1 -and $end.Lines[-1] -ceq "$first; x broke." -and $alone.Code -eq 1 -and $alone.Lines[-1] -ceq "$first." -and
                    $code -eq 1 -and $said.Count -eq 1 -and $said[0] -like 'pre-push: * has no .git, so it is no working tree; the push stops here.' }
            'a comment or header line over the limit is named; code, a here-string, .EXAMPLE and an address are not' = {
                $long = 'word ' * 20 + 'x'; $script = Join-Path $outside 'long.ps1'
                Set-Content -LiteralPath $script -Value @(
                    '<#', '.SYNOPSIS', "    $long", '.EXAMPLE', "    $long", '.NOTES', "    $long", '#>',
                    "# $long", "`$a = '$long'", "`$b = 1 # $long", "`$c = @'", "# $long", "'@", "    # $('y' * 94)",
                    "<#", "    https://example.com/$('x' * 101)", "    two $long", "#>", "#   https://example.com/$('x' * 101)",
                    '<#', '.EXAMPLE', "    $long", '.PARAMETER Name', "    $long", '.NET reads this', "    $long", '#>')
                $got = @(Get-LongCommentLine -Path $script -Limit 100)
                "$got" -eq '3 7 9 18 25 27' }
            'a self-test whose output says it ran no case is not a pass' = {
                (Test-RanNoCase 'OK - self-test passed: all 0 cases.') -and (Test-RanNoCase 'nothing said') -and
                (Test-RanNoCase 'OK - self-test passed: 0 of 2 cases; 2 skipped off Windows') -and
                -not (Test-RanNoCase 'OK - self-test passed: all 10 cases.') -and -not (Test-RanNoCase 'OK - self-test passed.') }
            'a -NoGame not in $NO_GAME_CASES, and a -SelfTest in neither list, are named' = {
                $both = 'param([switch] $SelfTest, [switch] $NoGame)'
                $lists = @{ SelfTests = @('a.ps1'); NeedsGame = @('g.ps1', 'n.ps1'); NoGameCases = @('n.ps1') }
                $unlisted = @(Get-ListProblem -Name 'u.ps1' -Text 'param([switch] $SelfTest)' @lists)
                $noGame = @(Get-ListProblem -Name 'g.ps1' -Text $both @lists)
                # Named only in a string or a function's own param block, as this script names it.
                $quoted = "param([switch] `$SelfTest)`n`$x = '[switch] `$NoGame'`nfunction f { param([switch] `$NoGame) }"
                $unlisted.Count -eq 1 -and $noGame.Count -eq 1 -and $noGame[0] -match 'NoGame' -and
                -not (Get-ListProblem -Name 'a.ps1' -Text $quoted @lists) -and
                -not (Get-ListProblem -Name 'n.ps1' -Text $both @lists) -and -not (Get-ListProblem -Name 'a.ps1' -Text $both.Replace(', [switch] $NoGame', '') @lists) }
            "one script's problems are its list and width problems; one run's is its exit, then no case" = {
                $script = Join-Path $outside 'bad.ps1'
                Set-Content -LiteralPath $script -Value 'param([switch] $SelfTest, [switch] $NoGame)', "# $('word ' * 20)x"
                $bad = @(Get-ScriptProblem -Path $script -Limit 100)
                Set-Content -LiteralPath $script -Value 'param([switch] $SelfTest)', '# short'
                $good = @(Get-ScriptProblem -Path $script -Limit 100 -SelfTests 'bad.ps1')
                $bad.Count -eq 3 -and $bad[2] -eq 'bad.ps1 has comment lines over 100 characters, line 2' -and -not $good -and
                (Get-RunProblem 'x.ps1 -SelfTest' 0 'OK - self-test passed: all 0 cases.') -eq 'x.ps1 -SelfTest ran no case' -and
                (Get-RunProblem 'x.ps1 -SelfTest' 1 'OK - self-test passed: all 3 cases.') -eq 'x.ps1 -SelfTest exited 1' -and
                (Get-RunProblem 'x.ps1 -SelfTest' 1 'ParserError: no case ran') -eq 'x.ps1 -SelfTest exited 1' -and
                -not (Get-RunProblem 'x.ps1 -SelfTest' 0 'OK - self-test passed: all 3 cases.') }
            'a run with no summary line, or whose last one says FAILED with exit 0, is not a pass (#297)' = {
                (Get-RunProblem 'x.ps1 -SelfTest' 0 "self-test: a case -- ok`nx: 3 checks, 0 failures.") -eq
                    'x.ps1 -SelfTest printed no OK - self-test or FAILED - self-test line' -and
                (Get-RunProblem 'x.ps1 -SelfTest' 0 "OK - self-test passed: all 3 cases.`nFAILED - self-test: 1 of 3 case(s) did not hold.") -eq
                    'x.ps1 -SelfTest said FAILED - self-test and exited 0' -and
                # The last line rules: a FAILED line before the run's own OK is not the run's.
                # A line that quotes one past its start is not one.
                -not (Get-RunProblem 'x.ps1 -SelfTest' 0 ("    FAILED - self-test: a child's.`nFAILED - self-test: 1 of 1`n" +
                    "OK - self-test passed: all 3 cases.`nthe child said FAILED - self-test: 1 of 1")) }
            "a folder's scripts and self-tests are each judged, against the lists the run is given" = {
                $folder = Join-Path $outside 'scripts'; New-Item -ItemType Directory -Path $folder | Out-Null
                $say = { param($name, [string[]] $text) Set-Content -LiteralPath (Join-Path $folder $name) -Value $text }
                $pass = "'OK - self-test passed: all 1 cases.'"
                & $say 'bad.ps1' 'param([switch] $SelfTest, [switch] $NoGame)', "# $('word ' * 20)x", "'OK - self-test passed: all 0 cases.'"
                & $say 'broken.ps1' 'if ('
                & $say 'crash.ps1' 'param([switch] $SelfTest)', 'exit 3'
                # Passes only when run without -NoGame, so its no-game run is told from no run.
                & $say 'game.ps1' 'param([switch] $SelfTest, [switch] $NoGame)', 'if ($NoGame) { exit 4 }', $pass
                & $say 'good.ps1' 'param([switch] $SelfTest)', $pass
                $lists = @{ SelfTests = 'bad.ps1', 'crash.ps1', 'good.ps1'; NoGameCases = @('game.ps1') }
                # Their lines go to the host; only what failed is kept.
                $scripts = @(Test-ScriptFolder -Folder $folder -Limit 100 -NeedsGame 'game.ps1' @lists 6>$null)
                $runs = @(Invoke-SelfTestRun -Folder $folder @lists 6>$null)
                ($scripts -join '|') -eq ('bad.ps1 declares -NoGame and is not in $NO_GAME_CASES, so its no-game cases are not run|' +
                    'bad.ps1 has comment lines over 100 characters, line 2|broken.ps1 does not parse') -and
                ($runs -join '|') -eq 'bad.ps1 -SelfTest ran no case|crash.ps1 -SelfTest exited 3|game.ps1 -SelfTest -NoGame exited 4' }
            # PARALLEL (#296): the slow run is first and finishes last, so a line printed as each
            # run finishes is out of list order; and two runs that each sleep finish in less than
            # the sum of their own times.
            'the self-tests run at once, and are printed and returned in list order, a failure with its output' = {
                $folder = Join-Path $outside 'parallel'; New-Item -ItemType Directory -Path $folder | Out-Null
                $say = { param($name, [string[]] $text) Set-Content -LiteralPath (Join-Path $folder $name) -Value $text }
                $pass = "'OK - self-test passed: all 1 cases.'"
                & $say 'slow.ps1' 'param([switch] $SelfTest)', 'Start-Sleep -Seconds 3', $pass
                & $say 'fail.ps1' 'param([switch] $SelfTest)', "'boom from fail'", 'exit 1'
                & $say 'quick.ps1' 'param([switch] $SelfTest)', $pass
                $out = @(Invoke-SelfTestRun -Folder $folder -SelfTests 'slow.ps1', 'fail.ps1', 'quick.ps1' 6>&1)
                $lines = @($out | Where-Object { $_ -is [Management.Automation.InformationRecord] } | ForEach-Object { "$_" })
                $returned = @($out | Where-Object { $_ -is [string] })
                $order = @($lines | Where-Object { $_ -match '^check: ' } | ForEach-Object { ($_ -split ' ')[1] })
                $boom = [array]::IndexOf($lines, '    boom from fail')
                ($order -join ' ') -eq 'slow.ps1 fail.ps1 quick.ps1' -and $boom -gt 0 -and
                $lines[$boom - 1] -match '^check: fail\.ps1 -SelfTest -- FAILED' -and ($returned -join '|') -eq 'fail.ps1 -SelfTest exited 1' }
            'a run of only -NoGame cases runs those alone, and a run of none runs nothing' = {
                $folder = Join-Path $outside 'lists'; New-Item -ItemType Directory -Path $folder | Out-Null
                Set-Content -LiteralPath (Join-Path $folder 'n.ps1') -Value 'param([switch] $SelfTest, [switch] $NoGame)',
                    "if (-not `$NoGame) { exit 5 }", "'OK - self-test passed: all 1 cases.'"
                $only = @(Invoke-SelfTestRun -Folder $folder -NoGameCases 'n.ps1' 6>&1 | ForEach-Object { "$_" })
                $none = @(Invoke-SelfTestRun -Folder $folder 6>&1)
                ($only -join '|') -match "^check: n\.ps1 -SelfTest -NoGame -- ok \([\d.]+s, (\d+ process\(es\)|processes not counted off Windows|$REFUSED_JOB)\)$" -and $none.Count -eq 0 }
            'each self-test''s line names how many processes it started, its own pwsh among them, on Windows, and says the count was not read elsewhere (#538)' = {
                $folder = Join-Path $outside 'counted'; New-Item -ItemType Directory -Path $folder | Out-Null
                Set-Content -LiteralPath (Join-Path $folder 'none.ps1') -Value 'param([switch] $SelfTest)', "'OK - self-test passed: all 1 cases.'"
                Set-Content -LiteralPath (Join-Path $folder 'two.ps1') -Value 'param([switch] $SelfTest)', 'git --version | Out-Null', 'git --version | Out-Null',
                    "'OK - self-test passed: all 1 cases.'"
                $lines = @(Invoke-SelfTestRun -Folder $folder -SelfTests 'none.ps1', 'two.ps1' 6>&1 | ForEach-Object { "$_" })
                $lines | ForEach-Object { Write-Host "    $_" }
                # Each script by its own line, one a script, whatever it says: ok, and a count in
                # its bounds, or Windows' refusal of its job, each job its own.
                $holds = {
                    param([string[]] $Said, [string] $Name, [int] $Low, [int] $High)
                    $at = "^check: $([regex]::Escape($Name)) -SelfTest -- "
                    $l = @($Said | Where-Object { $_ -match $at })
                    if ($l.Count -ne 1 -or $l[0] -notmatch "${at}ok \([\d.]+s, (\d+ process\(es\)|$REFUSED_JOB)\)$") { return $false }
                    if ($l[0] -match $REFUSED_JOB) { return $true }
                    $n = [int] ($l[0] -replace '^.*, (\d+) process\(es\)\)$', '$1')
                    $n -ge $Low -and $n -le $High
                }
                # Its own pwsh alone, then that and two git runs, each of which may start one more.
                $judge = { param([string[]] $Said) (& $holds $Said 'none.ps1' 1 1) -and (& $holds $Said 'two.ps1' 3 5) }
                $refused = 'processes not counted: Windows made no job or would not put the step in it (error 5)'
                $mixed = "check: none.ps1 -SelfTest -- ok (1.0s, 1 process(es))", "check: two.ps1 -SelfTest -- ok (1.0s, $refused)"
                $twice = "check: none.ps1 -SelfTest -- ok (1.0s, $refused)", "check: none.ps1 -SelfTest -- ok (1.0s, $refused)"
                $torn = $mixed + "check: two.ps1 -SelfTest -- FAILED (1.0s, 3 process(es))"
                $garbled = "check: none.ps1 -SelfTest -- ok (1.0s, 1 process(es))", "check: two.ps1 -SelfTest -- FAILED -- ok (1.0s, 3 process(es))"
                # The made-up lines are judged on every machine; the run's own off Windows say why
                # they hold no count.
                $made = (& $judge $mixed) -and -not (& $judge $twice) -and -not (& $judge $torn) -and -not (& $judge $garbled)
                if (-not $IsWindows) { return $made -and @($lines | Where-Object { $_ -match '-- ok \([\d.]+s, processes not counted off Windows\)$' }).Count -eq 2 }
                if ($lines -match $REFUSED_JOB) { Write-Host '    Windows refused a job here: its script has no count to hold.' }
                $made -and (& $judge $lines) }
            'the counted cases take as not counted the line Windows'' refusal of the job writes, access denied, error 5, of each kind, and not a counted line, the off-Windows one, or another error, as a fault of this script''s own gives (review of #546)' = {
                $line = { param($Run) "check: x.ps1 -SelfTest -- ok $(Format-Took -Seconds 1 -Run $Run)" }
                $taken = { param($Run) (& $line $Run) -match "^check: x\.ps1 -SelfTest -- ok \([\d.]+s, $REFUSED_JOB\)$" }
                (& $taken @{ Processes = -1; NotCounted = ': Windows made no job or would not put the step in it (error 5)' }) -and
                    (& $taken @{ Processes = -1; NotCounted = ': Windows would not read the job (error 5)' }) -and
                    -not (& $taken @{ Processes = -1; NotCounted = ': Windows made no job or would not put the step in it (error 6)' }) -and
                    -not (& $taken @{ Processes = -1; NotCounted = ': Windows would not read the job (error 87)' }) -and
                    -not (& $taken @{ Processes = -1; NotCounted = ': Windows would not read the job (error 50)' }) -and
                    -not (& $taken @{ Processes = 3; NotCounted = '' }) -and
                    -not (& $taken @{ Processes = -1; NotCounted = ': Windows would not read the job (error 0)' }) -and
                    -not (& $taken @{ Processes = -1; NotCounted = ' off Windows' }) }
            'two runs that each sleep finish in less time than their own times summed' = {
                $folder = Join-Path $outside 'overlap'; New-Item -ItemType Directory -Path $folder | Out-Null
                foreach ($name in 'a.ps1', 'b.ps1') {
                    Set-Content -LiteralPath (Join-Path $folder $name) -Value 'param([switch] $SelfTest)', 'Start-Sleep -Seconds 2',
                        "'OK - self-test passed: all 1 cases.'"
                }
                $wall = [Diagnostics.Stopwatch]::StartNew()
                $lines = @(Invoke-SelfTestRun -Folder $folder -SelfTests 'a.ps1', 'b.ps1' 6>&1 | ForEach-Object { "$_" })
                $wall.Stop()
                $own = ($lines | Where-Object { $_ -match '^check: .* -- ok \(([\d.]+)s, ' } | ForEach-Object {
                    [double] ($_ -replace '^.*\(([\d.]+)s, .*$', '$1') } | Measure-Object -Sum)
                $own.Count -eq 2 -and $wall.Elapsed.TotalSeconds -lt $own.Sum }
            'a script parameter README never names as -Name is named; one it names, and a function''s, are not; no README fails' = {
                $folder = Join-Path $outside 'readme'; New-Item -ItemType Directory -Path $folder | Out-Null
                Set-Content -LiteralPath (Join-Path $folder 'p.ps1') -Value 'param([string] $Named, [switch] $Unnamed, [int] $NamedLonger)', 'function f { param($Inner) }'
                $readme = Join-Path $outside 'README.md'
                Set-Content -LiteralPath $readme -Value 'Pass -Named, and -NamedLong is another word. Unnamed alone is no flag; -inner is not -Inner.'
                $got = @(Get-ReadmeProblem -Folder $folder -Readme $readme)
                $none = @(Get-ReadmeProblem -Folder $folder -Readme (Join-Path $outside 'no-README.md'))
                ($got -join '|') -eq 'p.ps1 -Unnamed is not named in README.md|p.ps1 -NamedLonger is not named in README.md' -and
                    $none.Count -eq 1 -and $none[0] -match 'no-README\.md is not there' }
            'line-cite-check.ps1 runs over the tree with CI''s floors, on every run, and a tool step that fails, or prints no OK line, fails the run (#404)' = {
                $cite = @($TOOL_STEPS | Where-Object { $_.Script -eq 'line-cite-check.ps1' })
                $full = Get-RunPlan -Steps $TOOL_STEPS; $skip = Get-RunPlan -Steps $TOOL_STEPS -TokensOnly
                $folder = Join-Path $outside 'tools'; New-Item -ItemType Directory -Path $folder | Out-Null
                Set-Content -LiteralPath (Join-Path $folder 'good-x.ps1') -Value "'OK - good-x: fine.'"
                Set-Content -LiteralPath (Join-Path $folder 'bad-x.ps1') -Value "'OK - bad-x: it says so.'", 'exit 1'
                Set-Content -LiteralPath (Join-Path $folder 'mute-x.ps1') -Value "'nothing to say'"
                $got = foreach ($s in 'good-x.ps1', 'bad-x.ps1', 'mute-x.ps1') { Invoke-ToolStep -Root $repo -Folder $folder -Step @{ Script = $s; Args = @(); Failure = "$s failed" } 6>$null }
                $cite.Count -eq 1 -and ($cite[0].Args -join ' ') -ceq '-MinCitations 50 -MinContinuations 4' -and
                    @($full.Steps | Where-Object { $_.Script -eq 'line-cite-check.ps1' }).Count -eq 1 -and @($skip.Steps | Where-Object { $_.Script -eq 'line-cite-check.ps1' }).Count -eq 1 -and
                    ($got -join '|') -ceq 'bad-x.ps1 failed|mute-x.ps1 failed' }
            'a tool step''s line names how many processes it started on Windows, and says the count was not read elsewhere (#538)' = {
                $folder = Join-Path $outside 'tool-count'; New-Item -ItemType Directory -Path $folder | Out-Null
                Set-Content -LiteralPath (Join-Path $folder 'two-x.ps1') -Value 'git --version | Out-Null', 'git --version | Out-Null', "'OK - two-x: fine.'"
                $clock = [Diagnostics.Stopwatch]::StartNew()
                $line = "$(Invoke-ToolStep -Root $repo -Folder $folder -Step @{ Script = 'two-x.ps1'; Args = @(); Failure = 'two-x failed' } -Took $took 6>&1)"
                Write-Host "    $line"
                if (-not $IsWindows) { return $line -match '^check: two-x\.ps1 +-- ok \([\d.]+s, processes not counted off Windows\)$' }
                if ($line -match "^check: two-x\.ps1 +-- ok \([\d.]+s, $REFUSED_JOB\)$") { Write-Host '    Windows refused the job: no count to hold.'; return $true }
                $line -match '^check: two-x\.ps1 +-- ok \([\d.]+s, (\d+) process\(es\)\)$' -and [int] $Matches[1] -ge 3 -and [int] $Matches[1] -le 5 }
            'a tool step that fails prints what it said as `2>&1 | Out-String` read it: its error as plain text, no colour escape, each line ending as Out-String ended it, whichever of output and error arrives first (#538)' = {
                $folder = Join-Path $outside 'tool-said'; New-Item -ItemType Directory -Path $folder | Out-Null
                Set-Content -LiteralPath (Join-Path $folder 'err-x.ps1') -Value "'one'", "Write-Error 'boom'", 'exit 1'
                $lines = @(Invoke-ToolStep -Root $repo -Folder $folder -Step @{ Script = 'err-x.ps1'; Args = @(); Failure = 'err-x failed' } 6>&1 | ForEach-Object { "$_" })
                $lines | ForEach-Object { Write-Host "    $($_ -replace "`e", '<ESC>' -replace "`r", '<CR>')" }
                $end = if ([Environment]::NewLine -ceq "`r`n") { "`r" } else { '' }
                # The two lines said, between the step's line and its failure, in either order: the
                # first ends as Out-String ended a line, the last has its end trimmed, as
                # Invoke-ToolStep trims the text.
                $said = @($lines | Select-Object -Skip 1 | Select-Object -SkipLast 1)
                $plain = @($said | ForEach-Object { $_ -replace "`r$", '' })
                $said.Count -eq 2 -and $plain -ccontains '    one' -and $plain -ccontains '    Write-Error: boom' -and
                    $said[0] -ceq "$($plain[0])$end" -and $said[1] -ceq $plain[1] -and -not ($lines -match "`e") -and $lines[-1] -ceq 'err-x failed' }
            'the glossary step runs glossary-check.ps1 over origin/main...HEAD with glossary-left.txt, fails a branch adding an unmarked avoided word, naming the check, passes a word the file leaves, and is in every plan, where tokens alone or the index alone changed, and alone in a skipped run''s (#443)' = {
                $glossaryStep = @($TOOL_STEPS | Where-Object { $_.Script -eq 'glossary-check.ps1' })
                $g = Join-Path $temp 'glossary-repo'; New-Item -ItemType Directory -Path $g | Out-Null
                $git = { git -C $g -c user.name=selftest -c user.email=selftest@example.invalid -c core.autocrlf=false -c commit.gpgsign=false @args | Out-Null; if ($LASTEXITCODE) { throw "git $args failed" } }
                & $git init --quiet
                Set-Content -LiteralPath (Join-Path $g 'GLOSSARY.md') -Value '**Measured**:', 'Run and written down.', '_Avoid_: verified, copy'
                Copy-Item -LiteralPath (Join-Path $root 'glossary-left.txt') -Destination $g
                Set-Content -LiteralPath (Join-Path $g 'a.md') -Value 'fine'
                & $git add -A; & $git commit --quiet -m base; & $git update-ref refs/remotes/origin/main HEAD
                Add-Content -LiteralPath (Join-Path $g 'a.md') -Value 'A copy of it.'
                & $git add -A; & $git commit --quiet -m left
                $passes = @(Invoke-ToolStep -Root $g -Folder $PSScriptRoot -Step $glossaryStep[0] 6>$null)
                Add-Content -LiteralPath (Join-Path $g 'a.md') -Value 'It was verified.'
                & $git add -A; & $git commit --quiet -m avoided
                $fails = @(Invoke-ToolStep -Root $g -Folder $PSScriptRoot -Step $glossaryStep[0] 6>$null)
                $inPlan = { param($plan) @($plan.Steps | Where-Object { $_.Script -eq 'glossary-check.ps1' }).Count -eq 1 }
                $glossaryStep.Count -eq 1 -and $passes.Count -eq 0 -and ($fails -join '|') -ceq $glossaryStep[0].Failure -and $fails[0] -match '^glossary-check\.ps1 ' -and
                    (& $inPlan (Get-RunPlan -Steps $TOOL_STEPS)) -and (& $inPlan (Get-RunPlan -Steps $TOOL_STEPS -TokensOnly)) -and (& $inPlan (Get-RunPlan -Steps $TOOL_STEPS -IndexOnly)) -and
                    (@((Get-RunPlan -Steps $TOOL_STEPS -CommitsOnly).Steps | ForEach-Object { $_.Script }) -join '|') -ceq 'glossary-check.ps1' }
            'a tree whose only change since the pass is whitespace between tokens in a .ps1 names the file, and its plan runs no self-test and no step that reads the parsed scripts (#405)' = {
                $script = "param([switch] `$SelfTest)`n# A comment.`nif (`$SelfTest) { `$a = 1 }`n"
                $spaced = "param( [switch]  `$SelfTest )`n# A comment.`nif (`$SelfTest)   {  `$a = 1 }`n"
                $got = & $tokenRun @{ 's.ps1' = $script; 't.ps1' = $script } @{ 's.ps1' = $spaced } -Stage 't.ps1'
                $plan = Get-RunPlan -Steps $TOOL_STEPS -TokensOnly
                ($got -join '|') -ceq 's.ps1|t.ps1' -and $plan.Scripts -and -not $plan.SelfTests -and -not $plan.Readme -and
                    -not @($plan.Steps | Where-Object { $_.Parsed }) -and @($plan.Steps).Count -eq @($TOOL_STEPS | Where-Object { -not $_.Parsed }).Count }
            'a .ps1 whose token-only change is staged, and then put back in the working tree, is named from the index alone; the trees built for it, and for one staged as git add leaves it, are those Get-CheckedTree gives (#413)' = {
                $script = "param([switch] `$SelfTest)`n# A comment.`nif (`$SelfTest) { `$a = 1 }`n"
                $alone = @(& $tokenRun @{ 'u.ps1' = $script } @{ 'u.ps1' = $script } -Stage 'u.ps1')
                $built = & $tokenRun @{ 't.ps1' = $script; 'u.ps1' = $script } @{ 'u.ps1' = $script } -Stage 't.ps1', 'u.ps1' -Trees
                # The same two files on disk and in the index: both spaced anew and staged, and
                # u.ps1 then written back as it was.
                $wide = $script.Replace('{ ', '{    ')
                foreach ($n in 't.ps1', 'u.ps1') { [IO.File]::WriteAllText((Join-Path $repo $n), $wide) }
                git -C $repo add -- t.ps1 u.ps1
                [IO.File]::WriteAllText((Join-Path $repo 'u.ps1'), $script)
                # Forced: the fixture has no HEAD, and u.ps1's staged text is neither on disk nor
                # in HEAD, which git rm --cached refuses without -f, leaving both staged.
                try { $real = Get-CheckedTree -Root $repo }
                finally {
                    git -C $repo rm --cached --quiet -f -- t.ps1 u.ps1
                    Remove-Item -LiteralPath (Join-Path $repo 't.ps1'), (Join-Path $repo 'u.ps1')
                }
                # The index is back to the files every tree is built on, for the cases after: a
                # removal that failed leaves t.ps1 and u.ps1 in it.
                $left = @(git -C $repo ls-files -s | ForEach-Object { $_ -replace '^(\d+) ([0-9a-f]+) \d\t', "`$1 blob `$2`t" })
                ($alone -join '|') -ceq 'u.ps1' -and $real -and $real -ceq $built -and ($left -join "`n") -ceq ($baseEntries -join "`n") }
            'where git fails, the fixture''s git call throws naming the command: mktree given a blob git does not hold, without --missing (#414)' = {
                $refused = try { & $mktree "100644 blob $('3' * 40)`ts.ps1" | Out-Null; '' } catch { $_.Exception.Message }
                Write-Host "    $refused"
                $refused -clike 'git mktree failed: ?*' }
            'a changed token, comment or line count, a space that changes what the tokens parse to, an added .ps1 or any other changed file runs the whole check (#405)' = {
                $script = "param([switch] `$SelfTest)`n# A comment.`nif (`$SelfTest) { `$a = 1 }`n"
                $spaced = $script.Replace('{ $a', '{   $a')
                $runs = @(
                    (& $tokenRun @{ 's.ps1' = $script } @{ 's.ps1' = $script.Replace('$a = 1', '$a = 2') })
                    (& $tokenRun @{ 's.ps1' = $script } @{ 's.ps1' = $script.Replace('# A comment.', '#  A comment.') })
                    (& $tokenRun @{ 's.ps1' = $script } @{ 's.ps1' = $script.Replace("`n# A", "`n`n# A") })
                    (& $tokenRun @{ 's.ps1' = $script } @{ 's.ps1' = $spaced; 'n.ps1' = $script })
                    (& $tokenRun @{ 's.ps1' = $script } @{ 's.ps1' = $spaced; 'e.ps1' = '' })
                    # The same tokens, a method call made a property read and a second argument.
                    (& $tokenRun @{ 'c.ps1' = "Write-Output `$s.Substring(1)`n" } @{ 'c.ps1' = "Write-Output `$s.Substring (1)`n" })
                    # A Markdown file whose words are only spaced anew would be the same in tokens.
                    (& $tokenRun @{ 's.ps1' = $script; 'n.md' = 'one two' } @{ 's.ps1' = $spaced; 'n.md' = 'one  two' }))
                # A mode changed in the index, both blobs readable and the same in tokens.
                $p = Join-Path $outside 'm.ps1'; [IO.File]::WriteAllText($p, $script); $blob = git -C $repo hash-object -w -- $p
                $from = & $mktree (@($baseEntries) + "100644 blob $blob`tm.ps1")
                $modeTree = & $mktree (@($baseEntries) + "100755 blob $blob`tm.ps1")
                $mode = @(Get-TokenOnlyChange -Root $repo -From "$from $from" -To "$from $modeTree")
                # Two trees whose s.ps1 is a blob git does not hold, as after a prune: neither
                # side can be read, so none is the same in tokens.
                $gone = foreach ($id in ('1' * 40), ('2' * 40)) { & $mktree "100644 blob $id`ts.ps1" '--missing' }
                $pruned = @(Get-TokenOnlyChange -Root $repo -From "$($gone[0]) $($gone[0])" -To "$($gone[1]) $($gone[1])")
                $full = Get-RunPlan -Steps $TOOL_STEPS
                $alone = @(& $tokenRun @{ 's.ps1' = $script } @{ 's.ps1' = $spaced })
                -not @($runs | Where-Object { $_ }) -and -not $mode -and $modeTree -ne $from -and -not $pruned -and $gone.Count -eq 2 -and $gone[0] -ne $gone[1] -and ($alone -join '|') -ceq 's.ps1' -and $full.SelfTests -and $full.Readme -and $full.Scripts -and
                    @($full.Steps).Count -eq $TOOL_STEPS.Count }
            'a comment line pushed over the width by added indentation is a skip by tokens, and the width check, which still runs, fails it (#405)' = {
                $comment = "# $('word ' * 19)xx"
                $flat = "if (`$a) {`n$comment`n}`n"; $deep = "if (`$a) {`n    $comment`n}`n"
                $got = & $tokenRun @{ 'w.ps1' = $flat } @{ 'w.ps1' = $deep }
                $path = Join-Path $outside 'w.ps1'; [IO.File]::WriteAllText($path, $deep)
                $width = @(Get-ScriptProblem -Path $path -Limit 100)
                ($got -join '|') -ceq 'w.ps1' -and (Get-RunPlan -Steps $TOOL_STEPS -TokensOnly).Scripts -and
                    ($width -join '|') -ceq 'w.ps1 has comment lines over 100 characters, line 2' }
            'a run follows its start: the tree that passed runs nothing; one changed only in whitespace between tokens names its files, runs the parse and width check and the steps that read no parsed script, adds what each returns to the failures, and passes saying no self-test ran; with no record every part runs, started as the run starts it, with every self-test and -NoGame case (#404, #405)' = {
                $script = "param([switch] `$SelfTest)`n# A comment.`nif (`$SelfTest) { `$a = 1 }`n"
                [IO.File]::WriteAllText((Join-Path $repo 'r.ps1'), $script); git -C $repo add r.ps1
                try {
                    $from = Get-CheckedTree -Root $repo
                    $record = @{ Tree = $from; Working = $from.Split(' ')[0]; Index = $from.Split(' ')[1]; At = '2026-11-10T00:00:00Z' }
                    $same = Get-RunStart -Root $repo -Passed $record -Tree $from -Steps $TOOL_STEPS
                    [IO.File]::WriteAllText((Join-Path $repo 'r.ps1'), $script.Replace('{ $a', '{   $a'))
                    $now = Get-CheckedTree -Root $repo
                    $spaced = Get-RunStart -Root $repo -Passed $record -Tree $now -Steps $TOOL_STEPS
                    $none = Get-RunStart -Root $repo -Passed $null -Tree $now -Steps $TOOL_STEPS
                }
                finally { git -C $repo rm --cached --quiet -- r.ps1; Remove-Item -LiteralPath (Join-Path $repo 'r.ps1') }
                # Each block returns its own name as its failure, so the failures are the parts run.
                $do = @{ Scripts = { 'scripts' }; Step = { param($s) $s.Script }; Readme = { 'readme' }; SelfTests = { 'self-tests' }; Pages = { 'pages' }; Markdown = { 'markdown' } }
                $ran = foreach ($s in $spaced, $none) {
                    $failed = [System.Collections.Generic.List[string]]::new()
                    Invoke-RunPlan -Plan $s.Plan -Do $do -Failed $failed
                    $failed -join '|'
                }
                $same.Skip -ceq "OK - check skipped: this tree (working $($record.Working), index $($record.Index)) passed it at 2026-11-10T00:00:00Z. Only what reads the commits, which a record of a tree cannot vouch for, is run: glossary-check.ps1." -and
                    -not $spaced.Skip -and ($spaced.Files -join '|') -ceq 'r.ps1' -and $spaced.Notice -like '*only whitespace between tokens changed, in r.ps1.*' -and
                    $spaced.Pass -like 'OK - check passed, with no self-test run:*' -and $ran[0] -ceq 'scripts|line-cite-check.ps1|glossary-check.ps1|pages|markdown' -and
                    -not $none.Skip -and -not $none.Files -and -not $none.Notice -and $none.Pass -like 'OK - check passed. Not run, because each needs the game:*' -and
                    ($none.Plan.SelfTests -join '|') -ceq ($SELF_TESTS -join '|') -and ($none.Plan.NoGameCases -join '|') -ceq ($NO_GAME_CASES -join '|') -and
                    $ran[1] -ceq ((@('scripts') + @($TOOL_STEPS | ForEach-Object { $_.Script }) + @('readme', 'self-tests', 'pages', 'markdown')) -join '|') }
            'a tree whose working tree is the one that passed, and whose index is not, runs only what reads the index and names the three trees; one whose working tree changed does not (#426)' = {
                [IO.File]::WriteAllText((Join-Path $repo 'n.md'), "one`n")
                try {
                    # Passed with n.md on disk and not staged; then staged, as a commit stages it.
                    $from = Get-CheckedTree -Root $repo
                    $record = @{ Tree = $from; Working = $from.Split(' ')[0]; Index = $from.Split(' ')[1]; At = '2026-11-12T00:00:00Z' }
                    git -C $repo add n.md 2>$null
                    $staged = Get-CheckedTree -Root $repo
                    $index = Get-RunStart -Root $repo -Passed $record -Tree $staged -Steps $TOOL_STEPS
                    [IO.File]::WriteAllText((Join-Path $repo 'n.md'), "two`n")
                    $edited = Get-RunStart -Root $repo -Passed $record -Tree (Get-CheckedTree -Root $repo) -Steps $TOOL_STEPS
                }
                finally { git -C $repo rm --cached --quiet -f -- n.md 2>$null; Remove-Item -LiteralPath (Join-Path $repo 'n.md') }
                $do = @{ Scripts = { 'scripts' }; Step = { param($s) $s.Script }; Readme = { 'readme' }; SelfTests = { param($names, $noGame) "self-tests $($names -join ',')" }
                         Pages = { 'pages' }; Markdown = { 'markdown' } }
                $failed = [System.Collections.Generic.List[string]]::new()
                Invoke-RunPlan -Plan $index.Plan -Do $do -Failed $failed
                $was = $from.Split(' '); $is = $staged.Split(' ')
                $was[0] -ceq $is[0] -and $was[1] -cne $is[1] -and $index.Index -and -not $index.Skip -and
                    $index.Notice -clike "check: the working tree (working $($is[0])) is the one that passed at 2026-11-12T00:00:00Z, and only the index changed, from $($was[1]) to $($is[1]). *" -and
                    $index.Pass -clike 'OK - check passed, running only what reads the index:*' -and
                    ($failed -join '|') -ceq 'line-cite-check.ps1|glossary-check.ps1|self-tests refuse-hanging-bash.ps1|markdown' -and -not $edited.Index -and $edited.Plan.Scripts }
            'a change of scripts and Markdown alone runs the self-tests of each changed script alone, and names as left to CI each whose code names a changed file, in turn, with what would have chosen it (#539, #538), and those not run, or none; a comment naming one is no dependency; a page no script names runs none, and says so; another file runs them all (#427)' = {
                $dir = Join-Path $repo 'scripts'; New-Item -ItemType Directory -Path $dir | Out-Null
                $put = { param($name, $text) [IO.File]::WriteAllText((Join-Path $dir $name), $text) }
                & $put 'lib.ps1' "function f { 1 }`n"
                & $put 'user.ps1' ". `"`$PSScriptRoot/lib.ps1`"`n`$page = 'guide.md'`n"
                & $put 'outer.ps1' ". `"`$PSScriptRoot/user.ps1`"`n"
                & $put 'mention.ps1' "# lib.ps1 and guide.md are named only here.`n`$x = 1`n"
                & $put 'check.ps1' "`$x = 1`n"
                [IO.File]::WriteAllText((Join-Path $repo 'guide.md'), "one`n")
                [IO.File]::WriteAllText((Join-Path $repo 'lone.md'), "one`n")
                # Its warnings of line ends git would change say nothing of the case.
                git -C $repo add scripts guide.md lone.md 2>$null
                $lists = @{ SelfTests = @('lib.ps1', 'mention.ps1', 'outer.ps1', 'user.ps1'); NoGameCases = @('outer.ps1') }
                try {
                    $from = Get-CheckedTree -Root $repo
                    $record = @{ Tree = $from; Working = $from.Split(' ')[0]; Index = $from.Split(' ')[1]; At = '2026-11-12T00:00:00Z' }
                    # The start of a run on the tree $Change leaves, which $Undo then puts back.
                    $at = {
                        param([scriptblock] $Change, [scriptblock] $Undo)
                        & $Change
                        try { Get-RunStart -Root $repo -Passed $record -Tree (Get-CheckedTree -Root $repo) -Steps $TOOL_STEPS @lists } finally { & $Undo }
                    }
                    $lib = & $at { & $put 'lib.ps1' "function f { 2 }`n" } { & $put 'lib.ps1' "function f { 1 }`n" }
                    $guide = & $at { [IO.File]::WriteAllText((Join-Path $repo 'guide.md'), "two`n") } { [IO.File]::WriteAllText((Join-Path $repo 'guide.md'), "one`n") }
                    $lone = & $at { [IO.File]::WriteAllText((Join-Path $repo 'lone.md'), "two`n") } { [IO.File]::WriteAllText((Join-Path $repo 'lone.md'), "one`n") }
                    $every = & $at { & $put 'lib.ps1' "function f { 2 }`n"; & $put 'mention.ps1' "`$x = 2`n" } {
                        & $put 'lib.ps1' "function f { 1 }`n"; & $put 'mention.ps1' "# lib.ps1 and guide.md are named only here.`n`$x = 1`n" }
                    $other = & $at { & $put 'lib.ps1' "function f { 2 }`n"; & $file 'a.txt' 'two' } { & $put 'lib.ps1' "function f { 1 }`n"; & $file 'a.txt' 'one' }
                    $self = & $at { & $put 'check.ps1' "`$x = 2`n" } { & $put 'check.ps1' "`$x = 1`n" }
                }
                finally {
                    git -C $repo rm --cached --quiet -r -f -- scripts guide.md lone.md
                    Remove-Item -LiteralPath $dir, (Join-Path $repo 'guide.md'), (Join-Path $repo 'lone.md') -Recurse -Force
                }
                $all = 'lib.ps1|mention.ps1|outer.ps1|user.ps1'
                $told = 'The self-tests run are each changed script''s own:'
                $left = 'Left to CI, each naming a changed file, in turn:'
                ($lib.Subset -join '|') -ceq 'lib.ps1' -and ($lib.LeftToCi -join '|') -ceq 'outer.ps1|user.ps1|outer.ps1 -NoGame' -and ($lib.Skipped -join '|') -ceq 'mention.ps1' -and
                    ($lib.Plan.SelfTests -join '|') -ceq 'lib.ps1' -and @($lib.Plan.NoGameCases).Count -eq 0 -and
                    $lib.Plan.Scripts -and $lib.Plan.Readme -and $lib.Plan.Pages -and $lib.Plan.Markdown -and @($lib.Plan.Steps).Count -eq $TOOL_STEPS.Count - 1 -and
                    $lib.Notice -clike "*only scripts and Markdown changed: scripts/lib.ps1. $told lib.ps1 (changed). $left outer.ps1 (names user.ps1), user.ps1 (names lib.ps1), outer.ps1 -NoGame (names user.ps1). Not run, as no changed file reaches it: mention.ps1. *The rest runs." -and
                    $lib.Pass -ceq ('OK - check passed, with 1 of 5 self-tests run, the changed scripts'' own: only scripts and Markdown changed since the tree that passed at 2026-11-12T00:00:00Z, ' +
                        "and CI runs every one. Never run here, because each needs the game: -SelfTest of $($NEEDS_GAME -join ', ').") -and
                    @($guide.Subset).Count -eq 0 -and ($guide.LeftToCi -join '|') -ceq 'outer.ps1|user.ps1|outer.ps1 -NoGame' -and
                    $guide.Notice -clike "*$told none. $left outer.ps1 (names user.ps1), user.ps1 (names guide.md), outer.ps1 -NoGame (names user.ps1). Not run,*" -and
                    $null -ne $lone.Subset -and @($lone.Subset).Count -eq 0 -and @($lone.Plan.SelfTests).Count -eq 0 -and @($lone.Plan.NoGameCases).Count -eq 0 -and
                    $lone.Notice -clike "*only scripts and Markdown changed: lone.md. $told none. $left none. Not run, as no changed file reaches it: lib.ps1, mention.ps1, outer.ps1, user.ps1, outer.ps1 -NoGame. *The rest runs." -and
                    $lone.Pass -clike 'OK - check passed, with 0 of 5 self-tests run,*' -and
                    $every.Notice -clike "*$told lib.ps1 (changed), mention.ps1 (changed). $left outer.ps1 (names user.ps1), user.ps1 (names lib.ps1), outer.ps1 -NoGame (names user.ps1). Not run, as no changed file reaches it: none. *The rest runs." -and
                    $null -eq $other.Subset -and ($other.Plan.SelfTests -join '|') -ceq $all -and $null -ne $self.Subset -and @($self.Plan.SelfTests).Count -eq 0 }
            'a change of check.ps1 takes the tier and runs check.ps1''s own self-test; a change of a script it names leaves check.ps1''s to CI, naming it (#539)' = {
                $dir = Join-Path $repo 'scripts'; New-Item -ItemType Directory -Path $dir | Out-Null
                $put = { param($name, $text) [IO.File]::WriteAllText((Join-Path $dir $name), $text) }
                & $put 'lib.ps1' "function f { 1 }`n"
                & $put 'check.ps1' "`$SELF_TESTS = @('lib.ps1')`n"
                git -C $repo add scripts 2>$null
                $lists = @{ SelfTests = @('check.ps1', 'lib.ps1'); NoGameCases = @() }
                try {
                    $from = Get-CheckedTree -Root $repo
                    $record = @{ Tree = $from; Working = $from.Split(' ')[0]; Index = $from.Split(' ')[1]; At = '2026-12-03T00:00:00Z' }
                    $at = {
                        param([scriptblock] $Change, [scriptblock] $Undo)
                        & $Change
                        try { Get-RunStart -Root $repo -Passed $record -Tree (Get-CheckedTree -Root $repo) -Steps $TOOL_STEPS @lists } finally { & $Undo }
                    }
                    $self = & $at { & $put 'check.ps1' "`$SELF_TESTS = @('lib.ps1')`n`$x = 2`n" } { & $put 'check.ps1' "`$SELF_TESTS = @('lib.ps1')`n" }
                    $lib = & $at { & $put 'lib.ps1' "function f { 2 }`n" } { & $put 'lib.ps1' "function f { 1 }`n" }
                }
                finally { git -C $repo rm --cached --quiet -r -f -- scripts; Remove-Item -LiteralPath $dir -Recurse -Force }
                ($self.Subset -join '|') -ceq 'check.ps1' -and ($self.Plan.SelfTests -join '|') -ceq 'check.ps1' -and @($self.LeftToCi).Count -eq 0 -and
                    $self.Notice -clike '*only scripts and Markdown changed: scripts/check.ps1. *check.ps1 (changed).*' -and
                    ($lib.Subset -join '|') -ceq 'lib.ps1' -and ($lib.Plan.SelfTests -join '|') -ceq 'lib.ps1' -and ($lib.LeftToCi -join '|') -ceq 'check.ps1' -and
                    $lib.Notice -clike '*Left to CI, each naming a changed file, in turn: check.ps1 (names lib.ps1).*' }
            'the four checks that judge a script by its own text read the changed scripts alone where only scripts and Markdown changed, not the folder; strict-list-check.ps1 is not run where none of them sets strict mode, and none is where no changed script remains on disk, as when none changed or one was deleted, each named; a changed name holding a comma gives each the folder, and a change of its own script one, named; the whole check gives each the folder (#550)' = {
                $dir = Join-Path $repo 'scripts'; New-Item -ItemType Directory -Path $dir | Out-Null
                $put = { param($name, $text) [IO.File]::WriteAllText((Join-Path $dir $name), $text) }
                # plain.ps1 runs a command, so only Set-StrictMode by name makes a script strict.
                & $put 'plain.ps1' "Write-Output 1`n"
                & $put 'strict.ps1' "Set-StrictMode -Version Latest`n`$x = 1`n"
                & $put 'gone.ps1' "`$x = 1`n"
                & $put 'a,b.ps1' "Write-Output 1`n"
                & $put 'param-check.ps1' "Write-Output 1`n"
                [IO.File]::WriteAllText((Join-Path $repo 'n.md'), "one`n")
                git -C $repo add scripts n.md 2>$null
                $lists = @{ SelfTests = @('gone.ps1', 'plain.ps1', 'strict.ps1'); NoGameCases = @() }
                try {
                    $from = Get-CheckedTree -Root $repo
                    $record = @{ Tree = $from; Working = $from.Split(' ')[0]; Index = $from.Split(' ')[1]; At = '2026-12-05T00:00:00Z' }
                    $at = {
                        param([scriptblock] $Change, [scriptblock] $Undo)
                        & $Change
                        try { Get-RunStart -Root $repo -Passed $record -Tree (Get-CheckedTree -Root $repo) -Steps $TOOL_STEPS @lists } finally { & $Undo }
                    }
                    $plain = & $at { & $put 'plain.ps1' "Write-Output 2`n" } { & $put 'plain.ps1' "Write-Output 1`n" }
                    $both = & $at { & $put 'plain.ps1' "Write-Output 2`n"; & $put 'strict.ps1' "Set-StrictMode -Version Latest`n`$x = 2`n" } {
                        & $put 'plain.ps1' "Write-Output 1`n"; & $put 'strict.ps1' "Set-StrictMode -Version Latest`n`$x = 1`n" }
                    $page = & $at { [IO.File]::WriteAllText((Join-Path $repo 'n.md'), "two`n") } { [IO.File]::WriteAllText((Join-Path $repo 'n.md'), "one`n") }
                    $gone = & $at { Remove-Item -LiteralPath (Join-Path $dir 'gone.ps1') } { & $put 'gone.ps1' "`$x = 1`n" }
                    $comma = & $at { & $put 'a,b.ps1' "Write-Output 2`n"; & $put 'plain.ps1' "Write-Output 2`n" } {
                        & $put 'a,b.ps1' "Write-Output 1`n"; & $put 'plain.ps1' "Write-Output 1`n" }
                    $own = & $at { & $put 'param-check.ps1' "Write-Output 2`n" } { & $put 'param-check.ps1' "Write-Output 1`n" }
                    $whole = Get-RunStart -Root $repo -Passed $null -Tree (Get-CheckedTree -Root $repo) -Steps $TOOL_STEPS @lists
                }
                finally {
                    git -C $repo rm --cached --quiet -r -f -- scripts n.md
                    Remove-Item -LiteralPath $dir, (Join-Path $repo 'n.md') -Recurse -Force
                }
                # Each step marked Changed that a start's plan runs, with what it is given.
                $given = { param($plan) @($plan.Steps | Where-Object { $_.Changed } | ForEach-Object { "$($_.Script) $($_.Args -join ' ')" }) -join '|' }
                $folder = 'param-check.ps1 scripts|variable-case-check.ps1 scripts|help-check.ps1 scripts|strict-list-check.ps1 scripts'
                $none = 'param-check.ps1 (no changed script remains on disk)|variable-case-check.ps1 (no changed script remains on disk)|help-check.ps1 (no changed script remains on disk)|strict-list-check.ps1 (no changed script remains on disk)'
                (& $given $plain.Plan) -ceq 'param-check.ps1 scripts/plain.ps1|variable-case-check.ps1 scripts/plain.ps1|help-check.ps1 scripts/plain.ps1' -and
                    ($plain.Unlinted -join '|') -ceq 'strict-list-check.ps1 (none of the changed scripts sets strict mode)' -and
                    $plain.Notice -clike '*so a finding in a script not changed waits for CI: param-check.ps1, variable-case-check.ps1, help-check.ps1, over scripts/plain.ps1; read the folder instead: none; not run: strict-list-check.ps1 (none of the changed scripts sets strict mode). The rest runs.' -and
                    (& $given $both.Plan) -ceq ('param-check.ps1|variable-case-check.ps1|help-check.ps1|strict-list-check.ps1' -replace '(?<=ps1)(?=\||$)', ' scripts/plain.ps1,scripts/strict.ps1') -and
                    @($both.Unlinted).Count -eq 0 -and $both.Notice -clike '*over scripts/plain.ps1, scripts/strict.ps1; read the folder instead: none; not run: none. The rest runs.' -and
                    (& $given $comma.Plan) -ceq $folder -and @($comma.Linted).Count -eq 0 -and @($comma.Unlinted).Count -eq 0 -and
                    ($comma.Whole -join '|') -ceq (($folder -replace ' scripts(?=\||$)', '') -replace '(?<=ps1)(?=\||$)', ' (a changed script''s name holds a comma)') -and
                    $comma.Notice -clike '*The checks that judge a script by its own text read the folder: param-check.ps1 (a changed script''s name holds a comma), *; not run: none. The rest runs.' -and
                    $comma.Notice -cnotlike '*waits for CI:*' -and
                    (& $given $own.Plan) -ceq 'param-check.ps1 scripts|variable-case-check.ps1 scripts/param-check.ps1|help-check.ps1 scripts/param-check.ps1' -and
                    ($own.Whole -join '|') -ceq 'param-check.ps1 (its own script changed)' -and
                    $own.Notice -clike '*waits for CI: variable-case-check.ps1, help-check.ps1, over scripts/param-check.ps1; read the folder instead: param-check.ps1 (its own script changed); not run: strict-list-check.ps1 (none of the changed scripts sets strict mode). The rest runs.' -and
                    (& $given $page.Plan) -ceq '' -and ($page.Unlinted -join '|') -ceq $none -and @($page.Plan.Steps).Count -eq @($TOOL_STEPS | Where-Object { -not $_.Changed }).Count -and
                    (& $given $gone.Plan) -ceq '' -and ($gone.Unlinted -join '|') -ceq $none -and $null -ne $gone.Subset -and
                    (& $given $whole.Plan) -ceq $folder -and (& $given (Get-RunPlan -Steps $TOOL_STEPS)) -ceq $folder -and @($whole.Unlinted).Count -eq 0 -and
                    (& $given @{ Steps = $TOOL_STEPS }) -ceq $folder }
            'with no pass record, a run given origin/main compares this tree with it: scripts and Markdown alone take the tier, naming origin/main and its commit; nothing changed runs no self-test; another path, or no origin/main, runs the whole check and says why; given none, as CI, the run is whole and silent (#539)' = {
                $b = Join-Path $temp 'base-repo'; $bs = Join-Path $b 'scripts'; New-Item -ItemType Directory -Path $bs -Force | Out-Null
                $git = { git -C $b -c user.name=selftest -c user.email=selftest@example.invalid -c core.autocrlf=false -c commit.gpgsign=false @args | Out-Null; if ($LASTEXITCODE) { throw "git $args failed" } }
                & $git init --quiet
                [IO.File]::WriteAllText((Join-Path $bs 'lib.ps1'), "function f { 1 }`n")
                [IO.File]::WriteAllText((Join-Path $bs 'user.ps1'), ". `"`$PSScriptRoot/lib.ps1`"`n")
                [IO.File]::WriteAllText((Join-Path $b 'a.txt'), "one`n")
                & $git add -A; & $git commit --quiet -m base; & $git update-ref refs/remotes/origin/main HEAD
                $commit = git -C $b rev-parse HEAD
                $lists = @{ SelfTests = @('lib.ps1', 'user.ps1'); NoGameCases = @() }
                $startAt = { Get-RunStart -Root $b -Passed $null -Tree (Get-CheckedTree -Root $b) -Base (Get-BaseTree -Root $b) -Steps $TOOL_STEPS @lists }
                $same = & $startAt
                [IO.File]::WriteAllText((Join-Path $bs 'lib.ps1'), "function f { 2 }`n")
                $tier = & $startAt
                $silent = Get-RunStart -Root $b -Passed $null -Tree (Get-CheckedTree -Root $b) -Base $null -Steps $TOOL_STEPS @lists
                [IO.File]::WriteAllText((Join-Path $b 'a.txt'), "two`n")
                $other = & $startAt
                & $git update-ref -d refs/remotes/origin/main
                $noBase = & $startAt
                $since = "since origin/main ($commit), as no pass is recorded, only scripts and Markdown changed:"
                $whole = 'lib.ps1|user.ps1'
                $null -ne $same.Subset -and @($same.Plan.SelfTests).Count -eq 0 -and $same.Notice -clike "check: $since none. *" -and
                    ($tier.Subset -join '|') -ceq 'lib.ps1' -and ($tier.Plan.SelfTests -join '|') -ceq 'lib.ps1' -and ($tier.LeftToCi -join '|') -ceq 'user.ps1' -and
                    $tier.Notice -clike "check: $since scripts/lib.ps1. *" -and $tier.Pass -clike "OK - check passed, with 1 of 2 self-tests run, the changed scripts' own: only scripts and Markdown changed since origin/main ($($commit.Substring(0, 7))), *" -and
                    $null -eq $other.Subset -and ($other.Plan.SelfTests -join '|') -ceq $whole -and
                    $other.Notice -ceq "check: no pass is recorded, so this tree was compared with origin/main ($commit), and a path other than a script or Markdown differs from it, so the whole check runs." -and
                    $null -eq $noBase.Subset -and ($noBase.Plan.SelfTests -join '|') -ceq $whole -and
                    $noBase.Notice -ceq 'check: no pass is recorded, and there is no origin/main to compare this tree with, so the whole check runs.' -and
                    $null -eq $silent.Subset -and ($silent.Plan.SelfTests -join '|') -ceq $whole -and -not $silent.Notice }
            'the base: Get-BaseTree gives origin/main''s commit and its tree twice, and nothing where origin/main is no commit; Get-RunBase reads it only with -SkipIfPassed, a tree and no record; a base git cannot diff runs the whole check and says so (#539, PR #549''s review, finding E)' = {
                $b = Join-Path $temp 'base-read'; New-Item -ItemType Directory -Path (Join-Path $b 'scripts') -Force | Out-Null
                $git = { git -C $b -c user.name=selftest -c user.email=selftest@example.invalid -c core.autocrlf=false -c commit.gpgsign=false @args | Out-Null; if ($LASTEXITCODE) { throw "git $args failed" } }
                & $git init --quiet
                [IO.File]::WriteAllText((Join-Path $b 'scripts/lib.ps1'), "function f { 1 }`n")
                & $git add -A; & $git commit --quiet -m base; & $git update-ref refs/remotes/origin/main HEAD
                $commit = git -C $b rev-parse HEAD; $headTree = git -C $b rev-parse 'HEAD^{tree}'
                $base = Get-BaseTree -Root $b
                $tree = Get-CheckedTree -Root $b
                $lists = @{ SelfTests = @('lib.ps1'); NoGameCases = @() }
                $record = @{ Tree = 'x x'; Working = 'x'; Index = 'x'; At = '2026-11-12T00:00:00Z' }
                $plain = Get-RunBase -Root $b -Tree $tree -Passed $null
                $recorded = Get-RunBase -Root $b -SkipIfPassed -Tree $tree -Passed $record
                $treeless = Get-RunBase -Root $b -SkipIfPassed -Tree '' -Passed $null
                $read = Get-RunBase -Root $b -SkipIfPassed -Tree $tree -Passed $null
                # A tree id git does not hold, so diff-tree fails, as after a prune.
                $gone = 'f' * 40
                $undiffed = Get-RunStart -Root $b -Passed $null -Tree $tree -Base @{ Commit = $commit; Tree = "$gone $gone" } -Steps $TOOL_STEPS @lists
                $blob = 'not a commit' | git -C $b hash-object -w --stdin
                & $git update-ref refs/remotes/origin/main $blob
                $notCommit = Get-BaseTree -Root $b
                $base.Commit -ceq $commit -and $base.Tree -ceq "$headTree $headTree" -and
                    $null -eq $plain -and $null -eq $recorded -and $null -eq $treeless -and $read.Commit -ceq $commit -and
                    $notCommit.Commit -ceq '' -and $notCommit.Tree -ceq '' -and
                    $null -eq $undiffed.Subset -and ($undiffed.Plan.SelfTests -join '|') -ceq 'lib.ps1' -and
                    $undiffed.Notice -ceq "check: no pass is recorded, so this tree was compared with origin/main ($commit), and git could not diff the two, so the whole check runs." }
            'a script that names several chosen files is given the first of them the run found, the scripts read in name order, whatever order the folder lists them in: of twelve chosen by lib.ps1 alone, the first by name, which an unordered map picks one time in twelve (#538)' = {
                $dir = Join-Path $repo 'tie'; New-Item -ItemType Directory -Path $dir | Out-Null
                try {
                    [IO.File]::WriteAllText((Join-Path $dir 'lib.ps1'), "function f { 1 }`n")
                    $tied = @(1..12 | ForEach-Object { 'a{0:d2}.ps1' -f $_ })
                    foreach ($t in ($tied | Sort-Object -Descending)) { [IO.File]::WriteAllText((Join-Path $dir $t), ". `"`$PSScriptRoot/lib.ps1`"`n") }
                    [IO.File]::WriteAllText((Join-Path $dir 'z.ps1'), (@($tied | Sort-Object -Descending | ForEach-Object { ". `"`$PSScriptRoot/$_`"" }) -join "`n"))
                    $subset = Get-SelfTestSubset -Folder $dir -Paths @('scripts/lib.ps1')
                }
                finally { Remove-Item -LiteralPath $dir -Recurse -Force }
                ($subset.Names -join '|') -ceq 'lib.ps1' -and @($subset.Dependents).Count -eq 13 -and $subset.Why['z.ps1'] -ceq 'names a01.ps1' -and $subset.Why['a07.ps1'] -ceq 'names lib.ps1' -and $subset.Why['lib.ps1'] -ceq 'changed' }
            'a record whose trees git does not hold, as after a prune, cannot be diffed, and its run is whole, with every self-test, saying nothing of a skip (#427)' = {
                $now = Get-CheckedTree -Root $repo
                $gone = "$('1' * 40) $('1' * 40)"
                $record = @{ Tree = $gone; Working = '1' * 40; Index = '1' * 40; At = '2026-11-12T00:00:00Z' }
                $change = Get-ChangedPath -Root $repo -From $gone -To $now
                $start = Get-RunStart -Root $repo -Passed $record -Tree $now -Steps $TOOL_STEPS
                -not $change.Read -and @($change.Paths).Count -eq 0 -and -not $start.Skip -and -not $start.Index -and -not $start.Files -and
                    $null -eq $start.Subset -and -not $start.Notice -and $start.Pass -clike 'OK - check passed. Not run, because each needs the game:*' -and
                    ($start.Plan.SelfTests -join '|') -ceq ($SELF_TESTS -join '|') -and ($start.Plan.NoGameCases -join '|') -ceq ($NO_GAME_CASES -join '|') }
            'a plan whose only self-tests are -NoGame cases runs them, and a plan of none runs no self-test block (#427)' = {
                $do = @{ SelfTests = { param($names, $noGame) "self-tests [$($names -join ',')] no-game [$($noGame -join ',')]" } }
                $ran = foreach ($lists in @{ SelfTests = @(); NoGameCases = @('n.ps1') }, @{ SelfTests = @(); NoGameCases = @() }) {
                    $failed = [System.Collections.Generic.List[string]]::new()
                    Invoke-RunPlan -Plan (@{ Scripts = $false; Steps = @(); Readme = $false; Pages = $false; Markdown = $false } + $lists) -Do $do -Failed $failed
                    , @($failed)
                }
                ($ran[0] -join '|') -ceq 'self-tests [] no-game [n.ps1]' -and @($ran[1]).Count -eq 0 }
            'the run''s own SelfTests block hands Invoke-SelfTestRun this folder and the plan''s lists, not the whole lists (#432)' = {
                # A stand-in, found before the real one by the block run below this case.
                function Invoke-SelfTestRun { param([string] $Folder, [string[]] $SelfTests, [string[]] $NoGameCases) "$Folder [$($SelfTests -join ',')] [$($NoGameCases -join ',')]" }
                $failed = [System.Collections.Generic.List[string]]::new()
                $plan = @{ Scripts = $false; Steps = @(); Readme = $false; SelfTests = @('check.ps1'); NoGameCases = @('n.ps1'); Pages = $false; Markdown = $false }
                Invoke-RunPlan -Plan $plan -Do @{ SelfTests = $runBlocks.SelfTests } -Failed $failed
                ($failed -join '|') -ceq "$PSScriptRoot [check.ps1] [n.ps1]" }
            'the run''s own Pages block fails a page at its limit, from a folder and a table of the case''s own (#451)' = {
                $said = & $pageRun ([ordered] @{ 'at.md' = 10 }) @{ 'at.md' = [Text.Encoding]::ASCII.GetBytes('x' * 10) }
                ($said -join '|') -ceq 'at.md is 10 bytes and must be under 10' }
            'the run''s own Pages block passes a page one byte under its limit (#451)' = {
                $said = & $pageRun ([ordered] @{ 'under.md' = 10 }) @{ 'under.md' = [Text.Encoding]::ASCII.GetBytes('x' * 9) }
                @($said).Count -eq 0 }
            'the run''s own Pages block fails a page that is not there, and measures the next (#451)' = {
                $said = & $pageRun ([ordered] @{ 'gone.md' = 10; 'at.md' = 1 }) @{ 'at.md' = [Text.Encoding]::ASCII.GetBytes('x') }
                ($said -join '|') -ceq 'gone.md, which has a size limit, was not found|at.md is 1 bytes and must be under 1' }
            'the run''s own Pages block fails an empty table, saying no page was measured (#451)' = {
                $said = & $pageRun ([ordered] @{}) @{ 'at.md' = [Text.Encoding]::ASCII.GetBytes('x') }
                ($said -join '|') -ceq '$PAGE_LIMITS names no page, so no page was measured' }
            'the run''s own Pages block counts a page stored with CRLF as LF, and counts a byte-order mark (#451)' = {
                $crlf = & $pageRun ([ordered] @{ 'crlf.md' = 5 }) @{ 'crlf.md' = [Text.Encoding]::ASCII.GetBytes("a`r`nb`r`n") }
                $bom = & $pageRun ([ordered] @{ 'bom.md' = 5 }) @{ 'bom.md' = [byte[]] (0xEF, 0xBB, 0xBF, 0x61, 0x62) }
                @($crlf).Count -eq 0 -and ($bom -join '|') -ceq 'bom.md is 5 bytes and must be under 5' }
        }
        $failures = 0; $n = 0
        foreach ($name in $cases.Keys) {
            $n++
            $ok = try { & $judgeCase $cases[$name] } catch { Write-Host "    threw: $($_.Exception.Message)"; $false }
            if ($name -ceq $leakCase) { $ok = -not $ok }
            Write-Host ("self-test {0}/{1}: {2} -- {3}" -f $n, $cases.Count, $name, $(if ($ok) { 'ok' } else { 'FAILED' }))
            if (-not $ok) { $failures++ }
        }
    }
    finally {
        $env:GIT_CONFIG_GLOBAL = $callerGlobal
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Host ''
    if ($failures) { Write-Host "FAILED - self-test: $failures of $($cases.Count) case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $($cases.Count) cases."
    exit 0
}

$record = git -C $root rev-parse --path-format=absolute --git-path check-passed 2>$null
$tree = Get-CheckedTree -Root $root
$passed = if ($SkipIfPassed -and $tree) { Read-PassRecord $record }
# With no record, the hook's run compares this tree with origin/main instead (#539).
$base = Get-RunBase -Root $root -SkipIfPassed:$SkipIfPassed -Tree $tree -Passed $passed
$start = Get-RunStart -Root $root -Passed $passed -Tree $tree -Steps $TOOL_STEPS -Base $base
# A skip still runs what reads the commits, which can change while the tree does not (#443).
if ($start.Skip) {
    Write-Host $start.Skip
    Invoke-RunPlan -Plan $start.Plan -Failed $failed -Do $runBlocks
    if ($failed.Count) { Write-Host ''; Write-Host "FAILED - check: $($failed -join '; ')."; exit 1 }
    exit 0
}
if ($start.Notice) { Write-Host $start.Notice }

Invoke-RunPlan -Plan $start.Plan -Failed $failed -Do $runBlocks

Write-Host ''
# A tree that did not stand still while it was read fails the run, with or without a record:
# an edit during the run means no one tree passed (grado-factorio-tools#366).
$end = Complete-Run -Root $root -Record $record -Tree $tree -Failed $failed -Pass $start.Pass
$end.Lines | ForEach-Object { Write-Host $_ }
exit $end.Code
