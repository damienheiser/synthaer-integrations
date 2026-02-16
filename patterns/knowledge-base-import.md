# Knowledge Base Import

Strategies for importing existing knowledge into Synthaer/AAKT.

## Choosing the Right Format

| Format | Best For | Script |
|--------|----------|--------|
| **Markdown** | Documentation, wikis, READMEs, notes | `import-markdown.sh` |
| **CSV** | Spreadsheets, database exports, structured data | `import-csv.sh` |
| **JSON** | API exports, structured knowledge bases | `import-json.sh` |
| **Conversations** | ChatGPT/Claude/Gemini/Copilot exports | `import-conversations.sh` |

### Decision tree:

```
Is it documentation/prose?
  → Markdown importer

Is it tabular/structured data?
  → CSV importer

Is it already in JSON format?
  → JSON importer

Is it conversation history from an AI platform?
  → Conversation importer
```

## Mapping Data to DIKW Levels

### Events (Data Level)

Raw data that you want to preserve but not necessarily surface:

- Log entries
- API responses
- Timestamps and metrics

Use `aakt_record_event` directly or import as experiences with low importance.

### Experiences (Information Level)

Processed observations with context:

- Meeting notes
- Debugging sessions
- Test results

Import as experiences (kind: 0=OBSERVATION or 3=TASK_RESULT).

### Knowledge (Knowledge Level)

Verified, reusable understanding:

- API documentation → kind: 0 (FACT)
- User preferences → kind: 1 (PREFERENCE)
- Code patterns → kind: 2 (PATTERN)
- Business rules → kind: 3 (RULE)
- Procedures/runbooks → kind: 4 (PROCEDURE)

## Tagging Strategies

### Hierarchical tags

Use consistent tag hierarchies:

```
source:wiki
source:api-docs
source:conversation

domain:auth
domain:database
domain:frontend

project:my-app
project:shared-lib
```

### Import metadata tags

Always include import source:

```bash
./importers/import-markdown.sh ./docs --tag "source:internal-wiki" --tag "imported:2025-01"
```

### Auto-generated tags

The importers automatically add:
- Source format tag (e.g., `markdown-import`, `csv-import`)
- File/directory tags for markdown imports
- Platform tag for conversation imports

## Deduplication

### Key-based deduplication

Use unique keys to prevent duplicate imports:

```bash
# Markdown importer uses file paths as keys
# Key format: md-import:relative/path/to/file.md

# For CSV/JSON, specify a key column or field
./importers/import-csv.sh data.csv --key-col id
```

### Re-importing

With keys, re-importing updates existing items rather than creating duplicates:

```bash
# First import
./importers/import-markdown.sh ./docs

# After docs are updated, re-import safely
./importers/import-markdown.sh ./docs  # Updates existing items via key match
```

## Conflict Resolution

When imported data conflicts with existing knowledge:

### 1. Detect conflicts

```bash
# Search for potentially conflicting knowledge before import
./scripts/search-knowledge.sh "API authentication" --threshold 0.8
```

### 2. Resolution strategies

| Strategy | When to Use |
|----------|-------------|
| **Replace** | Imported data is authoritative (official docs) |
| **Merge** | Both sources have partial information |
| **Challenge** | Conflict needs human review |
| **Skip** | Existing knowledge is more trustworthy |

### 3. Post-import verification

```bash
# Search for recently imported items
./scripts/search-knowledge.sh "json-import" --limit 20

# Verify a sample manually
# Then endorse or challenge as appropriate
```

## Post-Import Workflow

After importing knowledge:

1. **Verify** — Spot-check imported items for accuracy
2. **Tag** — Add domain-specific tags if the importer didn't
3. **Endorse** — Endorse verified items to start maturation
4. **Generate embeddings** — Ensure semantic search works
5. **Test retrieval** — Search for known items to confirm they're findable

```bash
# Generate embeddings for all new items
# (This happens automatically via the API, but you can trigger it)

# Test retrieval
./scripts/search-knowledge.sh "a known fact from your import"
```

## Bulk Import Best Practices

1. **Start small** — Import a subset first, verify, then do the full import
2. **Use dry-run** — Always preview with `--dry-run` before storing
3. **Batch sizing** — The REST API handles batches of 100 items; large imports are automatically chunked
4. **Rate limiting** — Add a small delay between batches for very large imports
5. **Log everything** — Keep import logs for auditing
6. **Scope appropriately** — Use `--scope project` for project-specific knowledge, `--scope global` for universal facts
7. **Set importance** — Not all imported knowledge is equally important; use `--importance` to prioritize

## Example: Full Documentation Import

```bash
# 1. Preview
./importers/import-markdown.sh ./docs --dry-run

# 2. Import with appropriate settings
./importers/import-markdown.sh ./docs \
  --scope project \
  --kind 0 \
  --importance 0.6 \
  --tag source:docs \
  --tag version:2.0

# 3. Verify
./scripts/search-knowledge.sh "getting started" --limit 3

# 4. Record the import event
./scripts/record-memory.sh \
  "Imported project documentation (42 files) from ./docs" \
  --kind fact \
  --tag import-log \
  --importance 0.4
```
