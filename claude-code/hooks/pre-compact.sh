#!/usr/bin/env bash
# pre-compact.sh — Save context + memories before Claude Code context compaction.
#
# Claude Code Hook: Notification (context compaction event)
# Reads current session state and creates a checkpoint snapshot in AAKT.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../../importers/lib/aakt-rest.sh" 2>/dev/null || exit 0

LOG_DIR="${HOME}/.claude/hooks/logs"
mkdir -p "$LOG_DIR"
LOG_FILE="${LOG_DIR}/pre-compact-$(date +%Y%m%d-%H%M%S).log"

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

# Read hook input from stdin if available
hook_input=""
if [[ ! -t 0 ]]; then
  hook_input=$(cat)
fi

# Build state snapshot from available context
state=$(jq -n \
  --arg session "$SESSION_ID" \
  --arg agent "$AGENT_NAME" \
  --arg timestamp "$(date -Iseconds)" \
  --arg cwd "$(pwd)" \
  --arg git_branch "$(git branch --show-current 2>/dev/null || echo 'unknown')" \
  --arg git_status "$(git status --porcelain 2>/dev/null | head -20 || echo '')" \
  '{
    sessionId: $session,
    agent: $agent,
    timestamp: $timestamp,
    workingDirectory: $cwd,
    gitBranch: $git_branch,
    gitStatus: $git_status,
    reason: "pre-compaction-checkpoint"
  }')

log "Creating pre-compaction checkpoint..."

result=$(aakt_context_create \
  "checkpoint" \
  "$AGENT_NAME" \
  "Pre-compaction checkpoint" \
  "Automatic checkpoint before context compaction" \
  "$state" \
  "$SESSION_ID" 2>>"$LOG_FILE") || {
  log "Failed to create checkpoint."
  exit 0
}

snapshot_id=$(echo "$result" | jq -r '.id // empty' 2>/dev/null || echo "")
if [[ -n "$snapshot_id" ]]; then
  log "Checkpoint created: $snapshot_id"
  # Store snapshot ID for post-compact to pick up
  echo "$snapshot_id" > "${LOG_DIR}/.last-checkpoint-id"
else
  log "Checkpoint created (no ID returned)."
fi

# Also store a summary experience
aakt_store_experience \
  "Context compaction triggered. Checkpoint saved at $(date -Iseconds). Working on: $(pwd)" \
  0 \
  0.6 \
  "$SESSION_ID" \
  '["compaction", "checkpoint"]' \
  "$AGENT_NAME" 2>>"$LOG_FILE" || true

log "Pre-compact hook complete."
