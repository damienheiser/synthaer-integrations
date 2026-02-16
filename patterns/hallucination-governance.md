# Hallucination Governance

How to detect, challenge, and learn from agent hallucinations using Synthaer/AAKT.

## Overview

When an AI agent produces incorrect output, the Synthaer trust and attestation system ensures:

1. The error is detected and challenged
2. Other agents are notified
3. Trust scores adjust automatically
4. The error becomes a learning opportunity

## The Challenge Workflow

### 1. Detection

Hallucinations are detected through:

- **Semantic contradiction** — New output conflicts with established knowledge
- **Trust signals** — ESV dimensions indicate low confidence or high uncertainty
- **Human feedback** — Users flag incorrect outputs
- **Cross-agent verification** — Multiple agents checking each other's work

### 2. Filing a Challenge

When a contradiction is detected, file a challenge attestation:

```bash
# Via script
./scripts/hallucination-report.sh <knowledge-id> "Reason for challenge"

# Via REST API
curl -X POST "$SYNTHAER_BASE_URL/v1/attestations/challenge" \
  -H "Authorization: Bearer $SYNTHAER_API_KEY" \
  -H "X-Tenant-Token: $SYNTHAER_TENANT_TOKEN" \
  -d '{
    "targetId": "<knowledge-id>",
    "targetType": "knowledge",
    "reason": "Contradicts official documentation",
    "sourceAgent": "reviewer-agent"
  }'
```

### 3. Impact

When a challenge is filed:

- The knowledge item's **confidence** decreases
- The item's **maturation stage** may regress (e.g., established → emerging)
- The challenging agent's **trust score** is factored in (trusted agents have more impact)
- Other agents consuming that knowledge are notified

### 4. Resolution

Challenges are resolved through:

- **Corroboration** — Another agent confirms the original knowledge is correct
- **Update** — The knowledge item is corrected with accurate information
- **Deletion** — The knowledge item is removed if fundamentally wrong

## ESV Signals for Hallucination Risk

The Emotional State Vector (ESV) provides early warning signals:

| Dimension | Risk Signal | Action |
|-----------|-------------|--------|
| `confidence` | Below 0.4 | Agent is unsure — flag output for review |
| `meta_uncertainty` | Above 0.7 | Agent knows it doesn't know — pause and verify |
| `context_saturation` | Above 0.8 | Context overload — risk of confabulation |
| `novelty_exposure` | Above 0.8 | Unfamiliar territory — increase verification |
| `output_coherence` | Below 0.5 | Output quality degrading — request human review |

### Monitoring ESV

```bash
# Check an agent's current ESV
curl "$SYNTHAER_BASE_URL/v1/esv?entityType=agent&entityId=my-agent" \
  -H "Authorization: Bearer $SYNTHAER_API_KEY" \
  -H "X-Tenant-Token: $SYNTHAER_TENANT_TOKEN"
```

## Trust Score Impact

Repeated hallucinations from an agent reduce its trust scores:

```
Initial trust: 0.8
After 1 challenge: 0.72 (-10%)
After 2 challenges: 0.58 (-20%)
After 3 challenges: 0.41 (-30%)
```

Trust recovery requires:
- Correct outputs that get corroborated
- Positive attestations from other agents
- Time (trust recovers slowly)

## Recording Hallucination Events

Store hallucination events as experiences for organizational learning:

```bash
./scripts/record-memory.sh \
  "Agent X hallucinated: claimed API supports GraphQL, but it only supports REST" \
  --kind fact \
  --tag hallucination \
  --tag api \
  --importance 0.8
```

## Human-in-the-Loop Escalation

Not all contradictions are hallucinations. The escalation pattern:

1. **Automated check** — Semantic search for contradictions
2. **Agent review** — Another agent evaluates the conflict
3. **Human escalation** — If agents disagree, flag for human review
4. **Resolution** — Human decision is recorded as canonical knowledge

```
Contradiction Detected
  → Agent Challenge Filed
    → Consensus among agents?
      → Yes: Auto-resolve
      → No: Escalate to human
        → Human resolves
          → Store as canonical knowledge
          → Update trust scores
```

## Best Practices

1. **Challenge early, challenge often** — It's better to have false positive challenges than to let hallucinations propagate
2. **Record the source** — When challenging, cite why you believe the output is wrong
3. **Monitor ESV trends** — Rising `meta_uncertainty` across sessions indicates a systemic issue
4. **Build verification chains** — Have critical knowledge corroborated by multiple agents before marking as canonical
5. **Learn from patterns** — Track which topics generate the most challenges to identify knowledge gaps
