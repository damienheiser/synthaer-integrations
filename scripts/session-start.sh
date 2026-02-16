#!/usr/bin/env bash
# session-start.sh — Initialize a new AAKT session, optionally resuming from a previous one.
#
# Usage:
#   ./session-start.sh [options]
#
# Options:
#   --resume <session-id>    Resume a previous session
#   --agent <name>           Agent name (default: cli-agent)
#   --max-tokens <n>         Max context tokens (default: 128000)
#
# Examples:
#   ./session-start.sh
#   ./session-start.sh --resume abc123-def456 --agent my-bot

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../importers/lib/aakt-rest.sh"
_aakt_check_auth

RESUME_SESSION=""
AGENT_NAME="cli-agent"
MAX_TOKENS=128000

while [[ $# -gt 0 ]]; do
  case "$1" in
    --resume)     RESUME_SESSION="$2"; shift 2 ;;
    --agent)      AGENT_NAME="$2"; shift 2 ;;
    --max-tokens) MAX_TOKENS="$2"; shift 2 ;;
    -h|--help)
      sed -n '2,/^$/p' "$0" | sed 's/^# //' | sed 's/^#//'
      exit 0
      ;;
    *) echo "ERROR: Unknown argument: $1" >&2; exit 1 ;;
  esac
done

if [[ -n "$RESUME_SESSION" ]]; then
  echo "Resuming session: $RESUME_SESSION"
  result=$(aakt_session_resume "$RESUME_SESSION" "$AGENT_NAME" "$MAX_TOKENS")
  echo "$result" | jq '.'
else
  echo "Starting new session for agent: $AGENT_NAME"
  # Create a new context snapshot to establish the session
  result=$(aakt_context_create \
    "manual" \
    "$AGENT_NAME" \
    "Session start" \
    "New session initialized at $(date -Iseconds)" \
    '{"status": "active"}')
  echo "$result" | jq '.'
  session_id=$(echo "$result" | jq -r '.id // empty')
  if [[ -n "$session_id" ]]; then
    echo ""
    echo "Session ID: $session_id"
    echo "Export: export SYNTHAER_SESSION_ID=$session_id"
  fi
fi
