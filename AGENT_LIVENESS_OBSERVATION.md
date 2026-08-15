# Agent-Liveness-Observation Implementation

**Subquest:** Distinguish active, idle, stopped, and unknown from bounded evidence

**Status:** Reference implementation

---

## Problem

To schedule pulses safely, we need to know: Is the agent currently running?

States:
- **ACTIVE** — Agent is processing (recent activity in last 5 min)
- **IDLE** — Agent was active but now waiting (recent activity in last 15 min)
- **STOPPED** — Agent is not running (no activity in >15 min)
- **UNKNOWN** — Cannot determine (missing evidence)

---

## Evidence Sources

### Source 1: Transcript Liveness (Most Reliable)

```bash
# Check session .jsonl for recent entries
JSONL="$HOME/.claude/projects/C--Users-victorb/${SESSION_ID}.jsonl"
MTIME=$(stat -f%m "$JSONL" 2>/dev/null || stat -c%Y "$JSONL")
NOW=$(date +%s)
AGE=$((NOW - MTIME))

if [ $AGE -lt 300 ]; then
  echo "ACTIVE"  # Modified within 5 min
elif [ $AGE -lt 900 ]; then
  echo "IDLE"    # Modified within 15 min
else
  echo "STOPPED" # No activity for >15 min
fi
```

### Source 2: Task Status (Secondary)

```bash
# Check if Claude Code task is running
TASK_STATUS=$(gh api user/installations --jq '.installations[] | select(.app_slug=="claude-code") | .target_type')

if [ -n "$TASK_STATUS" ]; then
  echo "ACTIVE"  # Task is installed/running
else
  echo "UNKNOWN"
fi
```

### Source 3: Lock File (Tertiary)

```bash
# Check for .claude/lock file (agent holds exclusive lock while running)
if [ -f ".claude/.lock" ]; then
  LOCK_AGE=$(find .claude -name .lock -mmin -5)  # Modified in last 5 min?
  if [ -n "$LOCK_AGE" ]; then
    echo "ACTIVE"
  else
    echo "IDLE"
  fi
else
  echo "STOPPED"
fi
```

---

## Decision Tree

```
START
  ↓
Is session .jsonl present?
  → NO → UNKNOWN
  → YES ↓
Is .jsonl modified in last 5 min?
  → YES → ACTIVE
  → NO ↓
Is .jsonl modified in last 15 min?
  → YES → IDLE
  → NO ↓
Is .jsonl modified in last 24 hr?
  → YES → STOPPED
  → NO → UNKNOWN (suspicious staleness)
```

---

## State Record

```json
{
  "timestamp": "2026-08-15T07:20:00Z",
  "operation": "agent-liveness-observation",
  "session_id": "uuid",
  "status": "ACTIVE|IDLE|STOPPED|UNKNOWN",
  "evidence": {
    "transcript_mtime": 1723788000,
    "transcript_age_seconds": 120,
    "task_status": "installed|unknown",
    "lock_file": "present|absent"
  },
  "confidence": "HIGH|MEDIUM|LOW",
  "bounds": {
    "active_threshold": 300,
    "idle_threshold": 900,
    "stopped_threshold": 86400
  }
}
```

---

## Safety Invariants

✅ **Bounded observation** — Only check evidence from last 24 hours  
✅ **Staleness detection** — Flag if evidence >24hr old as UNKNOWN  
✅ **Conservative** — UNKNOWN when ambiguous, not STOPPED  
✅ **Restart-safe** — Same input (same .jsonl) → same output  
✅ **No false positives** — Don't claim ACTIVE if stale

---

## Test Cases

| Input | Expected | Rationale |
|-------|----------|-----------|
| .jsonl modified 1 min ago | ACTIVE | Recent activity |
| .jsonl modified 10 min ago | IDLE | Recent but not active |
| .jsonl modified 30 min ago | STOPPED | No recent activity |
| .jsonl modified 48 hours ago | UNKNOWN | Suspicious staleness |
| .jsonl missing | UNKNOWN | Cannot determine |
| .jsonl exists but locked | ACTIVE | Agent has file handle |

---

## Integration with Focus-Safe

Enables:
- **Pulse scheduling** — Only send pulses when IDLE or STOPPED, not ACTIVE
- **Collision detection** — Don't interrupt when ACTIVE
- **Restart recovery** — Know if we need to resume or start fresh
- **Safety gates** — Never schedule when agent is ACTIVE

---

## Reference Implementation (Bash)

See agent-liveness-reference.sh

---

**Blocks:** focus-safe-pulse-scheduling (depends on knowing agent status)

