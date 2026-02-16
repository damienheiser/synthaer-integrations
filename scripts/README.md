# Universal Scripts

Standalone bash scripts for interacting with Synthaer/AAKT from any agent, CI pipeline, or terminal session.

## Scripts

| Script | Description | Usage |
|--------|-------------|-------|
| `session-start.sh` | Start or resume a session | `./session-start.sh [--resume <id>]` |
| `session-end.sh` | Checkpoint and end a session | `./session-end.sh --summary "..."` |
| `record-memory.sh` | Store knowledge one-liner | `./record-memory.sh "text" --kind fact` |
| `search-knowledge.sh` | Semantic search | `./search-knowledge.sh "query" --limit 5` |
| `context-compact.sh` | Build and save context pack | `./context-compact.sh --max-tokens 32000` |
| `hallucination-report.sh` | File a challenge attestation | `./hallucination-report.sh <id> "reason"` |

## Prerequisites

```bash
# Required
brew install jq curl  # macOS
# or: apt install jq curl  # Linux

# Set credentials
export SYNTHAER_API_KEY="aakt_..."
export SYNTHAER_TENANT_TOKEN="aatt_..."
```

## Examples

### Session lifecycle

```bash
# Start a new session
./session-start.sh --agent my-bot
# => Session ID: abc-123
export SYNTHAER_SESSION_ID=abc-123

# ... do work ...

# End session with summary
./session-end.sh --summary "Completed feature X"
```

### Quick knowledge management

```bash
# Record facts, preferences, rules
./record-memory.sh "API rate limit is 100 req/min" --kind fact --tag api
./record-memory.sh "User prefers dark mode" --kind preference --scope user
./record-memory.sh "Always run tests before deploy" --kind rule --importance 0.9

# Search
./search-knowledge.sh "rate limit"
./search-knowledge.sh "deployment" --scope project --json | jq '.results[0]'
```

### CI/CD integration

```bash
# In your CI pipeline
./scripts/record-memory.sh "Build #${BUILD_NUMBER} passed" --kind fact --tag ci --tag build
./scripts/record-memory.sh "Deploy to staging at $(date)" --kind fact --tag deploy
```
