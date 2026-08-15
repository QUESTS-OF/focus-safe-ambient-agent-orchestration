#!/bin/bash
# Restartless host continuity - resume after restart

SESSION_ID="${1:?Usage: $0 <session-id>}"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Step 1: On startup, read pulse state
if [ ! -f ".claude/pulse.json" ]; then
  # No prior pulse - this is startup
  cat << JSONEOF
{
  "timestamp": "$TIMESTAMP",
  "event": "startup",
  "prior_pulse": "none",
  "action": "initialize_pulse_schedule"
}
JSONEOF
  exit 0
fi

# Step 2: Check if last pulse was delivered
LAST_STATUS=$(jq -r .status ".claude/pulse.json")
LAST_ID=$(jq -r .pulse_id ".claude/pulse.json")
LAST_TIME=$(jq -r .scheduled_time ".claude/pulse.json")

if [ "$LAST_STATUS" = "delivered" ]; then
  # Already delivered - calculate next pulse
  LAST_EPOCH=$(date -d "$LAST_TIME" +%s)
  NEXT_EPOCH=$((LAST_EPOCH + 900))  # 15 min later
  NOW=$(date +%s)
  
  if [ $NEXT_EPOCH -le $NOW ]; then
    ACTION="SCHEDULE_NEW_PULSE"
  else
    ACTION="WAIT_FOR_NEXT"
  fi
else
  # Pending (not delivered) - resume transport
  ACTION="RESUME_TRANSPORT"
fi

# Output - idempotent
cat << JSONEOF
{
  "timestamp": "$TIMESTAMP",
  "event": "restart_recovery",
  "prior_pulse_id": "$LAST_ID",
  "prior_pulse_status": "$LAST_STATUS",
  "action": "$ACTION",
  "idempotent": true
}
JSONEOF
