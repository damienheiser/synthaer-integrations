#!/usr/bin/env bash
# search-knowledge.sh — Quick semantic search across AAKT knowledge.
#
# Usage:
#   ./search-knowledge.sh <query> [options]
#
# Options:
#   --limit <n>        Max results (default: 10)
#   --scope <scope>    Filter by scope: global|user|project
#   --threshold <n>    Minimum similarity 0-1 (default: 0.3)
#   --json             Output raw JSON
#
# Examples:
#   ./search-knowledge.sh "editor preferences" --limit 5
#   ./search-knowledge.sh "authentication flow" --scope project --json

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../importers/lib/aakt-rest.sh"
_aakt_check_auth

QUERY=""
LIMIT=10
SCOPE=""
THRESHOLD=0.3
RAW_JSON=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --limit)     LIMIT="$2"; shift 2 ;;
    --scope)     SCOPE="$2"; shift 2 ;;
    --threshold) THRESHOLD="$2"; shift 2 ;;
    --json)      RAW_JSON=true; shift ;;
    -h|--help)
      sed -n '2,/^$/p' "$0" | sed 's/^# //' | sed 's/^#//'
      exit 0
      ;;
    *)
      if [[ -z "$QUERY" ]]; then
        QUERY="$1"
      else
        echo "ERROR: Unknown argument: $1" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$QUERY" ]]; then
  echo "ERROR: Query argument required." >&2
  echo "Usage: $0 \"search query\" [options]" >&2
  exit 1
fi

result=$(aakt_semantic_search "$QUERY" "$LIMIT" "$SCOPE" "$THRESHOLD")

if [[ "$RAW_JSON" == "true" ]]; then
  echo "$result" | jq '.'
  exit 0
fi

# Pretty print results
count=$(echo "$result" | jq -r '.results // [] | length' 2>/dev/null || echo "0")

if [[ "$count" -eq 0 ]]; then
  echo "No results found for: $QUERY"
  exit 0
fi

echo "Found $count results for: \"$QUERY\""
echo ""

echo "$result" | jq -r '.results // [] | to_entries[] | "\(.key + 1). [\(.value.similarity // "?" | tostring | .[0:4])] \(.value.text | .[0:120])\(if (.value.text | length) > 120 then "..." else "" end)\n   ID: \(.value.id // "?")  Scope: \(.value.scope // "?")  Tags: \(.value.tags // [] | join(", "))\n"' 2>/dev/null
