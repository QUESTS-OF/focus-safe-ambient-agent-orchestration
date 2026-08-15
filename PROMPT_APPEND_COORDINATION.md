# Prompt-Append-Coordination

**Subquest:** Arbitrate append requests against composition and send races

Depends on:
- session-anchor-resolution (knows session)
- agent-liveness-observation (knows if agent active)
- human-composition-detection (knows if user typing)
- focus-safe-pulse-scheduling (knows pending pulses)

Logic:
- If agent ACTIVE → don't append (agent busy)
- If human COMPOSING → don't append (user typing)
- If pending pulse exists → don't append (transport in progress)
- Else → safe to append

Implementation: Check all conditions before allowing prompt append.

