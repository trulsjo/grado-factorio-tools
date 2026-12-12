#Requires -Version 7
<#
    The one reading of a statement about a sibling repository that lacks a commit or an ISO date
    (grado-factorio-tools#583): pr-body-check.ps1 loads it to hold a pull request's body to it with
    -CiteSiblings (#177), and cite-check.ps1 to hold the Markdown lines a range adds to it.
    Dot-source it; it has no -SelfTest of its own: pr-body-check.ps1's self-test holds the reading,
    and cite-check.ps1's the line each sentence spans.

    THE READING. Get-SiblingProblem -Text <text> returns each sentence of the text that is a
    statement about a sibling and lacks a commit or an ISO date, as @{ Line; Lines; Missing;
    Sentence }: the line its block starts on, the lines the sentence spans, what it lacks, and the
    sentence. What a statement is, what a commit and a date are, and why, is pr-body-check.ps1's
    header, A STATEMENT ABOUT A SIBLING CARRIES ITS COMMIT AND ITS DATE; what it cannot see is that
    header's WHAT IT CANNOT SEE, of statements about a sibling.
#>

function Get-SiblingProblem {
    <#  Each sentence of $Text that is a statement about a sibling repository and lacks a commit or
        an ISO date, as @{ Line; Lines; Missing; Sentence }: the line its block starts on, the lines
        the sentence spans, what it lacks, and the sentence.  #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text)
    # Blocks: a paragraph's lines joined, a list item, a heading or a table row; nothing fenced,
    # and no indented code block: a line indented four spaces or a tab after a blank line or the
    # start, outside a list item, and the indented and blank lines after it (#233). Each block keeps
    # where in its text each of its lines starts, for the lines a sentence spans (#583).
    $blocks = [System.Collections.Generic.List[hashtable]]::new()
    $current = $null; $fenced = $false; $blank = $true; $inList = $false; $n = 0
    foreach ($line in $Text -split '\r?\n') {
        $n++
        # Inside such a block $blank stays true, so each indented line after it is skipped too.
        if (-not $fenced -and $blank -and -not $inList -and $line -match '^(?: {4}|\t)\s*\S') { $current = $null; continue }
        if ($line -match '^\s*(```|~~~)') {
            # A fence at the margin ends a list item, as a paragraph there does.
            $fenced = -not $fenced; $current = $null; $blank = $false
            if ($line -match '^\S') { $inList = $false }
            continue
        }
        if ($fenced) { continue }
        if ($line -match '^\s*$') { $current = $null; $blank = $true; continue }
        $blank = $false
        if ($null -eq $current -or $line -match '^\s*(?:[-*+]|\d+[.)]|#{1,6})\s|^\s*\|') {
            $current = @{ Line = $n; Text = $line.Trim(); Starts = [System.Collections.Generic.List[int]] @(0); Numbers = [System.Collections.Generic.List[int]] @($n) }
            $blocks.Add($current)
            # An indented block after a list item is the item's, until a block at the margin.
            $inList = $line -match '^\s*(?:[-*+]|\d+[.)])\s' -or ($inList -and $line -match '^\s')
        }
        else {
            $current.Starts.Add($current.Text.Length + 1); $current.Numbers.Add($n)
            $current.Text += ' ' + $line.Trim()
        }
    }
    foreach ($b in $blocks) {
        # A sentence ends at . ! or ? before a space and anything but a lower-case letter.
        # Not inside a code span: its spaces are held out of the cut and put back after, one
        # character for one, so an offset in the held text is one in the block's.
        $held = [regex]::Replace($b.Text, '(?<!`)(`+)(?!`).*?(?<!`)\1(?!`)', { param($m) $m.Value.Replace(' ', [char] 1) })
        $spans = [System.Collections.Generic.List[int[]]]::new()
        $from = 0
        foreach ($cut in [regex]::Matches($held, '(?<=[.!?])\s+(?=[^a-z\s])')) { $spans.Add(@($from, $cut.Index)); $from = $cut.Index + $cut.Length }
        $spans.Add(@($from, $held.Length))
        foreach ($span in $spans) {
            $sentence = $held.Substring($span[0], $span[1] - $span[0]).Replace([char] 1, ' ')
            $plain = $sentence -replace '(?<![\w.-])(?:trulsjo/)?(?:grado-factorio-modpack|realistic-fusion-refreshed)#\d+', ''
            # The two short spellings are not read in a code span; the full names are (#234).
            $spanless = $plain -replace '(?<!`)(`+)(?!`).*?(?<!`)\1(?!`)', ''
            if ($plain -notmatch 'grado-factorio-modpack|realistic-fusion-refreshed|\bsiblings?\b' -and
                $spanless -notmatch '(?<![\w-])(?:modpack|(?-i:RFR))(?![\w-])') { continue }
            $missing = @()
            if ($sentence -notmatch '(?<![0-9A-Za-z_])(?=[a-fA-F]*\d)[0-9a-fA-F]{7,40}(?![0-9A-Za-z_])') { $missing += 'a commit' }
            if ($sentence -notmatch '(?<!\d)\d{4}-\d{2}-\d{2}(?!\d)') { $missing += 'an ISO date' }
            if (-not $missing) { continue }
            # A line is spanned where the sentence starts before the line's text ends and ends
            # after it starts; the space that joined two lines belongs to neither.
            $lines = @(for ($i = 0; $i -lt $b.Numbers.Count; $i++) {
                    $end = if ($i + 1 -lt $b.Starts.Count) { $b.Starts[$i + 1] - 1 } else { $b.Text.Length }
                    if ($span[0] -lt $end -and $span[1] -gt $b.Starts[$i]) { $b.Numbers[$i] }
                })
            @{ Line = $b.Line; Lines = $lines; Missing = $missing -join ' and '; Sentence = $sentence }
        }
    }
}
