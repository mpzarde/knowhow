---
name: pull
description: Bring this vault up to date from its git remote (changes pushed from another machine), fast-forward only. Use when {{KB_USER}} asks to pull, update, sync from, or get the latest of the vault. Never run it unasked.
---
1. Read `git:` in CLAUDE.md Settings. If `off`, say so and stop: this vault
   moves by Obsidian Sync, not git.
2. Check for a remote (`git remote get-url origin`) and an upstream
   (`git rev-parse @{u}`). If either is missing, say so and stop.
3. `git fetch`. Count what's new there (`git rev-list --count HEAD..@{u}`)
   and what's only here (`git rev-list --count @{u}..HEAD`).
4. Nothing new there: say it's up to date and stop.
5. Commits only here as well: the two machines have diverged. List both
   sides (`git log --oneline` each way) and stop; ask {{KB_USER}} how to
   proceed. Never merge, rebase or reset on your own.
6. `git pull --ff-only`. If git refuses because uncommitted changes here touch
   the same files, list those files and stop. Never stash or discard them.
7. On success, write the time to `.kb-state` (untracked, per machine): replace
   or add the line `last_pull: <date +%Y-%m-%dT%H:%M:%S%z>`. Report what came
   in (`git log --oneline` of the range) and any pages or `raw/` files to
   ingest. No `log.md` line and no commit: a pull adds nothing of its own.
