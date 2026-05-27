#!/usr/bin/env bash
# agy-pipe — feed a prompt to `agy --print` via stdin and surface the result
# with a hard timeout. Works around the hang we observed when very long
# prompts are passed as a command-line argument ($'…') to `agy --print`.
#
# Usage:
#   agy-pipe.sh                     # read prompt from stdin, default 180s timeout
#   agy-pipe.sh 90                  # 90-second timeout
#   AGY_BIN=/path/to/agy agy-pipe.sh
#   AGY_MODEL='Gemini 3.5 Flash' agy-pipe.sh   # override default model
#
# Default model: Gemini 3.5 Flash (newest 3.5-line reasoning model). Override
# with AGY_MODEL — accepted values include any string `agy` recognises, e.g.
# 'Gemini 3.5 Flash', 'Gemini 3.1 Pro', 'Claude Sonnet 4.6', etc.
#
# Exit codes mirror agy's: 0 = success, 124 = timeout, anything else = agy failure.

set -euo pipefail

TIMEOUT_SEC="${1:-180}"
AGY_BIN="${AGY_BIN:-agy}"
AGY_MODEL="${AGY_MODEL:-Gemini 3.5 Flash}"

if ! command -v "$AGY_BIN" >/dev/null 2>&1; then
  echo "agy-pipe: '$AGY_BIN' not on PATH. Install Antigravity CLI or set AGY_BIN." >&2
  exit 127
fi

# Buffer stdin so we can confirm we actually received a prompt.
TMP="$(mktemp -t agy-pipe.XXXXXX)"
trap 'rm -f "$TMP"' EXIT
cat > "$TMP"

if [[ ! -s "$TMP" ]]; then
  echo "agy-pipe: empty prompt on stdin." >&2
  exit 64
fi

# `gtimeout` from coreutils (brew install coreutils) gives us a hard wall-clock
# guard even if agy's internal --print-timeout hangs. Fall back to plain agy
# if neither timeout binary is present.
TIMEOUT_BIN=""
if command -v gtimeout >/dev/null 2>&1; then
  TIMEOUT_BIN="gtimeout"
elif command -v timeout >/dev/null 2>&1; then
  TIMEOUT_BIN="timeout"
fi

# We always pass agy's own --print-timeout too so it bails internally before
# the shell hammer falls — produces a cleaner error message.
INTERNAL_TIMEOUT="${TIMEOUT_SEC}s"

if [[ -n "$TIMEOUT_BIN" ]]; then
  "$TIMEOUT_BIN" --kill-after=5 "$TIMEOUT_SEC" \
    "$AGY_BIN" --print --model "$AGY_MODEL" \
      --print-timeout "$INTERNAL_TIMEOUT" --dangerously-skip-permissions \
    < "$TMP"
else
  "$AGY_BIN" --print --model "$AGY_MODEL" \
    --print-timeout "$INTERNAL_TIMEOUT" --dangerously-skip-permissions \
    < "$TMP"
fi
