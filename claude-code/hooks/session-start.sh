#!/usr/bin/env bash
# session-start.sh — Load context from AAKT when a Claude Code session starts.
#
# Claude Code Hook: PreToolUse (or manual invocation)
# Output: JSON with additionalContext for Claude's system prompt.
#
# Required env vars: SYNTHAER_API_KEY, SYNTHAER_TENANT_TOKEN
# Optional: SYNTHAER_SESSION_ID (resumes a specific session)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../../importers/lib/aakt-rest.sh" 2>/dev/null || {
  echo '{"additionalContext": "AAKT library not found — skipping context load."}' >&2
  exit 0
}

LOG_DIR="${HOME}/.claude/hooks/logs"
mkdir -p "$LOG_DIR"
LOG_FILE="${LOG_DIR}/session-start-$(date +%Y%m%d-%H%M%S).log"

log() { echo "[$(date -Iseconds)] $*" >> "$LOG_FILE"; }

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

SESSION_ID="${SYNTHAER_SESSION_ID:-}"
AGENT_NAME="${SYNTHAER_AGENT_NAME:-claude-code}"
MAX_TOKENS="${SYNTHAER_MAX_CONTEXT_TOKENS:-32000}"

_aakt_check_auth 2>/dev/null || {
  log "AAKT auth not configured — skipping."
  exit 0
}

context=""

if [[ -n "$SESSION_ID" ]]; then
  log "Resuming session: $SESSION_ID"
  context=$(aakt_session_resume "$SESSION_ID" "$AGENT_NAME" "$MAX_TOKENS" 2>>"$LOG_FILE") || true
fi

# If no session to resume, build a general context pack
if [[ -z "$context" || "$context" == "null" ]]; then
  log "Building fresh context pack"
  context=$(aakt_context_build "" "$MAX_TOKENS" 2>>"$LOG_FILE") || true
fi

if [[ -n "$context" && "$context" != "null" ]]; then
  # Extract relevant knowledge for injection
  knowledge=$(echo "$context" | jq -r '.knowledge // [] | .[] | "- \(.text)"' 2>/dev/null || echo "")
  experiences=$(echo "$context" | jq -r '.experiences // [] | .[] | "- \(.text)"' 2>/dev/null || echo "")

  additional=""
  [[ -n "$knowledge" ]] && additional+="## Recovered Knowledge\n${knowledge}\n\n"
  [[ -n "$experiences" ]] && additional+="## Recent Experiences\n${experiences}\n\n"

  if [[ -n "$additional" ]]; then
    log "Context loaded: $(echo "$additional" | wc -l) lines"
    echo "$additional"
  else
    log "Context pack was empty."
  fi
else
  log "No context recovered."
fi

log "Session start hook complete."
