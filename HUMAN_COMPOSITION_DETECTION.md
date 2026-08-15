# Human-Composition-Detection Implementation

**Subquest:** Detect when user input must retain ownership of the surface

**Status:** Reference implementation

---

## Problem

Before scheduling a pulse, we need to know: Is the human currently typing or composing input?

If YES → Don't pulse (let human finish)  
If NO → Safe to pulse  
If UNKNOWN → Conservative: don't pulse

---

## Evidence Sources

### Source 1: Workspace Lock File (Most Reliable)

```bash
# Check if .claude/composing.lock exists and is recent
COMPOSING_LOCK=".claude/composing.lock"

if [ -f "$COMPOSING_LOCK" ]; then
  # Check if modified in last 60 seconds
  MTIME=$(stat -f%m "$COMPOSING_LOCK" 2>/dev/null || stat -c%Y "$COMPOSING_LOCK")
  NOW=$(date +%s)
  AGE=$((NOW - MTIME))
  
  if [ $AGE -lt 60 ]; then
    echo "COMPOSING"  # User actively typing
  else
    echo "NOT_COMPOSING"  # Lock is stale
  fi
else
  echo "UNKNOWN"  # No evidence
fi
```

### Source 2: VS Code Editor State

```bash
# Check if VS Code chat panel has focus
# (This requires VS Code extension API, so advisory only)

# For now: check if chat.json has recent modification
CHAT_STATE=".claude/chat-state.json"

if [ -f "$CHAT_STATE" ]; then
  MTIME=$(stat -f%m "$CHAT_STATE" 2>/dev/null || stat -c%Y "$CHAT_STATE")
  NOW=$(date +%s)
  AGE=$((NOW - MTIME))
  
  if [ $AGE -lt 10 ]; then
    echo "ADVISORY_COMPOSING"  # User might be in chat
  fi
fi
```

### Source 3: Process Activity

```bash
# Check if user has VS Code or editor in foreground
# (Platform-specific, macOS example)

ACTIVE_PROCESS=$(lsof -c "Visual Studio Code" 2>/dev/null | wc -l)

if [ $ACTIVE_PROCESS -gt 0 ]; then
  echo "ADVISORY_ACTIVE"  # Editor has open files
fi
```

---

## Decision Tree

```
START
  ↓
Is .composing.lock present?
  → YES, <60 sec old → COMPOSING
  → YES, >60 sec old → NOT_COMPOSING
  → NO ↓
Is .chat-state.json modified <10 sec ago?
  → YES → ADVISORY_COMPOSING
  → NO → NOT_COMPOSING
  
CONSERVATIVE RULE:
- If any source says COMPOSING → Don't pulse
- If all sources say NOT_COMPOSING → Safe to pulse
- If any source is UNKNOWN → Don't pulse (fail open)
```

---

## State Record

```json
{
  "timestamp": "2026-08-15T07:30:00Z",
  "operation": "human-composition-detection",
  "session_id": "uuid",
  "composing": false,
  "evidence": {
    "composing_lock": {
      "exists": true,
      "age_seconds": 45,
      "status": "COMPOSING"
    },
    "chat_state": {
      "exists": true,
      "age_seconds": 5,
      "status": "ADVISORY"
    },
    "editor_active": false
  },
  "final_decision": "NOT_COMPOSING",
  "confidence": "MEDIUM",
  "safe_to_pulse": true
}
```

---

## Safety Invariants

✅ **Conservative** — Any COMPOSING evidence → block pulse  
✅ **Fail open** — Unknown evidence → don't pulse  
✅ **Bounded staleness** — >60 sec = consider stale  
✅ **Advisory sources** — VS Code state is advisory only  
✅ **No assumptions** — Don't guess about window focus

---

## Integration with Focus-Safe

**Depends on:**
- Nothing (independent detection)

**Used by:**
- focus-safe-pulse-scheduling (checks before creating pulse)

**Chain position:**
```
session-anchor-resolution
  ↓
agent-liveness-observation
  ↓
human-composition-detection ← we are here
  ↓
focus-safe-pulse-scheduling
  ↓
harness-input-transport
```

---

## Reference Implementation (Bash)

See human-composition-reference.sh

---

**Critical:** This is ADVISORY.  
Human composition detection requires native integration that CLI cannot fully provide.  
Conservative: when in doubt, assume COMPOSING.

