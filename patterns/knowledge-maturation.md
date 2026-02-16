# Knowledge Maturation

Understanding the DIKW lifecycle and maturation stages in Synthaer/AAKT.

## DIKW Hierarchy

Synthaer organizes information in the DIKW (Data → Information → Knowledge → Wisdom) hierarchy:

| Level | AAKT Concept | Description | Example |
|-------|-------------|-------------|---------|
| **Data** | Events | Raw records of what happened | "API returned 404 at 3:15 PM" |
| **Information** | Experiences | Processed observations with context | "The /users endpoint fails when auth token expires" |
| **Knowledge** | Knowledge Items | Verified, reusable understanding | "Auth tokens expire after 24 hours and must be refreshed" |
| **Wisdom** | Canonical Knowledge | Battle-tested, high-confidence truths | "Always implement token refresh with retry logic" |

## Maturation Stages

Knowledge items progress through four stages:

### Nascent

- **Confidence**: Low (0.0 – 0.3)
- **State**: Just created, unverified
- **Trust**: Single source, no attestations
- **Action**: Needs verification before relying on it

### Emerging

- **Confidence**: Moderate (0.3 – 0.6)
- **State**: Some supporting evidence
- **Trust**: Multiple sources or endorsements
- **Action**: Usable with caution; seek corroboration

### Established

- **Confidence**: High (0.6 – 0.85)
- **State**: Well-supported, corroborated
- **Trust**: Multiple attestations, no active challenges
- **Action**: Reliable for most purposes

### Canonical

- **Confidence**: Very high (0.85 – 1.0)
- **State**: Authoritative, broadly verified
- **Trust**: Extensive corroboration, survived challenges
- **Action**: Foundation for other knowledge; reference material

## Endorse vs. Corroborate

Both increase confidence, but differently:

### Endorse

"I've reviewed this and it looks correct."

- Quick, lightweight
- Based on the endorser's judgment
- Impact weighted by endorser's trust score

```bash
# Endorse a knowledge item
curl -X POST "$SYNTHAER_BASE_URL/v1/attestations/endorse" \
  -H "Authorization: Bearer $SYNTHAER_API_KEY" \
  -H "X-Tenant-Token: $SYNTHAER_TENANT_TOKEN" \
  -d '{
    "targetId": "<knowledge-id>",
    "targetType": "knowledge",
    "sourceAgent": "reviewer-agent",
    "weight": 0.8
  }'
```

### Corroborate

"I have independent evidence that confirms this."

- Stronger signal than endorsement
- Provides supporting evidence
- Accelerates maturation

```bash
# Corroborate with evidence
curl -X POST "$SYNTHAER_BASE_URL/v1/attestations/corroborate" \
  -H "Authorization: Bearer $SYNTHAER_API_KEY" \
  -H "X-Tenant-Token: $SYNTHAER_TENANT_TOKEN" \
  -d '{
    "targetId": "<knowledge-id>",
    "targetType": "knowledge",
    "sourceAgent": "testing-agent",
    "evidence": "Confirmed via integration test: token expiry at exactly 24h"
  }'
```

## Canonical Knowledge Governance

Promoting knowledge to canonical status requires:

1. **Multiple corroborations** from independent sources
2. **Zero active challenges** (all previous challenges resolved)
3. **Time in established stage** (not rushed to canonical)
4. **Human review** for critical knowledge

### Canonical knowledge is protected:

- Cannot be deleted without elevated permissions
- Challenges against canonical knowledge require stronger evidence
- Changes create a new version rather than modifying in place

## Decay Profiles

Knowledge decays over time if not accessed or reinforced:

| Profile | Half-Life | Use Case |
|---------|-----------|----------|
| `ephemeral` | Hours | Session-specific context, temporary notes |
| `standard` | Days | Regular working knowledge |
| `persistent` | Weeks | Important project knowledge |
| `permanent` | Never | Critical rules and constraints |
| `canonical` | Never | Foundational, verified truths |

### Choosing a decay profile:

```
Is it session-specific?     → ephemeral
Is it project knowledge?    → standard or persistent
Is it an organizational rule? → permanent
Is it verified by multiple sources? → canonical
```

## Retention Strategy

1. **Ephemeral data** — Let it decay naturally. Don't store every tool result.
2. **Working knowledge** — Standard decay. If it's still useful, access refreshes it.
3. **Reference material** — Persistent decay. Imported docs, API references.
4. **Rules and constraints** — Permanent. "Never deploy on Fridays."
5. **Canonical truths** — Canonical. "The database schema uses UUID primary keys."

## Best Practices

1. **Start nascent** — All new knowledge starts unverified
2. **Corroborate, don't duplicate** — If knowledge already exists, corroborate rather than creating a copy
3. **Challenge stale knowledge** — Periodically review established knowledge for accuracy
4. **Track maturation velocity** — Knowledge that matures quickly from multiple sources is likely correct
5. **Use decay wisely** — Don't make everything permanent; let irrelevant knowledge fade
6. **Version, don't delete** — When correcting knowledge, update rather than delete to preserve history
