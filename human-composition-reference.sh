#!/bin/bash
# Human composition detection - reference implementation

TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Configuration
COMPOSING_LOCK=".claude/composing.lock"
COMPOSING_THRESHOLD=60  # seconds
CHAT_STATE=".claude/chat-state.json"
CHAT_THRESHOLD=10

# Step 1: Check composing lock
LOCK_COMPOSING="false"
if [ -f "$COMPOSING_LOCK" ]; then
  MTIME=$(stat -f%m "$COMPOSING_LOCK" 2>/dev/null || stat -c%Y "$COMPOSING_LOCK")
  NOW=$(date +%s)
  AGE=$((NOW - MTIME))
  
  if [ $AGE -lt $COMPOSING_THRESHOLD ]; then
    LOCK_COMPOSING="true"
  fi
fi

# Step 2: Check chat state
CHAT_ACTIVE="false"
if [ -f "$CHAT_STATE" ]; then
  MTIME=$(stat -f%m "$CHAT_STATE" 2>/dev/null || stat -c%Y "$CHAT_STATE")
  NOW=$(date +%s)
  AGE=$((NOW - MTIME))
  
  if [ $AGE -lt $CHAT_THRESHOLD ]; then
    CHAT_ACTIVE="true"
  fi
fi

# Step 3: Final decision (conservative)
if [ "$LOCK_COMPOSING" = "true" ] || [ "$CHAT_ACTIVE" = "true" ]; then
  COMPOSING="true"
  CONFIDENCE="HIGH"
else
  COMPOSING="false"
  CONFIDENCE="MEDIUM"
fi

# Safe to pulse only if not composing
SAFE_TO_PULSE="true"
if [ "$COMPOSING" = "true" ]; then
  SAFE_TO_PULSE="false"
fi

# Output
cat << JSONEOF
{
  "timestamp": "$TIMESTAMP",
  "composing": $COMPOSING,
  "lock_composing": $LOCK_COMPOSING,
  "chat_active": $CHAT_ACTIVE,
  "confidence": "$CONFIDENCE",
  "safe_to_pulse": $SAFE_TO_PULSE
}
JSONEOF
