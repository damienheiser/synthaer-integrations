# Context Management

Patterns for managing agent context across sessions, compactions, and handoffs using Synthaer/AAKT.

## The Context Problem

AI agents have limited context windows. When context fills up:

- Older information is lost
- Sessions can't be resumed
- Agent handoffs lose critical state
- Knowledge accumulated during a session disappears

Synthaer solves this with persistent memory that survives beyond any single context window.

## Pre-Compaction Checkpointing

Before context is compacted, save a checkpoint:

```bash
# Automatic (via Claude Code hook)
# pre-compact.sh runs automatically before compaction

# Manual
./scripts/context-compact.sh --session "$SESSION_ID"
```

### What to checkpoint:

- Current task and progress
- Key findings from the session
- Working directory and git state
- Active decisions and their rationale
- Unresolved questions

### Checkpoint structure:

```json
{
  "snapshotType": "checkpoint",
  "title": "Pre-compaction checkpoint",
  "state": {
    "sessionId": "...",
    "activeTask": "Implementing user auth",
    "keyFindings": ["Found auth middleware at /src/auth", "Uses JWT tokens"],
    "gitBranch": "feature/auth",
    "openQuestions": ["Should we use refresh tokens?"]
  }
}
```

## Session Resume

Resume a session with full context recovery:

```bash
./scripts/session-start.sh --resume "$SESSION_ID" --max-tokens 32000
```

The resume process:

1. Loads the latest checkpoint for the session
2. Retrieves relevant experiences (ordered by recency and importance)
3. Retrieves matching knowledge items
4. Packs everything within the token budget
5. Returns a structured context pack

### Token budgeting

The context pack respects your token budget:

| Budget | Typical content |
|--------|----------------|
| 8,000 | Essential knowledge + last 5 experiences |
| 32,000 | Full knowledge base + last 20 experiences |
| 128,000 | Everything available |

## Agent Handoff

When one agent hands off to another:

### 1. Source agent creates a handoff snapshot

```bash
aakt_context_create \
  "handoff" \
  "agent-a" \
  "Handoff to agent-b" \
  "Completed auth module, needs testing" \
  '{"completedWork": [...], "pendingWork": [...], "criticalContext": [...]}'
```

### 2. Target agent resumes with the snapshot

```bash
aakt_session_resume "$SESSION_ID" "agent-b" 64000
```

### 3. Trust is preserved

The handoff snapshot includes trust context, so the receiving agent knows:
- Which knowledge items are well-established vs. nascent
- Which sources are trustworthy
- What challenges are outstanding

## Context Pack Building

Build custom context packs with filters:

```bash
# Focus on a specific topic
./scripts/context-compact.sh --query "authentication" --max-tokens 16000

# Full context for a session
./scripts/context-compact.sh --session "$SESSION_ID" --json
```

### Filtering strategies:

- **By importance** — Only include items above a threshold
- **By recency** — Prioritize recent experiences
- **By semantic relevance** — Match a query for focused context
- **By session** — Scope to a specific session's content
- **By agent** — Include only specific agents' contributions

## Compaction Loop Pattern

For long-running agents:

```
Start Session
  → Work (accumulate context)
    → Context 80% full?
      → Save checkpoint
      → Compact context
      → Restore from checkpoint
      → Continue working
    → Task complete?
      → Save final checkpoint
      → End session
```

## Best Practices

1. **Checkpoint before compaction** — Never lose context; always save before the window shrinks
2. **Use semantic queries** — When resuming, use a query to focus on relevant context rather than loading everything
3. **Budget tokens wisely** — Leave room for the agent's working memory; don't fill the entire context with recovered state
4. **Tag experiences** — Use consistent tags so context packs can filter effectively
5. **Separate concerns** — Use different sessions for different tasks to avoid context pollution
6. **Review checkpoint quality** — Periodically verify that checkpoints contain useful, accurate information
