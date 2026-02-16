#!/usr/bin/env bash
# import-conversations.sh — Import conversation exports from AI platforms.
#
# Usage:
#   ./import-conversations.sh <export-file> --platform <platform> [options]
#
# Platforms:
#   chatgpt   — ChatGPT export (conversations.json)
#   claude    — Claude export
#   gemini    — Google Gemini export
#   copilot   — GitHub Copilot export
#   generic   — Generic conversation JSON
#
# Options:
#   --dry-run                Preview extraction without storing
#   --platform <platform>    Source platform (required)
#   --extract-preferences    Extract user preferences (default: true)
#   --extract-facts          Extract factual knowledge (default: true)
#   --extract-patterns       Extract behavioral patterns (default: true)
#   --extract-decisions      Extract decisions made (default: true)
#   --no-sensitive           Skip items flagged as sensitive
#   --min-confidence <n>     Minimum confidence threshold (default: 0.5)
#
# Examples:
#   ./import-conversations.sh conversations.json --platform chatgpt --dry-run
#   ./import-conversations.sh claude-export.json --platform claude --no-sensitive

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/lib/aakt-rest.sh"

# ---------------------------------------------------------------------------
# Defaults
# ---------------------------------------------------------------------------
DRY_RUN=false
PLATFORM=""
EXTRACT_PREFERENCES=true
EXTRACT_FACTS=true
EXTRACT_PATTERNS=true
EXTRACT_DECISIONS=true
SKIP_SENSITIVE=false
MIN_CONFIDENCE=0.5
EXPORT_FILE=""

# ---------------------------------------------------------------------------
# Argument parsing
# ---------------------------------------------------------------------------
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)              DRY_RUN=true; shift ;;
    --platform)             PLATFORM="$2"; shift 2 ;;
    --extract-preferences)  EXTRACT_PREFERENCES=true; shift ;;
    --extract-facts)        EXTRACT_FACTS=true; shift ;;
    --extract-patterns)     EXTRACT_PATTERNS=true; shift ;;
    --extract-decisions)    EXTRACT_DECISIONS=true; shift ;;
    --no-sensitive)         SKIP_SENSITIVE=true; shift ;;
    --min-confidence)       MIN_CONFIDENCE="$2"; shift 2 ;;
    -h|--help)
      sed -n '2,/^$/p' "$0" | sed 's/^# //' | sed 's/^#//'
      exit 0
      ;;
    *)
      if [[ -z "$EXPORT_FILE" ]]; then
        EXPORT_FILE="$1"
      else
        echo "ERROR: Unknown argument: $1" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$EXPORT_FILE" ]]; then
  echo "ERROR: Export file argument required." >&2
  exit 1
fi

if [[ -z "$PLATFORM" ]]; then
  echo "ERROR: --platform is required." >&2
  echo "Supported: chatgpt, claude, gemini, copilot, generic" >&2
  exit 1
fi

if [[ ! -f "$EXPORT_FILE" ]]; then
  echo "ERROR: '$EXPORT_FILE' not found." >&2
  exit 1
fi

_aakt_check_auth

# ---------------------------------------------------------------------------
# Read and validate export file
# ---------------------------------------------------------------------------
echo "Reading export file: $EXPORT_FILE"
echo "Platform: $PLATFORM"
echo ""

# Read the file contents
data=$(cat "$EXPORT_FILE")
file_size=$(echo -n "$data" | wc -c | tr -d ' ')
echo "File size: $file_size bytes"

# Validate it's valid JSON
if ! echo "$data" | jq empty 2>/dev/null; then
  echo "ERROR: File is not valid JSON." >&2
  exit 1
fi

# ---------------------------------------------------------------------------
# Build import options
# ---------------------------------------------------------------------------
options=$(jq -n \
  --argjson prefs "$EXTRACT_PREFERENCES" \
  --argjson facts "$EXTRACT_FACTS" \
  --argjson patterns "$EXTRACT_PATTERNS" \
  --argjson decisions "$EXTRACT_DECISIONS" \
  --argjson sensitive "$SKIP_SENSITIVE" \
  --argjson confidence "$MIN_CONFIDENCE" \
  '{
    extract_preferences: $prefs,
    extract_facts: $facts,
    extract_patterns: $patterns,
    extract_decisions: $decisions,
    skip_sensitive_items: $sensitive,
    min_confidence: $confidence,
    deduplicate: true
  }')

store_results=true
if [[ "$DRY_RUN" == "true" ]]; then
  store_results=false
  echo "Mode: DRY RUN (extraction only, nothing will be stored)"
fi

echo ""
echo "Importing..."

# ---------------------------------------------------------------------------
# Call import endpoint
# ---------------------------------------------------------------------------
# Build the full payload
payload=$(jq -n \
  --arg data "$data" \
  --arg platform "$PLATFORM" \
  --argjson options "$options" \
  --argjson store "$store_results" \
  '{
    data: $data,
    platform: $platform,
    sourceAgent: "conversation-importer",
    storeResults: $store,
    options: $options
  }')

result=$(_aakt_post "/v1/import/conversation" "$payload") || {
  echo "ERROR: Import failed." >&2
  exit 1
}

# ---------------------------------------------------------------------------
# Display results
# ---------------------------------------------------------------------------
echo ""
echo "=== Extraction Summary ==="

job_id=$(echo "$result" | jq -r '.jobId // .id // "unknown"')
echo "  Job ID: $job_id"

# Display extracted items by category
for category in preferences facts patterns decisions artifacts todos; do
  count=$(echo "$result" | jq -r ".extracted.${category} // .${category} // [] | length" 2>/dev/null || echo "0")
  if [[ "$count" -gt 0 ]]; then
    echo ""
    echo "  ${category^} ($count):"
    echo "$result" | jq -r ".extracted.${category} // .${category} // [] | .[:5][] | \"    - \(.text // .content // .value // .)\"" 2>/dev/null || true
    if [[ "$count" -gt 5 ]]; then
      echo "    ... and $((count - 5)) more"
    fi
  fi
done

echo ""
if [[ "$DRY_RUN" == "true" ]]; then
  echo "DRY RUN complete. Run again without --dry-run to store results."
else
  echo "Import complete. Items stored in AAKT."
  echo "Check status: use job ID $job_id"
fi
