---
name: push
description: Push this vault's commits to its git remote and record when. Use when {{KB_USER}} asks to push, back up, or send the vault to GitHub, or asks when it was last pushed. Never run it unasked.
---
1. Read `git:` in CLAUDE.md Settings. If `off`, say so and stop; turning it on
   is `setup-kb.sh {{NAME}} --git`.
2. Check for a remote (`git remote get-url origin`). If none, say so and stop;
   suggest `setup-kb.sh {{NAME}} --github` or adding a remote.
3. If there are uncommitted changes, commit them first (CLAUDE.md, Git).
4. List what will go: `git log --oneline @{u}..HEAD` (no upstream yet: all
   commits). If nothing, say it's up to date, give the last push time, stop.
5. Push: `git push`, or `git push -u origin HEAD` if there's no upstream.
   Never force-push. Never pull, merge or rebase to make a push work.
6. On success, write the time to `.kb-state` (untracked, per machine):
   replace or add the line `last_push: <date +%Y-%m-%dT%H:%M:%S%z>`.
   Report how many commits went.
7. On failure, report the error and stop. If the remote has commits this
   vault doesn't, say so and suggest `/pull` first; if that says the two
   have diverged, ask {{KB_USER}} how to proceed.

Asked only "when did I last push?": read `last_push` from `.kb-state` and give
the count of unpushed commits (`git rev-list --count @{u}..HEAD`).
