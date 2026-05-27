---
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/agy-pipe.sh:*), Bash(cat:*), Read, Write
description: Run a multi-persona strategic review (Biz / Eng / Dev) through Antigravity (`agy`, Gemini 3) on a topic or PR
---

You are running a **multi-persona strategic review** through Antigravity (`agy`, Gemini 3). The model is asked to reply *as* three personas in sequence, then converge on a recommendation.

**User arg:** $ARGUMENTS — the topic / question / PR context to review. Required; if empty, ask the user for one before continuing.

### Step 1 — Compose the prompt

Write a file at `/tmp/agy-personas-prompt.md`:

```
3 personas, ≤120 words each. Markdown only. Be terse.

Topic: $ARGUMENTS

For each persona, respond with:
## PERSONA: <name>
**Verdict:** <one word, e.g. SHIP / FIX / DEFER / OTHER>
**Why (≤120 words):** <reasoning>
**Top risk:** <one line>

Personas, in order:
1. Product / Business PM — value to customers, time-to-market, opportunity cost.
2. Senior Backend Engineer — architectural soundness, technical debt, correctness.
3. Tech Lead / EM — velocity, risk to the team's other commitments, shipping cadence.

End with:
**Synthesis (3-5 lines):** the path forward the three personas converge on.
```

If the topic implies a diff (e.g. "this PR", "the migration", "current branch") AND you can fetch one via `git diff` or `gh pr diff`, append the diff (capped at 2500 lines) to the prompt under a `### Diff` heading.

### Step 2 — Run agy

```
${CLAUDE_PLUGIN_ROOT}/scripts/agy-pipe.sh 240 < /tmp/agy-personas-prompt.md > /tmp/agy-personas.out
```

If the wrapper exits 124 (timeout), retry once with a tighter prompt cap (≤80 words per persona, no diff). Otherwise tell the user agy is unreachable.

### Step 3 — Surface

Read `/tmp/agy-personas.out` and quote the three **Verdicts** + **Synthesis** inline. Do NOT paraphrase — quote.

If the user is in a feature branch, also save the full output to `internal-docs/<feature>/reviews/<YYYY-MM-DD-HHMM>-agy-personas.md` for the durable record. Skip this if there's no obvious feature dir.

### Don'ts

- Don't replace agy's persona output with your own analysis. The whole point is a *second* opinion.
- Don't run `agy` directly with the prompt as a CLI arg — that hangs on long inputs. Always go through `${CLAUDE_PLUGIN_ROOT}/scripts/agy-pipe.sh`.
- Don't gloss over disagreements between the three personas — surface them as decision points the user should weigh in on.
