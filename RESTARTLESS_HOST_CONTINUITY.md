# Restartless-Host-Continuity

**Subquest:** Preserve state across task and host restarts

Depends on:
- All prior subquests (for complete state)

Logic:
1. On startup, read .claude/pulse.json
2. Check if last_pulse was delivered (receipt present)
3. If pending (no receipt) → resume transport or retry
4. If delivered → calculate next pulse time
5. Restart idempotent (same sequence always)

Critical: Prevent duplicate pulses across restarts.
Use atomic writes (atomic move, not append).

