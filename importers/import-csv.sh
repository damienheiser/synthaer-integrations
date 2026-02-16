#!/usr/bin/env bash
# import-csv.sh — Import CSV rows as knowledge items.
#
# Usage:
#   ./import-csv.sh <file.csv> [options]
#
# Options:
#   --dry-run              Preview without storing
#   --text-col <n|name>    Column for text (default: 1 or "text")
#   --tag-col <n|name>     Column for tags (comma-separated values)
#   --kind-col <n|name>    Column for kind (0-4)
#   --scope-col <n|name>   Column for scope
#   --key-col <n|name>     Column for unique key
#   --delimiter <char>     Field delimiter (default: ,)
#   --skip-header          Skip first row (default: auto-detect)
#   --scope <scope>        Default scope (default: project)
#   --kind <kind>          Default kind (default: 0/FACT)
#   --importance <n>       Default importance (default: 0.5)
#
# Examples:
#   ./import-csv.sh knowledge.csv --text-col content --tag-col tags --dry-run
#   ./import-csv.sh data.tsv --delimiter $'\t' --text-col 2 --kind 1

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/lib/aakt-rest.sh"

# ---------------------------------------------------------------------------
# Defaults
# ---------------------------------------------------------------------------
DRY_RUN=false
TEXT_COL="1"
TAG_COL=""
KIND_COL=""
SCOPE_COL=""
KEY_COL=""
DELIMITER=","
SKIP_HEADER=""
DEFAULT_SCOPE="project"
DEFAULT_KIND=0
DEFAULT_IMPORTANCE=0.5
CSV_FILE=""

# ---------------------------------------------------------------------------
# Argument parsing
# ---------------------------------------------------------------------------
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)       DRY_RUN=true; shift ;;
    --text-col)      TEXT_COL="$2"; shift 2 ;;
    --tag-col)       TAG_COL="$2"; shift 2 ;;
    --kind-col)      KIND_COL="$2"; shift 2 ;;
    --scope-col)     SCOPE_COL="$2"; shift 2 ;;
    --key-col)       KEY_COL="$2"; shift 2 ;;
    --delimiter)     DELIMITER="$2"; shift 2 ;;
    --skip-header)   SKIP_HEADER="true"; shift ;;
    --scope)         DEFAULT_SCOPE="$2"; shift 2 ;;
    --kind)          DEFAULT_KIND="$2"; shift 2 ;;
    --importance)    DEFAULT_IMPORTANCE="$2"; shift 2 ;;
    -h|--help)
      sed -n '2,/^$/p' "$0" | sed 's/^# //' | sed 's/^#//'
      exit 0
      ;;
    *)
      if [[ -z "$CSV_FILE" ]]; then
        CSV_FILE="$1"
      else
        echo "ERROR: Unknown argument: $1" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$CSV_FILE" ]]; then
  echo "ERROR: CSV file argument required." >&2
  exit 1
fi

if [[ ! -f "$CSV_FILE" ]]; then
  echo "ERROR: '$CSV_FILE' not found." >&2
  exit 1
fi

[[ "$DRY_RUN" == "false" ]] && _aakt_check_auth

# ---------------------------------------------------------------------------
# Resolve column names to indices
# ---------------------------------------------------------------------------
resolve_col() {
  local col_ref="$1"
  local header_line="$2"

  # If numeric, return as-is
  if [[ "$col_ref" =~ ^[0-9]+$ ]]; then
    echo "$col_ref"
    return
  fi

  # Otherwise find by name in header
  local idx=1
  local IFS="$DELIMITER"
  for name in $header_line; do
    name=$(echo "$name" | tr -d '"' | tr -d "'" | xargs)
    if [[ "$name" == "$col_ref" ]]; then
      echo "$idx"
      return
    fi
    ((idx++))
  done

  echo "ERROR: Column '$col_ref' not found in header." >&2
  return 1
}

# Read header line
header=$(head -1 "$CSV_FILE")

# Auto-detect if first row is a header (non-numeric first field)
if [[ -z "$SKIP_HEADER" ]]; then
  first_field=$(echo "$header" | cut -d"$DELIMITER" -f1 | tr -d '"')
  if [[ ! "$first_field" =~ ^[0-9] ]]; then
    SKIP_HEADER="true"
  else
    SKIP_HEADER="false"
  fi
fi

# Resolve column references
text_idx=$(resolve_col "$TEXT_COL" "$header")
[[ -n "$TAG_COL" ]] && tag_idx=$(resolve_col "$TAG_COL" "$header") || tag_idx=""
[[ -n "$KIND_COL" ]] && kind_idx=$(resolve_col "$KIND_COL" "$header") || kind_idx=""
[[ -n "$SCOPE_COL" ]] && scope_idx=$(resolve_col "$SCOPE_COL" "$header") || scope_idx=""
[[ -n "$KEY_COL" ]] && key_idx=$(resolve_col "$KEY_COL" "$header") || key_idx=""

# ---------------------------------------------------------------------------
# Process rows
# ---------------------------------------------------------------------------
imported=0
failed=0
skipped=0
line_num=0

while IFS= read -r line; do
  ((line_num++))

  # Skip header
  if [[ "$line_num" -eq 1 && "$SKIP_HEADER" == "true" ]]; then
    continue
  fi

  # Skip empty lines
  [[ -z "$line" ]] && continue

  # Extract text field
  text=$(echo "$line" | awk -F"$DELIMITER" -v col="$text_idx" '{print $col}' | sed 's/^"//;s/"$//')
  if [[ -z "$text" ]]; then
    ((skipped++))
    continue
  fi

  # Extract optional fields
  kind="$DEFAULT_KIND"
  scope="$DEFAULT_SCOPE"
  key=""
  tags_json='["csv-import"]'

  if [[ -n "$kind_idx" ]]; then
    kind=$(echo "$line" | awk -F"$DELIMITER" -v col="$kind_idx" '{print $col}' | tr -d '"' | xargs)
    [[ -z "$kind" ]] && kind="$DEFAULT_KIND"
  fi

  if [[ -n "$scope_idx" ]]; then
    scope=$(echo "$line" | awk -F"$DELIMITER" -v col="$scope_idx" '{print $col}' | tr -d '"' | xargs)
    [[ -z "$scope" ]] && scope="$DEFAULT_SCOPE"
  fi

  if [[ -n "$key_idx" ]]; then
    key=$(echo "$line" | awk -F"$DELIMITER" -v col="$key_idx" '{print $col}' | tr -d '"' | xargs)
  fi

  if [[ -n "$tag_idx" ]]; then
    raw_tags=$(echo "$line" | awk -F"$DELIMITER" -v col="$tag_idx" '{print $col}' | tr -d '"')
    tags_json=$(echo "$raw_tags" | jq -R 'split(",") | map(ltrimstr(" ") | rtrimstr(" ")) | . + ["csv-import"]')
  fi

  if [[ "$DRY_RUN" == "true" ]]; then
    echo "  [DRY RUN] Row $line_num"
    echo "    Text:  ${text:0:80}..."
    echo "    Kind:  $kind  Scope: $scope  Key: ${key:-<auto>}"
    echo "    Tags:  $(echo "$tags_json" | jq -c '.')"
    echo ""
    ((imported++))
  else
    echo -n "  Row $line_num: ${text:0:60}... "
    if aakt_store_knowledge \
      "$text" \
      "$kind" \
      "$scope" \
      "$DEFAULT_IMPORTANCE" \
      "$key" \
      "$tags_json" \
      "csv-importer" >/dev/null 2>&1; then
      echo "OK"
      ((imported++))
    else
      echo "FAILED"
      ((failed++))
    fi
  fi
done < "$CSV_FILE"

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo ""
echo "=== Import Summary ==="
echo "  Total rows: $((line_num - (SKIP_HEADER == "true" ? 1 : 0)))"
echo "  Skipped:    $skipped"
if [[ "$DRY_RUN" == "true" ]]; then
  echo "  Mode: DRY RUN (nothing was stored)"
  echo "  Would import: $imported"
else
  echo "  Imported: $imported"
  echo "  Failed:   $failed"
fi
