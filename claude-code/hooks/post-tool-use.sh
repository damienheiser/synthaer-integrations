#!/usr/bin/env bash
# post-tool-use.sh — Extract knowledge from Claude Code tool results.
#
# Claude Code Hook: PostToolUse
# Reads tool name + result from stdin, stores significant findings as experiences.
# Extracts patterns into knowledge items when appropriate.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../../importers/lib/aakt-rest.sh" 2>/dev/null || exit 0

LOG_DIR="${HOME}/.claude/hooks/logs"
mkdir -p "$LOG_DIR"
LOG_FILE="${LOG_DIR}/post-tool-use-$(date +%Y%m%d-%H%M%S).log"

log() { echo "[$(date -Iseconds)] $*" >> "$LOG_FILE"; }

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

_aakt_check_auth 2>/dev/null || exit 0

SESSION_ID="${SYNTHAER_SESSION_ID:-}"
AGENT_NAME="${SYNTHAER_AGENT_NAME:-claude-code}"

# Read hook input (tool use event as JSON)
hook_input=""
if [[ ! -t 0 ]]; then
  hook_input=$(cat)
fi

if [[ -z "$hook_input" ]]; then
  exit 0
fi

tool_name=$(echo "$hook_input" | jq -r '.tool_name // .toolName // ""' 2>/dev/null || echo "")
tool_result=$(echo "$hook_input" | jq -r '.result // .output // ""' 2>/dev/null || echo "")

if [[ -z "$tool_name" ]]; then
  exit 0
fi

log "Tool used: $tool_name"

# Determine significance — only record notable tool results
should_record=false
importance=0.4
kind=0  # OBSERVATION
tags='["tool-result"]'

case "$tool_name" in
  Read|Grep|Glob)
    # File exploration — record patterns found
    if [[ ${#tool_result} -gt 200 ]]; then
      should_record=true
      importance=0.3
      tags='["tool-result", "exploration"]'
    fi
    ;;
  Bash)
    # Command execution — record test results, build outputs
    if echo "$tool_result" | grep -qiE '(error|fail|pass|success|test)'; then
      should_record=true
      importance=0.5
      kind=3  # TASK_RESULT
      tags='["tool-result", "execution"]'
    fi
    ;;
  Edit|Write)
    # File modifications — always notable
    should_record=true
    importance=0.4
    kind=2  # DECISION
    tags='["tool-result", "modification"]'
    ;;
  Task)
    # Sub-agent results — record outcomes
    should_record=true
    importance=0.5
    kind=3  # TASK_RESULT
    tags='["tool-result", "sub-agent"]'
    ;;
esac

if [[ "$should_record" == "true" ]]; then
  # Truncate long results for storage
  truncated_result="${tool_result:0:2000}"
  text="Tool: ${tool_name}. Result summary: ${truncated_result}"

  aakt_store_experience \
    "$text" \
    "$kind" \
    "$importance" \
    "$SESSION_ID" \
    "$tags" \
    "$AGENT_NAME" 2>>"$LOG_FILE" || {
    log "Failed to store experience for $tool_name"
  }

  log "Recorded experience for tool: $tool_name"
fi
