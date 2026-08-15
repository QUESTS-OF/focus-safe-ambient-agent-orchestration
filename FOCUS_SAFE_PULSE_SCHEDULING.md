# Focus-Safe-Pulse-Scheduling Implementation

**Subquest:** Calculate due pulses and persist pending work without transport

**Status:** Reference implementation

---

## Problem

An agent needs to:
1. Calculate when the NEXT pulse is due
2. Create a durable pending record
3. **NOT** send the pulse yet (no transport)
4. Guarantee exactly one record per calculation

---

## Algorithm

### Step 1: Calculate Due Time

```
Base interval: 15 minutes (900 seconds)
Last pulse: read from .claude/pulse.json
Current time: now
Due time: last_pulse + 900 sec

If no last_pulse: due_time = now (first pulse)
If due_time > now: nothing due (wait)
If due_time <= now: PULSE IS DUE
```

### Step 2: Create Pending Record

```json
{
  "timestamp": "2026-08-15T07:25:00Z",
  "pulse_id": "uuid",
  "session_id": "uuid",
  "due_time": "2026-08-15T07:25:00Z",
  "scheduled_time": "2026-08-15T07:25:00Z",
  "status": "pending",
  "reason": "scheduled_pulse",
  "transport_method": "unknown",
  "transport_status": "awaiting_implementation"
}
```

### Step 3: Persist Atomically

```bash
# Write to temp file
cat > .claude/pulse.json.tmp << PULSEEOF
{ pulse record }
PULSEEOF

# Atomic move (prevents partial writes)
mv .claude/pulse.json.tmp .claude/pulse.json

# Verify write succeeded
if [ ! -f .claude/pulse.json ]; then
  echo "ERROR: pulse record not persisted"
  exit 1
fi
```

### Step 4: Prevent Duplicates

```bash
# Check if pulse was already recorded this tick
LAST_SCHEDULED=$(jq .scheduled_time .claude/pulse.json)
THIS_TICK=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

if [ "$LAST_SCHEDULED" == "$THIS_TICK" ]; then
  echo "Pulse already created this tick - skipping"
  exit 0  # Idempotent
fi
```

---

## State Record Format

```json
{
  "timestamp": "2026-08-15T07:25:00Z",
  "operation": "focus-safe-pulse-scheduling",
  "session_id": "uuid",
  "last_pulse": "2026-08-15T07:10:00Z",
  "current_time": "2026-08-15T07:25:00Z",
  "interval_seconds": 900,
  "due": true,
  "pulse_id": "new-uuid",
  "status": "pending_transport",
  "idempotent_tick": "2026-08-15T07:25",
  "agent_status": "IDLE",
  "human_composing": false,
  "safe_to_send": true
}
```

---

## Safety Invariants

✅ **Exactly one pulse per interval** — Atomic writes prevent duplicates  
✅ **Pending record created BEFORE trying transport** — Never lose record  
✅ **No transport yet** — This is calculation only  
✅ **Agent status checked** — Only create if IDLE/STOPPED  
✅ **Composition detection checked** — Never pulse during human typing  
✅ **Restart idempotent** — Same tick → same result  

---

## Test Cases

| Scenario | Expected |
|----------|----------|
| First pulse ever | Create pulse, mark pending |
| 15 min after last | Create new pulse |
| 5 min after last | No pulse due (wait) |
| Agent is ACTIVE | Skip pulse (agent busy) |
| Human is composing | Skip pulse (user typing) |
| Restart during tick | Idempotent (same result) |
| Write fails | Log error, no state change |

---

## Dependencies

**Requires:**
- session-anchor-resolution (know the session)
- agent-liveness-observation (know if agent is ACTIVE)
- human-composition-detection (know if user is typing)

**Enables:**
- harness-input-transport (knows what to send)
- restartless-host-continuity (knows last pulse)

---

## Reference Implementation (Bash)

See focus-safe-pulse-reference.sh

---

**Critical:** This creates pending records but does NOT send them.  
Transport is separate (future subquest: harness-input-transport)

