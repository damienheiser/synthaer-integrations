# Knowledge Base Importers

Import existing knowledge into Synthaer from multiple formats.

## Importers

| Script | Format | Use Case |
|--------|--------|----------|
| `import-markdown.sh` | Markdown files | Documentation, wikis, notes |
| `import-csv.sh` | CSV/TSV | Spreadsheets, databases, exports |
| `import-json.sh` | JSON arrays | Structured data, API exports |
| `import-conversations.sh` | Conversation exports | ChatGPT, Claude, Gemini, Copilot |

## Shared Library

All importers use `lib/aakt-rest.sh` — a shared REST API client. Source it in your own scripts:

```bash
source ./importers/lib/aakt-rest.sh
aakt_store_knowledge "My fact" 0 "project" 0.5
```

## Usage

### Import Markdown

```bash
# Preview what would be imported
./import-markdown.sh ./docs --dry-run

# Import with custom scope and tags
./import-markdown.sh ./wiki --scope global --tag wiki --tag internal

# Non-recursive (top-level only)
./import-markdown.sh ./notes --no-recursive
```

Each markdown file becomes one knowledge item:
- **Title**: Extracted from the first `# heading`
- **Key**: `md-import:<relative-path>` (for deduplication)
- **Tags**: source tag, directory, filename

### Import CSV

```bash
# Basic: text is in column 1
./import-csv.sh data.csv

# With column mapping
./import-csv.sh knowledge.csv --text-col content --tag-col tags --kind-col type

# TSV file
./import-csv.sh data.tsv --delimiter $'\t' --text-col 2
```

### Import JSON

```bash
# Array of objects with "text" field (minimum)
./import-json.sh knowledge.json

# With extra tags
./import-json.sh facts.json --tag imported --tag v2 --scope global
```

Expected format:
```json
[
  { "text": "Knowledge item text", "tags": ["tag1"], "kind": 0, "scope": "project" },
  { "text": "Minimal item" }
]
```

### Import Conversations

```bash
# ChatGPT export
./import-conversations.sh conversations.json --platform chatgpt

# Claude export (preview only)
./import-conversations.sh claude-export.json --platform claude --dry-run

# Skip sensitive items
./import-conversations.sh export.json --platform gemini --no-sensitive
```

Supported platforms: `chatgpt`, `claude`, `gemini`, `copilot`, `generic`

## Knowledge Kinds

| Value | Name | Description |
|-------|------|-------------|
| 0 | FACT | Factual knowledge |
| 1 | PREFERENCE | User/system preferences |
| 2 | PATTERN | Behavioral patterns |
| 3 | RULE | Rules and constraints |
| 4 | PROCEDURE | Step-by-step procedures |

## Scopes

| Scope | Description |
|-------|-------------|
| `global` | Available to all agents and sessions |
| `user` | Specific to a user |
| `project` | Specific to a project |

## Tips

- Always use `--dry-run` first to preview imports
- Use unique `--key` values to enable idempotent re-imports
- Tag imports with a source identifier for traceability
- See [Knowledge Base Import Patterns](../patterns/knowledge-base-import.md) for strategies
