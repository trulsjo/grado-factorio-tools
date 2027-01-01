---
prefix: gft
max-line-length: 100
---

# Review panel

The agents that review this repository's pull requests, through the `review-panel` skill: each in a
Herdr app space `gft-<agent>`, working in its own worktree beside the checkout,
`grado-factorio-tools-panel/<agent>`, detached at `origin/main`. `panel.py up` starts what is not
running.

| Agent | Command | Clear | Letter |
|---|---|---|---|
| codex | `codex --no-daemon` | `/clear` | `c` |
| antigravity | `agy` | `/clear` | `a` |
| fable | `claude --model claude-fable-5-2` | `/clear` | `f` |

- **Agent**: the space's suffix and the answer file's name; `a-z`, `0-9`, `-` and `_`.
- **Command**: the bare command with its model; the app wraps it in `pwsh -NoExit -Command`.
  Codex needs `--no-daemon`, or its commands run outside hc.
- **Clear**: what `panel.py reset` sends to start a new conversation; empty means `/clear`. A clear
  keeps the program and its model: after editing a Command, run `panel.py up --restart`.
- **Letter**: what stands in front of the name of each of that reviewer's findings, which is `B<n>`
  or `P<n>` as in [the brief](review-brief.md)'s *Findings*: `cB1` is a bug finding of codex's
  (#506). `panel.py` reads a row's first three cells alone, so this column stays last. Until
  trulsjo/claude-skills-personal#203 the skill has a reviewer number its answer 1, 2, 3, so the
  session names each finding as it lines the answers up and keeps its number: `B` for one on what a
  script or a command does, `P` for one on prose. Codex's 3 is then `cB3` or `cP3`, though it may be
  the first of its kind: the number counts the answer's findings, not each review's from 1, as the
  brief has it (Truls, 2027-01-01, in
  [a comment on PR #692](https://github.com/trulsjo/grado-factorio-tools/pull/692#issuecomment-8286744396)).
  A turn to codex says both, as
  `--not-fixed "cB3, its 3: <why>"`. A row of the line-up may hold more than one reviewer's finding,
  and has a letter of its own, `A`, `B` and on. Until that ticket lands, the row's letter stands for
  every finding in it: in a fix commit, as "PR #692's review, finding A", in the session's messages
  and in the review comment (Truls, the same day and comment). A turn still gives a finding's name.
- **max-line-length**, in the frontmatter: 100, the limit the `refuse-pr-body.ps1` hook holds pull
  request bodies, issues and comments to (`.claude/settings.json`). A line `switch_ids.py` would
  change past it stops the switch, which names each such line, writes nothing and exits 1: rewrap
  or reword, and run it again. It never rewraps, and does not measure fenced code blocks, table
  rows or lines it leaves unchanged (#515).

Codex's sandbox starts `pwsh` 7 from the MSI install, `C:\Program Files\PowerShell\7`, and not
from the Microsoft Store's, which it cannot reach. On a machine with the Store copy alone, Codex's
shell is Windows PowerShell 5.1: a finding of its that hangs on how PowerShell behaves is then
confirmed by another reviewer's run or the session's own.
