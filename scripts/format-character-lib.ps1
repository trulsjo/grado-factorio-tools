#Requires -Version 7
<#
    The one reading of a format character in text a check reads (grado-factorio-tools#562):
    commit-check.ps1 loads it to reject one in a commit message. Dot-source it; it has no -SelfTest
    of its own: each script that loads it holds it in its own.

    WHY (#530). A U+FEFF typed as a regex escape landed as the character itself, through a session's
    Write and Edit tools, in `23796ec`'s commit message and in PR #522's body. The character reads
    as nothing, so a reviewer finds it only by reading closely, and no check saw either.

    THE READING. Find-FormatCharacter -Line <lines> returns, for each character of Unicode category
    Cf on any line, its Line and Column, both from 1, and its CodePoint written as `U+FEFF`, in the
    lines' order. U+FEFF, U+200B to U+200F and U+2060 are Cf. Allowed: U+200D, the zero-width joiner
    an emoji is made with, as in the rainbow flag; U+FEFF as the first character of the first line,
    the byte-order mark; and U+FE0F, the variation selector in ♻️, ⚡️ and ⏪️, which is no Cf and is
    named so that a later widening keeps it. The match is a regex, `\p{Cf}`, and so ordinal: a
    culture comparison skips U+FEFF, as `'abc'.IndexOf([string][char]0xFEFF)` gives 0 (by #530's
    account, 2026-11-22). A Column counts UTF-16 code units, not what a reader sees: an emoji
    before the character, as 🐛, counts two.

    WHAT IT CANNOT SEE. A format character outside the Basic Multilingual Plane, which .NET reads as
    two surrogates, not as Cf: the tag characters of a subdivision flag, as Scotland's, and the
    musical formatting characters, U+1D173 to U+1D17A. Any other invisible character that is not Cf,
    as a no-break space or U+3164.
#>

function Find-FormatCharacter {
    param([Parameter(Mandatory)] [AllowEmptyCollection()] [AllowEmptyString()] [string[]] $Line)
    # Cf less the joiner, built from its code point so no escape is typed here.
    $pattern = "[\p{Cf}-[$([char] 0x200D)]]"
    for ($i = 0; $i -lt $Line.Count; $i++) {
        foreach ($m in [regex]::Matches($Line[$i], $pattern)) {
            # By code point: -ceq compares by culture, which skips every one of these, so U+200B
            # -ceq U+FEFF holds.
            if ($i -eq 0 -and $m.Index -eq 0 -and [int] $m.Value[0] -eq 0xFEFF) { continue }
            [pscustomobject] @{ Line = $i + 1; Column = $m.Index + 1; CodePoint = 'U+{0:X4}' -f [int] $m.Value[0] }
        }
    }
}
