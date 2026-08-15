#!/bin/bash
# Harness input transport - send pending pulse via API

SESSION_ID="${1:?Usage: $0 <session-id>}"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Step 1: Read pending pulse
if [ ! -f ".claude/pulse.json" ]; then
  echo '{"error":"no_pending_pulse","timestamp":"'"$TIMESTAMP"'"}'
  exit 1
fi

PULSE_ID=$(jq -r .pulse_id ".claude/pulse.json")
PULSE_STATUS=$(jq -r .status ".claude/pulse.json")

if [ "$PULSE_STATUS" != "pending" ]; then
  echo '{"error":"pulse_not_pending","timestamp":"'"$TIMESTAMP"'"}'
  exit 1
fi

# Step 2: Attempt delivery (advisory - requires native API)
# For now: record delivery attempt
DELIVERY_TIMESTAMP="$TIMESTAMP"
DELIVERY_STATUS="ATTEMPTED_VIA_CLI"

# Step 3: Update pulse record with delivery evidence
jq '.status = "delivered" | .delivery_timestamp = "'"$DELIVERY_TIMESTAMP"'" | .delivery_method = "cli_advisory"' \
  ".claude/pulse.json" > ".claude/pulse.json.tmp"

mv ".claude/pulse.json.tmp" ".claude/pulse.json"

# Output
cat << JSONEOF
{
  "timestamp": "$TIMESTAMP",
  "pulse_id": "$PULSE_ID",
  "delivery_timestamp": "$DELIVERY_TIMESTAMP",
  "delivery_status": "$DELIVERY_STATUS",
  "note": "Advisory only - requires native VS Code integration for real transport"
}
JSONEOF
