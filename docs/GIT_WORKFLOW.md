# GIT_WORKFLOW

- `main` — stable milestones only.
- `feat/*` — repair/feature branches; squash-merge optional.
- Safety tags before risky work: `backup-pre-<topic>-YYYYMMDD-HHMM`.
- Milestone tags: `v0.X.Y-<name>`.

## This session
```
backup tag: backup-pre-repair-20260824-1335  (3d1d1d6)
branch:     feat/gameplay-repair
milestone:  v0.5.0-playable
```

## Rules honoured
No force-push, no history rewrite, no `reset --hard`/`clean` on tracked work.
Uncommitted in-flight edits were committed to the branch first, then tagged.

## Remote
`origin` = https://github.com/ayushrai-hub/mario_Kart.git
Push requires credentials on this machine; result recorded in the session report
(SHA match verified when push succeeds).
