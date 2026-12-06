#Requires -Version 7
<#
    The one reading of a format character in text a check reads (grado-factorio-tools#562, #563):
    commit-check.ps1 loads it to reject one in a commit message, and pr-body-check.ps1 to fail one
    in a pull request's body. Dot-source it; it has no -SelfTest of its own: each of those two
    scripts' self-tests holds it.

    WHY (#530). A U+FEFF typed as a regex escape landed as the character itself, through a session's
    Write and Edit tools, in `23796ec`'s commit message and in PR #522's body. The character reads
    as nothing, so a reviewer finds it only by reading closely, and no check saw either.

    THE READING. Find-FormatCharacter -Line <lines> returns, for each character of Unicode category
    Cf on any line, its Line and Column, both from 1, and its CodePoint written as `U+FEFF`, in the
    lines' order. U+FEFF, U+200B to U+200F and U+2060 are Cf. Allowed: U+200D, the zero-width joiner
    an emoji is made with, as in the rainbow flag, only between two characters outside ASCII (Truls,
    2026-12-06, PR #566's review, F route 2); and U+FE0F, the variation selector in ♻️, ⚡️ and ⏪️,
    which is no Cf and is named so that a later widening keeps it. U+FEFF is refused wherever it
    stands, first too: a reader takes a file's byte-order mark off before this runs, so one left
    first is a character, not a mark (Truls, 2026-12-06, PR #566's review, B route 1).

    The text is read by whole character, a Rune, so a format character outside the Basic
    Multilingual Plane is seen too: a tag character, as U+E0067, and the musical formatting
    characters, U+1D173 to U+1D17A. The tags of a subdivision flag are allowed (Truls, 2026-12-06,
    PR #566's review, D route 1): just after U+1F3F4, one to six tag digits or small tag letters,
    U+E0030 to U+E0039 and U+E0061 to U+E007A, then the cancel tag, U+E007F, as in England's flag
    (Truls, 2026-12-07, PR #566's review, I route 1). Every other tag is refused: one after any
    other character or after the cancel tag, each in a run with no cancel tag or more than six
    before it, a capital tag letter, and a cancel tag alone. Each test is by code point, never a
    culture comparison, which skips U+FEFF, as `'abc'.IndexOf([string][char]0xFEFF)` gives 0 (by
    #530's account, 2026-11-22). A Column counts UTF-16 code units, not what a reader sees: an emoji
    before the character, as 🐛, counts two. A lone surrogate is no character and is stepped over.

    WHAT IT CANNOT SEE. Any invisible character that is not Cf, as a no-break space or U+3164.
#>

# Where a subdivision flag's tags end, read from $from, just after U+1F3F4: one to six tag digits
# or small tag letters, U+E0030 to U+E0039 and U+E0061 to U+E007A, then the cancel tag, U+E007F.
# The index just after the cancel tag, or $from where the tags there are no such run.
function Get-FlagTagEnd([string] $text, [int] $from) {
    $at = $from
    $count = 0
    $rune = [Text.Rune]::ReplacementChar
    while ($at -lt $text.Length -and [Text.Rune]::TryGetRuneAt($text, $at, [ref] $rune)) {
        $cp = $rune.Value
        if ($cp -eq 0xE007F) { return ($count -ge 1 ? $at + $rune.Utf16SequenceLength : $from) }
        $spec = ($cp -ge 0xE0030 -and $cp -le 0xE0039) -or ($cp -ge 0xE0061 -and $cp -le 0xE007A)
        if (-not $spec -or ++$count -gt 6) { return $from }
        $at += $rune.Utf16SequenceLength
    }
    $from
}

function Find-FormatCharacter {
    param([Parameter(Mandatory)] [AllowEmptyCollection()] [AllowEmptyString()] [string[]] $Line)
    $format = [Globalization.UnicodeCategory]::Format
    for ($i = 0; $i -lt $Line.Count; $i++) {
        $text = $Line[$i]
        $at = 0
        # Where the tags of the last subdivision flag end, in code units: those before it are
        # allowed.
        $flagEnd = 0
        # The code point before, -1 at the line's start.
        $prev = -1
        while ($at -lt $text.Length) {
            $rune = [Text.Rune]::ReplacementChar
            # A lone surrogate is no character: it is stepped over as one code unit.
            if (-not [Text.Rune]::TryGetRuneAt($text, $at, [ref] $rune)) { $at++; $prev = -1; continue }
            $cp = $rune.Value
            $isTag = $cp -ge 0xE0020 -and $cp -le 0xE007F
            if ($cp -eq 0x1F3F4) { $flagEnd = Get-FlagTagEnd $text ($at + $rune.Utf16SequenceLength) }
            $inFlag = $isTag -and $at -lt $flagEnd
            # The joiner only between two characters outside ASCII, as inside an emoji.
            $joins = $false
            if ($cp -eq 0x200D -and $prev -gt 0x7F) {
                $next = [Text.Rune]::ReplacementChar
                $after = $at + $rune.Utf16SequenceLength
                $joins = $after -lt $text.Length -and [Text.Rune]::TryGetRuneAt($text, $after, [ref] $next) -and $next.Value -gt 0x7F
            }
            $allowed = $joins -or ($isTag -and $inFlag)
            if (-not $allowed -and [Text.Rune]::GetUnicodeCategory($rune) -eq $format) {
                [pscustomobject] @{ Line = $i + 1; Column = $at + 1; CodePoint = 'U+{0:X4}' -f $cp }
            }
            $prev = $cp
            $at += $rune.Utf16SequenceLength
        }
    }
}
