# knowhow

Tools to set up a Claude-maintained knowledge base: LLM wikis (Karpathy
pattern) split into domain-segregated vaults, with one place to ask across them.

- **Vaults** hold one domain each (personal, a work org, family history...),
  each with its own rules. Each reaches your other devices one way: Obsidian
  Sync, or git. Not both.
- **Claude maintains the wiki.** You drop sources in; Claude writes and links
  the pages and cites sources.
- **Git is opt-in, per vault.** With `git: on`, Claude commits after every
  operation, so each ingest is one reviewable, revertible commit, and git
  (push and pull) is how the vault moves between machines. It pushes only
  when you ask. With `git: off` (the default), use Obsidian Sync.
- **One entry point.** From `~/Documents/knowhow` you ask across every vault, and files you
  drop in `inbox/` are routed to the right vault.

```
~/Documents/knowhow/
  CLAUDE.md -> ~/projects/knowhow/templates/root/CLAUDE.md   # router
  inbox/                                          # drop new sources here
  personal/                                       # a vault (own repo if git: on)
    CLAUDE.md                                     # the vault's rules
    raw/                                          # sources, never edited
    wiki/                                         # Claude's pages, by topic
    index.md  log.md  .claude/skills/             # map, history, /ingest /ask /lint /push /pull /import
  acme/                                           # another domain
```

## Getting started

**Prerequisites.** The script checks these first. It stops before changing
anything if a required one is missing, and prints install commands
(Homebrew or apt) for anything recommended.

| | Needed for |
|---|---|
| git, with `user.name`/`user.email` set | required with `--git`, `--github`, `--clone` |
| perl | required: fills in templates (built into macOS) |
| pandoc | recommended: converts .docx, .epub, .html and other non-text sources for ingest |
| [gh](https://cli.github.com), signed in | required with `--github`; recommended otherwise |
| [Claude Code](https://claude.com/claude-code), CLI or Claude desktop app | needed to use the kb, not to set it up; setup warns if neither is found |
| pdftotext (poppler) | recommended: large or scanned PDFs |
| [Obsidian](https://obsidian.md) | optional: browsing vaults |

1. **Get the tools**
   ```
   git clone https://github.com/mpzarde/knowhow.git ~/projects/knowhow
   ```
2. **Create your first vault**
   ```
   ~/projects/knowhow/bin/setup-kb.sh personal --github
   ```
   This creates `~/Documents/knowhow` with the router and `inbox/`, creates `~/Documents/knowhow/personal`
   as a git repo with a first commit, creates a private GitHub repo
   (`kb-personal`) and pushes to it, and adds a pointer to
   `~/.claude/CLAUDE.md` so Claude checks the kb from any project.
   Use `--git` instead for local history only, or neither for no git at all.
3. **Add a source.** Drop a file (PDF, doc, note, web clip) in `~/Documents/knowhow/inbox/`.
4. **Ingest it**
   ```
   cd ~/Documents/knowhow && claude
   > ingest the inbox
   ```
   Claude picks the vault, moves the file to that vault's `raw/`, writes the
   pages, updates the indexes, and (with `git: on`) commits.
5. **Ask.** In the same session: `> what do I know about <topic>?` or
   `> where did I put <thing>?` You don't need to know which vault it's in:
   Claude searches all of them and says where the answer came from.

Claude never pushes on its own. Say "push personal" (or "push all") when you
want a backup; see [Git, pushing and pulling](#git-pushing-and-pulling). Check a vault's health now and then: `cd ~/Documents/knowhow/<vault> && claude`, then `/lint`.

## Converting an existing vault

Already keep notes in Obsidian (or any folder of notes)? Bring them over:
```
cd ~/Documents/knowhow && claude
> convert ~/Documents/MyVault
```
1. Claude scans it and shows each top-level folder (notes, docs, media,
   size, newest file, whether it's already imported). Files at the top of
   the vault are one entry, `(root)`, without its subfolders. Dot-folders
   like `.obsidian` are skipped.
2. You pick the folders, and which vault each goes to.
3. They're **copied** into that vault's `raw/<vault-name>/<folder>/`. The
   original is never changed and nothing in the kb is overwritten, so it's
   safe to re-run.
4. Claude ingests one folder at a time, in batches of about 30 notes,
   checking in between. Your notes become sources; the wiki is written
   from them, citing back to each note.

Inside a vault, `/import <path>` does the same for that vault only. The
scan and copy are `bin/kb-import.sh` if you want to run them yourself.

## Adding a domain

```
setup-kb.sh acme --github
```
The folder name is the domain. Every vault gets the same rules: it holds only
its own domain's material, and Claude asks when a source looks like it belongs
elsewhere. Nothing else to configure; the router finds new vaults by listing
`~/Documents/knowhow`.

To give Claude a clearer picture of a domain, add a line under Boundaries in
the vault's `CLAUDE.md` (e.g. "Acme work: projects, clients, internal tools").

## Ignoring a domain

Every domain is used everywhere by default. To leave one out, say so:
- **For a session:** "ignore personal".
- **For a project:** add `kb: ignore personal` to that project's `CLAUDE.md`.

## Git, pushing and pulling

Each vault's `CLAUDE.md` has a setting, `- git: on|off`. New vaults are off.

- **Turn it on or off, now or later:** `setup-kb.sh <name> --git` / `--no-git`,
  or ask Claude to change it. Turning it on makes the folder a repo and commits;
  turning it off leaves `.git` in place and Claude stops committing.
- **With `git: on`:** Claude commits after each operation, staging only the
  files it touched. Changes it didn't make (say, edits from Obsidian on your
  phone) get their own "Outside edits" commit first.
- **Pushing:** never automatic. Ask ("push personal", "push all", or `/push`
  in a vault). Claude shows what will go, pushes, and never forces or
  merges to make a push work; if the remote is ahead it stops and asks.
- **Pulling:** also only when you ask ("pull personal", "pull all", or
  `/pull`), to get what another machine pushed. Fast-forward only: if both
  machines have new commits, or your uncommitted edits touch the same
  files, Claude stops and shows you rather than merging or stashing.
- The times of the last push and pull go in the vault's `.kb-state`
  (untracked, per machine), so "when did I last push?" and `/lint` can
  report them along with unpushed and unpulled commits. Neither writes to
  `log.md`, so neither leaves a commit behind.

### Git or Obsidian Sync, not both
Each vault uses one way to reach your other devices:
- **`git: off`: Obsidian Sync.** Add the vault to Sync; history is Sync's
  per-file version history.
- **`git: on`: git.** Push from one machine, `--clone` (first time) or
  pull ("pull personal", `/pull`) on the others. Keep the vault out of Obsidian Sync: Sync skips
  `.git`, so it would carry the files without their history, and both
  would be moving the same changes. Obsidian itself is fine for reading.

Switching a vault from Sync to git: remove it from Sync, then
`setup-kb.sh <name> --git` (or `--github`).

## Remotes

- `--github [repo]` turns git on, creates a private repo under your `gh`
  account and pushes. The default name is `kb-<name>`. It works on an existing
  vault too, and skips if the vault already has a remote.
- Prefer another host? Leave out `--github` and add your own remote:
  `git -C ~/Documents/knowhow/<name> remote add origin <url> && git -C ~/Documents/knowhow/<name> push -u origin main`.

## New machine

```
git clone https://github.com/mpzarde/knowhow.git ~/projects/knowhow
~/projects/knowhow/bin/setup-kb.sh personal --clone <personal-vault-url>
~/projects/knowhow/bin/setup-kb.sh acme --clone <acme-vault-url>
```

That's for `git: on` vaults. Vaults on Obsidian Sync (`git: off`): once
Sync has brought them into `~/Documents/knowhow`, run `setup-kb.sh <name>`
for each. Sync skips dotfiles, so this puts back what it leaves out (the
vault's `.claude/skills/`, `.gitignore`) and the router; it changes nothing
else.

## Handoffs

[handoff](https://github.com/mpzarde/handoff) passes work between machines and
coding agents as short notes. Keep its store in a vault
(`handoff init --kb <vault>`) and each finished note is filed into that
vault's `raw/handoffs/`; ingest keeps a page per project in `wiki/projects/`,
and you can ask "what's the state of <project>?" from `~/Documents/knowhow`.
Live notes in `<vault>/handoffs/` travel the way the vault does: with
Obsidian Sync, or for a `git: on` vault as their own git repo (the vault's
git ignores `handoffs/`).

## Good to know
- **Slash commands are per vault (accepted gap).** `/ingest`, `/ask` and
  `/lint` only appear when Claude Code starts inside a vault. From `~/Documents/knowhow` or
  any project, just ask in plain words ("ingest the inbox", "where did I put
  my lease?"); the router and global pointer handle it.
- **Re-running is safe.** The script never overwrites a file.
- **Template edits don't reach existing vaults.** Each vault's files are its
  own after setup; edit them there. Re-running `setup-kb.sh <name>` adds
  files a vault is missing (like a new skill) but never changes existing ones.
  The router is the exception: it's a symlink, so `git pull` in knowhow
  updates it everywhere.
- `KB_USER` sets the name Claude uses for you (default: first word of
  `git config user.name`). `KB_ROOT` moves the kb (default `~/Documents/knowhow`).
- The kb must not be in an iCloud-synced folder (it corrupts `.git` and
  fights Obsidian Sync). The script refuses `~/Documents` if macOS
  "Desktop & Documents" sync is on; turn that off or set `KB_ROOT` elsewhere.

## Layout
- `bin/setup-kb.sh`: the setup script (`--help` for options).
- `bin/kb-import.sh`: scans an existing vault and copies chosen folders into a kb vault.
- `templates/root/CLAUDE.md`: the router.
- `templates/vault/`: files for a new vault. `dot-` becomes `.` in paths;
  `{{VAR}}` is filled in.
- `templates/global.md`: the pointer added to `~/.claude/CLAUDE.md`.
- `docs/design.md`: decisions and open questions.

## License
MIT. See `LICENSE`.
