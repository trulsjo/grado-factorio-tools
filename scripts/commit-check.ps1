<#
.SYNOPSIS
    Checks a commit message against the format docs/commit-convention.md lays down: gitmoji,
    Conventional Commits, a subject of 72 characters or fewer, and a body wrapped at 72.

.DESCRIPTION
    A GATE, and the only one here that reads a commit message. It starts no game and touches no
    prototype, so it belongs with ship-check.ps1 and locale-check.ps1 rather than with the checks
    that build a map -- and like ship-check it exists because the thing it reads is prose that every
    other gate is blind to.

    WHY IT EXISTS. `realistic-fusion-refreshed`, where this was written, had said "Wrap at 72" in
    its CLAUDE.md since that repository started, and nothing was reading it. Measured by this script
    against the last fifty commits on its main, 2026-09-06: 21 of the 50 are rejected, on 183 body
    lines over 72 and 5 subject lines over 72. A rule nothing enforces is a rule that rots, and the
    fix is the enforcement rather than the excuse. The argument that count answered, and an earlier
    count of 201 lines that was wrong, are in docs/measurements.md.

    WHAT IT CHECKS, and every rule here is quoted from docs/commit-convention.md, which is where
    this repository and both consumers declare the convention -- see ADR 0002:

      subject   <emoji> <type>(<scope>): <subject>, with the RENDERED emoji rather than a
                :shortcode:. Imperative mood is not checkable and is not checked.
      pairing   The ten types each have one emoji, and the emoji has to be the type's own. This is
                the rule that catches a real one in history: bf44099 is `docs fix(repo)`.
      case      Lowercase after the colon. Held perfectly in 300 commits, so it is safe to enforce.
      stop      No trailing period.
      length    The whole subject line, 72 characters or fewer.
      breaking  A `!` before the colon and a footer, both or neither. A footer is a body line
                opening `BREAKING CHANGE:` or `BREAKING-CHANGE:`, in upper case, the rule
                breaking-lib.ps1 reads a breaking commit by (grado-factorio-tools#282). A footer
                with no `!` is refused, as the library would list it. Safe to enforce: every
                footer in the three repositories' histories sits on a `!`, 3 of 313 commits here
                at 6b6b7fd, 8 of 446 in grado-factorio-modpack at 9cfcdd3 and 12 of 1143 in
                realistic-fusion-refreshed at c7b46a5 (2026-10-28). Subjects skipped below, as
                `Revert "..."` and `Merge ...`, are not asked, and may carry either alone.
      blank     A blank line between the subject and the body.
      wrap      Every body line, 72 characters or fewer.
      closing   No closing keyword before an issue reference, on any line, the subject and the
                trailers included, by closing-keyword-lib.ps1's reading, the one pr-body-check.ps1
                reports a body's by (grado-factorio-tools#472): every repository here merges by
                rebase, so a `Closes #N` footer reaches main as written and closes that issue,
                whatever the pull request's body chose. A ticket is cited with `Refs #N`. In each
                mode, a message file, -Title and -Range, and in a message whose subject is
                skipped below, as git's `Revert "..."`, which no other rule asks.
      format    No character of Unicode category Cf, on any line, in each mode and in a skipped
                message too, as for a closing keyword (grado-factorio-tools#562): U+FEFF and
                U+200B to U+200F and U+2060 among them, which read as nothing. The report names
                the line, the column and the code point. Allowed: U+200D, the joiner inside an
                emoji, only between two characters outside ASCII; a subdivision flag's tags,
                one to six tag digits or small letters after U+1F3F4, then the cancel tag, as in
                England's flag; and U+FE0F, the variation selector in ♻️, which is no Cf. U+FEFF
                is refused first too, and so is a message file that opens with a UTF-8
                byte-order mark, EF BB BF, named at line 1, column 1: the file's reader takes
                the mark off, but git stores it as U+FEFF, which -Range refuses. A file saved as
                UTF-16, with its own mark, is read and passes as any other. With -Range the stored
                message is read whole, comment and scissors lines too, which a commit made with
                --cleanup=verbatim keeps on main; the line it names counts them. The reading is
                format-character-lib.ps1's, the one pr-body-check.ps1 fails a body by (#563), by
                whole character and by code point, never a culture comparison, which skips
                U+FEFF.
      scope     Only with -ScopeFile: the scope has to be one the file lists. A commit on
                grado-factorio-tools#53 used `load-harness`, which that repository does not
                list, and nothing said so. A message with no scope still passes.
      repeat    Only with -Range: a subject that is, character for character, an earlier commit's
                in the range is refused, naming both by short hash (grado-factorio-tools#519). By
                that ticket's account, on realistic-fusion-refreshed#894 a commit made with
                `git commit -F .git/COMMIT_EDITMSG` after a refused one took the message of the
                commit before. Of the subjects skipped below, fixup!, squash! and amend! are asked
                this too; `Merge ...` and `Revert "..."` are not, as git gives two merges of one
                branch into another one subject, and two reverts of a commit applied again between
                them (Truls, 2027-01-01, PR #693). Not read: a subject that differs in case or
                punctuation, and one that repeats a commit's outside the range. Nor is a commit's
                history followed past one the range leaves out. So the earlier of two is refused
                where the range names both, as two revisions or --all, an option as --grep, or a
                path, leaves out a commit between them, and the earlier is dated after the later.
                From the later alone git lists the later first, and the later is refused.
      title     Only with -Title: the subject rules, and a scope is required. A pull request
                there was opened as `fix: ...` with none and retitled by hand.

    A CONSUMING REPOSITORY GETS THE SCOPE RULE ONLY BY SUPPLYING ITS VOCABULARY
    (grado-factorio-tools#63). The vocabulary is each repository's own, so it is not written here,
    and without -ScopeFile every scope passes as it always has. Bumping a pin therefore changes no
    verdict in a repository that passes none.

    WHAT IT DELIBERATELY LETS THROUGH:

      - TRAILERS. `Co-Authored-By:` and `Claude-Session:` end in a URL or an address that cannot be
        broken, and git parses that block by position. Wrapping them would corrupt them.
      - A LINE WHOSE LONGEST WORD IS ITSELF OVER THE LIMIT. No wrapping makes such a line fit, so
        flagging it would only teach people to ignore the gate. A bare long URL in a body is the
        real case.
      - fixup!, squash! and amend! subjects, which git rewrites away on rebase.
      - Auto-generated `Merge ...` and `Revert "..."` subjects, which git writes rather than a
        person. The repository's OWN merges are written by hand as `🔀 chore(repo): merge ...` and
        are checked like anything else.

    ON 🔀. The convention's table does not list it and this script accepts it, because the origin
    repository had used it for merge commits eight times and a gate that failed those would be
    asserting a rule nobody agreed to. It is accepted the way the other situational emoji are --
    with any type -- rather than given a row of its own. If that is wrong, the fix is one line in
    $SITUATIONAL and a row in docs/commit-convention.md, and it should be the document first.

.PARAMETER Path
    The file holding the message to check. This is what git passes a `commit-msg` hook. Comment
    lines and everything below a scissors line are stripped first, the same as git does, with the
    comment character git is configured with where the check runs: core.commentChar or
    core.commentString, and `#` when neither is set. With `auto` the character is read off git's own
    instruction or scissors line, and is `#` where the message has neither. -Range strips with it
    too. Reading the configuration needs git; without it, `#`. Git keeps comment lines when it does
    not strip them, as `git commit -F` with no editor does, and the check does not know which it
    did.

.PARAMETER Range
    Check the messages of every commit in a revision range instead of a file, e.g.
    `-Range origin/main..HEAD` before opening a pull request, or `-Range '-50 main'` to sweep recent
    history. Split on spaces and passed to `git rev-list`. Of that command's options a fixed list is
    taken, $RANGE_OPTIONS in the script, each of which chooses commits or orders them, as
    `--no-merges` or `--reverse`. Any other is refused: one that changes what git prints, as
    `--format` or `--boundary`, could hide a commit, and one that does not, as `--no-walk`, is not
    on the list. An option that needs a value has it joined, as `--grep=x` or `-n5`: `--grep x` is
    refused too. Reports every commit that fails and exits non-zero if any did. A range with no
    commits passes and says so, unless -RequireCommits is given.

.PARAMETER RequireCommits
    With -Range only: a range with no commits fails. CI passes it, where the range is a pull
    request's and an empty one means a broken checkout; a local run on a branch with nothing on it
    yet need not.

.PARAMETER Title
    Check a pull request title instead of a file: the subject rules, with a scope required. A title
    has no body, so a `!` asks for no footer here.

.PARAMETER ScopeFile
    The repository's scope vocabulary: one scope to a line, `#` starting a comment. With it, a scope
    the file does not list is rejected, naming the scope and the list. Goes with a file, -Range or
    -Title.

.PARAMETER SelfTest
    Prove this check can FAIL. A gate that only ever passes is a gate that has stopped reading, so
    this runs a table of messages that must each be rejected for a named reason, and a table that
    must be accepted, printing each and whether it held. One check runs this script as a hook, in a
    throwaway repository that sets core.commentChar, and another runs the first example's wrapper in
    one with no submodule and in one whose vendor/ holds this script, so it needs git and sh, the
    one on the path or the one Git for Windows ships.

.EXAMPLE
    A consumer's .githooks/commit-msg, committed executable
    (`git add --chmod=+x .githooks/commit-msg`): off Windows, git ignores a hook that is not. It
    is the one text each consumer's wrapper is held against (grado-factorio-tools#317 rulings 1
    and 2). With no pwsh, or no script in vendor/ because the submodule was never fetched, it
    says what was NOT checked and lets the commit through, the posture ADR 0001 asks for. It
    passes the consumer's commit-scopes.txt as -ScopeFile. A consumer that chains a check of its
    own, as the modpack's member-change-check.ps1, runs this one first with `|| exit 1` in place
    of `exec`.

        #!/bin/sh
        # Checks the message against vendor/grado-factorio-tools/docs/commit-convention.md.
        if ! command -v pwsh >/dev/null 2>&1; then
            echo "commit-msg: pwsh not found, so the message format was NOT checked." >&2
            exit 0
        fi
        ROOT="$(git rev-parse --show-toplevel)"
        CHECK="$ROOT/vendor/grado-factorio-tools/scripts/commit-check.ps1"
        if [ ! -f "$CHECK" ]; then
            echo "commit-msg: $CHECK not found, so the message format was NOT checked." >&2
            echo "commit-msg: run 'git submodule update --init' to fetch the shared check." >&2
            exit 0
        fi
        exec pwsh -NoProfile -File "$CHECK" -ScopeFile "$ROOT/commit-scopes.txt" "$1"

.EXAMPLE
    pwsh -File scripts/commit-check.ps1 .git/COMMIT_EDITMSG

.EXAMPLE
    pwsh -File scripts/commit-check.ps1 -Range origin/main..HEAD

.EXAMPLE
    pwsh -File scripts/commit-check.ps1 -Range origin/main..HEAD -RequireCommits

.EXAMPLE
    pwsh -File scripts/commit-check.ps1 -Range '-50 main'

.EXAMPLE
    pwsh -File scripts/commit-check.ps1 -ScopeFile commit-scopes.txt -Title '🐛 fix(pack): name the mod'

.EXAMPLE
    pwsh -File scripts/commit-check.ps1 -SelfTest
#>

#Requires -Version 7
[CmdletBinding(DefaultParameterSetName = 'File')]
param(
    [Parameter(ParameterSetName = 'File', Position = 0)] [string] $Path,
    [Parameter(ParameterSetName = 'Range', Mandatory)]   [string] $Range,
    [Parameter(ParameterSetName = 'Range')]              [switch] $RequireCommits,
    [Parameter(ParameterSetName = 'Title', Mandatory)]   [string] $Title,
    [Parameter(ParameterSetName = 'SelfTest', Mandatory)] [switch] $SelfTest,
    [string] $ScopeFile
)

$ErrorActionPreference = 'Stop'

# EVERY RULE HERE IS ABOUT AN EMOJI, so how the console decodes git's output is not a detail. On
# Windows PowerShell decodes a native command's stdout with [Console]::OutputEncoding, which is a
# legacy code page unless something says otherwise -- and `git log` then hands back a subject whose
# emoji has become a question mark, which fails the very first test for every commit ever written.
# -Range reported exactly that against real history before this line existed.
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$OutputEncoding = [Text.Encoding]::UTF8

# The width every rule here is about. One number, named once, because the convention states it
# once.
$LIMIT = 72

# The convention's table, type by type. The emoji is the rendered character, which is the rule as
# much as the pairing is -- a :shortcode: fails the emoji test below rather than passing quietly.
$TYPES = [ordered]@{
    feat = '✨'; fix = '🐛'; docs = '📝'; refactor = '♻️'; perf = '⚡️'
    test = '✅'; build = '📦'; chore = '🔧'; style = '🎨'; revert = '⏪️'
}

# "A few situational ones worth knowing", which the convention lists without binding to a type --
# so they are accepted with any type. 🔀 is the one addition; see ON 🔀 above.
$SITUATIONAL = @('🎉', '🚚', '🔥', '🌐', '💄', '🚧', '🔀')

# The consuming repository's scopes, when it names a file of them. Read here and nowhere else:
# given no file, the check reads nothing but the message it is handed and git's comment character.
$SCOPES = @()
if ($ScopeFile) {
    if (-not (Test-Path -LiteralPath $ScopeFile)) { throw "no such scope file: $ScopeFile" }
    $SCOPES = @(Get-Content -LiteralPath $ScopeFile -Encoding utf8 |
        ForEach-Object { ($_ -replace '#.*').Trim() } | Where-Object { $_ })
    if (-not $SCOPES) { throw "$ScopeFile lists no scope, so every scope would be rejected." }
}

# What a closing keyword before an issue reference is, read as pr-body-check.ps1 reads one (#472).
. "$PSScriptRoot/closing-keyword-lib.ps1"
# What a format character is, read as pr-body-check.ps1 reads one (#562).
. "$PSScriptRoot/format-character-lib.ps1"

# ♻️, ⚡️ and ⏪️ carry a variation selector (U+FE0F) and are also legible without one. Comparing
# with it stripped accepts both spellings and is why this is a function rather than an -eq.
function Normalise([string] $s) { $s -replace "`u{FE0F}", '' }

# CHARACTERS, NOT BYTES AND NOT UTF-16 CODE UNITS. The unit is what a reader sees on the line --
# one grapheme, one character -- because that is what "72 characters" means to the person wrapping
# a paragraph, and because a rule about width should not charge more for an emoji than for a word.
#
# Every other candidate is wrong here, and by a lot:
#
#            bytes (UTF-8)   UTF-16 units   characters
#     🐛                 4              2            1
#     ♻️                 6              2            1
#     🇳🇴                 8              4            1
#
# So `.Length` -- PowerShell's default and the obvious thing to reach for -- charges two for every
# gitmoji, and a byte count charges four to eight. A legal 72-character subject would read as 73
# under the first and about 250 under the second. The self-test pins this with a subject that is
# exactly 72 characters and 252 bytes.
function Width([string] $s) {
    [System.Globalization.StringInfo]::new((Normalise $s)).LengthInTextElements
}

# The message with the parts git itself discards: comment lines, and everything below a scissors
# line. Without this the hook measures the instructions git wrote, not what the author typed. Both
# are written with $comment, the repository's comment character, so a line starting with any
# other is the author's.
function Get-MessageLines([string[]] $raw, [string] $comment = '#') {
    # `auto`: git picks the first of these no line of the message starts with, and records it
    # nowhere but on the lines it writes. Its instruction line or its scissors line says which.
    if ($comment -eq 'auto') {
        $own = $raw | Where-Object { $_ -match '^([#;@!$%^&|:]) (Please enter the commit message|-+ >8 -+)' } | Select-Object -First 1
        $comment = if ($own) { $own.Substring(0, 1) } else { '#' }
    }
    $kept = [System.Collections.Generic.List[string]]::new()
    foreach ($line in $raw) {
        if ($line -match ('^' + [regex]::Escape($comment) + '\s*-+\s*>8\s*-+')) { break }
        if ($line.StartsWith($comment, [StringComparison]::Ordinal)) { continue }
        $kept.Add($line.TrimEnd())
    }
    # By length: -eq '' compares by culture, under which a format character alone, as U+200B,
    # equals the empty string, and the line would go before the format rule reads it (#562).
    while ($kept.Count -and $kept[$kept.Count - 1].Length -eq 0) { $kept.RemoveAt($kept.Count - 1) }
    return , $kept.ToArray()
}

# The comment character git strips with in the repository this runs in: core.commentChar, or
# core.commentString, its other spelling in newer git; the last one set wins, as in git. `#` when
# neither is set or git is not there. `auto` is passed on, for Get-MessageLines to read off the
# message.
function Get-CommentChar {
    if (-not (Get-Command git -ErrorAction Ignore)) { return '#' }
    $set = @(git config --get-regexp '^core\.comment(char|string)$' 2>$null)
    $value = if ($set) { ($set[-1] -split ' ', 2)[1] }
    if (-not $value) { '#' } else { $value }
}

# Is `line` part of the trailing block of `Key: value` footers? Exempt from the wrap rule.
#
# Position matters and is the whole reason this walks backwards from the end: "Note: this is a
# sentence" in the middle of a body is prose and has to wrap, while `Co-Authored-By:` at the
# bottom is a field git parses and must not be touched.
function Get-TrailerStart([string[]] $lines) {
    $i = $lines.Count
    while ($i -gt 0) {
        $line = $lines[$i - 1]
        if ($line -eq '') { break }
        if ($line -notmatch '^(BREAKING CHANGE|[A-Za-z][A-Za-z0-9-]*): ') { break }
        $i--
    }
    return $i
}

# Could this line be wrapped to fit at all? A line carrying one unbreakable token longer than the
# limit -- a URL, usually -- cannot, and failing it would only teach people to ignore the gate.
function Test-Wrappable([string] $line) {
    $longest = 0
    foreach ($word in ($line -split '\s+')) {
        $w = Width $word
        if ($w -gt $longest) { $longest = $w }
    }
    return $longest -le $LIMIT
}

# The options of git rev-list a -Range may hold: those that choose commits or order them. Any other
# is refused before git is called, as one that changes what git prints can hide a commit from the
# check, or add one, and still exit 0: --format and --quiet hide, --boundary adds (Truls,
# 2027-01-01, PR #693's review, findings A and B). One that needs a value is taken only with the
# value joined to it: a value that is a word of its own can read as an option, as in
# --grep --reverse (Truls, 2027-01-01, PR #693's review, finding Q). The value of --branches and the
# three after it is optional, and git takes it only joined.
$RANGE_OPTIONS = '^(-\d+|-n\d+|--(max-count|skip|since|since-as-filter|after|until|before|author|committer|grep|min-parents|max-parents|glob|exclude)=.*|--(branches|tags|remotes|ancestry-path)(=.*)?|' +
    '-[iEFP]|--(all|not|all-match|invert-grep|regexp-ignore-case|basic-regexp|extended-regexp|fixed-strings|perl-regexp|merges|no-merges|no-min-parents|no-max-parents|first-parent|' +
    'exclude-first-parent-only|ignore-missing|cherry-pick|left-only|right-only|remove-empty|full-history|dense|sparse|simplify-merges|date-order|author-date-order|topo-order|reverse))$'

# The words of $revArgs before a --: what follows one is a path, --reverse too.
function Get-RangeWord([string[]] $revArgs) {
    foreach ($a in $revArgs) { if ($a -ceq '--') { break }; $a }
}

# The first option of $revArgs that is not one of those, or nothing.
function Get-RefusedOption([string[]] $revArgs) {
    foreach ($a in Get-RangeWord $revArgs) {
        if ($a -like '-*' -and $a -cnotmatch $RANGE_OPTIONS) { return $a }
    }
}

# The commits of $shas, each after those of its $parents that are among them, and else in the order
# given: git lists a parent dated after its child first. A parent outside $shas is not followed.
function Get-ParentFirst([string[]] $shas, [hashtable] $parents) {
    $listed = [System.Collections.Generic.HashSet[string]]::new($shas)
    $done = [System.Collections.Generic.HashSet[string]]::new()
    $stack = [System.Collections.Generic.Stack[string]]::new()
    foreach ($sha in $shas) {
        $stack.Push($sha)
        while ($stack.Count) {
            $top = $stack.Peek()
            $next = foreach ($p in $parents[$top]) { if ($listed.Contains($p) -and -not $done.Contains($p)) { $p; break } }
            if ($next) { $stack.Push($next); continue }
            $null = $stack.Pop()
            if ($done.Add($top)) { $top }
        }
    }
}

<#
.SYNOPSIS
    Every rule broken by one message, as a list of sentences. An empty list means it passes. $listed
    is the vocabulary to hold the scope to, or nothing; $isTitle reads $raw as a pull request title.
    $isStored reads $raw as a commit git has stored, whose every line is kept on main.
#>
function Test-CommitMessage([string[]] $raw, [string[]] $listed = $SCOPES, [bool] $isTitle = $false, [string] $comment = '#', [bool] $isStored = $false) {
    $bad   = [System.Collections.Generic.List[string]]::new()
    $lines = Get-MessageLines $raw $comment

    if (-not $lines.Count) {
        $bad.Add('the message is empty')
        return , $bad.ToArray()
    }

    $subject = $lines[0]

    # A closing keyword before an issue reference closes that issue when the commit reaches the
    # default branch, whatever the pull request's body decided (#472). Every line, the subject and
    # the trailers too, and in a message of git's below as in a person's (PR #493's review, G).
    for ($i = 0; $i -lt $lines.Count; $i++) {
        foreach ($found in Find-ClosingKeyword -Line $lines[$i]) {
            $bad.Add(("line $($i + 1) holds the closing keyword `"$found`", which closes that issue when the commit " +
                'reaches main: cite the ticket with "Refs #N", and close it with a "Closes #N" line in the pull request''s body'))
        }
    }

    # A format character reads as nothing, so only a close reader finds it, and a commit below the
    # tip keeps it on main for good (#562). Every line, as for a closing keyword; in a stored
    # message every line git kept, a comment line too, which a verbatim commit keeps (PR #566's
    # review, E).
    foreach ($found in Find-FormatCharacter -Line ($isStored ? $raw : $lines)) {
        $bad.Add(("line $($found.Line), column $($found.Column) holds $($found.CodePoint), a format character " +
            '(Unicode category Cf) that reads as nothing: delete it'))
    }

    # Git writes these, not a person, and rebase rewrites the first three away: no other rule here
    # asks anything of them. -Range's repeat rule, outside this function, does of the three.
    if ($subject -match '^(fixup|squash|amend)! ' -or
        $subject -match '^Merge ' -or $subject -match '^Revert "') {
        return , $bad.ToArray()
    }

    # ------------------------------------------------------------------------------- the subject
    $emoji = ($subject -split ' ', 2)[0]
    $known = @($TYPES.Values) + $SITUATIONAL
    $isKnown = (Normalise $emoji) -in ($known | ForEach-Object { Normalise $_ })

    if (-not $isKnown) {
        $bad.Add(("the subject must start with a rendered gitmoji and a space, and '$emoji' is not " +
            "one of them: $($known -join ' ')"))
    }

    $rest = if ($subject -match '^\S+ (?<r>.*)$') { $Matches.r } else { '' }
    if ($rest -notmatch '^(?<type>[a-z]+)(\((?<scope>[^()]+)\))?(?<bang>!)?: (?<subject>.+)$') {
        $bad.Add('the subject must read "<emoji> <type>(<scope>): <subject>", with the scope optional')
    } else {
        $type  = $Matches.type
        $scope = $Matches.scope
        $bang  = [bool]$Matches.bang
        $text  = $Matches.subject

        if (-not $TYPES.Contains($type)) {
            $bad.Add("'$type' is not one of the types the convention lists: $($TYPES.Keys -join ', ')")
        } elseif ($isKnown -and (Normalise $emoji) -notin ($SITUATIONAL | ForEach-Object { Normalise $_ }) -and
                  (Normalise $emoji) -ne (Normalise $TYPES[$type])) {
            $bad.Add("$type takes $($TYPES[$type]), not $emoji")
        }

        if ($text -cmatch '^[A-Z]') { $bad.Add("lowercase after the colon: '$text'") }
        if ($text.EndsWith('.'))    { $bad.Add('no trailing period on the subject') }

        # -cnotin: a scope is a name somebody chose, and `Pack` is not the `pack` that was listed.
        if ($scope -and $listed -and $scope -cnotin $listed) {
            $bad.Add("'$scope' is not a scope this repository lists: $($listed -join ', ')")
        }
        if ($isTitle -and -not $scope) {
            $bad.Add('a pull request title needs a scope: "<emoji> <type>(<scope>): <subject>"')
        }

        # A title has no body to carry the footer. Both directions, by breaking-lib.ps1's rule
        # (#282): a footer is a line opening the token in upper case, either spelling, and reads
        # as breaking on its own, so it needs the `!` as the `!` needs it.
        if (-not $isTitle) {
            $footers = @(for ($i = 1; $i -lt $lines.Count; $i++) {
                if ($lines[$i] -cmatch '^BREAKING[ -]CHANGE:') { $i }
            })
            if ($bang -and -not $footers) {
                $bad.Add(('a "!" before the colon needs a "BREAKING CHANGE:" footer explaining the migration: ' +
                    'a line opening "BREAKING CHANGE:" or "BREAKING-CHANGE:", in upper case'))
            }
            if (-not $bang) {
                foreach ($i in $footers) {
                    $bad.Add(("body line $($i + 1) opens with `"$($lines[$i].Substring(0, 16))`" but the subject " +
                        'has no "!" before the colon: add the "!", or reword the line so it does not open ' +
                        "with the token: $($lines[$i])"))
                }
            }
        }
    }

    $width = Width $subject
    if ($width -gt $LIMIT) {
        $bad.Add("the subject is $width characters and the limit is $LIMIT")
    }

    # ---------------------------------------------------------------------------------- the body
    if ($lines.Count -ge 2 -and $lines[1] -ne '') {
        $bad.Add('put a blank line between the subject and the body')
    }

    $trailerStart = Get-TrailerStart $lines
    for ($i = 1; $i -lt $trailerStart; $i++) {
        $line  = $lines[$i]
        $width = Width $line
        if ($width -le $LIMIT) { continue }
        if (-not (Test-Wrappable $line)) { continue }
        $bad.Add("body line $($i + 1) is $width characters and the limit is ${LIMIT}: $line")
    }

    return , $bad.ToArray()
}

# ------------------------------------------------------------------------------------- self-test
#
# A gate that cannot fail is a gate that has stopped reading. Each rejected case names the rule it
# must trip on, so a rewrite that still fails but for the WRONG reason is caught too -- which is
# the failure this kind of table usually misses.
function Invoke-SelfTest {
    $trailer = "Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>"
    $long    = 'x' * 80

    # THE UNIT, pinned on both sides of the boundary. '🐛 fix(repo): ' is 13 characters, so these
    # are exactly 72 and exactly 73 -- while being 252 and 256 BYTES, and 132 and 134 UTF-16 code
    # units. Anything that measured bytes or `.Length` would reject the legal one out of hand.
    $head  = '🐛 fix(repo): '
    $exact = $head + ('🐛' * 59)
    $over  = $head + ('🐛' * 60)

    $url     = 'https://example.invalid/' + ('y' * 70)

    $mustFail = @(
        @{ why = 'not one of them'; msg = @('fix(repo): no emoji at all') }
        @{ why = 'not one of them'; msg = @(':bug: fix(repo): a shortcode is not the character') }
        @{ why = 'takes 🐛';        msg = @('📝 fix(repo): the wrong emoji for the type') }
        @{ why = 'is not one of the types'; msg = @('✨ nope(repo): a type nobody lists') }
        @{ why = 'lowercase after the colon'; msg = @('🐛 fix(repo): Capital letter') }
        @{ why = 'no trailing period'; msg = @('🐛 fix(repo): a trailing period.') }
        @{ why = 'the subject is';   msg = @("🐛 fix(repo): $('word ' * 15)") }
        @{ why = 'the subject is 73'; msg = @($over) }
        @{ why = 'BREAKING CHANGE';  msg = @('✨ feat(power)!: break a save', '', 'No footer here.') }
        # ONE RULE WITH breaking-lib.ps1 (#282): a footer reads as breaking with no `!`, so it is
        # refused; and a footer in lower case is not one, under a `!` either.
        @{ why = 'body line 3 opens with "BREAKING CHANGE:"'
           msg = @('✨ feat(pack): no bang', '', 'BREAKING CHANGE: or BREAKING-CHANGE: line, wrapped.') }
        @{ why = 'body line 5 opens with "BREAKING-CHANGE:"'
           msg = @('✨ feat(pack): no bang', '', 'Body.', '', 'BREAKING-CHANGE: the other spelling.') }
        # Each footer line is named, with its text, not the first alone.
        @{ why = 'body line 5 opens with "BREAKING-CHANGE:" but the subject has no "!" before the colon: add the "!", or reword the line so it does not open with the token: BREAKING-CHANGE: two.'
           msg = @('✨ feat(pack): no bang', '', 'BREAKING CHANGE: one.', '', 'BREAKING-CHANGE: two.') }
        @{ why = 'needs a "BREAKING CHANGE:" footer'
           msg = @('✨ feat(power)!: break a save', '', 'Body.', '', 'breaking change: lower case.') }
        @{ why = 'blank line';      msg = @('🐛 fix(repo): a subject', 'body with no blank line') }
        # Built from short words on purpose: a line made of ONE 80-character token is exempt by
        # design, and an earlier version of this case used $long twice and passed for that reason.
        @{ why = 'body line 3';      msg = @('🐛 fix(repo): a subject', '', ('wrappable ' * 12).Trim()) }
        @{ why = '<emoji> <type>';   msg = @('🐛 no colon in this subject') }
        @{ why = 'the message is empty'; msg = @('# just a comment', '') }
        @{ why = "'load-harness' is not a scope this repository lists: repo, pack"
           scopes = 'repo', 'pack'; msg = @('🐛 fix(load-harness): a scope outside the vocabulary') }
        @{ why = "'Pack' is not a scope"; scopes = 'repo', 'pack'; msg = @('🐛 fix(Pack): a listed scope in another case') }
        @{ why = 'a pull request title needs a scope'; title = $true; msg = @('🐛 fix: no scope') }
        @{ why = "'load-harness' is not a scope"; title = $true; scopes = 'repo', 'pack'
           msg = @('🐛 fix(load-harness): a title is held to the vocabulary too') }
        # COMMENT CHARACTER ;: a `#` line is the author's, so it is measured.
        @{ why = 'body line 3'; comment = ';'
           msg = @('🐛 fix(repo): with ; a # line is body', '', ('#626 ' + ('wrappable ' * 8).Trim())) }
        # A CLOSING KEYWORD (#472), in the footer, with a colon, before another repository's issue,
        # before an issue's address, in the subject, and in a title.
        @{ why = 'line 5 holds the closing keyword "Closes #12"'; msg = @('🐛 fix(repo): a subject', '', 'Body.', '', 'Closes #12') }
        @{ why = 'line 3 holds the closing keyword "Fixes: #8"'; msg = @('🐛 fix(repo): a subject', '', 'Fixes: #8') }
        @{ why = 'line 3 holds the closing keyword "resolved octo-org/octo-repo#9"'
           msg = @('🐛 fix(repo): a subject', '', 'It resolved octo-org/octo-repo#9 too.') }
        @{ why = 'line 3 holds the closing keyword "fixes https://github.com/octo-org/octo-repo/issues/5"'
           msg = @('🐛 fix(repo): a subject', '', 'This fixes https://github.com/octo-org/octo-repo/issues/5.') }
        @{ why = 'line 1 holds the closing keyword "close #7"'; msg = @('🐛 fix(repo): close #7 in the subject') }
        @{ why = 'line 1 holds the closing keyword "closes #7"'; title = $true; msg = @('🐛 fix(repo): a title that closes #7') }
        # In a message whose subject skips every other rule (PR #493's review, G).
        @{ why = 'line 1 holds the closing keyword "fixes #4"'; msg = @('Revert "fixes #4"') }
        @{ why = 'line 3 holds the closing keyword "Closes #5"'; msg = @('Merge branch ''topic''', '', 'Closes #5') }
        @{ why = 'line 1 holds the closing keyword "resolves #6"'; msg = @('fixup! 🐛 fix(repo): resolves #6') }
        @{ why = 'line 1 holds the closing keyword "fixes #4"'; title = $true; msg = @('Revert "fixes #4"') }
        # A FORMAT CHARACTER (#562), built from its code point: mid-line in a body and in a
        # subject, in a title, in a skipped message, and a U+FEFF opening a body line.
        @{ why = 'line 3, column 8 holds U+FEFF, a format character'
           msg = @('🐛 fix(repo): a subject', '', "A word,$([char] 0xFEFF) then another.") }
        @{ why = 'line 1, column 21 holds U+200B, a format character'; msg = @("🐛 fix(repo): a zero$([char] 0x200B)width space") }
        @{ why = 'line 1, column 18 holds U+2060, a format character'; title = $true; msg = @("🐛 fix(repo): a w$([char] 0x2060)ord joiner") }
        @{ why = 'line 3, column 1 holds U+200F, a format character'; msg = @('Merge branch ''topic''', '', "$([char] 0x200F)Body.") }
        @{ why = 'line 3, column 1 holds U+FEFF, a format character'; msg = @('🐛 fix(repo): a subject', '', "$([char] 0xFEFF)Body.") }
        # U+FEFF on the first line, first or not, in a message, after a comment line and in a
        # title: no reader here hands the rule a byte-order mark, so none is allowed (Truls,
        # 2026-12-06, PR #566's review, B route 1); and another character first.
        @{ why = 'line 1, column 18 holds U+FEFF, a format character'; msg = @("🐛 fix(repo): a w$([char] 0xFEFF)ord") }
        @{ why = 'line 1, column 1 holds U+FEFF, a format character'; msg = @("$([char] 0xFEFF)🐛 fix(repo): a subject") }
        @{ why = 'line 1, column 1 holds U+FEFF, a format character'; msg = @('# a comment git drops', "$([char] 0xFEFF)🐛 fix(repo): a subject") }
        @{ why = 'line 1, column 1 holds U+FEFF, a format character'; title = $true; msg = @("$([char] 0xFEFF)🐛 fix(repo): a title") }
        @{ why = 'line 1, column 1 holds U+200B, a format character'; msg = @("$([char] 0x200B)🐛 fix(repo): a subject") }
        # A last line of a format character alone, which a culture comparison reads as empty and
        # would drop before the scan (PR #566's review, A).
        @{ why = 'line 3, column 1 holds U+200B, a format character'; msg = @('🐛 fix(repo): a subject', '', "$([char] 0x200B)") }
        # Outside the Basic Multilingual Plane (Truls, 2026-12-06, PR #566's review, D route 1): a
        # tag character alone; one after an emoji that is no flag, just outside the flag's
        # allowance; and U+1D173, a musical format character.
        @{ why = 'line 3, column 6 holds U+E0067, a format character'; msg = @('🐛 fix(repo): a subject', '', "A tag$([char]::ConvertFromUtf32(0xE0067)) here.") }
        @{ why = 'line 3, column 5 holds U+E0067, a format character'; msg = @('🐛 fix(repo): a subject', '', "A $([char]::ConvertFromUtf32(0x1F41B))$([char]::ConvertFromUtf32(0xE0067)) bug.") }
        @{ why = 'line 3, column 7 holds U+1D173, a format character'; msg = @('🐛 fix(repo): a subject', '', "A beam$([char]::ConvertFromUtf32(0x1D173)) here.") }
        # Just outside a flag's tags (Truls, 2026-12-07, PR #566's review, I route 1): a tag after
        # England's cancel tag; tags with no cancel tag; seven tag letters; a cancel tag alone; and
        # a capital tag letter.
        @{ why = 'line 3, column 23 holds U+E0067, a format character'; msg = @('🐛 fix(repo): a subject', '', "A flag, $(-join (0x1F3F4, 0xE0067, 0xE0062, 0xE0065, 0xE006E, 0xE0067, 0xE007F, 0xE0067 | ForEach-Object { [char]::ConvertFromUtf32($_) })), in a body.") }
        @{ why = 'line 3, column 11 holds U+E0067, a format character'; msg = @('🐛 fix(repo): a subject', '', "A flag, $(-join (0x1F3F4, 0xE0067, 0xE0062 | ForEach-Object { [char]::ConvertFromUtf32($_) })), in a body.") }
        @{ why = 'line 3, column 11 holds U+E0061, a format character'; msg = @('🐛 fix(repo): a subject', '', "A flag, $(-join (@(0x1F3F4) + @(0xE0061) * 7 + @(0xE007F) | ForEach-Object { [char]::ConvertFromUtf32($_) })), in a body.") }
        @{ why = 'line 3, column 11 holds U+E007F, a format character'; msg = @('🐛 fix(repo): a subject', '', "A flag, $(-join (0x1F3F4, 0xE007F | ForEach-Object { [char]::ConvertFromUtf32($_) })), in a body.") }
        @{ why = 'line 3, column 11 holds U+E0047, a format character'; msg = @('🐛 fix(repo): a subject', '', "A flag, $(-join (0x1F3F4, 0xE0047, 0xE0042, 0xE007F | ForEach-Object { [char]::ConvertFromUtf32($_) })), in a body.") }
        # U+200D outside an emoji (Truls, 2026-12-06, PR #566's review, F route 2): between two
        # ASCII letters, after an emoji but before a letter, first, and last.
        @{ why = 'line 1, column 20 holds U+200D, a format character'; msg = @("🐛 fix(repo): a sub$([char] 0x200D)ject") }
        @{ why = 'line 3, column 5 holds U+200D, a format character'; msg = @('🐛 fix(repo): a subject', '', "A $([char]::ConvertFromUtf32(0x1F41B))$([char] 0x200D)bug.") }
        @{ why = 'line 3, column 1 holds U+200D, a format character'; msg = @('🐛 fix(repo): a subject', '', "$([char] 0x200D)$([char]::ConvertFromUtf32(0x1F41B)) first.") }
        @{ why = 'line 3, column 9 holds U+200D, a format character'; msg = @('🐛 fix(repo): a subject', '', "Last: $([char]::ConvertFromUtf32(0x1F41B))$([char] 0x200D)") }
    )

    $mustPass = @(
        @{ msg = @('🐛 fix(repo): the plainest legal subject') }
        @{ msg = @($exact) }
        @{ msg = @('🐛 fix(repo): a body line of 72 characters is legal', '', ('🐛' * 72)) }
        @{ msg = @('♻️ refactor(repo): a variation selector on the emoji') }
        @{ msg = @('⚡️ perf(power): and another one') }
        @{ msg = @('💄 feat(graphics): a situational emoji takes any type') }
        @{ msg = @('🔀 chore(repo): merge something (#249)') }
        @{ msg = @('🐛 fix(repo): no scope is allowed') }
        # Not a format character the rule refuses (#562): U+FE0F in ♻️ and ⏪️, and U+200D inside
        # an emoji.
        @{ msg = @('♻️ refactor(repo): a subject', '', 'Undone with ⏪️ before.') }
        @{ msg = @('🐛 fix(repo): a subject', '', "A family, $([char]::ConvertFromUtf32(0x1F468))$([char] 0x200D)$([char]::ConvertFromUtf32(0x1F467)), in a body.") }
        # The rainbow flag, U+1F3F3 U+FE0F U+200D U+1F308: the joiner after a variation selector.
        @{ msg = @('🐛 fix(repo): a subject', '', "A flag, $(-join (0x1F3F3, 0xFE0F, 0x200D, 0x1F308 | ForEach-Object { [char]::ConvertFromUtf32($_) })), in a body.") }
        # England's flag: U+1F3F4, then the tags g b e n g, then the cancel tag, U+E007F.
        @{ msg = @('🐛 fix(repo): a subject', '', "A flag, $(-join (0x1F3F4, 0xE0067, 0xE0062, 0xE0065, 0xE006E, 0xE0067, 0xE007F | ForEach-Object { [char]::ConvertFromUtf32($_) })), in a body.") }
        # The most a flag's tags may be: six tag digits or letters, then the cancel tag.
        @{ msg = @('🐛 fix(repo): a subject', '', "A flag, $(-join (0x1F3F4, 0xE0075, 0xE0073, 0xE0063, 0xE0061, 0xE0031, 0xE0032, 0xE007F | ForEach-Object { [char]::ConvertFromUtf32($_) })), in a body.") }
        # Not a closing keyword before a reference (#472): Refs, a keyword with no reference, one
        # ending a longer word, and a word that is no keyword.
        @{ msg = @('🐛 fix(repo): cite a ticket', '', 'Body.', '', 'Refs #472') }
        @{ msg = @('🐛 fix(repo): this fixes the parser', '', 'It closes nothing.') }
        @{ msg = @('🐛 fix(repo): keep prefixes #3 and unresolved #4') }
        @{ msg = @('🐛 fix(repo): name a word that is not a keyword', '', 'Closing in on #5.') }
        @{ msg = @('✨ feat(power)!: break a save', '', 'Body.', '', 'BREAKING CHANGE: migrate thus.') }
        @{ msg = @('✨ feat(power)!: break a save', '', 'Body.', '', 'BREAKING-CHANGE: migrate thus.') }
        # Not a footer, so no `!` is asked for: the token inside a line, and in lower case.
        @{ msg = @('🐛 fix(repo): name the token in prose', '', 'A line naming BREAKING CHANGE: inside it.') }
        @{ msg = @('🐛 fix(repo): a footer in lower case', '', 'breaking change: is prose here.') }
        @{ msg = @('🐛 fix(repo): a trailer may run long', '', 'Body.', '', $trailer) }
        @{ msg = @('🐛 fix(repo): an unwrappable url is left alone', '', $url) }
        @{ msg = @('fixup! 🐛 fix(repo): git rewrites this away') }
        @{ msg = @('Merge branch ''main'' into topic') }
        @{ msg = @('🐛 fix(repo): comments and scissors are stripped', '',
                   'Body.', '# a comment', '# ------------------------ >8 ------------------------',
                   ('diff ' * 20).Trim()) }
        @{ msg = @('🐛 fix(load-harness): with no vocabulary any scope passes') }
        @{ scopes = 'repo', 'pack'; msg = @('🐛 fix(pack): a scope the vocabulary lists') }
        @{ scopes = 'repo', 'pack'; msg = @('🐛 fix: a commit may still leave the scope out') }
        @{ title = $true; msg = @('✨ feat(pack)!: a breaking title has no body for a footer') }
        # COMMENT CHARACTER ;: git's instructions and its scissors are written with it, and dropped.
        @{ comment = ';'; msg = @('🐛 fix(repo): with ; the ; lines are dropped', '', '#626 is kept.',
                                  ('; ' + ('instruction ' * 7).Trim()),
                                  '; ------------------------ >8 ------------------------', ('diff ' * 20).Trim()) }
        # COMMENT CHARACTER auto: git chose ; because a line starts with #, and wrote it on its
        # lines.
        @{ comment = 'auto'; msg = @('🐛 fix(repo): with auto the character is read', '', '#626 is kept.',
                                     '; Please enter the commit message for your changes. Lines starting',
                                     ('; ' + ('instruction ' * 7).Trim()),
                                     '; ------------------------ >8 ------------------------', ('diff ' * 20).Trim()) }
    )

    $checks = 0
    $failures = [System.Collections.Generic.List[string]]::new()

    foreach ($case in $mustFail) {
        $checks++
        $got = Test-CommitMessage $case.msg $case.scopes ([bool] $case.title) ($case.comment ?? '#')
        $wrong = if (-not $got.Count) {
            "expected a failure mentioning '$($case.why)' and it passed: $($case.msg[0])"
        } elseif (-not ($got | Where-Object { $_ -like "*$($case.why)*" })) {
            "expected a failure mentioning '$($case.why)' and got: " + ($got -join '; ')
        }
        Write-Host "self-test: rejected for '$($case.why)': $($case.msg[0]) -- $($wrong ? 'FAILED' : 'ok')"
        if ($wrong) { $failures.Add($wrong) }
    }

    foreach ($case in $mustPass) {
        $checks++
        $got = Test-CommitMessage $case.msg $case.scopes ([bool] $case.title) ($case.comment ?? '#')
        Write-Host "self-test: accepted: $($case.msg[0]) -- $($got.Count ? 'FAILED' : 'ok')"
        if ($got.Count) {
            $failures.Add("expected a pass and got: $($got -join '; ') -- for: $($case.msg[0])")
        }
    }

    # COMMENT CHARACTER ;, AS A HOOK: the character comes from the configuration of the repository
    # the hook runs in. The same message passes with `core.commentChar` set to `;`, and fails with
    # it unset, where its `;` lines are the author's and over the limit.
    $checks++
    $repo = Join-Path ([IO.Path]::GetTempPath()) "commit-check-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    try {
        $null = New-Item -ItemType Directory -Path $repo
        git -C $repo init --quiet
        $file = Join-Path $repo 'MSG'
        Set-Content -LiteralPath $file -Encoding utf8 -Value @('🐛 fix(repo): run as a hook', '', '#626 is kept.',
            ('; ' + ('instruction ' * 7).Trim()))
        $hook = { Push-Location $repo; try { $out = & pwsh -NoProfile -File $PSCommandPath $file 2>&1 | Out-String; @{ Code = $LASTEXITCODE; Out = $out } } finally { Pop-Location } }
        # `#` set in the repository, not left unset, so a system-wide `;` cannot reach this half.
        git -C $repo config core.commentChar '#'
        $hash = & $hook
        git -C $repo config core.commentChar ';'
        $set = & $hook
        # A message file with a closing footer is refused (#472).
        Set-Content -LiteralPath $file -Encoding utf8 -Value @('🐛 fix(repo): run as a hook', '', 'Body.', '', 'Closes #3')
        $closing = & $hook
        $wrong = if ($set.Code -ne 0 -or $hash.Code -ne 1 -or $hash.Out -notmatch 'body line 3 is 85 characters') {
            "as a hook, core.commentChar ';' exited $($set.Code) (want 0), and '#' exited $($hash.Code) (want 1, for body line 3): $($hash.Out.Trim())"
        } elseif ($closing.Code -ne 1 -or $closing.Out -notmatch 'line 5 holds the closing keyword "Closes #3"') {
            "as a hook, a message file with a Closes footer exited $($closing.Code) (want 1, naming line 5): $($closing.Out.Trim())"
        }
    }
    catch { $wrong = "as a hook, the fixture threw: $($_.Exception.Message)" }
    finally { Remove-Item -LiteralPath $repo -Recurse -Force -ErrorAction SilentlyContinue }
    Write-Host "self-test: comment character ;, run as a hook in a repository that sets it, and a closing footer refused as a hook -- $($wrong ? 'FAILED' : 'ok')"
    if ($wrong) { $failures.Add($wrong) }

    # THE FIRST EXAMPLE'S WRAPPER (#361), read from the header so the text shown is the text run.
    # With no submodule it exits 0 and says the message was NOT checked; with this script in
    # vendor/ it hands the consumer's commit-scopes.txt on, so an unlisted scope fails.
    $checks++
    $repo = Join-Path ([IO.Path]::GetTempPath()) "commit-check-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    try {
        $wrapper = [regex]::Match((Get-Content -LiteralPath $PSCommandPath -Raw), '(?ms)^ {8}#!/bin/sh\r?$.*?^ {8}exec pwsh[^\r\n]*').Value -replace '(?m)^ {8}', ''
        if (-not $wrapper) { throw 'the header holds no wrapper from #!/bin/sh to exec pwsh' }
        $null = New-Item -ItemType Directory -Path $repo
        git -C $repo init --quiet
        $hookFile = Join-Path $repo 'commit-msg'
        [IO.File]::WriteAllText($hookFile, ($wrapper -replace '\r', '') + "`n")
        Set-Content -LiteralPath (Join-Path $repo 'commit-scopes.txt') -Value 'listed'
        $file = Join-Path $repo 'MSG'
        $sh = (Get-Command sh -ErrorAction SilentlyContinue)?.Source ?? (Join-Path (git --exec-path) '../../../usr/bin/sh.exe')
        $wrap = {
            param([string] $subject)
            Set-Content -LiteralPath $file -Encoding utf8 -Value $subject
            Push-Location $repo
            try { $out = & $sh $hookFile $file 2>&1 | Out-String; @{ Code = $LASTEXITCODE; Out = $out } } finally { Pop-Location }
        }
        $absent = & $wrap '🐛 fix(unlisted): run with no submodule'
        $vendor = New-Item -ItemType Directory -Path (Join-Path $repo 'vendor/grado-factorio-tools/scripts')
        Copy-Item -LiteralPath $PSCommandPath, "$PSScriptRoot/closing-keyword-lib.ps1", "$PSScriptRoot/format-character-lib.ps1" -Destination $vendor
        $listed = & $wrap '🐛 fix(listed): run with the check in vendor'
        $unlisted = & $wrap '🐛 fix(unlisted): run with the check in vendor'
        $wrong = if ($absent.Code -ne 0 -or $absent.Out -notmatch 'NOT checked' -or $absent.Out -notmatch 'submodule update --init') {
            "the wrapper with no submodule exited $($absent.Code) (want 0, saying it was NOT checked and naming the fetch): $($absent.Out.Trim())"
        } elseif ($listed.Code -ne 0 -or $unlisted.Code -ne 1 -or $unlisted.Out -notmatch 'unlisted') {
            "the wrapper with the check in vendor exited $($listed.Code) for a listed scope (want 0) and $($unlisted.Code) for an unlisted one (want 1, naming it): $($listed.Out.Trim()) | $($unlisted.Out.Trim())"
        }
    }
    catch { $wrong = "the wrapper's fixture threw: $($_.Exception.Message)" }
    finally { Remove-Item -LiteralPath $repo -Recurse -Force -ErrorAction SilentlyContinue }
    Write-Host "self-test: the first example's wrapper lets a commit through with no submodule, and passes -ScopeFile with one -- $($wrong ? 'FAILED' : 'ok')"
    if ($wrong) { $failures.Add($wrong) }

    # AN EMPTY RANGE, both ways (#196): it passes and says it read nothing, and with
    # -RequireCommits it fails. A range holding a legal commit passes either way.
    $checks++
    $repo = Join-Path ([IO.Path]::GetTempPath()) "commit-check-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    try {
        $null = New-Item -ItemType Directory -Path $repo
        git -C $repo init --quiet
        git -C $repo -c user.name=t -c user.email=t@t commit --quiet --allow-empty -m '🐛 fix(repo): hold one commit'
        $run = { param([string[]] $a) Push-Location $repo; try { $out = & pwsh -NoProfile -File $PSCommandPath @a 2>&1 | Out-String; @{ Code = $LASTEXITCODE; Out = $out } } finally { Pop-Location } }
        $empty = & $run @('-Range', 'HEAD..HEAD')
        $required = & $run @('-Range', 'HEAD..HEAD', '-RequireCommits')
        $held = & $run @('-Range', 'HEAD', '-RequireCommits')
        # A closing keyword is refused by -Range and by -Title (#472).
        git -C $repo -c user.name=t -c user.email=t@t commit --quiet --allow-empty -m '🐛 fix(repo): hold a closing footer' -m 'Fixes #4'
        $ranged = & $run @('-Range', 'HEAD~1..HEAD')
        $titled = & $run @('-Title', '🐛 fix(repo): a title that resolves #6')
        # So is a format character (#562), in a message git keeps as written.
        $msgFile = Join-Path $repo 'MSG'
        [IO.File]::WriteAllText($msgFile, "🐛 fix(repo): hold a format character`n`nA word,$([char] 0xFEFF) then another.`n")
        git -C $repo -c user.name=t -c user.email=t@t commit --quiet --allow-empty --cleanup=verbatim -F $msgFile
        $cf = & $run @('-Range', 'HEAD~1..HEAD')
        # And one whose last line is a format character alone (PR #566's review, A).
        [IO.File]::WriteAllText($msgFile, "🐛 fix(repo): end on a format character`n`n$([char] 0x200B)`n")
        git -C $repo -c user.name=t -c user.email=t@t commit --quiet --allow-empty --cleanup=verbatim -F $msgFile
        $cfLast = & $run @('-Range', 'HEAD~1..HEAD')
        # And one kept verbatim whose comment line holds it: git keeps that line, so the stored
        # message is read whole (PR #566's review, E).
        [IO.File]::WriteAllText($msgFile, "🐛 fix(repo): a comment kept verbatim`n`nBody.`n# a no$([char] 0x200B)te`n")
        git -C $repo -c user.name=t -c user.email=t@t commit --quiet --allow-empty --cleanup=verbatim -F $msgFile
        $cfComment = & $run @('-Range', 'HEAD~1..HEAD')
        $wrong = if ($cf.Code -ne 1 -or $cf.Out -notmatch 'line 3, column 8 holds U\+FEFF') {
            "-Range over a commit with U+FEFF in its body exited $($cf.Code) (want 1, naming line 3, column 8): $($cf.Out.Trim())"
        } elseif ($cfLast.Code -ne 1 -or $cfLast.Out -notmatch 'line 3, column 1 holds U\+200B') {
            "-Range over a commit whose last line is U+200B alone exited $($cfLast.Code) (want 1, naming line 3, column 1): $($cfLast.Out.Trim())"
        } elseif ($cfComment.Code -ne 1 -or $cfComment.Out -notmatch 'line 4, column 7 holds U\+200B') {
            "-Range over a verbatim commit with U+200B on a # line exited $($cfComment.Code) (want 1, naming line 4, column 7): $($cfComment.Out.Trim())"
        } elseif ($ranged.Code -ne 1 -or $ranged.Out -notmatch 'line 3 holds the closing keyword "Fixes #4"') {
            "-Range over a commit with a Fixes footer exited $($ranged.Code) (want 1, naming line 3): $($ranged.Out.Trim())"
        } elseif ($titled.Code -ne 1 -or $titled.Out -notmatch 'line 1 holds the closing keyword "resolves #6"') {
            "-Title with a closing keyword exited $($titled.Code) (want 1, naming it): $($titled.Out.Trim())"
        } elseif ($empty.Code -ne 0 -or $empty.Out -notmatch 'no commits in HEAD\.\.HEAD') {
            "an empty range exited $($empty.Code) (want 0, saying it read no commits): $($empty.Out.Trim())"
        } elseif ($required.Code -ne 1 -or $required.Out -notmatch 'HEAD\.\.HEAD') {
            "an empty range with -RequireCommits exited $($required.Code) (want 1, naming the range): $($required.Out.Trim())"
        } elseif ($held.Code -ne 0) {
            "a range of one legal commit with -RequireCommits exited $($held.Code) (want 0): $($held.Out.Trim())"
        }
    }
    catch { $wrong = "the empty-range fixture threw: $($_.Exception.Message)" }
    finally { Remove-Item -LiteralPath $repo -Recurse -Force -ErrorAction SilentlyContinue }
    Write-Host "self-test: an empty range passes, and fails with -RequireCommits; -Range and -Title refuse a closing keyword, and -Range a format character -- $($wrong ? 'FAILED' : 'ok')"
    if ($wrong) { $failures.Add($wrong) }

    # ONE SUBJECT TWICE IN A RANGE (#519): the later commit is refused, and both are named. One that
    # differs in case alone is another subject, and a repeat before the range is not read. A
    # message file is judged alone, whatever the repository holds. Two merges of one branch into
    # another pass, and two reverts of one commit, as git gives both one subject (Truls, 2027-01-01,
    # PR #693); two fixups do not.
    $checks++
    $repo = Join-Path ([IO.Path]::GetTempPath()) "commit-check-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    try {
        git init --quiet $repo
        $hashes = foreach ($m in '📝 docs(repo): say the same thing twice', '📝 docs(repo): say another thing',
            '📝 docs(repo): say Another thing', '📝 docs(repo): say the same thing twice') {
            git -C $repo -c user.name=t -c user.email=t@t commit --quiet --allow-empty -m $m -m "A body of its own, $([guid]::NewGuid())."
            "$(git -C $repo rev-parse HEAD)".Substring(0, 7)
        }
        $file = Join-Path $repo 'MSG'
        Set-Content -LiteralPath $file -Encoding utf8 -Value '📝 docs(repo): say the same thing twice'
        $run = { param([string[]] $a) Push-Location $repo; try { $out = & pwsh -NoProfile -File $PSCommandPath @a 2>&1 | Out-String; @{ Code = $LASTEXITCODE; Out = $out } } finally { Pop-Location } }
        $same = & $run @('-Range', 'HEAD')
        $distinct = & $run @('-Range', 'HEAD~3..HEAD')
        # Given --reverse, and a parent dated after its child, which git lists first: the later
        # commit is still the one refused.
        $reversed = & $run @('-Range', '--reverse HEAD')
        $tree = "$(git -C $repo rev-parse 'HEAD^{tree}')"
        $dated = { param([string] $date, [string[]] $of) $env:GIT_COMMITTER_DATE = $date
            try { "$(git -C $repo -c user.name=t -c user.email=t@t commit-tree $tree @of -m '📝 docs(repo): say it once')" } finally { Remove-Item Env:GIT_COMMITTER_DATE } }
        $parent = & $dated '2030-01-01T00:00:00Z' @(); $child = & $dated '2020-01-01T00:00:00Z' @('-p', $parent)
        $skewed = & $run @('-Range', "$parent $child")
        # Two commits neither of which is the other's parent, so the dates alone say which is later.
        $older = & $dated '2021-01-01T00:00:00Z' @(); $newer = & $dated '2022-01-01T00:00:00Z' @()
        $apart = foreach ($o in '', '--reverse ') { $r = & $run @('-Range', "$o$newer $older"); if ($r.Code -ne 1 -or $r.Out -notmatch "(?m)^$($newer.Substring(0, 7)) .*\r?\n  - .*in the range, $($older.Substring(0, 7)):") { "$o<newer> <older> exited $($r.Code): $($r.Out.Trim())" } }
        # A file named --reverse, which both commits add: given after a --, it turns nothing round.
        git -C $repo update-index --add --cacheinfo "100644,$("$(git -C $repo hash-object -w $file)"),--reverse"
        $tree = "$(git -C $repo write-tree)"; git -C $repo read-tree HEAD
        $older = & $dated '2021-01-01T00:00:00Z' @(); $newer = & $dated '2022-01-01T00:00:00Z' @()
        $r = & $run @('-Range', "$newer $older -- --reverse")
        if ($r.Code -ne 1 -or $r.Out -notmatch "(?m)^$($newer.Substring(0, 7)) .*\r?\n  - .*in the range, $($older.Substring(0, 7)):") { $apart = @($apart) + "<newer> <older> -- --reverse, the newer $($newer.Substring(0, 7)), exited $($r.Code): $($r.Out.Trim())" }
        $alone = & $run @($file)
        # Each of these changes what rev-list prints, and none of the ranges after them does.
        $bounded = & $run @('-Range', '--boundary HEAD~1..HEAD')
        $let = '--oneline', '--count', '--graph', '--boundary', '--quiet', '--format=%H', '--pretty=oneline', '--header', '--parents', '--left-right',
            '--cherry', '--objects', '--stdin', '--reversed', '-z' | Where-Object { (Get-RefusedOption @('HEAD', $_)) -cne $_ }
        # Each that needs a value, and --reverse as a word of its own, which git takes for it.
        $let = @($let) + @('-n', '--max-count', '--skip', '--since', '--since-as-filter', '--after', '--until', '--before', '--author', '--committer', '--grep',
            '--min-parents', '--max-parents', '--glob', '--exclude' | Where-Object { (Get-RefusedOption @($_, '--reverse', 'HEAD')) -cne $_ })
        $stopped = 'HEAD', '-50 main', '-n5 main', '--branches --reverse', '--ancestry-path --tags=v* a..b', '--glob=x --min-parents=2 main', '--max-count=5 main', '--no-merges --first-parent a..b', '--reverse --topo-order a..b', '--since=2.weeks --author=x main',
            '--all --not main', '--grep=-x main', '^main topic', 'main -- --graph' | Where-Object { Get-RefusedOption ($_ -split ' ') }
        $pair = { param([string] $m) foreach ($i in 1, 2) { git -C $repo -c user.name=t -c user.email=t@t commit --quiet --allow-empty -m $m }; & $run @('-Range', 'HEAD~2..HEAD') }
        # Two subjects that differ in an accent alone are two whatever encoding git's log is set to.
        git -C $repo config i18n.logOutputEncoding ISO-8859-1
        foreach ($m in 'fixup! café', 'fixup! cafè') { git -C $repo -c user.name=t -c user.email=t@t commit --quiet --allow-empty -m $m }
        $accents = & $run @('-Range', 'HEAD~2..HEAD')
        git -C $repo config --unset i18n.logOutputEncoding
        $merges = & $pair "Merge branch 'main' into topic"
        $reverts = & $pair 'Revert "📝 docs(repo): say another thing"'
        # Just outside the exemption: a person's words, which git did not write.
        $unquoted = & $pair 'Revert the other thing'
        # Each subject git squashes away, twice, in one range: the later of each pair is refused.
        foreach ($m in 'squash', 'amend') { foreach ($i in 1, 2) { git -C $repo -c user.name=t -c user.email=t@t commit --quiet --allow-empty -m "$m! 📝 docs(repo): say another thing" } }
        $fixups = & $pair 'fixup! 📝 docs(repo): say another thing'
        $squashed = & $run @('-Range', 'HEAD~6..HEAD')
        # A subject holding a lone carriage return, which a verbatim commit keeps: one whose rest
        # starts as git's own line does, listed last and before another commit, and one of words.
        [IO.File]::WriteAllText($file, "📝 docs(repo): say one`rcommit note`n")
        git -C $repo -c user.name=t -c user.email=t@t commit --quiet --allow-empty --cleanup=verbatim -F $file
        $posing = "$(git -C $repo rev-parse HEAD)".Substring(0, 7)
        $posed = foreach ($n in 1, 2) { $r = & $run @('-Range', "HEAD~$n..HEAD"); if ($r.Code -ne 1 -or $r.Out -notmatch "subject of $posing ") { "HEAD~$n..HEAD exited $($r.Code): $($r.Out.Trim())" } }
        [IO.File]::WriteAllText($file, "📝 docs(repo): say one`rthing`n")
        git -C $repo -c user.name=t -c user.email=t@t commit --quiet --allow-empty --cleanup=verbatim -F $file
        $broken = & $run @('-Range', 'HEAD~1..HEAD')
        $named = "(?m)^$($hashes[3]) 📝 docs\(repo\): say the same thing twice\r?\n  - the subject is the same as an earlier commit's in the range, $($hashes[0]):"
        $wrong = if ($same.Code -ne 1 -or $same.Out -notmatch $named -or $same.Out -notmatch '4 commit\(s\) in HEAD, 1 rejected') {
            "-Range over two commits with one subject exited $($same.Code) (want 1, the later, $($hashes[3]), refused alone and naming $($hashes[0])): $($same.Out.Trim())"
        } elseif ($reversed.Code -ne 1 -or $reversed.Out -notmatch $named) {
            "-Range with --reverse exited $($reversed.Code) (want 1, the later, $($hashes[3]), refused and naming $($hashes[0])): $($reversed.Out.Trim())"
        } elseif ($skewed.Code -ne 1 -or $skewed.Out -notmatch "(?m)^$($child.Substring(0, 7)) .*\r?\n  - .*in the range, $($parent.Substring(0, 7)):") {
            "-Range over a parent dated after its child exited $($skewed.Code) (want 1, the child, $($child.Substring(0, 7)), refused): $($skewed.Out.Trim())"
        } elseif ($apart) {
            "-Range over two commits with one subject and no parent between them did not refuse the newer, $($newer.Substring(0, 7)): $($apart -join '; ')"
        } elseif ($accents.Code -ne 0 -or $accents.Out -notmatch '2 commit\(s\) in HEAD~2\.\.HEAD, 0 rejected') {
            "-Range with i18n.logOutputEncoding at ISO-8859-1, over two subjects an accent apart, exited $($accents.Code) (want 0): $($accents.Out.Trim())"
        } elseif ($broken.Code -ne 1 -or $broken.Out -notmatch "subject of $("$(git -C $repo rev-parse HEAD)".Substring(0, 7)) ") {
            "-Range over a subject holding a lone carriage return exited $($broken.Code) (want 1, naming the commit): $($broken.Out.Trim())"
        } elseif ($posed) {
            "-Range over a subject whose rest after a lone carriage return starts with 'commit ' did not name $($posing): $($posed -join '; ')"
        } elseif ($distinct.Code -ne 0 -or $distinct.Out -notmatch '3 commit\(s\) in HEAD~3\.\.HEAD, 0 rejected') {
            "-Range over distinct subjects exited $($distinct.Code) (want 0): $($distinct.Out.Trim())"
        } elseif ($alone.Code -ne 0) {
            "a message file with a subject the repository holds exited $($alone.Code) (want 0): $($alone.Out.Trim())"
        } elseif ($bounded.Code -ne 1 -or $bounded.Out -notmatch "holds '--boundary'") {
            "-Range with --boundary exited $($bounded.Code) (want 1, naming the option): $($bounded.Out.Trim())"
        } elseif ($let -or $stopped) {
            "-Range would take an option that changes what rev-list prints, or one whose value is a word of its own ($($let -join ', ')), or refuse a range that only chooses commits ($($stopped -join ', '))"
        } elseif ($merges.Code -ne 0 -or $merges.Out -notmatch '2 commit\(s\) in HEAD~2\.\.HEAD, 0 rejected') {
            "-Range over two merges with one subject exited $($merges.Code) (want 0): $($merges.Out.Trim())"
        } elseif ($reverts.Code -ne 0 -or $reverts.Out -notmatch '2 commit\(s\) in HEAD~2\.\.HEAD, 0 rejected') {
            "-Range over two of git's reverts with one subject exited $($reverts.Code) (want 0): $($reverts.Out.Trim())"
        } elseif ($unquoted.Code -ne 1 -or $unquoted.Out -notmatch 'the same as an earlier commit') {
            "-Range over two subjects 'Revert the other thing' exited $($unquoted.Code) (want 1, the later refused as a repeat): $($unquoted.Out.Trim())"
        } elseif ($squashed.Code -ne 1 -or $squashed.Out -notmatch '6 commit\(s\) in HEAD~6\.\.HEAD, 3 rejected') {
            "-Range over two each of squash!, amend! and fixup! exited $($squashed.Code) (want 1, the later of each refused): $($squashed.Out.Trim())"
        } elseif ($fixups.Code -ne 1 -or $fixups.Out -notmatch '2 commit\(s\) in HEAD~2\.\.HEAD, 1 rejected') {
            "-Range over two fixups with one subject exited $($fixups.Code) (want 1, the later refused): $($fixups.Out.Trim())"
        }
    }
    catch { $wrong = "the repeated-subject fixture threw: $($_.Exception.Message)" }
    finally { Remove-Item -LiteralPath $repo -Recurse -Force -ErrorAction SilentlyContinue }
    Write-Host "self-test: -Range refuses a commit whose subject repeats an earlier one's, naming both, a fixup!, squash! or amend! one too, and passes distinct subjects and a repeated merge or revert; a message file is judged alone; an option that changes what git prints is refused -- $($wrong ? 'FAILED' : 'ok')"
    if ($wrong) { $failures.Add($wrong) }

    # A MESSAGE FILE SAVED WITH A BYTE-ORDER MARK fails, naming its mark at line 1, column 1: git
    # stores the mark as the message's first character, which -Range then refuses, so the hook
    # refuses it first (Truls, 2026-12-07, PR #566's review, J route 1). The commit is made here,
    # and -Range read on it. One whose mark is followed by a U+FEFF fails too, and one with no mark
    # passes (PR #566's review, B).
    $checks++
    $fileDir = Join-Path ([IO.Path]::GetTempPath()) "commit-check-bom-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    try {
        $null = New-Item -ItemType Directory -Path $fileDir
        $withMark = [Text.UTF8Encoding]::new($true)
        $one = Join-Path $fileDir 'one'; $two = Join-Path $fileDir 'two'; $none = Join-Path $fileDir 'none'
        [IO.File]::WriteAllText($one, "🐛 fix(repo): a message saved with a mark`n", $withMark)
        [IO.File]::WriteAllText($two, "$([char] 0xFEFF)🐛 fix(repo): a mark and a U+FEFF after it`n", $withMark)
        [IO.File]::WriteAllText($none, "🐛 fix(repo): a message saved with no mark`n", [Text.UTF8Encoding]::new($false))
        $oneRun = & pwsh -NoProfile -File $PSCommandPath $one 2>&1 | Out-String; $oneCode = $LASTEXITCODE
        $twoRun = & pwsh -NoProfile -File $PSCommandPath $two 2>&1 | Out-String; $twoCode = $LASTEXITCODE
        $noneRun = & pwsh -NoProfile -File $PSCommandPath $none 2>&1 | Out-String; $noneCode = $LASTEXITCODE
        $bomRepo = Join-Path $fileDir 'repo'
        git init -q $bomRepo
        git -C $bomRepo -c user.name=t -c user.email=t@t commit --quiet --allow-empty -m '🐛 fix(repo): hold one commit'
        git -C $bomRepo -c user.name=t -c user.email=t@t commit --quiet --allow-empty -F $one
        Push-Location $bomRepo
        try { $rangeRun = & pwsh -NoProfile -File $PSCommandPath -Range 'HEAD~1..HEAD' 2>&1 | Out-String; $rangeCode = $LASTEXITCODE }
        finally { Pop-Location }
        $wrong = if ($oneCode -ne 1 -or $oneRun -notmatch 'line 1, column 1 holds a byte-order mark') { "a message file saved with a byte-order mark exited $oneCode (want 1, naming its mark at line 1, column 1): $($oneRun.Trim())" }
        elseif ($rangeCode -ne 1 -or $rangeRun -notmatch 'line 1, column 1 holds U\+FEFF') { "-Range on the commit made from that file exited $rangeCode (want 1, naming line 1, column 1): $($rangeRun.Trim())" }
        elseif ($twoCode -ne 1 -or $twoRun -notmatch 'line 1, column 1 holds U\+FEFF') { "a file whose mark is followed by a U+FEFF exited $twoCode (want 1, naming line 1, column 1): $($twoRun.Trim())" }
        elseif ($noneCode -ne 0) { "a message file saved with no mark exited $noneCode (want 0): $($noneRun.Trim())" }
    }
    finally { Remove-Item -LiteralPath $fileDir -Recurse -Force -ErrorAction SilentlyContinue }
    Write-Host "self-test: a message file saved with a byte-order mark fails, as -Range fails the commit git makes from it, one with a U+FEFF after the mark fails, and one with no mark passes -- $($wrong ? 'FAILED' : 'ok')"
    if ($wrong) { $failures.Add($wrong) }

    # The floor, for the same reason ship-check carries one: this passes by finding nothing, so a
    # table that stopped being read would print green while checking nothing at all.
    $checks++
    if ($mustFail.Count -lt 24 -or $mustPass.Count -lt 24) {
        $failures.Add('the self-test tables shrank, so this proves much less than it claims')
    }

    # The summary line last, in the form check.ps1 and revert-run.ps1 read (#297).
    if ($failures.Count) {
        foreach ($f in $failures) { Write-Host "  - $f" }
        Write-Host "FAILED - self-test: $($failures.Count) of $checks case(s) did not hold."
        exit 1
    }
    Write-Host 'Every rejected case was rejected for the reason it names, and every legal message passed.'
    Write-Host "OK - self-test passed: all $checks cases."
    exit 0
}

if ($SelfTest) {
    # An empty global git config, for each git call here and in a process started from here, so that
    # no hook or setting of the user's global config reaches a fixture (#698).
    $callerGlobal = $env:GIT_CONFIG_GLOBAL
    $configFolder = Join-Path ([IO.Path]::GetTempPath()) "commit-check-selftest-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    $env:GIT_CONFIG_GLOBAL = Join-Path $configFolder 'global.gitconfig'
    try {
        New-Item -ItemType File -Path $env:GIT_CONFIG_GLOBAL -Force | Out-Null
        Invoke-SelfTest
    }
    finally {
        $env:GIT_CONFIG_GLOBAL = $callerGlobal
        Remove-Item -LiteralPath $configFolder -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# ----------------------------------------------------------------------------------------- range
if ($PSCmdlet.ParameterSetName -eq 'Range') {
    # Split, because a range is often more than one token -- `-50 main` is two, and passing it as
    # one string makes git reject the whole thing as a single bad revision.
    $revArgs = @($Range -split '\s+' | Where-Object { $_ })
    $option = Get-RefusedOption $revArgs
    if ($option) { throw "-Range holds '$option', which is not an option known to choose commits alone: one that changes what git prints can hide a commit from this check. Give the range without it, or, where it needs a value, join the two, as --grep=x or -n5." }
    # Each commit as rev-list's own `commit <hash>` line, then its hash, its parents and its
    # subject, a tab between. In UTF-8, as read above, whatever i18n.logOutputEncoding says; git
    # log below too.
    $lines = @(& git rev-list --encoding=UTF-8 '--format=%H%x09%P%x09%s' @revArgs 2>$null)
    if ($LASTEXITCODE -ne 0) { throw "not a revision range: $Range" }
    $subjects = [ordered]@{}; $parents = @{}
    # $open is a `commit <hash>` line read with its commit's own line to come. A line out of turn,
    # read as no commit, would pass. After a commit's own line it is the rest of its subject, broken
    # at a lone carriage return, whatever that rest says: one that starts with `commit ` too, which
    # leaves the turn open at the end or at git's next line.
    $open = $false
    foreach ($l in $lines) {
        if (-not $open -and $l -clike 'commit *') { $open = $true }
        elseif ($open -and $l -match '^([0-9a-f]+)\t([0-9a-f ]*)\t(.*)$') {
            $subjects[$Matches[1]] = $Matches[3]; $parents[$Matches[1]] = @($Matches[2] -split ' ' | Where-Object { $_ }); $open = $false
        }
        else { $open = $true; break }
    }
    if ($open -and $subjects.Count) { throw "the subject of $(@($subjects.Keys)[-1].Substring(0, 7)) is broken by a lone carriage return, so -Range $Range could not be read: reword that commit." }
    if ($open) { throw "could not read the commits of -Range $Range, as git rev-list printed '$l'." }
    $shas = @($subjects.Keys)
    if (-not $shas.Count) {
        if ($RequireCommits) { Write-Host "commit-check: no commits in $Range, and -RequireCommits asks for one."; exit 1 }
        Write-Host "commit-check: no commits in $Range."; exit 0
    }
    $comment = Get-CommentChar

    # Which earlier commit's subject each one repeats (#519), read from the oldest on: rev-list
    # gives the newest first, unless the range holds --reverse, each one of which turns it round.
    # By exact characters: a hashtable literal would fold case. Git's merges and reverts are left
    # out.
    $first = [System.Collections.Generic.Dictionary[string, string]]::new([StringComparer]::Ordinal)
    $repeats = @{}
    $oldest = [string[]] $shas.Clone()
    if (@(@(Get-RangeWord $revArgs) -ceq '--reverse').Count % 2 -eq 0) { [array]::Reverse($oldest) }
    foreach ($sha in Get-ParentFirst $oldest $parents) {
        $subject = $subjects[$sha]
        if ($subject -match '^(Merge |Revert ")') { continue }
        if ($first.ContainsKey($subject)) { $repeats[$sha] = $first[$subject] } else { $first[$subject] = $sha }
    }

    $bad = 0
    foreach ($sha in $shas) {
        $raw = @(& git log -1 --encoding=UTF-8 --format=%B $sha) -join "`n" -split "`n"
        $problems = Test-CommitMessage $raw $SCOPES $false $comment $true
        if ($repeats.ContainsKey($sha)) {
            $problems += "the subject is the same as an earlier commit's in the range, $($repeats[$sha].Substring(0, 7)): say what this one does, or squash the two"
        }
        if ($problems.Count) {
            $bad++
            Write-Host "$($sha.Substring(0, 7)) $($subjects[$sha])"
            foreach ($p in $problems) { Write-Host "  - $p" }
        }
    }

    Write-Host "commit-check: $($shas.Count) commit(s) in $Range, $bad rejected."
    exit ($bad ? 1 : 0)
}

# -------------------------------------------------------------------------------- title, or file
$isTitle = $PSCmdlet.ParameterSetName -eq 'Title'
if ($isTitle) {
    $problems = Test-CommitMessage @($Title) $SCOPES $true
} else {
    if (-not $Path) { throw 'give a message file to check, or -Range, -Title or -SelfTest.' }
    if (-not (Test-Path -LiteralPath $Path)) { throw "no such message file: $Path" }
    $problems = Test-CommitMessage @(Get-Content -LiteralPath $Path -Encoding utf8) $SCOPES $false (Get-CommentChar)
    # Get-Content takes a byte-order mark off, but git stores it as the message's first character,
    # which -Range then refuses: so a file that opens with one is refused here (PR #566's review,
    # J).
    $head = @(Get-Content -LiteralPath $Path -AsByteStream -TotalCount 3)
    if ($head.Count -eq 3 -and $head[0] -eq 0xEF -and $head[1] -eq 0xBB -and $head[2] -eq 0xBF) {
        $problems = @('line 1, column 1 holds a byte-order mark, which git keeps in the commit as U+FEFF, a format character (Unicode category Cf) that reads as nothing: save the message without one') + @($problems)
    }
}
if ($problems.Count) {
    # WHERE THE RULES ARE WRITTEN, derived from this script's own location rather than printed as
    # a path relative to the repository being committed to. In a consumer the document sits inside
    # the submodule, at vendor/grado-factorio-tools/docs/, so a bare "docs/commit-convention.md"
    # names nothing there. A local path rather than a GitHub link because this is the copy at the
    # commit that consumer pinned, and main may have moved on from it.
    #
    # DERIVED, NOT VERIFIED. Both calls are string arithmetic with no Test-Path, so a layout that
    # moved this script out of scripts/ would print a path to nothing rather than say so. That is
    # the trade: the property that made this the cheapest thing to extract is that it reads only
    # the message it is handed, and git's comment character, and a filesystem probe to check its
    # own paperwork would spend it.
    $convention = Join-Path (Split-Path $PSScriptRoot -Parent) 'docs/commit-convention.md'

    Write-Host ''
    Write-Host "This $($isTitle ? 'pull request title' : 'commit message') does not match the convention:"
    foreach ($p in $problems) { Write-Host "  - $p" }
    Write-Host ''
    Write-Host '  <emoji> <type>(<scope>): <subject>      subject and body both wrap at 72'
    Write-Host '  feat ✨  fix 🐛  docs 📝  refactor ♻️  perf ⚡️  test ✅'
    Write-Host '  build 📦  chore 🔧  style 🎨  revert ⏪️'
    Write-Host ''
    Write-Host "The rules are written in $convention"
    if (-not $isTitle) { Write-Host 'The message is kept, so `git commit -e -F .git/COMMIT_EDITMSG` reopens it.' }
    exit 1
}
exit 0
