# Design

## Decisions
- **Karpathy LLM-wiki pattern.** The agent writes and maintains the wiki;
  the user adds sources and asks questions. `raw/` is immutable.
- **One vault per domain** (e.g. personal, a work org), so work and personal
  material never share a remote or a sync account.
- **Root router at `~/Documents/knowhow`.** The user never picks a vault: asks search all
  vaults, and `inbox/` files are routed by each vault's Boundaries.
- **Root `CLAUDE.md` names no vaults.** It finds them by listing, so adding a
  vault never changes it.
- **Tooling lives here, not in a vault.** Vaults hold knowledge only.
- **Git is opt-in per vault (`- git: on|off` in its CLAUDE.md), default off.**
  When on, the agent commits per operation, so every ingest is one
  reviewable, revertible change (Sync's history is per file). Settable at
  setup or later (`--git` / `--no-git`, or by asking). The git repo is the
  vault folder itself.
- **Git and Obsidian Sync are exclusive, per vault.** `git: off` vaults reach
  other devices by Obsidian Sync; `git: on` vaults by git (clone, push, pull)
  and stay out of Sync. Both at once moves every change twice, and Sync
  skips `.git`, so another machine gets files with no history. setup-kb
  refuses to start a fresh repo in a `git: on` vault that has no `.git`
  (that's a vault that came by Sync).
- **Outside edits get their own commit.** Changes the agent didn't make
  (e.g. the user's edits in Obsidian) are committed separately before an
  operation.
- **Agents commit, never push or pull on their own.** `/push` and `/pull`
  run only on request; pull is fast-forward only, and neither forces,
  merges, rebases or stashes: a diverged vault stops and asks. Neither
  writes a `log.md` line, which would leave a commit behind. Last push and
  pull times live in
  untracked, per-machine `.kb-state`: a tracked file would leave the repo
  one commit ahead after every push.
- **Converting an existing vault copies, then ingests.** Its notes become
  `raw/` sources and the wiki is written from them, so workflows move to
  knowhow instead of keeping two kinds of page. Copy only, never move or
  overwrite. Top-level folders are the unit of choice; the vault's top-level
  files are one more entry (non-recursive), so a cluttered root is easy to
  include or skip. The kb itself can't be a source. Ingest runs in batches
  of about 30 notes with check-ins, so a large vault isn't one giant run.
- **Same rules for every vault**, except the git setting. The folder name is
  the domain; no kinds or scope options. Domain detail, if needed, is a line
  in the vault's CLAUDE.md.
- **Route everywhere by default.** One global pointer to the kb root; opt out
  per session or per project (`kb: ignore <domain>`).
- **Remotes are opt-in** via `--github` (gh, private repo `kb-<name>`;
  implies git on).
- **Handoff notes are project sources.** The handoff tool can keep its store
  in a vault (`handoffs/`: live, tool-owned, gitignored; a folder carried by
  Sync, or in a `git: on` vault its own git repo) and
  files finished notes into `raw/handoffs/<project>/`, where the normal
  ingest finds them. Ingest keeps one `wiki/projects/` page per project;
  asks read it plus open notes.

## Open
- Skills are copied per vault, so they drift from templates and only show as
  slash commands inside a vault. Accepted for now; plain-language asks from
  `~/Documents/knowhow` cover it. Fix later: kb-wide skills symlinked into `~/.claude/skills`.
- Template changes don't reach existing vaults. Update those by hand, or add
  a sync/diff command later.
- Harness work: how other surfaces (Claude app, mobile) reach the vaults.
  Obsidian Sync covers reading on mobile; cloud Claude sessions still need a
  pushed git remote.
- Imported notes' `[[links]]` are remapped to wiki pages by the agent as it
  goes; a link to a note not yet ingested stays unlinked until it is.
- The import skill hard-codes the knowhow repo path at setup; moving the repo
  means re-rendering or editing it.
- Sync-only vaults (`git: off`) have no whole-vault rollback; Sync's per-file
  history is all there is.
- Handoffs go to one vault. Routing work and personal projects to their own
  vaults (by repo owner, say) is the next step if both are used.
