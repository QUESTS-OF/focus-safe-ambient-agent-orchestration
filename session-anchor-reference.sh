#!/bin/bash
# Session anchor resolution - reference implementation

TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Step 1: Workspace
if git rev-parse --show-toplevel &>/dev/null; then
  WORKSPACE=$(git rev-parse --show-toplevel)
  WS_METHOD="git"
elif [ -d ".claude" ]; then
  WORKSPACE=$(pwd)
  WS_METHOD=".claude"
else
  WORKSPACE="UNKNOWN"
  WS_METHOD="UNKNOWN"
fi

# Step 2: Session
if [ -n "$CLAUDE_SESSION_ID" ]; then
  SESSION="$CLAUDE_SESSION_ID"
  SESS_METHOD="env"
elif [ -f ".claude/session.json" ] 2>/dev/null; then
  SESSION=$(jq -r .session_id .claude/session.json 2>/dev/null)
  SESS_METHOD=".claude"
else
  SESSION="UNKNOWN"
  SESS_METHOD="UNKNOWN"
fi

# Step 3: Liveness (if session found)
if [ "$SESSION" != "UNKNOWN" ]; then
  JSONL="$HOME/.claude/projects/C--Users-victorb/${SESSION}.jsonl"
  if [ -f "$JSONL" ]; then
    LIVENESS="ACTIVE"
  else
    LIVENESS="UNKNOWN"
  fi
else
  LIVENESS="UNKNOWN"
fi

# Result
RESULT="SUCCESS"
if [ "$WORKSPACE" = "UNKNOWN" ] || [ "$SESSION" = "UNKNOWN" ]; then
  RESULT="UNKNOWN"
fi

# Output as JSON
cat << JSONEOF
{
  "timestamp": "$TIMESTAMP",
  "workspace": "$WORKSPACE",
  "workspace_method": "$WS_METHOD",
  "session_id": "$SESSION",
  "session_method": "$SESS_METHOD",
  "liveness": "$LIVENESS",
  "result": "$RESULT"
}
JSONEOF
