# Multi-Agent Trust

Designing trust networks for multi-agent systems using Synthaer/AAKT.

## Why Trust Matters

In multi-agent systems, not all agents are equally reliable:

- A code-review agent may be highly trustworthy for security analysis
- A general-purpose agent may produce occasional hallucinations
- A newly deployed agent has no track record

Synthaer's trust network lets agents reason about the reliability of knowledge based on who produced it.

## Trust Network Topology

### Hub-and-Spoke

One orchestrator agent manages trust for all worker agents:

```
                 ┌─────────────┐
                 │ Orchestrator │
                 └──────┬──────┘
           ┌────────────┼────────────┐
     ┌─────┴─────┐ ┌────┴────┐ ┌────┴────┐
     │ Research   │ │ Coding  │ │ Review  │
     │ Agent      │ │ Agent   │ │ Agent   │
     └───────────┘ └─────────┘ └─────────┘
```

Best for: Simple systems with clear hierarchy.

### Peer-to-Peer

Every agent can evaluate every other agent:

```
     ┌──────────┐     ┌──────────┐
     │ Agent A   │◄───►│ Agent B   │
     └─────┬────┘     └─────┬────┘
           │                 │
     ┌─────┴────┐     ┌─────┴────┐
     │ Agent C   │◄───►│ Agent D   │
     └──────────┘     └──────────┘
```

Best for: Collaborative systems where agents specialize.

### Reputation Chain

Trust flows through endorsements:

```
  Canonical Agent → Trusted Agent → New Agent
  (trust: 0.95)    (trust: 0.80)   (trust: 0.50)
```

New agents inherit partial trust from their endorsers.

## Mayer Model Dimensions

AAKT trust is modeled on the Mayer Model of trust with three dimensions:

### Ability

Can the agent do the task well?

- Measured by: successful task completions, quality of outputs
- Updated via: `positive` outcomes for correct work, `negative` for errors

### Benevolence

Does the agent act in the user's/system's best interest?

- Measured by: alignment with stated goals, lack of harmful outputs
- Updated via: trust interactions and ESV `value_alignment`

### Integrity

Is the agent consistent and transparent?

- Measured by: consistency of outputs over time, honesty about uncertainty
- Updated via: attestation history, ESV `output_coherence`

## Managing Trust

### Initialize trust for a new agent

```bash
# Set initial trust from orchestrator to new agent
./scripts/record-memory.sh "Agent 'summarizer-v2' deployed, initial trust established" --kind fact

# Via REST
aakt_update_trust "agent" "orchestrator" "agent" "summarizer-v2" "neutral" 0.5
```

### Update trust based on outcomes

```bash
# Agent produced correct output
aakt_update_trust "agent" "reviewer" "agent" "coder" "positive"

# Agent produced incorrect output
aakt_update_trust "agent" "reviewer" "agent" "coder" "negative"
```

### Query trust before using knowledge

```bash
# Check if a source agent is trusted
curl "$SYNTHAER_BASE_URL/v1/trust?fromType=agent&fromId=my-agent&toType=agent&toId=source-agent" \
  -H "Authorization: Bearer $SYNTHAER_API_KEY" \
  -H "X-Tenant-Token: $SYNTHAER_TENANT_TOKEN"
```

## Trust Propagation

Trust propagates through the network:

1. Agent A trusts Agent B (score: 0.8)
2. Agent B trusts Agent C (score: 0.7)
3. Agent A's transitive trust in C: 0.8 × 0.7 = 0.56

This means:
- Knowledge produced by C and endorsed by B carries 56% confidence for A
- Direct interactions always override transitive trust

## Handling Untrusted Agents

When an agent's trust drops below threshold:

1. **Quarantine** — Flag all knowledge from that agent for review
2. **Require corroboration** — Don't accept knowledge from untrusted agents without independent verification
3. **Escalate** — Notify human operators when trust drops below 0.3
4. **Recovery path** — Allow trust rebuilding through verified correct outputs

```bash
# Record a trust concern
./scripts/record-memory.sh \
  "Agent 'summarizer-v1' trust dropped below 0.3 — outputs require human review" \
  --kind rule \
  --tag trust \
  --importance 0.9
```

## Best Practices

1. **Start with neutral trust** — Don't assume new agents are trustworthy or untrustworthy
2. **Trust is domain-specific** — An agent trusted for coding may not be trusted for medical advice
3. **Monitor trust trends** — Gradually declining trust indicates a systemic issue
4. **Use weighted outcomes** — Not all errors are equal; weight critical failures higher
5. **Preserve trust history** — Don't reset trust; let it evolve naturally
6. **Human override** — Always allow human operators to manually adjust trust when needed
