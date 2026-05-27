---
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/agy-pipe.sh:*), Bash(git diff:*), Bash(git log:*), Bash(git show:*), Bash(cat:*), Read
description: Get a second-opinion code review from Google Antigravity (`agy`, Gemini 3) on the current diff or a referenced PR / commit range
---

You are running a one-shot **second-opinion review** through Antigravity (`agy` CLI, Gemini 3).

**User arg:** $ARGUMENTS (may be empty, a base branch, a commit SHA, a PR number, or free-form review focus)

### Step 1 — Determine review scope

If `$ARGUMENTS` matches `^#?\d+$` (a PR number) — fetch the diff with `gh pr diff <n>`.
If it matches a git ref / SHA / `<base>..<head>` — use `git diff <ref>`.
Otherwise default to staged + unstaged uncommitted changes (`git diff HEAD`).
If no diff exists, tell the user and stop.

### Step 2 — Build the prompt

Compose a short Markdown prompt for `agy`:

```
You are doing a code review. Focus on:
- Real bugs (incorrect logic, race conditions, security issues)
- Architecture concerns (coupling, abstraction smell, premature optimization)
- Diff-level issues only — don't speculate about files you can't see
- Be terse; assign each finding a severity (P0/P1/P2/P3)

Repo context: <one-line summary if known, e.g. "Django backend, ClickHouse 25.3 spans migration">

Diff:
<paste diff here, capped at ~3000 lines — truncate larger diffs and tell agy>

Output format:
## Verdict
SHIP / FIX BEFORE MERGE / NEEDS-REVISION

## Findings
- [P0] <title> — <file:line>
  <why>
- [P1] ...

## Synthesis
<2-3 lines>
```

### Step 3 — Pipe through the wrapper

Run via Bash:

```
cat /tmp/agy-review-prompt.md | ${CLAUDE_PLUGIN_ROOT}/scripts/agy-pipe.sh 240 > /tmp/agy-review.out
```

If `agy-pipe.sh` exits with 124, the call timed out. Try once more with a shorter prompt (cap the diff at 1500 lines). If it still times out, tell the user agy is unreachable and offer to fall back to a Claude-side review.

### Step 4 — Surface findings

Read `/tmp/agy-review.out`. Restate the **Verdict** and the **P0/P1** findings inline in your reply (don't dump the full file). Save the full output to `internal-docs/<topic>/reviews/<YYYY-MM-DD-HHMM>-agy-review.md` IF the user is in a repo that has such a path. Otherwise just print to chat.

### Don'ts

- Don't paraphrase findings — quote them so the file:line links are clickable.
- Don't ignore agy's verdict because Claude disagrees. If you disagree, say so explicitly: "agy flagged X as P0; my read is …".
- Don't call `agy` directly via `agy --print "$(cat …)"` — that's the hang foot-gun the wrapper exists to avoid.
