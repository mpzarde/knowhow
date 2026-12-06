# {{TITLE}}

This folder is {{OWNER}}, built on Karpathy's LLM-wiki
pattern. You (the agent) maintain the wiki. {{KB_USER}} adds sources and asks
questions; he rarely edits wiki pages himself.

## Layout
- `raw/`         Sources {{KB_USER}} drops in (web clips, notes, PDFs, transcripts).
                 Never edit or delete anything here.
- `wiki/`        Your pages. One folder per topic, each with its own `index.md`.
- `wiki/general/` Catch-all for material with no clear topic yet.
- `index.md`     Top-level map: one line per topic folder, with a short summary.
- `log.md`       Append-only record of every operation.
- `handoffs/`    Live notes from the handoff tool (work passed between machines
                 and agents), if it keeps its store here. Not sources: never edit,
                 move, ingest or commit them (they're gitignored); handoff manages them.
- `raw/handoffs/` Finished handoff notes, filed by `handoff done`, by project.
                 Sources like any other; see Projects.

## Page rules
- One concept, entity, or question per page. Filenames in kebab-case.
- Frontmatter on every page:
  ```
  ---
  title:
  tags: []
  sources: []    # raw/ files this page draws on
  created: YYYY-MM-DD
  updated: YYYY-MM-DD
  ---
  ```
- Link related pages with Obsidian `[[wikilinks]]`. Prefer updating an
  existing page over creating a near-duplicate.
- Cite the raw source inline for factual claims, as `(raw/file.md)`, adding a
  section or page number for PDFs (`(raw/file.pdf, p. 4)`). Mark your own
  inferences as such.
- If a new source contradicts an existing page, don't overwrite. Flag the
  conflict on the page, cite both sources, and tell {{KB_USER}}.
- Keep pages concise.

## Topics
- Put a page in an existing topic folder when it fits; otherwise `wiki/general/`.
- When 3+ related pages accumulate in `general/`, propose a new topic folder.
  Ask before creating it, then move the pages and fix links.
- Every topic folder has an `index.md` listing its pages, one line each.
- Keep the top-level `index.md` in sync with the topic folders.

## Settings
- git: {{GIT_SETTING}}
  `on`: commit after every operation and follow the Git rules in this file;
  git is also how this vault reaches other machines, so it isn't in Obsidian
  Sync. `off`: no git; just write files (Obsidian Sync carries them).
  This setting overrides any commit step elsewhere.
  Change it with `setup-kb.sh {{NAME}} --git` / `--no-git`, or when {{KB_USER}} asks.

## Projects
Handoff notes (`raw/handoffs/<project>/<id>.md`) are working notes about
{{KB_USER}}'s projects: goal, state, decisions, next steps. Their frontmatter
has `repo:` (the project), `branch:`, `created:` and `picked_up:`.
- The first handoff note creates the `wiki/projects/` topic folder (its
  `index.md`, and a line in the top-level `index.md`) without asking.
- Keep one page per project in `wiki/projects/`, named after the last part of
  `repo:` (owner and name if two would clash), with `repo:` in its frontmatter.
  Sections: What it is · Current state · Decisions · Open questions · History.
- Current state comes from the newest note, dated, with its branch. Decisions
  accumulate, dated, with the why and what was ruled out. When a later note
  changes a decision, mark the old one superseded; that isn't a conflict.
- History: one line per note: date, branch, title, `(raw/handoffs/...)`.
- Leave out commands, file paths and next steps that no longer matter once
  the work moved on; keep what someone would want months later.

## Operations
- **Ingest**: see `/ingest` skill.
- **Ask**: read `index.md` → topic `index.md` → pages. Answer from the wiki,
  citing pages. If the wiki lacks the answer, say so before using outside
  knowledge. Offer to file useful answers back as a page. For the state of a
  project, also read its open notes in `handoffs/` (`status: open`), which
  are newer than the wiki, and say which you used.
- **Lint**: see `/lint` skill.
- **Push** and **Pull**: see `/push` and `/pull`. Only when {{KB_USER}} asks.
- **Import**: see `/import` skill. Converts an existing notes vault.
- After each operation: append one line to `log.md`
  (`YYYY-MM-DD | op | summary`), where `op` is one of `setup`, `ingest`,
  `ask`, `lint`, `import`. If git is on, then commit (see Git). Push and
  pull aren't logged: they record their time in `.kb-state` instead, so
  neither leaves a commit behind.

## Git (only when `git: on`)
- **Before an operation**, check `git status`. Changes you didn't make (e.g.
  {{KB_USER}}'s edits in Obsidian, files the handoff tool filed) get their own commit first:
  "Outside edits", staging those paths. Run the Boundaries secrets check on
  them; if anything looks like a credential, ask instead of committing.
- **After an operation**, stage only the files you touched (`git add <paths>`,
  never `-A`) and commit with a short message.
- Never push or pull automatically: only when {{KB_USER}} asks, via `/push`
  and `/pull`. Neither ever merges, rebases, resets or force-pushes.
- `.kb-state` is untracked and per machine; it records `last_push:` and
  `last_pull:`.

## Boundaries
- This vault holds {{DOMAIN}} material only. Before writing any page from a
  source, check that it fits. If it looks like it belongs to another domain,
  stop and ask.
- Each page lives in one vault. Don't link or copy pages into other vaults.
- No credentials, account numbers, or ID numbers in any page. Run the same
  pre-write check for these; leave them out or ask.
- When unsure about structure or placement, ask.
