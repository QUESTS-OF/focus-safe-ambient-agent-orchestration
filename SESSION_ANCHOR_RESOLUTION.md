# Session-Anchor-Resolution Implementation

**Subquest:** Identify the intended workspace and chat session without guessing

## Problem

An agent needs to find:
1. Its workspace path
2. Its chat session ID
3. Without guessing or hallucinating

## Resolution Algorithm

### Step 1: Workspace Root
```
Try: git rev-parse --show-toplevel
Try: find . -name .claude -type d
Try: pwd (if .claude exists)
Else: UNKNOWN
```

### Step 2: Session Identity
```
Try: echo $CLAUDE_SESSION_ID
Try: cat .claude/session.json | jq .session_id
Try: ls -t ~/.claude/projects/*/[uuid].jsonl | head -1
Else: UNKNOWN
```

### Step 3: Verify Liveness
```
Check: Is session .jsonl modified within 15 min?
Result: ACTIVE, IDLE, or UNKNOWN
```

### Step 4: Verify Match
```
Check: Does workspace contain session reference?
Result: VERIFIED, MISMATCH, or UNKNOWN
```

## Safety Invariants

- Never guess: missing evidence → UNKNOWN
- Preserve ambiguity: multiple valid paths → AMBIGUOUS
- Record everything: every decision is traceable
- Fail open: when blocked, propagate UNKNOWN

## State Record

```json
{
  "timestamp": "2026-08-15T07:15:00Z",
  "workspace": "/path/or/UNKNOWN",
  "session_id": "uuid-or-UNKNOWN",
  "liveness": "ACTIVE|IDLE|UNKNOWN",
  "verification": "VERIFIED|MISMATCH|UNKNOWN",
  "result": "SUCCESS|UNKNOWN"
}
```

## Test Cases

| Case | Expected |
|------|----------|
| Active session, known workspace | SUCCESS |
| Missing session ID | UNKNOWN |
| Stale session (.jsonl >24hr) | IDLE |
| Workspace mismatch session | MISMATCH |
| Ambiguous workspace | AMBIGUOUS |

## Integration

Enables:
- Safe pulse scheduling (correct session target)
- Restart recovery (same anchor after reboot)
- Transport safety (right workspace)

**Blocks:** focus-safe-pulse-scheduling

