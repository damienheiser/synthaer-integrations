#!/usr/bin/env bash
# import-markdown.sh — Import a directory of Markdown files as knowledge items.
#
# Usage:
#   ./import-markdown.sh <directory> [options]
#
# Options:
#   --dry-run        Preview without storing
#   --scope <scope>  Knowledge scope (global|user|project, default: project)
#   --kind <kind>    Knowledge kind (0-4, default: 0/FACT)
#   --importance <n> Importance 0-1 (default: 0.5)
#   --tag <tag>      Additional tag (can be repeated)
#   --recursive      Process subdirectories (default: true)
#
# Examples:
#   ./import-markdown.sh ./docs --dry-run
#   ./import-markdown.sh ./wiki --scope global --tag wiki --tag internal

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/lib/aakt-rest.sh"

# ---------------------------------------------------------------------------
# Defaults
# ---------------------------------------------------------------------------
DRY_RUN=false
SCOPE="project"
KIND=0
IMPORTANCE=0.5
EXTRA_TAGS=()
RECURSIVE=true
DIRECTORY=""

# ---------------------------------------------------------------------------
# Argument parsing
# ---------------------------------------------------------------------------
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)     DRY_RUN=true; shift ;;
    --scope)       SCOPE="$2"; shift 2 ;;
    --kind)        KIND="$2"; shift 2 ;;
    --importance)  IMPORTANCE="$2"; shift 2 ;;
    --tag)         EXTRA_TAGS+=("$2"); shift 2 ;;
    --recursive)   RECURSIVE=true; shift ;;
    --no-recursive) RECURSIVE=false; shift ;;
    -h|--help)
      sed -n '2,/^$/p' "$0" | sed 's/^# //' | sed 's/^#//'
      exit 0
      ;;
    *)
      if [[ -z "$DIRECTORY" ]]; then
        DIRECTORY="$1"
      else
        echo "ERROR: Unknown argument: $1" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$DIRECTORY" ]]; then
  echo "ERROR: Directory argument required." >&2
  echo "Usage: $0 <directory> [options]" >&2
  exit 1
fi

if [[ ! -d "$DIRECTORY" ]]; then
  echo "ERROR: '$DIRECTORY' is not a directory." >&2
  exit 1
fi

[[ "$DRY_RUN" == "false" ]] && _aakt_check_auth

# ---------------------------------------------------------------------------
# Find markdown files
# ---------------------------------------------------------------------------
find_args=("$DIRECTORY" -name "*.md" -type f)
if [[ "$RECURSIVE" == "false" ]]; then
  find_args+=(-maxdepth 1)
fi

files=()
while IFS= read -r -d '' file; do
  files+=("$file")
done < <(find "${find_args[@]}" -print0 | sort -z)

if [[ ${#files[@]} -eq 0 ]]; then
  echo "No markdown files found in '$DIRECTORY'."
  exit 0
fi

echo "Found ${#files[@]} markdown files."
echo ""

# ---------------------------------------------------------------------------
# Process each file
# ---------------------------------------------------------------------------
imported=0
failed=0

for file in "${files[@]}"; do
  # Extract title from first heading
  title=$(grep -m1 '^#\s' "$file" | sed 's/^#\+\s*//' || echo "")
  if [[ -z "$title" ]]; then
    title=$(basename "$file" .md)
  fi

  # Read full content
  content=$(cat "$file")
  if [[ -z "$content" ]]; then
    echo "  SKIP: $file (empty)"
    continue
  fi

  # Build tags
  rel_path=$(realpath --relative-to="$DIRECTORY" "$file" 2>/dev/null || echo "$file")
  dir_tag=$(dirname "$rel_path" | tr '/' '-')
  file_tag=$(basename "$file" .md | tr ' ' '-' | tr '[:upper:]' '[:lower:]')

  tags_json=$(jq -n \
    --arg dir "$dir_tag" \
    --arg file "$file_tag" \
    --arg src "markdown-import" \
    '[$src, $dir, $file]')

  # Add extra tags
  for tag in "${EXTRA_TAGS[@]}"; do
    tags_json=$(echo "$tags_json" | jq --arg t "$tag" '. + [$t]')
  done

  # Generate a unique key from the file path
  key="md-import:${rel_path}"

  if [[ "$DRY_RUN" == "true" ]]; then
    echo "  [DRY RUN] $file"
    echo "    Title: $title"
    echo "    Key:   $key"
    echo "    Tags:  $(echo "$tags_json" | jq -c '.')"
    echo "    Size:  $(echo -n "$content" | wc -c | tr -d ' ') bytes"
    echo ""
  else
    echo -n "  Importing: $file ... "
    if aakt_store_knowledge \
      "$content" \
      "$KIND" \
      "$SCOPE" \
      "$IMPORTANCE" \
      "$key" \
      "$tags_json" \
      "markdown-importer" >/dev/null 2>&1; then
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
echo "  Total files: ${#files[@]}"
if [[ "$DRY_RUN" == "true" ]]; then
  echo "  Mode: DRY RUN (nothing was stored)"
else
  echo "  Imported: $imported"
  echo "  Failed:   $failed"
fi
