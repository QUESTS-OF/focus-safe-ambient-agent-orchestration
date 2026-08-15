#!/bin/bash
# Focus-safe pulse scheduling - reference implementation

set -e

TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
SESSION_ID="${1:?Usage: $0 <session-id>}"
AGENT_STATUS="${2:-UNKNOWN}"
HUMAN_COMPOSING="${3:-false}"

# Configuration
PULSE_INTERVAL=900  # 15 minutes
PULSE_RECORD=".claude/pulse.json"
PULSE_TEMP=".claude/pulse.json.tmp"

# Step 1: Read last pulse
if [ -f "$PULSE_RECORD" ]; then
  LAST_SCHEDULED=$(jq -r .scheduled_time "$PULSE_RECORD" 2>/dev/null || echo "unknown")
  LAST_PULSE_TIME=$(date -d "$LAST_SCHEDULED" +%s 2>/dev/null || echo "0")
else
  LAST_PULSE_TIME=0
fi

# Step 2: Calculate due time
NOW=$(date +%s)
DUE_TIME=$((LAST_PULSE_TIME + PULSE_INTERVAL))

# Step 3: Determine if pulse is due
DUE=false
if [ $DUE_TIME -le $NOW ]; then
  DUE=true
fi

# Step 4: Check safety conditions
SAFE_TO_SEND=true
if [ "$AGENT_STATUS" = "ACTIVE" ]; then
  SAFE_TO_SEND=false
fi
if [ "$HUMAN_COMPOSING" = "true" ]; then
  SAFE_TO_SEND=false
fi

# Step 5: Create pulse if due and safe
if [ "$DUE" = "true" ] && [ "$SAFE_TO_SEND" = "true" ]; then
  PULSE_ID=$(uuidgen 2>/dev/null || echo "pulse-$(date +%s)")
  
  cat > "$PULSE_TEMP" << PULSEEOF
{
  "timestamp": "$TIMESTAMP",
  "pulse_id": "$PULSE_ID",
  "session_id": "$SESSION_ID",
  "scheduled_time": "$TIMESTAMP",
  "status": "pending",
  "transport_status": "awaiting_implementation",
  "agent_status": "$AGENT_STATUS",
  "human_composing": $HUMAN_COMPOSING
}
PULSEEOF

  # Atomic move
  mv "$PULSE_TEMP" "$PULSE_RECORD"
  PULSE_CREATED="true"
else
  PULSE_CREATED="false"
fi

# Output result
cat << JSONEOF
{
  "timestamp": "$TIMESTAMP",
  "session_id": "$SESSION_ID",
  "pulse_due": $DUE,
  "pulse_created": $PULSE_CREATED,
  "agent_status": "$AGENT_STATUS",
  "human_composing": $HUMAN_COMPOSING,
  "safe_to_send": $SAFE_TO_SEND,
  "pulse_record": "$PULSE_RECORD"
}
JSONEOF
