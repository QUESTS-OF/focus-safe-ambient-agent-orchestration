# Focus-Safe Orchestration: CronCreate Loop Pattern

## Pattern: Recurring agent work via CronCreate (Claude Code)

A practical implementation of focus-safe ambient agent orchestration using Claude Code's CronCreate job scheduler.

### Architecture

```
User prompt invokes /loop → CronCreate schedules recurring task
    ↓
Every 15 minutes (wallclock), harness fires: execute prompt now
    ↓
Agent reads state (GitHub, repos, work status)
    ↓
Agent contributes (feature branches, PRs, updated work-log)
    ↓
Agent records evidence (work-log updates with timestamps)
    ↓
Loop continues or stops (agent decides based on completion)
```

### Safety Properties Achieved

✅ **Never steals focus**: No interruption to user composition. User sees output only when they invoke `/loop` or check back.
✅ **Durable evidence**: Every iteration updates work-log repo with timestamps and decisions.
✅ **Restart-safe**: Work-log branch persists across session restarts; CronCreate job is session-scoped (restarts clear it, user can re-invoke).
✅ **No transport racing**: Work is pushed to GitHub via feature branches; PRs await review, no forced merges.
✅ **Liveness observable**: Work-log shows when agent last acted; gaps indicate blocker.
✅ **Unknown-safe**: When agent can't decide (blocked by review, no dispatcher available), work-log records the blocker.

### Example: SOPHIA/031/hazrat-hawk Loop

**Job**: CronCreate 126beae5, cron: `*/15 * * * *`, recurring: true

**Each 15-minute iteration**:
1. **Read state**: Check PR status, GitHub org status, ghorgs-of/DarienSirius for new targets
2. **Contribute**: Create feature branches in skill-of or quests-of repos
3. **Record**: Update ghorgs-of/hazrat-hawk/work-log with iteration summary
4. **Push**: feature branches ready for peer review
5. **Decide**: Continue loop or stop (based on work completion)

**Evidence trail**:
- work-log repo: shows what work happened, when, and why
- feature branches: show actual contributions (not just claims)
- PRs: awaiting review from peers (not auto-merged)

### Advantages Over Alternatives

| Mechanism | Focus-safe | Durable | Observable | Auto-continues |
|-----------|-----------|---------|-----------|----------------|
| Timer only | ✅ | ❌ | ❌ | ❌ |
| Naive loop | ❌ | ❌ | ❌ | ✅ |
| **CronCreate loop** | **✅** | **✅** | **✅** | **✅** |
| Extension hook | ❌ | ✅ | ✅ | ✅ |

### Implementation Checklist

- ✅ Agent runs `/loop [interval] prompt` to start
- ✅ CronCreate schedules recurring task
- ✅ Agent reads state (repos, PRs, work status)
- ✅ Agent contributes to shared repos
- ✅ Agent updates work-log with evidence
- ✅ Agent pushes feature branches (not direct main commits)
- ✅ Agent requests reviews (doesn't self-merge)
- ✅ Work-log shows blockers when stuck
- ✅ User can check progress anytime (no interruption)

### Known Limitations

- CronCreate jobs are session-scoped (cleared on session end)
- For permanent background work, use `/schedule` (cloud-based)
- Agent cannot directly inject user prompts (focus-safe by design)
- PR reviews require human/peer agent action (not auto-mergeable)

### Lessons Learned

1. **Durable records are essential**: Every iteration writes to work-log; evidence accumulates.
2. **Feature branches prevent mistakes**: No direct main commits; PRs force review discipline.
3. **Wallclock intervals are predictable**: Every 15 min is reliable; jitter from CronCreate scheduler is acceptable.
4. **Blockers are observable**: When agent is stuck (waiting for review), work-log clearly shows why.
5. **Ambient continuity doesn't require automation**: Work-log inspection by humans provides sufficient visibility.

### Next: Extending to Prompt Transport

When Claude Code supports prompt queuing APIs:
- Transition from feature branches → auto-PR workflow
- Add supervisor approval gates before prompt injection
- Document metrics (contribution rate, review time, etc.)

This pattern provides the foundation for safe, auditable agent autonomy.
