# Harness-Input-Transport

**Subquest:** Prove delivery through supported API

Depends on:
- PROMPT_APPEND_COORDINATION (knows when safe to send)
- focus-safe-pulse-scheduling (knows what to send)

Logic:
- Read pending pulse from .claude/pulse.json
- Call gh CLI or supported API to inject prompt
- Record transport receipt (timestamp, status, result)
- Update pulse.json with delivery evidence
- Never claim delivery without receipt

Critical: This is ADVISORY in iteration 15.
Native VS Code integration needed for real transport.

