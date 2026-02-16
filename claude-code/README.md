# Claude Code Hooks for Synthaer

Persistent memory and hallucination governance for [Claude Code](https://docs.anthropic.com/en/docs/claude-code) sessions, powered by Synthaer/AAKT.

## What These Hooks Do

| Hook | Trigger | Purpose |
|------|---------|---------|
| `session-start.sh` | Session begins | Loads previous context and knowledge from AAKT |
| `pre-compact.sh` | Before context compaction | Saves current state as a checkpoint |
| `post-compact.sh` | After context compaction | Restores context from the checkpoint |
| `post-tool-use.sh` | After any tool use | Extracts knowledge from tool results |
| `hallucination-check.sh` | On output generation | Checks for contradictions with existing knowledge |

## Setup

### 1. Prerequisites

```bash
# Required tools
brew install jq curl  # macOS
# or: apt install jq curl  # Linux
```

### 2. Set Environment Variables

Add to your shell profile (`~/.bashrc`, `~/.zshrc`):

```bash
export SYNTHAER_API_KEY="aakt_your_api_key_here"
export SYNTHAER_TENANT_TOKEN="aatt_your_tenant_token_here"
export SYNTHAER_BASE_URL="https://api.synthaer.ai"  # optional
export SYNTHAER_AGENT_NAME="claude-code"              # optional
```

### 3. Install Hooks

Option A — Copy to your project:

```bash
# From the synthaer-integrations directory
cp -r claude-code/hooks/ /path/to/your/project/.claude/hooks/synthaer/
```

Option B — Symlink (keeps hooks updated):

```bash
ln -s /path/to/synthaer-integrations/claude-code/hooks \
      /path/to/your/project/.claude/hooks/synthaer
```

### 4. Configure Claude Code

Copy the example settings or merge into your existing configuration:

```bash
# View the example
cat claude-code/settings-example.json

# Copy to your project (if no existing settings)
cp claude-code/settings-example.json /path/to/your/project/.claude/settings.json
```

## Hook Details

### session-start.sh

Runs at session start. Calls `aakt_session_resume` to load previous context, then outputs recovered knowledge and experiences as additional context for Claude's system prompt.

**Environment:**
- `SYNTHAER_SESSION_ID` — Resume a specific session (optional)
- `SYNTHAER_MAX_CONTEXT_TOKENS` — Token budget for context (default: 32000)

### pre-compact.sh

Runs before Claude Code compacts its context window. Creates a checkpoint snapshot containing:
- Current session ID
- Working directory and git state
- Timestamp for recovery

Stores the checkpoint ID for `post-compact.sh` to pick up.

### post-compact.sh

Runs after context compaction. Reads the checkpoint ID from `pre-compact.sh` and calls `aakt_session_resume` to restore the most relevant context within the token budget.

### post-tool-use.sh

Runs after each tool use. Examines the tool name and result, then stores significant findings as AAKT experiences:

- **Read/Grep/Glob** — File exploration results (if substantial)
- **Bash** — Test results, build outputs, errors
- **Edit/Write** — File modifications
- **Task** — Sub-agent results

### hallucination-check.sh

Searches AAKT for existing knowledge that might contradict new output. If a high-similarity match is found:

1. Files a `challenge` attestation for human review
2. Reduces confidence in the agent's ESV
3. Outputs a warning to stderr

**Environment:**
- `SYNTHAER_HALLUCINATION_THRESHOLD` — Similarity threshold for flagging (default: 0.7)

## Logs

All hooks log to `~/.claude/hooks/logs/`. Check these for debugging:

```bash
ls ~/.claude/hooks/logs/
tail -f ~/.claude/hooks/logs/session-start-*.log
```

## Customization

The hooks are designed to be modified. Common customizations:

- **Adjust significance thresholds** in `post-tool-use.sh` to control what gets recorded
- **Change token budgets** via `SYNTHAER_MAX_CONTEXT_TOKENS` for larger/smaller contexts
- **Add tool-specific handlers** in `post-tool-use.sh` case statement
- **Tune hallucination sensitivity** via `SYNTHAER_HALLUCINATION_THRESHOLD`
