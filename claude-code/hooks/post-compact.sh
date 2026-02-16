#!/usr/bin/env bash
# post-compact.sh — Restore context after Claude Code context compaction.
#
# Claude Code Hook: Notification (post-compaction)
# Loads the checkpoint created by pre-compact.sh and injects context back.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../../importers/lib/aakt-rest.sh" 2>/dev/null || exit 0

LOG_DIR="${HOME}/.claude/hooks/logs"
mkdir -p "$LOG_DIR"
LOG_FILE="${LOG_DIR}/post-compact-$(date +%Y%m%d-%H%M%S).log"

log() { echo "[$(date -Iseconds)] $*" >> "$LOG_FILE"; }

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

_aakt_check_auth 2>/dev/null || {
  log "AAKT auth not configured — skipping."
  exit 0
}

SESSION_ID="${SYNTHAER_SESSION_ID:-}"
AGENT_NAME="${SYNTHAER_AGENT_NAME:-claude-code}"
MAX_TOKENS="${SYNTHAER_MAX_CONTEXT_TOKENS:-32000}"

# Try to read the checkpoint ID from pre-compact
checkpoint_file="${LOG_DIR}/.last-checkpoint-id"
snapshot_id=""
if [[ -f "$checkpoint_file" ]]; then
  snapshot_id=$(cat "$checkpoint_file")
  rm -f "$checkpoint_file"
  log "Found pre-compact checkpoint: $snapshot_id"
fi

# Resume session with context recovery
log "Restoring context after compaction..."

context=""
if [[ -n "$SESSION_ID" ]]; then
  context=$(aakt_session_resume "$SESSION_ID" "$AGENT_NAME" "$MAX_TOKENS" 2>>"$LOG_FILE") || true
fi

if [[ -z "$context" || "$context" == "null" ]]; then
  context=$(aakt_context_build "" "$MAX_TOKENS" 2>>"$LOG_FILE") || true
fi

if [[ -n "$context" && "$context" != "null" ]]; then
  knowledge=$(echo "$context" | jq -r '.knowledge // [] | .[] | "- \(.text)"' 2>/dev/null || echo "")
  experiences=$(echo "$context" | jq -r '.experiences // [] | .[] | "- \(.text)"' 2>/dev/null || echo "")

  output=""
  [[ -n "$knowledge" ]] && output+="## Recovered Knowledge (post-compaction)\n${knowledge}\n\n"
  [[ -n "$experiences" ]] && output+="## Recent Experiences\n${experiences}\n\n"

  if [[ -n "$output" ]]; then
    log "Context restored: $(echo "$output" | wc -l) lines"
    echo "$output"
  fi
else
  log "No context to restore."
fi

log "Post-compact hook complete."
