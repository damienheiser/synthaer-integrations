# Example: Code Review Agent with Synthaer

A complete example showing how to build a code review agent that accumulates knowledge about code patterns, tracks recurring issues, and improves review quality over time.

## Architecture

```
PR Submitted
  → Agent reviews code changes
    → Search AAKT for relevant patterns and past issues
    → Check for known anti-patterns
    → Generate review comments
    → Store findings as experiences
    → Update knowledge base with new patterns
```

## Key Features

- **Pattern memory** — Remembers code patterns and anti-patterns across reviews
- **Historical context** — Knows what issues were found in similar code before
- **Trust-weighted reviews** — Review confidence based on the agent's track record
- **Hallucination governance** — Cross-references suggestions with established patterns

## Setup

1. Import your coding standards:

```bash
# Import style guide
../importers/import-markdown.sh ./coding-standards --scope project --kind 3 --tag rules

# Import known anti-patterns
../importers/import-json.sh ./anti-patterns.json --scope project --tag anti-pattern
```

2. Configure the agent:

```bash
export SYNTHAER_API_KEY="aakt_..."
export SYNTHAER_TENANT_TOKEN="aatt_..."
export SYNTHAER_AGENT_NAME="code-reviewer"
```

3. On each code review:

```bash
# Search for relevant patterns
./scripts/search-knowledge.sh "authentication middleware pattern" --scope project

# Record review findings
./scripts/record-memory.sh "Found SQL injection risk in user input handling" \
  --kind pattern --tag security --tag sql-injection --importance 0.9

# If a previous review suggestion was wrong, challenge it
./scripts/hallucination-report.sh <knowledge-id> "Pattern doesn't apply to parameterized queries"
```

## Integration Points

- **PR opened** → `aakt_semantic_search` for relevant patterns
- **Issue found** → `aakt_store_experience` with the finding
- **Review accepted** → `aakt_update_trust` positive + endorse patterns used
- **Review rejected** → `aakt_update_trust` negative + challenge incorrect patterns
- **New pattern identified** → `aakt_store_knowledge` to codify it

## Coming Soon

Full implementation with GitHub PR webhook integration. This example currently serves as an architecture reference.
