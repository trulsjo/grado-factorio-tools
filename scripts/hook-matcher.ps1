#Requires -Version 7
<#
    Two jobs for a session hook's -SelfTest: which entries of a .claude/settings.json wire the hook
    (Get-HookWiring, grado-factorio-tools#461), and whether their `matcher` starts it for a tool
    (Test-HookMatcher and Get-UnstartedShellTool, #120). Dot-source it:

        . "$PSScriptRoot/hook-matcher.ps1"
        $leaf = Split-Path $PSCommandPath -Leaf
        $read = Get-HookWiring -Path $Settings -Event PreToolUse -Script $leaf
        Get-UnstartedShellTool -Entry $read.Entries

    And two jobs for a hook as it runs. Get-GitCallVerdict finds each git call in a shell command
    and each directory it may run in, and asks the hook's own blocks whether it is refused there,
    for refuse-git-discard.ps1 and refuse-non-ancestor-reset.ps1 (#482); Split-ShellCommand,
    Get-RedirectionWordCount and Remove-Redirection read the command's words for it. The
    header of the first says how a command is read and what is not seen, and its -SelfTest holds
    the reading, as this file's does not; -RefBraces is held by the second's. And
    ConvertFrom-GitBashPath reads a path a shell command names as Windows does, `/c/...` as `c:/...`
    (#529), for refuse-git-discard.ps1, refuse-pr-body.ps1 and refuse-cd-into-mod-cache.ps1 (#568),
    which dot-source this file at their start, and for Get-GitCallVerdict. On Windows .NET roots
    `/c/x` on the current drive, `C:\c\x`, so a hook that read it so found no repository or no file
    there. WSL's `/mnt/c/...` is not read here: Git Bash has no `/mnt/c`, and the cd hook reads it
    itself.

    refuse-settings-write.ps1 has a Split-ShellCommand of its own, which splits
    otherwise; it loads this file in its -SelfTest alone, after its last case that splits a command.

    ONE READER (#461). Each hook's self-test kept its own copy of the reader until #461. Six read
    `.hooks.PreToolUse` bare, which strict mode throws on in a file with no such key, and every copy
    took the first entry naming the script, so a wiring of one entry per shell tool was told one
    tool was not started (PR #460's review). Get-HookWiring reads each key where it stands, takes
    the first command that names the script by its whole file name, and returns every entry that
    runs that command. An entry naming the script in another command is left out (PR #465's review):
    the self-tests run the one command, so that entry's matcher would be credited with a command no
    test ran.

    WHY. Each session hook's self-test here, on 2026-10-12, ran the command a .claude/settings.json
    wires and read nothing else of the entry. With the matcher narrowed from `Bash|PowerShell` to
    `Bash` each passed (2026-10-12), while a session would no longer start the hook for the
    PowerShell tool.

    THE RULE IS THE CLIENT'S, READ 2026-10-12 from *Matcher patterns* in Claude Code's hooks
    reference, https://code.claude.com/docs/en/hooks, and Test-HookMatcher follows it:

      - `"*"`, `""`, or omitted: "Match all".
      - "Only letters, digits, `_`, `-`, spaces, `,`, and `|`": "Exact string, or list of exact
        strings separated by `|` or `,` with optional surrounding whitespace".
      - "Contains any other character": "JavaScript regular expression, unanchored", "which
        succeeds on a match anywhere in the value".
      - "For tool events, that field is `tool_name`."

    So `BashOutput` does not start a hook for Bash, and `Bash.*` does.

    BOTH SHELL TOOLS ARE DEMANDED, Bash and PowerShell, ruled by Truls 2026-10-12: a session on
    Windows has both, and a hook wired for one is gone round with the other.

    WHAT -SelfTest MEANS HERE. Run as a script with -SelfTest, it holds Test-HookMatcher to a table
    of matchers, Get-UnstartedShellTool to six entries and to a wiring of two, and Get-HookWiring to
    settings files with no hooks key, no key for the event, an event that is no list, a first entry
    wiring another script, two entries running the script's command, a longer name holding the
    script's, and an entry naming the script in another command; and ConvertFrom-GitBashPath to a
    table of paths, each read as on Windows or as elsewhere, and one with no platform named, read as
    on the platform it runs on. Exit 0 means the matchers are read as the reference's words above
    say and, where it says nothing, as chosen here: names are compared in exact case, a matcher of
    spaces alone starts nothing, and neither does one that is no string or a pattern .NET cannot
    compile; that the wiring is every entry running the first command that names the script, read
    without a throw; and that a Git Bash path is read as a drive path on Windows alone.

    WHAT IT CANNOT SEE. Whether the client does what its reference says: no session was run with a
    narrowed matcher. Where JavaScript's regular expressions and .NET's differ: the pattern is given
    to .NET with its ECMAScript option, and one that .NET compiles and JavaScript refuses, as
    `(?i)bash|powershell` is (grado-factorio-tools#120's review, 2026-10-12), is read here as .NET
    reads it. Any other key of the entry, and so a handler's `if`, which narrows further. A script
    named in a command by anything but its whole file name, as through a variable. Whether a command
    naming the script, other than the first, runs it: its entry is left out, so a tool only such an
    entry starts is told unstarted. Settings in another file than the one the entries came from, and
    a session whose hooks are turned off.
#>

function Test-HookMatcher {
    <#  Whether a hook entry with $Matcher is started for the tool named $Tool. $null is an entry
        with no matcher.  #>
    param([AllowNull()] $Matcher, [Parameter(Mandatory)] [string] $Tool)

    if ($null -eq $Matcher) { return $true }
    if ($Matcher -isnot [string]) { return $false }
    if ($Matcher -in '', '*') { return $true }
    # \z and not $, which .NET also matches before a last newline: that matcher is a pattern.
    if ($Matcher -cmatch '\A[A-Za-z0-9_\- ,|]+\z') { return $Tool -cin ($Matcher -split '[|,]').Trim() }
    try { [regex]::IsMatch($Tool, $Matcher, 'ECMAScript') } catch { $false }
}

function Get-UnstartedShellTool {
    <#  The shell tools that no entry of $Entry, entries of hooks.PreToolUse, starts its hooks for
        by its matcher: a tool one entry leaves out and another starts is started. Nothing when they
        start both; both when $Entry is empty.  #>
    param([Parameter(Mandatory)] [AllowEmptyCollection()] [object[]] $Entry)

    # A loop, not a pipeline: a matcher that is a list would be unrolled into its strings.
    foreach ($tool in 'Bash', 'PowerShell') {
        $started = $false
        foreach ($e in $Entry) { if (Test-HookMatcher -Matcher $e.PSObject.Properties['matcher']?.Value -Tool $tool) { $started = $true } }
        if (-not $started) { $tool }
    }
}

function Get-EntryMatcher {
    <#  The matchers of $Entry, as a failure line prints them: each in backticks, `none` for an
        entry with no matcher.  #>
    param([AllowEmptyCollection()] [object[]] $Entry)
    @($Entry | ForEach-Object { $m = $_.PSObject.Properties['matcher']?.Value; if ($null -eq $m) { 'none' } else { "``$m``" } }) -join ', '
}

function Get-HookWiring {
    <#  The wiring the settings file $Path holds for the script named $Script under the hook event
        $Event: Command, the first command of that event's entries that names the script by its
        whole file name; and Entries, every entry with that command, in the file's order. Each key
        is read only where it stands, so a file with no hooks key, no key for the event, an event
        that is no list, or no entry naming the script gives no entries and an empty command, and
        throws only where it is no JSON.  #>
    param(
        [Parameter(Mandatory)] [string] $Path,
        [Parameter(Mandatory)] [string] $Event,
        [Parameter(Mandatory)] [string] $Script
    )
    # The whole file name: no word character, dot or hyphen on either side of it.
    $names = "(?<![\w.-])$([regex]::Escape($Script))(?![\w.-])"
    $field = { param($object, [string] $key) if ($object -is [psobject]) { $object.PSObject.Properties[$key]?.Value } }
    # The commands of one entry that name the script, each read from its own handler.
    $naming = { param($entry) @(@(& $field $entry 'hooks') | ForEach-Object { & $field $_ 'command' } | Where-Object { $_ -is [string] -and $_ -match $names }) }
    $settings = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
    # An event that is no list of entries holds none. Assigned in place, not taken from $field or
    # an if as their output, which would unroll a list of one entry into no list.
    $hooks = & $field $settings 'hooks'
    $listed = $null
    if ($hooks -is [psobject]) { $listed = $hooks.PSObject.Properties[$Event]?.Value }
    $all = @()
    if ($listed -is [array]) { $all = $listed }
    $first = @($all | ForEach-Object { & $naming $_ }) | Select-Object -First 1
    $command = if ($null -eq $first) { '' } else { [string] $first }
    # Only the entries that run that command: the self-tests run it and nothing else.
    $entries = @(if ($command) { $all | Where-Object { @(& $naming $_) -ccontains $command } })
    @{ Entries = $entries; Command = $command }
}

function ConvertFrom-GitBashPath {
    <#  $Path as a Git Bash path is read on Windows: `/<letter>` and `/<letter>/...` as `<letter>:/`
        and `<letter>:/...`. Every other path, and every path where $Windows is false, is given back
        as it is, one that ends in a line break among them. $Windows is the platform's unless a
        self-test names one.  #>
    param([AllowEmptyString()] [string] $Path, [bool] $Windows = $IsWindows)
    # \A and \z: .NET's $ also matches before a last line break.
    if ($Windows -and $Path -match '\A/([a-zA-Z])(/.*)?\z') { return "$($Matches[1]):$($Matches[2] ?? '/')" }
    $Path
}

# The words of $Command, quotes taken off, with each operator that ends a command as a word of its
# own, and $null where a quote is left open: what is left over is the open quote. Comment marks a
# word that opens with a `#` as written, outside quotes: one that starts a comment (PR #576's
# review, finding P). With -RefBraces, under the Bash tool, an unquoted `@{...}` or `^{...}` is its
# word's, as bash reads it, so `HEAD@{1}`, `@{u}` and `main^{commit}` are each one word; without it,
# as refuse-git-discard.ps1 asks, its braces are operators (#482).
function Split-ShellCommand {
    param([AllowEmptyString()] [string] $Command, [switch] $GitBash, [switch] $RefBraces)
    # Under the Bash tool, an `&` straight after `<` or `>` duplicates a descriptor, as `2>&1`, and
    # a `|` straight after `>` overrides noclobber, as `>|`: each is the word's, no operator
    # (#591). Each pair is matched whole, so an escaped `\>` or `\<` is no redirection and the `&`
    # or `|` after it stays an operator; under the PowerShell tool each is an operator, as before
    # (PR #595's review, finding A). Under the Bash tool `&>` and `&>>` send both streams to their
    # target, before the command or after it: each starts a word, its `&` no operator (finding B).
    $redirection = if ($GitBash) { '[<>]&|>\||' } else { '' }
    $both = if ($GitBash) { '&>>?' } else { '(?!)' }
    $braces = if ($GitBash -and $RefBraces) { '[@^]\{[^{}\s]*\}|' } else { '' }
    $part = '(?:' + $redirection + $braces + '[^\s;|&(){}"''\\`]|[\\`].|"(?:[^"\\`]|[\\`].)*"|''[^'']*'')'
    $ampersand = if ($GitBash) { '&(?!>)' } else { '&' }
    $pattern = '(?<op>&&|\|\||[;|\n(){}]|' + $ampersand + ')|(?<word>' + $both + $part + '*|' + $part + '+)|[ \t\r]+'
    $matched = [regex]::Matches($Command, $pattern)
    if (($matched | Measure-Object Length -Sum).Sum -ne $Command.Length) { return $null }
    # Redirection: the word as written, quotes kept, where it starts as a redirection does, and ''
    # where not: a quoted or escaped one, as `'>out'`, is a word bash runs or passes on (finding
    # B), and a quoted target joined on, as `<<<''`, is one word, not the operator alone (finding
    # J).
    , @(foreach ($m in $matched) {
            if ($m.Groups['op'].Success) { @{ Op = $m.Value } }
            elseif ($m.Groups['word'].Success) {
                @{ Word = $m.Value -replace '"|''', ''; Comment = $m.Value -like '#*'; Redirection = if ($m.Value -match '^(?:&>|[\d*]*[<>])') { $m.Value } else { '' } }
            }
        })
}

# How many words a redirection at $Word takes: 2 for one written apart from its target, as `2>`,
# `>`, `>&`, `>|`, `&>`, or the here-string's `<<<` and the here-document's `<<-` (finding D); 1
# for one with its target joined on, as `>/dev/null`, `2>&1` or `&>out`, which Split-ShellCommand
# keeps whole (#591; PR #595's review, finding B); 0 for a word that is none. Each caller gives
# $Word as written, so a quoted target joined on, as `<<<''`, is read as joined (finding J).
function Get-RedirectionWordCount {
    param([string] $Word)
    if ($Word -match '^(?:&>>?|[\d*]*(?:<<<|<<-|[<>]{1,2}[&|]?))$') { 2 } elseif ($Word -match '^(?:&>|[\d*]*[<>]{1,2})') { 1 } else { 0 }
}

# $Words less each redirection, with its target: a word that $Redirections, the splitter's, gives
# as written at its place. A quoted one, as `'&>'` or `'>'` after `-e`, is a word git takes, not a
# redirection (PR #595's review, finding K); and under the PowerShell tool no word starts with
# `&>`, its `&` an operator there.
function Remove-Redirection {
    param([string[]] $Words, [string[]] $Redirections)
    for ($k = 0; $k -lt $Words.Count; $k++) {
        $taken = if ($k -lt $Redirections.Count -and $Redirections[$k]) { Get-RedirectionWordCount $Redirections[$k] } else { 0 }
        if ($taken) { $k += $taken - 1; continue }
        $Words[$k]
    }
}

# What a hook does with $Command run from $Cwd, read for its git calls: @{ Refuse = <reason> },
# @{ Unchecked = <why> }, or $null to let it through in silence. Two blocks are the hook's own.
# $Risk is given each git call and answers with what the hook fears of it, or nothing, which passes
# the call unread. $Judge is given a directory the call may run in, that answer and the call, and
# answers @{ Refuse = <reason> }, @{ Unchecked = <why> }, each a sentence, or nothing; what else a
# refusal holds is kept. The walk adds to either the moves that put the call there. A call is
# @{ Subcommand; Rest, its arguments less each redirection; Uncommented, Rest less a comment; Call,
# the call as a reason names it }. -GitBash where Git Bash runs it, the Bash tool: only there is
# `/c/...` a path to `C:/...`. -RefBraces is Split-ShellCommand's. refuse-git-discard.ps1's header
# says how a move, a `!`, a keyword and a redirection are read, and what is not seen.
function Get-GitCallVerdict {
    param([AllowEmptyString()] [string] $Command, [string] $Cwd, [switch] $GitBash, [switch] $RefBraces,
        [Parameter(Mandatory)] [scriptblock] $Risk, [Parameter(Mandatory)] [scriptblock] $Judge)
    $native = { param($p) if ($GitBash) { ConvertFrom-GitBashPath $p } else { $p } }
    if (-not $Command.Trim()) { return @{ Unchecked = 'the tool call held no command' } }
    $words = Split-ShellCommand $Command -GitBash:$GitBash -RefBraces:$RefBraces
    if ($null -eq $words) {
        if ($Command -match '\bgit\b') { return @{ Unchecked = 'its quotes could not be paired, so its git calls could not be read' } }
        return $null
    }
    # The first call that could not be checked, said once the whole command is read: a call after it
    # that $Judge refuses is refused all the same (PR #610's review, finding A).
    $pending = $null
    # Where the shell may stand, one branch each (#572): Dir, or Lost, why it is not known; Pushed,
    # the places a pushd saved; Saved, the places a subshell's `(` keeps for its `)`; Status of the
    # last command run, ok, fail or unknown; Skip, whether the branch skips the command now read,
    # and Depth, the groups it is inside while skipping; Failed, a move that failed, kept only to
    # the end of its and-or list, and FailedIn, the groups open where it failed; Notes, each move
    # that may not have run or was undone; and Last, the last move, which a subshell's `)` names
    # (PR #576's review, finding E: every branch holds it, which strict mode reads).
    $branches = [Collections.Generic.List[hashtable]]::new()
    $branches.Add(@{ Dir = $Cwd; Lost = $null; Pushed = @(); Saved = @(); Status = 'unknown'; Skip = $false; Depth = 0; Failed = $false; FailedIn = 0; Notes = @(); Last = $null })
    $copy = { param($b, $with) $c = $b.Clone(); foreach ($k in $with.Keys) { $c[$k] = $with[$k] }; $c }
    # A result as `!` flips it; one not known stays so. And for each group open, whether a `!`
    # leads it, which flips its result at its end (#582).
    $flipped = @{ ok = 'fail'; fail = 'ok'; unknown = 'unknown' }
    $flips = [Collections.Generic.Stack[bool]]::new()
    $keep = {
        param($list)
        $seen = @{}
        $kept = [Collections.Generic.List[hashtable]]::new()
        foreach ($b in $list) {
            $places = { param($list) (@($list) | ForEach-Object { if ($_) { "$($_.Dir)>$($_.Lost)" } else { '-' } }) -join '|' }
            $key = ($b.Dir, $b.Lost, (& $places $b.Pushed), (& $places $b.Saved), $b.Status, $b.Skip, $b.Depth, $b.Failed) -join "`t"
            if (-not $seen.ContainsKey($key)) { $seen[$key] = $true; $kept.Add($b) }
        }
        , $kept
    }
    # Why a call was judged where it was, naming each move that may not have run or was undone.
    $tells = { param($b, $lead = 'Judged there because') if ($b.Notes) { " $lead $($b.Notes -join '; and ')." } else { '' } }
    $segment = [Collections.Generic.List[string]]::new()
    # Each word of the segment as written where it is a redirection, not quoted, and '' where not
    # (findings B and J).
    $redirections = [Collections.Generic.List[string]]::new()
    $waits = $false
    # Where the segment's first comment word falls, if it holds one (finding P).
    $remark = -1
    foreach ($w in @($words) + @(@{ Op = 'end' })) {
        if (-not $w.ContainsKey('Op')) {
            if ($w.Comment -and $remark -lt 0) { $remark = $segment.Count }
            $segment.Add($w.Word); $redirections.Add($w.Redirection); continue
        }
        # Under the Bash tool, a `!` that leads a command flips its result, and the command runs as
        # without it, each `!` flipping it again (#582); one alone before `(` or `{` flips the
        # group's, at its end. Under the PowerShell tool `!` is pwsh's `-not`, read as a word. The
        # shell keywords that lead a command, `time` with its `-p` and `--`, in any order with
        # `!`, are passed over too, under the Bash tool alone (#588).
        $bang = 0
        $keyword = $false
        $lead = 0
        while ($GitBash -and $lead -lt $segment.Count) {
            if ($segment[$lead] -ceq '!') { $bang++ }
            elseif ($segment[$lead] -cin 'if', 'then', 'else', 'elif', 'while', 'until', 'do', 'time') {
                $keyword = $true
                if ($segment[$lead] -ceq 'time' -and $lead + 1 -lt $segment.Count -and $segment[$lead + 1] -ceq '-p') { $lead++ }
                if ($segment[$lead] -cin 'time', '-p' -and $lead + 1 -lt $segment.Count -and $segment[$lead + 1] -ceq '--') { $lead++ }
            }
            else { break }
            $lead++
        }
        $flip = $bang % 2 -eq 1
        $leadWords = @($segment | Select-Object -First $lead)
        # The assignments that lead a command, as `MSYS_NO_PATHCONV=1 git ...`; not a later one.
        # Under the Bash tool, a redirection before the command, among them or not, with its
        # target (#591): bash runs the command after it. After one, as after an assignment, `!`
        # and a keyword are words, as bash reads them.
        while ($lead -lt $segment.Count) {
            $taken = if ($GitBash -and $redirections[$lead]) { Get-RedirectionWordCount $redirections[$lead] } else { 0 }
            if ($segment[$lead] -match '^\w+=') { $lead++ }
            elseif ($taken) { $lead += $taken }
            else { break }
        }
        $s = @($segment | Select-Object -Skip $lead)
        # Each word of $s as written where it is a redirection, for Remove-Redirection (finding K).
        $sRedirections = [string[]] @($redirections | Select-Object -Skip $lead)
        # How many words after the command's name come before a comment.
        $uncommented = if ($remark -gt $lead) { $remark - $lead - 1 } else { $s.Count }
        $remark = -1
        # Whether a command came before the operator, an assignment alone counted (PR #576's
        # review, finding K).
        $had = $segment.Count -gt 0
        $segment.Clear()
        $redirections.Clear()
        if ($s) {
            # The command as a reason names it, a word holding a path quoted: one flat list, or two
            # words after it are joined as `System.Object[]` (PR #576's review, finding G).
            $written = (@($leadWords | ForEach-Object { "$_ " }) -join '') + ((@($s[0]) + @(@($s | Select-Object -Skip 1) | ForEach-Object { if ($_ -match '[\\/:]') { "'$_'" } else { $_ } })) -join ' ')
            $next = [Collections.Generic.List[hashtable]]::new()
            # The branches that skip the command, whose result `!` does not flip.
            $passed = [Collections.Generic.HashSet[hashtable]]::new()
            $judged = @()
            # The move the command's name is, spelled as here, or '' where it is none. Ordinal, as
            # both shells run a name: -in compares by culture, which skips a zero-width character,
            # and would take `c<U+200B>d`, a command neither shell has, for `cd` (#596).
            $move = ''
            foreach ($name in 'cd', 'chdir', 'pushd', 'sl', 'Set-Location', 'Push-Location', 'popd', 'Pop-Location') {
                if ([string]::Equals($s[0], $name, [StringComparison]::OrdinalIgnoreCase)) { $move = $name }
            }
            # Git Bash's `cd`, `pushd` and `popd` are lowercase alone: `CD` is no command there, and
            # no move (#590).
            $noBashMove = $GitBash -and $move -in 'cd', 'pushd', 'popd' -and -not [string]::Equals($s[0], $move, [StringComparison]::Ordinal)
            foreach ($b in $branches) {
                if ($b.Skip) {
                    $null = $passed.Add($b)
                    # A command skipped is no move, but named as one that may not run, inside a
                    # group skipped whole too (PR #576's review, finding F); one alone ends the
                    # skip, a group's `)` ends its.
                    if ($move -and -not $noBashMove) { $b.Notes = @($b.Notes) + "``$written``, after ``$($b.SkipBy)``, may not run" }
                    if ($b.Depth -eq 0) { $b.Skip = $false }
                    $next.Add($b); continue
                }
                # A move Git Bash has no command for fails there, so where a git call after it runs
                # is not known (PR #564's review, finding J); so is `CD`, so every move test below
                # sees `cd`, `pushd` and `popd` in lowercase under the Bash tool.
                if ($noBashMove -or ($GitBash -and $move -in 'chdir', 'sl', 'Set-Location', 'Push-Location', 'Pop-Location')) {
                    $next.Add((& $copy $b @{ Lost = "``$($s[0])`` is no Git Bash command"; Status = 'unknown'; Notes = @(); Last = $written })); continue
                }
                # A pushd with an option, as `-n` or `+1`, or with none, which swaps the top two;
                # a popd with any; and `cd -` or `cd +`, back or on through the places visited:
                # where each leaves the shell is not followed, so it is not known, and so is the
                # stack a pushd or popd leaves (PR #576's review, finding B, route (b)). Its words
                # are read less a redirection and a comment, a `#` word in quotes no comment
                # (finding P), and the options end at `--`; under the PowerShell tool, pushd and
                # popd are Push-Location and Pop-Location, read as before, `-Path` and `-PassThru`
                # included (finding L). A move with no word the move below takes for its target,
                # of any kind, as a bare `cd`, `pushd` or `Set-Location`, `pushd -- -n`, or
                # `pushd # here`, whose `#` opens a comment, is not known either, by name (finding
                # Q; #582): a bare `cd` in Git Bash goes home, which is not followed. So is a move
                # after a shell keyword, which is not followed (#588).
                $rest = @(Remove-Redirection @($s | Select-Object -Skip 1 | Select-Object -First $uncommented) @($sRedirections | Select-Object -Skip 1 | Select-Object -First $uncommented))
                $dash = [array]::IndexOf([string[]] $rest, '--')
                $opts = if ($dash -ge 0) { @($rest | Select-Object -First $dash) } else { $rest }
                $named = if ($dash -ge 0) { @($rest | Select-Object -Skip ($dash + 1)) } else { @($rest -notmatch '^[-+]') }
                $targets = @($rest | Where-Object { $_ -notlike '-*' })
                $afterKeyword = $keyword -and $move -in 'cd', 'pushd', 'popd'
                if ($afterKeyword -or
                    ($GitBash -and $move -eq 'pushd' -and (-not $named -or @($opts -match '^[-+]'))) -or ($GitBash -and $move -eq 'popd' -and $rest) -or
                    ($move -in 'cd', 'chdir', 'pushd', 'sl', 'Set-Location', 'Push-Location' -and $targets.Count -eq 0) -or
                    ($move -in 'cd', 'chdir', 'sl', 'Set-Location' -and @($rest | Where-Object { $_ -in '-', '+' }))) {
                    $why = if ($afterKeyword) { "``$written`` moves after a shell keyword, which this does not follow" } else { "``$written`` moves where this does not follow" }
                    $stack = if ($move -in 'pushd', 'popd', 'Push-Location') { , @(@{ Dir = $b.Dir; Lost = $why; Notes = @(); By = $written }) } else { , $b.Pushed }
                    $next.Add((& $copy $b @{ Lost = $why; Pushed = $stack; Status = 'unknown'; Notes = @(); Last = $written })); continue
                }
                # popd returns to where the matching pushd started; with none, where it stands is
                # not known (#572).
                if ($move -in 'popd', 'Pop-Location') {
                    $push = if ($move -eq 'popd') { 'pushd' } else { 'Push-Location' }
                    if ($b.Pushed) {
                        $top = $b.Pushed[-1]
                        $next.Add((& $copy $b @{ Dir = $top.Dir; Lost = $top.Lost; Pushed = @($b.Pushed | Select-Object -SkipLast 1); Status = 'ok'
                                    Notes = @($top.Notes) + "``$($s[0])`` returns to where ``$($top.By)`` started"; Last = $written }))
                    }
                    else { $next.Add((& $copy $b @{ Lost = "``$($s[0])`` has no ``$push`` before it in the command"; Status = 'unknown'; Notes = @(); Last = $written })) }
                    continue
                }
                # A move to a literal directory lasts for what follows it, where it runs. One to a
                # whole path says where the session stands again after a lost move; a relative one
                # does not (PR #564's review, finding N). Where it fails, the shell stays: that
                # branch is kept for an `||` after it, and dropped at the and-or list's end.
                if ($move -in 'cd', 'chdir', 'pushd', 'sl', 'Set-Location', 'Push-Location') {
                    # A relative move keeps the notes of how the branch got where it moves from; a
                    # move to a whole path says where it stands, and drops them (finding F).
                    $moved = & $copy $b @{ Status = 'ok'; Failed = $false }
                    if ($move -in 'pushd', 'Push-Location') { $moved.Pushed = @($b.Pushed) + @{ Dir = $b.Dir; Lost = $b.Lost; Notes = $b.Notes; By = $written } }
                    # An empty target, as `cd ''`, leaves the shell where it is.
                    $target = $targets[0]
                    if ($target -and $target -notmatch '[$*?%]') {
                        $nativeTarget = & $native $target
                        $moved.Dir = [IO.Path]::GetFullPath($nativeTarget, $b.Dir)
                        if ([IO.Path]::IsPathFullyQualified($nativeTarget)) { $moved.Lost = $null; $moved.Notes = @() }
                    }
                    # After `!`, a move made fails, so what follows `||` runs where it moved, and a
                    # move that failed runs what follows `&&` (#582).
                    if ($flip) { $moved.Notes = @($moved.Notes) + "``$written`` is read as made, its result flipped by ``!``" }
                    $moved.Last = $written
                    $next.Add($moved)
                    $next.Add((& $copy $b @{ Status = 'fail'; Failed = $true; FailedIn = @($b.Saved).Count; Notes = @($b.Notes) + "``$written``, before ``$(if ($flip) { '&&' } else { '||' })``, may fail" }))
                    continue
                }
                $b.Status = 'unknown'
                if ($s[0] -match '^(.*[\\/])?git(\.exe)?$') { $judged += $b }
                $next.Add($b)
            }
            if ($flip) { foreach ($b in $next) { if (-not $passed.Contains($b)) { $b.Status = $flipped[$b.Status] } } }
            if ($judged) {
                $i = 1
                $atPath = $null
                # A redirection among git's options, with its target, is the shell's, as in
                # `git 2>/dev/null reset` (PR #610's review, finding C).
                while ($i -lt $s.Count) {
                    $taken = if ($i -lt $sRedirections.Count -and $sRedirections[$i]) { Get-RedirectionWordCount $sRedirections[$i] } else { 0 }
                    if ($taken) { $i += $taken; continue }
                    if ($s[$i] -notlike '-*') { break }
                    if ($s[$i] -match '^--(git-dir|work-tree)') { $pending ??= "``git $($s[$i])`` names its repository, and this reads only the directory a git call runs in"; $i = $s.Count; break }
                    if ($s[$i] -cnotin '-C', '-c') { $i++; continue }
                    # The operand of -C or -c is the next word that is no redirection, as in
                    # `git -C 2>/dev/null . reset` (PR #610's review, turn 2, Codex 6).
                    $operand = $i + 1
                    while ($operand -lt $sRedirections.Count -and $sRedirections[$operand]) { $operand += Get-RedirectionWordCount $sRedirections[$operand] }
                    if ($s[$i] -ceq '-C' -and $operand -lt $s.Count) { $atPath = @($atPath) + (& $native $s[$operand]) }
                    $i = $operand + 1
                }
                $git = $feared = $null
                if ($i -lt $s.Count) {
                    $after = @($s | Select-Object -Skip ($i + 1))
                    $afterRedirections = @($sRedirections | Select-Object -Skip ($i + 1))
                    $git = @{
                        Subcommand = $s[$i]
                        Rest = [string[]] @(Remove-Redirection $after $afterRedirections)
                        Uncommented = [string[]] @(Remove-Redirection @($after | Select-Object -First ([Math]::Max(0, $uncommented - $i))) $afterRedirections)
                        Call = "git $(@($s | Select-Object -Skip $i) -join ' ')"
                    }
                    $feared = & $Risk $git
                }
                if ($feared) {
                    $unchecked = $null
                    foreach ($b in $judged) {
                        $at = $b.Dir
                        # A whole path after -C says where the call runs, a lost move or not.
                        $known = -not $b.Lost
                        foreach ($p in @($atPath | Where-Object { $_ })) {
                            $at = [IO.Path]::GetFullPath($p, $at)
                            if ([IO.Path]::IsPathFullyQualified($p)) { $known = $true }
                        }
                        if (-not $known) { $unchecked ??= "$($b.Lost), so where ``$($git.Call)`` runs after it could not be told.$(& $tells $b 'It may run there because')"; continue }
                        $got = & $Judge $at $feared $git
                        if (-not $got) { continue }
                        if ($got.ContainsKey('Unchecked')) { $unchecked ??= "$($got.Unchecked)$(& $tells $b 'It may run there because')"; continue }
                        # A refusal names the moves of each branch judged at this place, so a move
                        # skipped is named beside one that ran (finding F).
                        $here = @{ Notes = @($judged | Where-Object { $_.Dir -eq $b.Dir -and $_.Lost -eq $b.Lost } | ForEach-Object { $_.Notes } | Select-Object -Unique) }
                        $got.Refuse += & $tells $here
                        return $got
                    }
                    if ($unchecked) { $pending ??= $unchecked.TrimEnd('.') }
                }
            }
            $branches = & $keep $next
        }
        # What the operator does to each branch. The end of an and-or list drops a failed move's
        # branch: a move that fails is not read (#572's brief), only an `||` that answers one.
        $op = $w.Op
        # A line break straight after `&&` or `||` goes on with the and-or list, in either shell:
        # it ends no skip (PR #576's review, finding C). One after a command, an assignment alone
        # too, ends the list (finding K).
        if ($op -eq "`n" -and -not $had -and $waits) { continue }
        $waits = $op -in '&&', '||'
        if ($op -in '(', '{') { $flips.Push($flip) }
        # A `)` or `}` with none open, which neither shell runs, flips nothing.
        $flipGroup = $false
        if ($op -in ')', '}') { $null = $flips.TryPop([ref] $flipGroup) }
        $next = [Collections.Generic.List[hashtable]]::new()
        foreach ($b in $branches) {
            if ($op -in '(', '{') {
                if ($b.Skip) { $b.Depth++ }
                elseif ($op -eq '(' -and $GitBash) { $b.Saved = @($b.Saved) + , @{ Dir = $b.Dir; Lost = $b.Lost; Pushed = $b.Pushed; Notes = $b.Notes } }
                else { $b.Saved = @($b.Saved) + , $null }
                $next.Add($b); continue
            }
            if ($op -in ')', '}') {
                if ($b.Skip) {
                    if ($b.Depth -gt 0) { $b.Depth-- }
                    if ($b.Depth -eq 0) { $b.Skip = $false }
                    $next.Add($b); continue
                }
                # A branch that ran the group has its result flipped by a `!` before it; one that
                # skipped it whole, above, has not.
                $open = @($b.Saved).Count
                if ($flipGroup) {
                    $b = & $copy $b @{ Status = $flipped[$b.Status] }
                    # A move that failed in the group is answered by the other operator once the
                    # group's result is flipped (PR #587's review, finding C); one that failed
                    # before the group is not (finding J).
                    if ($b.Failed -and $b.FailedIn -ge $open) {
                        $n = @($b.Notes)
                        for ($i = $n.Count - 1; $i -ge 0; $i--) {
                            if ($n[$i] -match ', before `(&&|\|\|)`, may fail$') {
                                $other = if ($Matches[1] -eq '&&') { '||' } else { '&&' }
                                $n[$i] = $n[$i] -replace '`(&&|\|\|)`, may fail$', "``$other``, may fail"
                                break
                            }
                        }
                        $b.Notes = $n
                    }
                }
                if (@($b.Saved).Count) {
                    $was = @($b.Saved)[-1]
                    $b.Saved = @($b.Saved | Select-Object -SkipLast 1)
                    # A subshell's moves end at its `)`, under the Bash tool (#572), and so does a
                    # push made in it, which may not move at all (PR #576's review, finding A).
                    if ($was -and ($was.Dir -ne $b.Dir -or $was.Lost -ne $b.Lost)) {
                        $note = if ($b.Last) { "``$($b.Last)`` ends with its subshell, at the ``)``" } else { 'a move inside parentheses ends with its subshell, at the `)`' }
                        $b = & $copy $b @{ Dir = $was.Dir; Lost = $was.Lost; Pushed = $was.Pushed; Notes = @($was.Notes) + $note }
                    }
                    elseif ($was) { $b = & $copy $b @{ Pushed = $was.Pushed } }
                }
                # A move that failed in the group failed, once it ends, in the group around it.
                if ($open -and $b.FailedIn -ge $open) { $b = & $copy $b @{ FailedIn = $open - 1 } }
                $next.Add($b); continue
            }
            if ($b.Skip -and $b.Depth -gt 0) { $next.Add($b); continue }
            if ($op -in '&&', '||') {
                $runs = if ($op -eq '&&') { 'ok' } else { 'fail' }
                if ($b.Status -eq 'unknown') {
                    $next.Add((& $copy $b @{ Status = $runs; Skip = $false }))
                    $next.Add((& $copy $b @{ Status = $(if ($runs -eq 'ok') { 'fail' } else { 'ok' }); Skip = $true; SkipBy = $op }))
                }
                else { $b.Skip = $b.Status -ne $runs; $b.SkipBy = $op; $next.Add($b) }
                continue
            }
            # `;`, `&`, `|` and a line break end the and-or list; the next command runs anyway.
            if ($b.Failed) { continue }
            $b.Skip = $false
            $next.Add($b)
        }
        $branches = & $keep $next
        if (@($branches).Count -gt 64) { return @{ Unchecked = 'its moves branch more ways than this follows' } }
        if (-not @($branches).Count) { break }
    }
    if ($pending) { @{ Unchecked = $pending } } else { $null }
}

# Only when run as a script. Dot-sourced, InvocationName is '.', and a caller's own -SelfTest is
# not this one. No param block, because dot-sourcing one would overwrite the caller's $SelfTest.
if ($MyInvocation.InvocationName -ne '.' -and $args -contains '-SelfTest') {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'
    # Each: the matcher, the tool, and whether the hook is started for it.
    $cases = @(
        @('Bash|PowerShell', 'Bash', $true),
        @('Bash|PowerShell', 'PowerShell', $true),
        @('Bash', 'Bash', $true),
        @('Bash', 'PowerShell', $false),
        @('PowerShell', 'Bash', $false),
        @('Bash, PowerShell', 'PowerShell', $true),
        @(' Bash | PowerShell ', 'Bash', $true),
        @('Edit|Write|PowerShell,Bash', 'Bash', $true),
        @('BashOutput|PowerShell', 'Bash', $false),
        @('BashOutput|PowerShell', 'PowerShell', $true),
        @('Bash|PowerShellScript', 'PowerShell', $false),
        @('bash|powershell', 'Bash', $false),
        @('Edit|Write', 'PowerShell', $false),
        @('*', 'PowerShell', $true),
        @('', 'Bash', $true),
        @($null, 'PowerShell', $true),
        @(' ', 'Bash', $false),
        @('.*', 'PowerShell', $true),
        @('Bash.*', 'Bash', $true),
        @('Bash.*', 'PowerShell', $false),
        @('BashOutput.*', 'Bash', $false),
        @('Shell$', 'PowerShell', $true),
        @('Shell$', 'Bash', $false),
        @('^(Bash|PowerShell)$', 'PowerShell', $true),
        @('^Bash$|^PowerShell$', 'Bash', $true),
        @('^bash$', 'Bash', $false),
        @('Edit.*', 'NotebookEdit', $true),
        @('^Notebook', 'NotebookEdit', $true),
        @('mcp__memory', 'mcp__memory__create_entities', $false),
        @('mcp__memory__.*', 'mcp__memory__create_entities', $true),
        @('(Bash', 'Bash', $false),
        @("Bash|PowerShell`n", 'Bash', $true),
        @("Bash|PowerShell`n", 'PowerShell', $false)
    )
    $failures = 0
    $n = 0
    $total = $cases.Count + 8
    foreach ($c in $cases) {
        $n++
        $ok = (Test-HookMatcher -Matcher $c[0] -Tool $c[1]) -eq $c[2]
        Write-Host ("self-test {0}/{1}: {2} {3} for {4} -- {5}" -f $n, $total,
            $(if ($null -eq $c[0]) { 'no matcher' } else { "matcher ``$($c[0] -replace '\n', '\n')``" }),
            $(if ($c[2]) { 'starts the hook' } else { 'does not start the hook' }), $c[1], $(if ($ok) { 'ok' } else { 'FAILED' }))
        if (-not $ok) { $failures++ }
    }
    $n++
    $gaps = { param($json) @(Get-UnstartedShellTool -Entry ($json | ConvertFrom-Json)) -join ',' }
    $ok = (& $gaps '{"matcher":"Bash|PowerShell","hooks":[]}') -eq '' -and (& $gaps '{"hooks":[]}') -eq '' -and
        (& $gaps '{"matcher":"Bash","hooks":[]}') -eq 'PowerShell' -and (& $gaps '{"matcher":"PowerShell","hooks":[]}') -eq 'Bash' -and
        (& $gaps '{"matcher":"Edit|Write","hooks":[]}') -eq 'Bash,PowerShell' -and
        (& $gaps '{"matcher":["Bash","PowerShell"],"hooks":[]}') -eq 'Bash,PowerShell'
    Write-Host ("self-test {0}/{1}: an entry names the shell tools its matcher leaves out, both where the matcher is no string, and none where it has no matcher -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
    if (-not $ok) { $failures++ }
    $n++
    # Each: the path, the platform, and what is read. A platform of $null names none, so the
    # function's default, this platform's, is read: on Windows as there, elsewhere as written.
    $paths = @(
        @('/c/src/x', $true, 'c:/src/x'), @('/D/x y', $true, 'D:/x y'), @('/c', $true, 'c:/'), @('/c/', $true, 'c:/'),
        @('/c/src/x', $false, '/c/src/x'), @('/cc/x', $true, '/cc/x'), @('/usr/bin', $true, '/usr/bin'),
        @('C:/src', $true, 'C:/src'), @('src/c/x', $true, 'src/c/x'), @('', $true, ''), @("/c/a`n", $true, "/c/a`n"),
        @('/c/src/x', $null, $(if ($IsWindows) { 'c:/src/x' } else { '/c/src/x' }))
    )
    $read = { param($p) if ($null -eq $p[1]) { ConvertFrom-GitBashPath -Path $p[0] } else { ConvertFrom-GitBashPath -Path $p[0] -Windows $p[1] } }
    $wrong = @($paths | Where-Object { (& $read $_) -cne $_[2] } |
            ForEach-Object { "'$($_[0])' on Windows $($_[1] ?? "(none named, so $IsWindows)"): '$(& $read $_)', not '$($_[2])'" })
    $ok = -not $wrong
    Write-Host ("self-test {0}/{1}: a Git Bash path, /c and /c/..., is read as c:/... on Windows and as written elsewhere; /cc/x, /usr/bin and a relative or drive path as written -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
    if (-not $ok) { $failures++; $wrong | ForEach-Object { Write-Host "    $_" } }
    # Get-HookWiring, on settings files written to a scratch file. Each case gives what it read,
    # or the throw.
    $file = Join-Path ([IO.Path]::GetTempPath()) "hook-matcher-$([guid]::NewGuid().ToString('N').Substring(0, 8)).json"
    $wiring = {
        param([string] $json, [string] $event = 'PreToolUse')
        Set-Content -LiteralPath $file -Value $json
        try { Get-HookWiring -Path $file -Event $event -Script 'the-hook.ps1' } catch { @{ Entries = @(); Command = "threw: $($_.Exception.Message)" } }
    }
    try {
        $n++
        $noHooks = & $wiring '{"permissions":{}}'
        $noEvent = & $wiring '{"hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"pwsh -File the-hook.ps1"}]}]}}'
        $noName = & $wiring '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"echo other"},{"type":"prompt"}]},{"matcher":"Bash"}]}}'
        $ok = -not $noHooks.Entries -and $noHooks.Command -ceq '' -and -not $noEvent.Entries -and $noEvent.Command -ceq '' -and
            -not $noName.Entries -and $noName.Command -ceq ''
        Write-Host ("self-test {0}/{1}: a settings file with no hooks key, one with no key for the event, and one whose entries name another script or have no command, wire none, and none throws -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
        if (-not $ok) { $failures++; foreach ($r in $noHooks, $noEvent, $noName) { Write-Host "    $(@($r.Entries).Count) entries, command '$($r.Command)'" } }
        $n++
        $second = & $wiring '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"echo other"}]},{"matcher":"Bash|PowerShell","hooks":[{"type":"command","command":"echo first"},{"type":"command","command":"pwsh -File scripts/the-hook.ps1"}]}]}}'
        $ok = @($second.Entries).Count -eq 1 -and $second.Entries[0].matcher -ceq 'Bash|PowerShell' -and $second.Command -ceq 'pwsh -File scripts/the-hook.ps1'
        Write-Host ("self-test {0}/{1}: the wiring is the entry whose command names the script, not the first entry, and its command is the one that names it, not the entry's first -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
        if (-not $ok) { $failures++; Write-Host "    $(@($second.Entries).Count) entries, command '$($second.Command)'" }
        $n++
        $split = & $wiring '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"pwsh -File scripts/the-hook.ps1"}]},{"matcher":"PowerShell","hooks":[{"type":"command","command":"pwsh -File scripts/the-hook.ps1"}]}]}}'
        $gapsSplit = @(Get-UnstartedShellTool -Entry $split.Entries)
        $ok = @($split.Entries).Count -eq 2 -and -not $gapsSplit -and $split.Command -ceq 'pwsh -File scripts/the-hook.ps1' -and
            (Get-EntryMatcher $split.Entries) -ceq '`Bash`, `PowerShell`'
        Write-Host ("self-test {0}/{1}: a wiring of two entries naming the script, matcher Bash and matcher PowerShell, is read whole and starts the hook for both shell tools -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
        if (-not $ok) { $failures++; Write-Host "    $(@($split.Entries).Count) entries, unstarted: $($gapsSplit -join ', ')" }
        $n++
        $session = & $wiring '{"hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"pwsh -File the-hook.ps1 -Root ."}]}]}}' 'SessionStart'
        $noArray = & $wiring '{"hooks":{"PreToolUse":{"matcher":"Bash","hooks":[{"type":"command","command":"pwsh -File the-hook.ps1"}]}}}'
        $ok = @($session.Entries).Count -eq 1 -and $session.Command -ceq 'pwsh -File the-hook.ps1 -Root .' -and -not $noArray.Entries -and
            @(Get-UnstartedShellTool -Entry @()).Count -eq 2
        Write-Host ("self-test {0}/{1}: the event is the one given, SessionStart read as PreToolUse is; an event that is no list of entries wires none; no entries start neither shell tool -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
        if (-not $ok) { $failures++; Write-Host "    session: '$($session.Command)', not a list: '$($noArray.Command)'" }
        $n++
        # The name is the file's whole name: a longer name holding it, or a backup of it, is
        # another script, and its entry's matcher is not this hook's. Those entries come first,
        # so a name matched inside another would be taken as the command.
        $longer = & $wiring '{"hooks":{"PreToolUse":[{"matcher":"PowerShell","hooks":[{"type":"command","command":"pwsh -File scripts/my-the-hook.ps1"}]},{"matcher":"PowerShell","hooks":[{"type":"command","command":"pwsh -File scripts/the-hook.ps1.bak"}]},{"matcher":"Bash","hooks":[{"type":"command","command":"pwsh -File \"vendor\\tools\\scripts\\the-hook.ps1\" -Root ."}]}]}}'
        $gapsLonger = @(Get-UnstartedShellTool -Entry $longer.Entries) -join ','
        $ok = @($longer.Entries).Count -eq 1 -and $longer.Command -ceq 'pwsh -File "vendor\tools\scripts\the-hook.ps1" -Root .' -and $gapsLonger -ceq 'PowerShell'
        Write-Host ("self-test {0}/{1}: a command names the script by its whole file name, after a slash, a backslash or a space; my-the-hook.ps1 and the-hook.ps1.bak name another, whose entry starts nothing for it -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
        if (-not $ok) { $failures++; Write-Host "    $(@($longer.Entries).Count) entries, command '$($longer.Command)', unstarted: $gapsLonger" }
        $n++
        # The self-tests run Command alone, so an entry whose command naming the script is another
        # is not the wiring they ran, and its matcher starts nothing for it.
        $other = & $wiring '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"pwsh -File scripts/the-hook.ps1"}]},{"matcher":"PowerShell","hooks":[{"type":"command","command":"echo scripts/the-hook.ps1"}]}]}}'
        $gapsOther = @(Get-UnstartedShellTool -Entry $other.Entries) -join ','
        $ok = @($other.Entries).Count -eq 1 -and $other.Command -ceq 'pwsh -File scripts/the-hook.ps1' -and $gapsOther -ceq 'PowerShell'
        Write-Host ("self-test {0}/{1}: an entry whose command naming the script is not the command the wiring runs is not read as wiring it, so its matcher starts no tool -- {2}" -f $n, $total, $(if ($ok) { 'ok' } else { 'FAILED' }))
        if (-not $ok) { $failures++; Write-Host "    $(@($other.Entries).Count) entries, command '$($other.Command)', unstarted: $gapsOther" }
    }
    finally { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue }
    Write-Host ''
    if ($failures) { Write-Host "FAILED - self-test: $failures of $total case(s) did not hold."; exit 1 }
    Write-Host "OK - self-test passed: all $total cases."
    exit 0
}
