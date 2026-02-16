#!/usr/bin/env bash
# hallucination-report.sh — File a challenge attestation against a knowledge item.
#
# Usage:
#   ./hallucination-report.sh <knowledge-id> <reason>
#
# Options:
#   --agent <name>   Agent filing the challenge (default: cli-agent)
#   --type <type>    Target type: knowledge|experience (default: knowledge)
#
# Examples:
#   ./hallucination-report.sh abc123 "Contradicts official API docs"
#   ./hallucination-report.sh def456 "Outdated pricing information" --type knowledge

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../importers/lib/aakt-rest.sh"
_aakt_check_auth

TARGET_ID=""
REASON=""
AGENT_NAME="cli-agent"
TARGET_TYPE="knowledge"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --agent) AGENT_NAME="$2"; shift 2 ;;
    --type)  TARGET_TYPE="$2"; shift 2 ;;
    -h|--help)
      sed -n '2,/^$/p' "$0" | sed 's/^# //' | sed 's/^#//'
      exit 0
      ;;
    *)
      if [[ -z "$TARGET_ID" ]]; then
        TARGET_ID="$1"
      elif [[ -z "$REASON" ]]; then
        REASON="$1"
      else
        echo "ERROR: Unknown argument: $1" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$TARGET_ID" || -z "$REASON" ]]; then
  echo "ERROR: Both knowledge-id and reason are required." >&2
  echo "Usage: $0 <knowledge-id> \"reason for challenge\"" >&2
  exit 1
fi

echo "Filing challenge against $TARGET_TYPE: $TARGET_ID"
echo "Reason: $REASON"
echo ""

result=$(aakt_challenge "$TARGET_ID" "$TARGET_TYPE" "$REASON" "$AGENT_NAME")

attestation_id=$(echo "$result" | jq -r '.id // empty' 2>/dev/null || echo "")
if [[ -n "$attestation_id" ]]; then
  echo "Challenge filed: $attestation_id"
else
  echo "Challenge filed."
fi

echo ""
echo "The knowledge item's confidence will be adjusted based on this challenge."
echo "Other agents will be notified of the potential inaccuracy."
