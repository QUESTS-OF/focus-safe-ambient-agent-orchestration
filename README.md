# Focus-Safe Ambient Agent Orchestration

A quest for ambient continuity mechanisms that help an agent continue useful work without stealing human focus, corrupting composition, or claiming transport success that was not observed.

## Problem

A timer alone is not an orchestration system. A safe ambient agent must resolve the intended session, observe whether a human or agent currently owns the input surface, schedule work without racing active composition, and preserve evidence across restarts. The first implementation boundary is deliberately advisory: it may calculate and record a pulse, but it must not inject chat input.

## Safety Invariants

- Never steal focus from the user or synthesize foreground window automation.
- Never append to a prompt while the user is composing or sending.
- Preserve `unknown` when session, panel, transport, or liveness evidence is missing.
- A scheduled pulse is not a delivered prompt; delivery requires transport evidence.
- Every state transition records timestamp, source, decision, and evidence reference.
- Restarting the host must not silently duplicate a pulse or erase the last durable state.

## Capability Matrix

| Capability | Initial boundary | Evidence required |
| --- | --- | --- |
| Quest and skill discovery | filesystem and Git metadata | resolved path, remote, branch |
| Session anchor resolution | read-only | workspace/session identifiers |
| Liveness observation | read-only | bounded transcript or task evidence |
| Human composition detection | advisory | explicit composition signal or `unknown` |
| Pulse scheduling | task-owned daemon | durable pending record |
| Prompt transport | deferred | verified supported API and delivery receipt |
| Focus safety | invariant | no focus-stealing automation |

## No-Extension-First Decision Ladder

1. Use a VS Code background task for the durable advisory daemon.
2. Observe only evidence available through stable local files, task output, or supported APIs.
3. Write a pending pulse record rather than touching the chat surface.
4. Research supported prompt queuing and session identity APIs separately.
5. Consider an extension only when the supported transport boundary is proven and restart, autostart, and focus-safety tests exist.

## Quest Decomposition

- `session-anchor-resolution`: identify the intended workspace and chat session without guessing.
- `agent-liveness-observation`: distinguish active, idle, stopped, and unknown from bounded evidence.
- `human-composition-detection`: detect when user input must retain ownership of the surface.
- `focus-safe-pulse-scheduling`: calculate due pulses and persist pending work without transport.
- `prompt-append-coordination`: arbitrate append requests against composition and send races.
- `harness-input-transport`: prove delivery through a supported, non-focus-stealing mechanism.
- `restartless-host-continuity`: preserve state across task and host restarts.

## Acceptance Evidence

The quest is not complete until each claimed capability has a reproducible check and an evidence record. In particular:

- A task starts through the VS Code task runner and exposes readiness without stealing focus.
- A due pulse creates exactly one durable pending record across repeated ticks.
- Active human composition suppresses pulse creation.
- Missing identity or liveness evidence yields `unknown`, not a guessed target.
- No implementation claims a prompt was sent without a transport receipt.
- Restart recovery is idempotent and preserves the last decision.

## Known Limitations

The initial quest does not claim that a Copilot chat prompt can be safely injected from a timer. Native hooks can inspect lifecycle events, but they do not by themselves create a new chat request. Transport, panel identity, and user-send race arbitration remain separate investigations.
