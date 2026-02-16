#!/usr/bin/env bash
# aakt-rest.sh — Shared REST API client for AAKT (Synthaer)
# Source this file in other scripts: source "$(dirname "$0")/lib/aakt-rest.sh"

set -euo pipefail

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

SYNTHAER_BASE_URL="${SYNTHAER_BASE_URL:-https://api.synthaer.ai}"
SYNTHAER_API_KEY="${SYNTHAER_API_KEY:-}"
SYNTHAER_TENANT_TOKEN="${SYNTHAER_TENANT_TOKEN:-}"

# ---------------------------------------------------------------------------
# Internal helpers
# ---------------------------------------------------------------------------

_aakt_check_deps() {
  for cmd in curl jq; do
    if ! command -v "$cmd" &>/dev/null; then
      echo "ERROR: '$cmd' is required but not installed." >&2
      exit 1
    fi
  done
}

_aakt_check_auth() {
  if [[ -z "$SYNTHAER_API_KEY" ]]; then
    echo "ERROR: SYNTHAER_API_KEY is not set." >&2
    exit 1
  fi
  if [[ -z "$SYNTHAER_TENANT_TOKEN" ]]; then
    echo "ERROR: SYNTHAER_TENANT_TOKEN is not set." >&2
    exit 1
  fi
}

# Generic POST request to AAKT REST API.
# Usage: _aakt_post <endpoint> <json_body>
# Returns: response body on stdout, exits non-zero on HTTP error.
_aakt_post() {
  local endpoint="$1"
  local body="$2"
  local url="${SYNTHAER_BASE_URL}${endpoint}"

  local http_code
  local response
  response=$(curl -s -w "\n%{http_code}" \
    -X POST "$url" \
    -H "Content-Type: application/json" \
    -H "Authorization: Bearer ${SYNTHAER_API_KEY}" \
    -H "X-Tenant-Token: ${SYNTHAER_TENANT_TOKEN}" \
    -d "$body")

  http_code=$(echo "$response" | tail -1)
  body_out=$(echo "$response" | sed '$d')

  if [[ "$http_code" -ge 400 ]]; then
    echo "ERROR: HTTP $http_code from $endpoint" >&2
    echo "$body_out" >&2
    return 1
  fi

  echo "$body_out"
}

# Generic GET request to AAKT REST API.
# Usage: _aakt_get <endpoint> [query_params]
_aakt_get() {
  local endpoint="$1"
  local params="${2:-}"
  local url="${SYNTHAER_BASE_URL}${endpoint}"
  [[ -n "$params" ]] && url="${url}?${params}"

  local http_code
  local response
  response=$(curl -s -w "\n%{http_code}" \
    -X GET "$url" \
    -H "Authorization: Bearer ${SYNTHAER_API_KEY}" \
    -H "X-Tenant-Token: ${SYNTHAER_TENANT_TOKEN}")

  http_code=$(echo "$response" | tail -1)
  body_out=$(echo "$response" | sed '$d')

  if [[ "$http_code" -ge 400 ]]; then
    echo "ERROR: HTTP $http_code from $endpoint" >&2
    echo "$body_out" >&2
    return 1
  fi

  echo "$body_out"
}

# ---------------------------------------------------------------------------
# Knowledge
# ---------------------------------------------------------------------------

# Store a knowledge item.
# Usage: aakt_store_knowledge <text> [kind] [scope] [importance] [key] [tags_json]
aakt_store_knowledge() {
  local text="$1"
  local kind="${2:-0}"
  local scope="${3:-project}"
  local importance="${4:-0.5}"
  local key="${5:-}"
  local tags="${6:-[]}"
  local source_agent="${7:-synthaer-scripts}"

  local payload
  payload=$(jq -n \
    --arg text "$text" \
    --argjson kind "$kind" \
    --arg scope "$scope" \
    --argjson importance "$importance" \
    --arg key "$key" \
    --argjson tags "$tags" \
    --arg agent "$source_agent" \
    '{
      text: $text,
      kind: $kind,
      scope: $scope,
      importance: $importance,
      sourceAgent: $agent,
      tags: $tags
    } + (if $key != "" then {key: $key} else {} end)')

  _aakt_post "/v1/knowledge" "$payload"
}

# Semantic search across knowledge.
# Usage: aakt_semantic_search <query> [limit] [scope] [threshold]
aakt_semantic_search() {
  local query="$1"
  local limit="${2:-10}"
  local scope="${3:-}"
  local threshold="${4:-0.3}"

  local payload
  payload=$(jq -n \
    --arg query "$query" \
    --argjson limit "$limit" \
    --arg scope "$scope" \
    --argjson threshold "$threshold" \
    '{
      query: $query,
      limit: $limit,
      threshold: $threshold
    } + (if $scope != "" then {scope: $scope} else {} end)')

  _aakt_post "/v1/knowledge/search" "$payload"
}

# ---------------------------------------------------------------------------
# Experiences
# ---------------------------------------------------------------------------

# Store an experience.
# Usage: aakt_store_experience <text> [kind] [importance] [session_id] [tags_json]
aakt_store_experience() {
  local text="$1"
  local kind="${2:-0}"
  local importance="${3:-0.5}"
  local session_id="${4:-}"
  local tags="${5:-[]}"
  local source_agent="${6:-synthaer-scripts}"

  local payload
  payload=$(jq -n \
    --arg text "$text" \
    --argjson kind "$kind" \
    --argjson importance "$importance" \
    --arg session "$session_id" \
    --argjson tags "$tags" \
    --arg agent "$source_agent" \
    '{
      text: $text,
      kind: $kind,
      importance: $importance,
      sourceAgent: $agent,
      tags: $tags
    } + (if $session != "" then {sessionId: $session} else {} end)')

  _aakt_post "/v1/experiences" "$payload"
}

# ---------------------------------------------------------------------------
# Attestations
# ---------------------------------------------------------------------------

# File a challenge attestation against a record.
# Usage: aakt_challenge <target_id> <target_type> <reason> [source_agent]
aakt_challenge() {
  local target_id="$1"
  local target_type="$2"
  local reason="$3"
  local source_agent="${4:-synthaer-scripts}"

  local payload
  payload=$(jq -n \
    --arg tid "$target_id" \
    --arg ttype "$target_type" \
    --arg reason "$reason" \
    --arg agent "$source_agent" \
    '{
      targetId: $tid,
      targetType: $ttype,
      reason: $reason,
      sourceAgent: $agent
    }')

  _aakt_post "/v1/attestations/challenge" "$payload"
}

# ---------------------------------------------------------------------------
# Trust
# ---------------------------------------------------------------------------

# Update trust between two entities.
# Usage: aakt_update_trust <from_type> <from_id> <to_type> <to_id> <outcome> [weight]
aakt_update_trust() {
  local from_type="$1"
  local from_id="$2"
  local to_type="$3"
  local to_id="$4"
  local outcome="$5"
  local weight="${6:-1.0}"

  local payload
  payload=$(jq -n \
    --arg ft "$from_type" \
    --arg fi "$from_id" \
    --arg tt "$to_type" \
    --arg ti "$to_id" \
    --arg outcome "$outcome" \
    --argjson weight "$weight" \
    '{
      fromType: $ft,
      fromId: $fi,
      toType: $tt,
      toId: $ti,
      outcome: $outcome,
      weight: $weight
    }')

  _aakt_post "/v1/trust" "$payload"
}

# ---------------------------------------------------------------------------
# Events
# ---------------------------------------------------------------------------

# Record a raw event.
# Usage: aakt_record_event <session_id> <event_type> <source_agent> [payload_json]
aakt_record_event() {
  local session_id="$1"
  local event_type="$2"
  local source_agent="$3"
  local payload_data="${4:-{}}"

  local body
  body=$(jq -n \
    --arg sid "$session_id" \
    --argjson etype "$event_type" \
    --arg agent "$source_agent" \
    --argjson payload "$payload_data" \
    '{
      sessionId: $sid,
      eventType: $etype,
      sourceAgent: $agent,
      payload: $payload
    }')

  _aakt_post "/v1/events" "$body"
}

# ---------------------------------------------------------------------------
# Conversation Import
# ---------------------------------------------------------------------------

# Import a conversation export.
# Usage: aakt_import_conversation <data> <platform> [source_agent] [store_results]
aakt_import_conversation() {
  local data="$1"
  local platform="$2"
  local source_agent="${3:-synthaer-scripts}"
  local store_results="${4:-true}"

  local payload
  payload=$(jq -n \
    --arg data "$data" \
    --arg platform "$platform" \
    --arg agent "$source_agent" \
    --argjson store "$store_results" \
    '{
      data: $data,
      platform: $platform,
      sourceAgent: $agent,
      storeResults: $store
    }')

  _aakt_post "/v1/import/conversation" "$payload"
}

# ---------------------------------------------------------------------------
# Sessions & Context
# ---------------------------------------------------------------------------

# Resume a session with context recovery.
# Usage: aakt_session_resume <session_id> <agent_name> [max_tokens]
aakt_session_resume() {
  local session_id="$1"
  local agent_name="$2"
  local max_tokens="${3:-128000}"

  local payload
  payload=$(jq -n \
    --arg sid "$session_id" \
    --arg agent "$agent_name" \
    --argjson tokens "$max_tokens" \
    '{
      sessionId: $sid,
      agentName: $agent,
      maxTokens: $tokens
    }')

  _aakt_post "/v1/sessions/resume" "$payload"
}

# Build a token-budgeted context pack.
# Usage: aakt_context_build [session_id] [max_tokens] [query]
aakt_context_build() {
  local session_id="${1:-}"
  local max_tokens="${2:-128000}"
  local query="${3:-}"

  local payload
  payload=$(jq -n \
    --arg sid "$session_id" \
    --argjson tokens "$max_tokens" \
    --arg query "$query" \
    '{
      maxTokens: $tokens
    }
    + (if $sid != "" then {sessionId: $sid} else {} end)
    + (if $query != "" then {query: $query} else {} end)')

  _aakt_post "/v1/context/build" "$payload"
}

# Create a context snapshot.
# Usage: aakt_context_create <snapshot_type> <source_agent> [title] [description] [state_json] [session_id]
aakt_context_create() {
  local snapshot_type="$1"
  local source_agent="$2"
  local title="${3:-}"
  local description="${4:-}"
  local state="${5:-{}}"
  local session_id="${6:-}"

  local payload
  payload=$(jq -n \
    --arg stype "$snapshot_type" \
    --arg agent "$source_agent" \
    --arg title "$title" \
    --arg desc "$description" \
    --argjson state "$state" \
    --arg sid "$session_id" \
    '{
      snapshotType: $stype,
      sourceAgent: $agent,
      state: $state
    }
    + (if $title != "" then {title: $title} else {} end)
    + (if $desc != "" then {description: $desc} else {} end)
    + (if $sid != "" then {sessionId: $sid} else {} end)')

  _aakt_post "/v1/context" "$payload"
}

# ---------------------------------------------------------------------------
# ESV (Emotional State Vector)
# ---------------------------------------------------------------------------

# Update ESV dimensions for an entity.
# Usage: aakt_update_esv <entity_type> <entity_id> <dimensions_json> [trigger_event]
aakt_update_esv() {
  local entity_type="$1"
  local entity_id="$2"
  local dimensions="$3"
  local trigger="${4:-}"

  local payload
  payload=$(jq -n \
    --arg etype "$entity_type" \
    --arg eid "$entity_id" \
    --argjson dims "$dimensions" \
    --arg trigger "$trigger" \
    '{
      entityType: $etype,
      entityId: $eid,
      dimensions: $dims
    } + (if $trigger != "" then {triggerEvent: $trigger} else {} end)')

  _aakt_post "/v1/esv" "$payload"
}

# ---------------------------------------------------------------------------
# Init check
# ---------------------------------------------------------------------------
_aakt_check_deps
