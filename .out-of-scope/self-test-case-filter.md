# Running one self-test case, or one half, by name

A script's `-SelfTest` runs all its cases, and all its halves where it hands them to
`Invoke-SelfTestHalves`. It takes no filter that runs one by its title or name, and
`revert-run.ps1` judges each revert by the whole self-test. Truls ruled a filter out on
2026-11-17, closing #507, and again on 2026-12-26, closing #580.

## What was asked

#507, from the retro of PR #499, asked for a `-Case <title>` filter on the self-test runners, which
a revert list would pass through an entry's `Args`, so that a revert aimed at one case runs only
that case. In PR #499's session the session's own revert runs took 274, 342, 419 and 1226 s, by
the seconds each command printed, while the question each answered needed one case.

#580 asked for a `-Half <name>` on `Invoke-SelfTestHalves`, which each gate's `-SelfTest` would
pass through. It came from a retro in trulsjo/realistic-fusion-refreshed, whose pin of these tools
was `a5a905c` on 2026-12-08, by the ticket. Its reason was not time: a pull request had shown one
half failing by a throwaway runner, and its reviewers could not run those results again.

## Why it is out of scope

- The cost #507 names is wall time, not a wrong result.
- A revert narrowed to one case or half can pass where another of the same self-test would have
  failed it, so the narrowed run says less than the whole one: the judgement `revert-run.ps1` gives
  would weaken.
- The filter would be added to every script's self-test runner, a change across the repository for
  the time it saves. #580's would be passed through by each gate.
- What #580 needs is there without it. A revert list and one `revert-run.ps1` command can be run
  again by anyone at the same commit, and the row names the half that failed. Measured on
  2026-12-26 with the tools at `44547f4`, on a scratch gate of three halves:
  `-SelfTest half 'product' FAILED: the product is wrong`. In a repository that holds the tools as
  a submodule, the run is given `-Copy`, a clone with the submodule filled (#665).

A request that answers the second point, a narrowed run that cannot pass where the whole would
fail, reopens the question.

## Prior requests

- #507: "Let a self-test run one case, for a revert that needs only that case"
- #580: "Let a gate's -SelfTest run a single half by name"
