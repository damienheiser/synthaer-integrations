# Example: Customer Support Agent with Synthaer

A complete example showing how to build a customer support bot that remembers customer context, learns from interactions, and improves over time.

## Architecture

```
Customer Message
  → Agent processes message
    → Search AAKT for customer history & relevant knowledge
    → Generate response using context
    → Store interaction as experience
    → Update trust based on customer feedback
```

## Key Features

- **Customer memory** — Remembers previous interactions, preferences, and issues
- **Knowledge base** — Searches product docs and FAQs stored in AAKT
- **Learning** — Records successful resolutions as patterns
- **Escalation** — Uses trust scores to decide when to escalate to humans

## Setup

1. Import your FAQ and product docs:

```bash
# Import FAQ
../importers/import-markdown.sh ./faq --scope global --kind 0 --tag faq

# Import product docs
../importers/import-markdown.sh ./docs --scope global --kind 0 --tag product-docs
```

2. Configure the agent to use AAKT:

```bash
export SYNTHAER_API_KEY="aakt_..."
export SYNTHAER_TENANT_TOKEN="aatt_..."
export SYNTHAER_AGENT_NAME="support-bot"
```

3. On each customer interaction:

```bash
# Search for relevant knowledge
./scripts/search-knowledge.sh "customer's question" --scope global --limit 5

# After responding, record the interaction
./scripts/record-memory.sh "Customer asked about X, resolved with Y" \
  --kind pattern --tag support --tag resolution
```

## Integration Points

- **Incoming message** → `aakt_semantic_search` for relevant context
- **Response generated** → `aakt_store_experience` to log the interaction
- **Customer satisfied** → `aakt_update_trust` with positive outcome
- **Customer escalates** → `aakt_challenge` if bot gave wrong info
- **Pattern detected** → `aakt_store_knowledge` to codify the pattern

## Coming Soon

Full implementation with a working chatbot framework. This example currently serves as an architecture reference.
