#!/usr/bin/env bash
# session-end.sh — Create a checkpoint and end an AAKT session.
#
# Usage:
#   ./session-end.sh [options]
#
# Options:
#   --session <id>    Session ID (or uses SYNTHAER_SESSION_ID)
#   --summary <text>  Session summary to store as experience
#   --agent <name>    Agent name (default: cli-agent)
#
# Examples:
#   ./session-end.sh --summary "Completed feature X and fixed bug Y"
#   SYNTHAER_SESSION_ID=abc123 ./session-end.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../importers/lib/aakt-rest.sh"
_aakt_check_auth

SESSION_ID="${SYNTHAER_SESSION_ID:-}"
SUMMARY=""
AGENT_NAME="cli-agent"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --session) SESSION_ID="$2"; shift 2 ;;
    --summary) SUMMARY="$2"; shift 2 ;;
    --agent)   AGENT_NAME="$2"; shift 2 ;;
    -h|--help)
      sed -n '2,/^$/p' "$0" | sed 's/^# //' | sed 's/^#//'
      exit 0
      ;;
    *) echo "ERROR: Unknown argument: $1" >&2; exit 1 ;;
  esac
done

echo "Ending session..."

# Create checkpoint
state=$(jq -n \
  --arg session "$SESSION_ID" \
  --arg timestamp "$(date -Iseconds)" \
  '{sessionId: $session, timestamp: $timestamp, status: "completed"}')

echo -n "  Creating checkpoint... "
aakt_context_create \
  "checkpoint" \
  "$AGENT_NAME" \
  "Session end" \
  "Session ended at $(date -Iseconds)" \
  "$state" \
  "$SESSION_ID" >/dev/null && echo "OK" || echo "FAILED"

# Store session summary as experience
if [[ -n "$SUMMARY" ]]; then
  echo -n "  Storing summary... "
  aakt_store_experience \
    "Session summary: $SUMMARY" \
    3 \
    0.6 \
    "$SESSION_ID" \
    '["session-end", "summary"]' \
    "$AGENT_NAME" >/dev/null && echo "OK" || echo "FAILED"
fi

echo ""
echo "Session ended."
