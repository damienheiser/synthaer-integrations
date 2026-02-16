#!/usr/bin/env bash
# record-memory.sh — Quick one-liner to store knowledge in AAKT.
#
# Usage:
#   ./record-memory.sh <text> [options]
#
# Options:
#   --kind <type>        Knowledge kind: fact|preference|pattern|rule|procedure (default: fact)
#   --scope <scope>      Scope: global|user|project (default: project)
#   --importance <n>     Importance 0-1 (default: 0.5)
#   --key <key>          Unique key for upsert
#   --tag <tag>          Tag (can be repeated)
#
# Examples:
#   ./record-memory.sh "User prefers dark mode" --kind preference --scope user
#   ./record-memory.sh "API rate limit is 100 req/min" --kind fact --tag api --tag limits
#   ./record-memory.sh "Always run tests before committing" --kind rule --importance 0.8

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../importers/lib/aakt-rest.sh"
_aakt_check_auth

TEXT=""
KIND=0
SCOPE="project"
IMPORTANCE=0.5
KEY=""
TAGS=()

# Map friendly kind names to numbers
kind_to_num() {
  case "$1" in
    fact|0)        echo 0 ;;
    preference|1)  echo 1 ;;
    pattern|2)     echo 2 ;;
    rule|3)        echo 3 ;;
    procedure|4)   echo 4 ;;
    *) echo "ERROR: Unknown kind: $1 (use: fact, preference, pattern, rule, procedure)" >&2; exit 1 ;;
  esac
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --kind)       KIND=$(kind_to_num "$2"); shift 2 ;;
    --scope)      SCOPE="$2"; shift 2 ;;
    --importance) IMPORTANCE="$2"; shift 2 ;;
    --key)        KEY="$2"; shift 2 ;;
    --tag)        TAGS+=("$2"); shift 2 ;;
    -h|--help)
      sed -n '2,/^$/p' "$0" | sed 's/^# //' | sed 's/^#//'
      exit 0
      ;;
    *)
      if [[ -z "$TEXT" ]]; then
        TEXT="$1"
      else
        echo "ERROR: Unknown argument: $1" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$TEXT" ]]; then
  echo "ERROR: Text argument required." >&2
  echo "Usage: $0 \"knowledge text\" [options]" >&2
  exit 1
fi

tags_json='["manual"]'
for tag in "${TAGS[@]}"; do
  tags_json=$(echo "$tags_json" | jq --arg t "$tag" '. + [$t]')
done

result=$(aakt_store_knowledge "$TEXT" "$KIND" "$SCOPE" "$IMPORTANCE" "$KEY" "$tags_json" "record-memory")
id=$(echo "$result" | jq -r '.id // empty' 2>/dev/null || echo "")

if [[ -n "$id" ]]; then
  echo "Stored: $id"
else
  echo "Stored."
fi
