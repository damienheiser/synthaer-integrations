#!/usr/bin/env bash
# context-compact.sh — Build a context pack and save a snapshot.
#
# Usage:
#   ./context-compact.sh [options]
#
# Options:
#   --session <id>     Session ID (or uses SYNTHAER_SESSION_ID)
#   --max-tokens <n>   Token budget (default: 128000)
#   --query <text>     Semantic query to focus context
#   --agent <name>     Agent name (default: cli-agent)
#   --json             Output raw JSON
#
# Examples:
#   ./context-compact.sh --max-tokens 32000
#   ./context-compact.sh --query "authentication" --json

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../importers/lib/aakt-rest.sh"
_aakt_check_auth

SESSION_ID="${SYNTHAER_SESSION_ID:-}"
MAX_TOKENS=128000
QUERY=""
AGENT_NAME="cli-agent"
RAW_JSON=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --session)    SESSION_ID="$2"; shift 2 ;;
    --max-tokens) MAX_TOKENS="$2"; shift 2 ;;
    --query)      QUERY="$2"; shift 2 ;;
    --agent)      AGENT_NAME="$2"; shift 2 ;;
    --json)       RAW_JSON=true; shift ;;
    -h|--help)
      sed -n '2,/^$/p' "$0" | sed 's/^# //' | sed 's/^#//'
      exit 0
      ;;
    *) echo "ERROR: Unknown argument: $1" >&2; exit 1 ;;
  esac
done

echo "Building context pack (budget: $MAX_TOKENS tokens)..."

# Build the context pack
context=$(aakt_context_build "$SESSION_ID" "$MAX_TOKENS" "$QUERY")

if [[ "$RAW_JSON" == "true" ]]; then
  echo "$context" | jq '.'
  exit 0
fi

# Display summary
knowledge_count=$(echo "$context" | jq -r '.knowledge // [] | length' 2>/dev/null || echo "0")
experience_count=$(echo "$context" | jq -r '.experiences // [] | length' 2>/dev/null || echo "0")

echo ""
echo "=== Context Pack ==="
echo "  Knowledge items: $knowledge_count"
echo "  Experiences:     $experience_count"

# Save a snapshot
echo ""
echo -n "Saving snapshot... "
state=$(jq -n \
  --arg session "$SESSION_ID" \
  --argjson tokens "$MAX_TOKENS" \
  --arg query "$QUERY" \
  '{sessionId: $session, tokenBudget: $tokens, query: $query}')

aakt_context_create \
  "checkpoint" \
  "$AGENT_NAME" \
  "Context compact" \
  "Context compacted at $(date -Iseconds)" \
  "$state" \
  "$SESSION_ID" >/dev/null && echo "OK" || echo "FAILED"

# Output the context for piping
if [[ "$knowledge_count" -gt 0 ]]; then
  echo ""
  echo "--- Knowledge ---"
  echo "$context" | jq -r '.knowledge // [] | .[] | "- \(.text | .[0:200])"' 2>/dev/null
fi

if [[ "$experience_count" -gt 0 ]]; then
  echo ""
  echo "--- Experiences ---"
  echo "$context" | jq -r '.experiences // [] | .[] | "- \(.text | .[0:200])"' 2>/dev/null
fi
