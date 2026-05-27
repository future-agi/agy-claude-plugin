---
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/agy-pipe.sh:*), Bash(cat:*), Read
description: One-shot Q&A through Antigravity (`agy`, Gemini 3). Free-form, no review scaffolding.
---

Pipe `$ARGUMENTS` through `${CLAUDE_PLUGIN_ROOT}/scripts/agy-pipe.sh` with a 180-second timeout. Print the response.

If `$ARGUMENTS` is empty, ask the user for a question first.

### Steps

1. Write `$ARGUMENTS` (verbatim) to `/tmp/agy-ask-prompt.txt`.
2. Run:
   ```
   ${CLAUDE_PLUGIN_ROOT}/scripts/agy-pipe.sh 180 < /tmp/agy-ask-prompt.txt
   ```
3. Print the response. Don't paraphrase, don't summarize.
4. If the wrapper exits 124, tell the user the call timed out and offer to (a) retry with a shorter prompt or (b) fall back to your own answer.

This is the lowest-friction way to get a Gemini-3 second opinion mid-task. Use it for: "is this approach right?", "what would you do differently?", "give me the counter-argument".
