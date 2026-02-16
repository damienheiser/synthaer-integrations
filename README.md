# Synthaer Integrations

Best-practice scripts, hooks, and importers for [Synthaer](https://synthaer.ai) — The Knowledge Layer for AI Agents.

> Persistent memory, knowledge graphs, and semantic understanding for any AI agent.

## What's Inside

| Directory | Description |
|-----------|-------------|
| [`claude-code/`](./claude-code/) | Claude Code hooks for session management, context compaction, and hallucination governance |
| [`scripts/`](./scripts/) | Universal bash scripts for any agent or CI pipeline |
| [`importers/`](./importers/) | Knowledge Base import scripts (Markdown, CSV, JSON, conversation exports) |
| [`patterns/`](./patterns/) | Best practice documentation and design patterns |
| [`examples/`](./examples/) | Complete integration examples |

## Quick Start

### 1. Clone the repo

```bash
git clone https://github.com/synthaer/synthaer-integrations.git
cd synthaer-integrations
```

### 2. Set your credentials

```bash
cp .env.example .env
# Edit .env with your Synthaer API key and tenant token
source .env
```

### 3. Run your first import

```bash
# Import a directory of markdown files as knowledge
./importers/import-markdown.sh ./your-docs --dry-run

# Store a quick memory
./scripts/record-memory.sh "Project uses React 18 with TypeScript" --kind fact

# Search your knowledge base
./scripts/search-knowledge.sh "React setup"
```

## Setup

### Prerequisites

- **bash** 4.0+
- **curl** — HTTP client
- **jq** — JSON processor ([install](https://jqlang.github.io/jq/download/))

### Environment Variables

| Variable | Required | Description |
|----------|----------|-------------|
| `SYNTHAER_API_KEY` | Yes | Your Synthaer API key (`aakt_...`) |
| `SYNTHAER_TENANT_TOKEN` | Yes | Your tenant token (`aatt_...`) |
| `SYNTHAER_BASE_URL` | No | API base URL (default: `https://api.synthaer.ai`) |
| `SYNTHAER_SESSION_ID` | No | Current session ID for context tracking |
| `SYNTHAER_AGENT_NAME` | No | Agent identifier (default: varies by script) |

## Claude Code Integration

Wire up persistent memory for Claude Code sessions. See [`claude-code/README.md`](./claude-code/README.md) for full setup instructions.

```bash
# Copy hooks to your project
cp -r claude-code/hooks/ .claude/hooks/synthaer/

# Add to your Claude Code settings
# See claude-code/settings-example.json
```

## Knowledge Base Import

Import existing knowledge from multiple formats:

```bash
# Markdown files (documentation, wikis, notes)
./importers/import-markdown.sh ./docs --scope project

# CSV data (spreadsheets, databases)
./importers/import-csv.sh data.csv --text-col content --tag-col tags

# JSON arrays
./importers/import-json.sh knowledge.json

# Conversation exports (ChatGPT, Claude, Gemini, Copilot)
./importers/import-conversations.sh export.json --platform chatgpt
```

See [`importers/README.md`](./importers/README.md) for detailed documentation.

## Best Practices

- [Hallucination Governance](./patterns/hallucination-governance.md) — Challenge, trust, and ESV workflows
- [Context Management](./patterns/context-management.md) — Compaction, snapshots, and handoffs
- [Multi-Agent Trust](./patterns/multi-agent-trust.md) — Trust network design patterns
- [Knowledge Maturation](./patterns/knowledge-maturation.md) — DIKW lifecycle best practices
- [Knowledge Base Import](./patterns/knowledge-base-import.md) — Import strategies and data mapping

## REST API

All scripts use the Synthaer REST API. The shared client library is at [`importers/lib/aakt-rest.sh`](./importers/lib/aakt-rest.sh).

Available functions:

| Function | Endpoint | Description |
|----------|----------|-------------|
| `aakt_store_knowledge` | POST /v1/knowledge | Store a knowledge item |
| `aakt_semantic_search` | POST /v1/knowledge/search | Semantic similarity search |
| `aakt_store_experience` | POST /v1/experiences | Store an experience record |
| `aakt_challenge` | POST /v1/attestations/challenge | File a challenge attestation |
| `aakt_update_trust` | POST /v1/trust | Update trust relationships |
| `aakt_record_event` | POST /v1/events | Record a raw event |
| `aakt_import_conversation` | POST /v1/import/conversation | Import conversation exports |
| `aakt_session_resume` | POST /v1/sessions/resume | Resume a session with context |
| `aakt_context_build` | POST /v1/context/build | Build token-budgeted context |
| `aakt_context_create` | POST /v1/context | Create a context snapshot |
| `aakt_update_esv` | POST /v1/esv | Update emotional state vector |

## Contributing

This is a living repository that evolves with the Synthaer product. Contributions welcome!

1. Fork the repo
2. Create a feature branch (`git checkout -b feature/my-integration`)
3. Commit your changes
4. Open a Pull Request

## License

[MIT](./LICENSE)

---

Built with Synthaer — giving AI agents the memory they deserve.
