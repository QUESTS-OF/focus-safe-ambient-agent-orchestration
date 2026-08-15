#!/bin/bash
# Prompt append coordination - check before appending prompt

SESSION_ID="${1:?Usage: $0 <session-id>}"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Step 1: Check agent status (needs liveness status)
AGENT_JSONL="$HOME/.claude/projects/C--Users-victorb/${SESSION_ID}.jsonl"
AGENT_ACTIVE="false"
if [ -f "$AGENT_JSONL" ]; then
  MTIME=$(stat -f%m "$AGENT_JSONL" 2>/dev/null || stat -c%Y "$AGENT_JSONL")
  NOW=$(date +%s)
  AGE=$((NOW - MTIME))
  if [ $AGE -lt 300 ]; then
    AGENT_ACTIVE="true"
  fi
fi

# Step 2: Check human composition
HUMAN_COMPOSING="false"
if [ -f ".claude/composing.lock" ]; then
  MTIME=$(stat -f%m ".claude/composing.lock" 2>/dev/null || stat -c%Y ".claude/composing.lock")
  NOW=$(date +%s)
  AGE=$((NOW - MTIME))
  if [ $AGE -lt 60 ]; then
    HUMAN_COMPOSING="true"
  fi
fi

# Step 3: Check if pulse is pending
PULSE_PENDING="false"
if [ -f ".claude/pulse.json" ]; then
  STATUS=$(jq -r .status ".claude/pulse.json" 2>/dev/null)
  if [ "$STATUS" = "pending" ]; then
    PULSE_PENDING="true"
  fi
fi

# Step 4: Determine if safe to append
SAFE_TO_APPEND="true"
if [ "$AGENT_ACTIVE" = "true" ]; then
  SAFE_TO_APPEND="false"
fi
if [ "$HUMAN_COMPOSING" = "true" ]; then
  SAFE_TO_APPEND="false"
fi
if [ "$PULSE_PENDING" = "true" ]; then
  SAFE_TO_APPEND="false"
fi

# Output
cat << JSONEOF
{
  "timestamp": "$TIMESTAMP",
  "session_id": "$SESSION_ID",
  "agent_active": $AGENT_ACTIVE,
  "human_composing": $HUMAN_COMPOSING,
  "pulse_pending": $PULSE_PENDING,
  "safe_to_append": $SAFE_TO_APPEND,
  "decision": "$([ "$SAFE_TO_APPEND" = "true" ] && echo "APPEND_SAFE" || echo "APPEND_BLOCKED")"
}
JSONEOF
