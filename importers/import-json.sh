#!/usr/bin/env bash
# import-json.sh — Import a JSON array as knowledge items.
#
# Usage:
#   ./import-json.sh <file.json> [options]
#
# Options:
#   --dry-run          Preview without storing
#   --scope <scope>    Default scope (default: project)
#   --kind <kind>      Default kind (default: 0/FACT)
#   --importance <n>   Default importance (default: 0.5)
#   --tag <tag>        Additional tag (can be repeated)
#
# Expected JSON format:
#   [
#     { "text": "...", "tags": ["a","b"], "kind": 0, "scope": "project", "importance": 0.5, "key": "..." },
#     { "text": "..." }
#   ]
#
# Only "text" is required. All other fields are optional and fall back to defaults.
#
# Examples:
#   ./import-json.sh knowledge.json --dry-run
#   ./import-json.sh facts.json --scope global --tag imported

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/lib/aakt-rest.sh"

# ---------------------------------------------------------------------------
# Defaults
# ---------------------------------------------------------------------------
DRY_RUN=false
DEFAULT_SCOPE="project"
DEFAULT_KIND=0
DEFAULT_IMPORTANCE=0.5
EXTRA_TAGS=()
JSON_FILE=""

# ---------------------------------------------------------------------------
# Argument parsing
# ---------------------------------------------------------------------------
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)      DRY_RUN=true; shift ;;
    --scope)        DEFAULT_SCOPE="$2"; shift 2 ;;
    --kind)         DEFAULT_KIND="$2"; shift 2 ;;
    --importance)   DEFAULT_IMPORTANCE="$2"; shift 2 ;;
    --tag)          EXTRA_TAGS+=("$2"); shift 2 ;;
    -h|--help)
      sed -n '2,/^$/p' "$0" | sed 's/^# //' | sed 's/^#//'
      exit 0
      ;;
    *)
      if [[ -z "$JSON_FILE" ]]; then
        JSON_FILE="$1"
      else
        echo "ERROR: Unknown argument: $1" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$JSON_FILE" ]]; then
  echo "ERROR: JSON file argument required." >&2
  exit 1
fi

if [[ ! -f "$JSON_FILE" ]]; then
  echo "ERROR: '$JSON_FILE' not found." >&2
  exit 1
fi

# Validate JSON structure
if ! jq -e 'type == "array"' "$JSON_FILE" >/dev/null 2>&1; then
  echo "ERROR: File must contain a JSON array." >&2
  exit 1
fi

[[ "$DRY_RUN" == "false" ]] && _aakt_check_auth

# ---------------------------------------------------------------------------
# Build extra tags JSON
# ---------------------------------------------------------------------------
extra_tags_json="[]"
for tag in "${EXTRA_TAGS[@]}"; do
  extra_tags_json=$(echo "$extra_tags_json" | jq --arg t "$tag" '. + [$t]')
done

# ---------------------------------------------------------------------------
# Process items
# ---------------------------------------------------------------------------
total=$(jq 'length' "$JSON_FILE")
echo "Found $total items in $JSON_FILE."
echo ""

imported=0
failed=0
skipped=0

for i in $(seq 0 $((total - 1))); do
  item=$(jq ".[$i]" "$JSON_FILE")

  text=$(echo "$item" | jq -r '.text // empty')
  if [[ -z "$text" ]]; then
    echo "  SKIP: Item $i (no text field)"
    ((skipped++))
    continue
  fi

  kind=$(echo "$item" | jq -r ".kind // $DEFAULT_KIND")
  scope=$(echo "$item" | jq -r ".scope // \"$DEFAULT_SCOPE\"")
  importance=$(echo "$item" | jq -r ".importance // $DEFAULT_IMPORTANCE")
  key=$(echo "$item" | jq -r '.key // ""')

  # Merge tags from item + extra tags + source tag
  tags_json=$(echo "$item" | jq \
    --argjson extra "$extra_tags_json" \
    '(.tags // []) + $extra + ["json-import"]')

  if [[ "$DRY_RUN" == "true" ]]; then
    echo "  [DRY RUN] Item $i"
    echo "    Text:  ${text:0:80}..."
    echo "    Kind:  $kind  Scope: $scope  Importance: $importance"
    echo "    Key:   ${key:-<auto>}"
    echo "    Tags:  $(echo "$tags_json" | jq -c '.')"
    echo ""
    ((imported++))
  else
    echo -n "  Item $i: ${text:0:60}... "
    if aakt_store_knowledge \
      "$text" \
      "$kind" \
      "$scope" \
      "$importance" \
      "$key" \
      "$tags_json" \
      "json-importer" >/dev/null 2>&1; then
      echo "OK"
      ((imported++))
    else
      echo "FAILED"
      ((failed++))
    fi
  fi
done

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo ""
echo "=== Import Summary ==="
echo "  Total items: $total"
echo "  Skipped:     $skipped"
if [[ "$DRY_RUN" == "true" ]]; then
  echo "  Mode: DRY RUN (nothing was stored)"
  echo "  Would import: $imported"
else
  echo "  Imported: $imported"
  echo "  Failed:   $failed"
fi
