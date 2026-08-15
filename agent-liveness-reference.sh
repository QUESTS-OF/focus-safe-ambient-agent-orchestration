#!/bin/bash
# Agent liveness observation - reference implementation

TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
SESSION_ID="${1:?Usage: $0 <session-id>}"

# Step 1: Find transcript
JSONL="$HOME/.claude/projects/C--Users-victorb/${SESSION_ID}.jsonl"

if [ ! -f "$JSONL" ]; then
  STATUS="UNKNOWN"
  REASON="transcript_missing"
  CONFIDENCE="HIGH"
else
  # Step 2: Check modification time
  MTIME=$(stat -f%m "$JSONL" 2>/dev/null || stat -c%Y "$JSONL" 2>/dev/null)
  NOW=$(date +%s)
  AGE=$((NOW - MTIME))
  
  # Step 3: Classify based on age
  if [ $AGE -lt 300 ]; then
    STATUS="ACTIVE"
    REASON="modified_<5min"
    CONFIDENCE="HIGH"
  elif [ $AGE -lt 900 ]; then
    STATUS="IDLE"
    REASON="modified_<15min"
    CONFIDENCE="HIGH"
  elif [ $AGE -lt 86400 ]; then
    STATUS="STOPPED"
    REASON="modified_<24hr"
    CONFIDENCE="MEDIUM"
  else
    STATUS="UNKNOWN"
    REASON="suspicious_staleness"
    CONFIDENCE="LOW"
  fi
fi

# Output JSON
cat << JSONEOF
{
  "timestamp": "$TIMESTAMP",
  "session_id": "$SESSION_ID",
  "status": "$STATUS",
  "reason": "$REASON",
  "confidence": "$CONFIDENCE",
  "age_seconds": $AGE
}
JSONEOF
