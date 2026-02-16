#!/usr/bin/env bash
# hallucination-check.sh — Check for contradictions in agent output.
#
# Claude Code Hook: PostToolUse or manual invocation
# Searches AAKT for existing knowledge that contradicts new output.
# If contradiction found, files a challenge attestation and adjusts ESV.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../../importers/lib/aakt-rest.sh" 2>/dev/null || exit 0

LOG_DIR="${HOME}/.claude/hooks/logs"
mkdir -p "$LOG_DIR"
LOG_FILE="${LOG_DIR}/hallucination-check-$(date +%Y%m%d-%H%M%S).log"

log() { echo "[$(date -Iseconds)] $*" >> "$LOG_FILE"; }

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

_aakt_check_auth 2>/dev/null || exit 0

AGENT_NAME="${SYNTHAER_AGENT_NAME:-claude-code}"
CONFIDENCE_THRESHOLD="${SYNTHAER_HALLUCINATION_THRESHOLD:-0.7}"

# Read the output to check (from stdin or argument)
content=""
if [[ $# -gt 0 ]]; then
  content="$1"
elif [[ ! -t 0 ]]; then
  content=$(cat)
fi

if [[ -z "$content" ]]; then
  exit 0
fi

# Extract key claims from the content (first 500 chars as search query)
query="${content:0:500}"

log "Checking for contradictions..."

# Search for existing knowledge that might contradict
search_result=$(aakt_semantic_search "$query" 5 "" 0.6 2>>"$LOG_FILE") || {
  log "Semantic search failed — skipping hallucination check."
  exit 0
}

# Parse results
result_count=$(echo "$search_result" | jq -r '.results // [] | length' 2>/dev/null || echo "0")

if [[ "$result_count" -eq 0 ]]; then
  log "No existing knowledge found — no contradictions detected."
  exit 0
fi

log "Found $result_count potentially related knowledge items."

# Check each result for potential contradiction
# (In a real implementation, this would use an LLM to compare semantics.
#  Here we flag high-similarity matches for human review.)
echo "$search_result" | jq -r '.results // [] | .[] | select(.similarity >= 0.8) | .id' 2>/dev/null | while read -r kid; do
  if [[ -n "$kid" ]]; then
    knowledge_text=$(echo "$search_result" | jq -r --arg id "$kid" '.results[] | select(.id == $id) | .text' 2>/dev/null || echo "")
    similarity=$(echo "$search_result" | jq -r --arg id "$kid" '.results[] | select(.id == $id) | .similarity' 2>/dev/null || echo "0")

    log "High similarity ($similarity) with knowledge $kid — flagging for review."

    # File a challenge for human review
    aakt_challenge \
      "$kid" \
      "knowledge" \
      "Potential contradiction detected (similarity: ${similarity}). New output differs from established knowledge. Review needed." \
      "$AGENT_NAME" 2>>"$LOG_FILE" || true

    # Reduce confidence in ESV
    aakt_update_esv \
      "agent" \
      "$AGENT_NAME" \
      '{"confidence": 0.6, "meta_uncertainty": 0.7}' \
      "hallucination-check-triggered" 2>>"$LOG_FILE" || true

    echo "WARNING: Potential contradiction with existing knowledge (ID: $kid). Challenge filed for review." >&2
  fi
done

log "Hallucination check complete."
