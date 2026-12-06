#!/usr/bin/env bash
# setup-kb.sh — set up a knowledge base vault under ~/Documents/knowhow (Karpathy LLM-wiki pattern).
#
#   setup-kb.sh <name>                    new vault ~/Documents/knowhow/<name> (git off)
#   setup-kb.sh <name> --git              ...with git history: the agent commits after each operation
#   setup-kb.sh <name> --no-git           turn git history off (leaves .git in place)
#   setup-kb.sh <name> --github [repo]    git on, plus a private GitHub repo, pushed
#                                         (default repo: kb-<name>)
#   setup-kb.sh <name> --clone <url>      existing vault onto this machine (git on)
#
# --git, --no-git and --github also work on existing vaults.
# The folder name is the domain (personal, acme, family...).
# KB_USER: the name the agent uses for you (default: first word of git user.name).
# KB_ROOT: the kb folder (default: ~/Documents/knowhow). Refused if iCloud syncs it.
# Safe to re-run: never overwrites existing files (only the git setting line changes).
# Each vault moves between machines by git (git on) or Obsidian Sync (git off), not both.
set -euo pipefail

usage() { sed -n '2,16p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

NAME="" URL="" GITHUB="" GH_REPO="" GIT_MODE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --github) GITHUB=1; if [[ $# -gt 1 && "$2" != -* ]]; then GH_REPO="$2"; shift; fi; shift ;;
    --clone)  URL="${2:?--clone needs a git url}"; shift 2 ;;
    --git)    [[ "$GIT_MODE" != off ]] || { echo "use --git or --no-git, not both" >&2; exit 1; }; GIT_MODE=on; shift ;;
    --no-git) [[ "$GIT_MODE" != on ]]  || { echo "use --git or --no-git, not both" >&2; exit 1; }; GIT_MODE=off; shift ;;
    -h|--help) usage ;;
    -*) echo "unknown option: $1" >&2; usage 1 ;;
    *) [[ -z "$NAME" ]] || { echo "one vault name only" >&2; usage 1; }; NAME="$1"; shift ;;
  esac
done
[[ -n "$NAME" ]] || usage 1
[[ "$NAME" =~ ^[a-z0-9][a-z0-9-]*$ ]] || { echo "vault name must be lowercase kebab-case: $NAME" >&2; exit 1; }
[[ -z "$URL" || -z "$GITHUB" ]] || { echo "use --clone or --github, not both" >&2; exit 1; }
if [[ -n "$GITHUB$URL" ]]; then
  [[ "$GIT_MODE" != off ]] || { echo "--github and --clone need git; drop --no-git" >&2; exit 1; }
  GIT_MODE=on
fi

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TPL="$REPO/templates"
KB_ROOT="${KB_ROOT:-$HOME/Documents/knowhow}"
VAULT="$KB_ROOT/$NAME"
GH_REPO="${GH_REPO:-kb-$NAME}"

# The git setting is the "- git: on|off" line in the vault's CLAUDE.md.
git_setting() { perl -ne 'if (/^- git: (on|off)\b/) { print $1; exit }' "$VAULT/CLAUDE.md" 2>/dev/null || true; }
if [[ -n "$GIT_MODE" ]]; then MODE="$GIT_MODE"
elif [[ -f "$VAULT/CLAUDE.md" ]]; then MODE="$(git_setting)"   # empty: vault predates the setting
else MODE=off; fi

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m  %s\n' "$*"; }

# --- prerequisites -----------------------------------------------------------
# Required: abort if missing. Recommended: warn and suggest installing.
if command -v brew >/dev/null; then PKG="brew install"
elif command -v apt-get >/dev/null; then PKG="sudo apt-get install"
else PKG="install"; fi
pkg() { # pkg <brew-name> <apt-name>
  [[ "$PKG" == "sudo apt-get install" ]] && echo "$2" || echo "$1"; }

MISSING=() RECOMMEND=()
command -v perl   >/dev/null || MISSING+=("perl           $PKG perl")
if [[ "$MODE" == on ]]; then
  if ! command -v git >/dev/null; then MISSING+=("git            $PKG git")
  else
    git config user.name  >/dev/null || MISSING+=("git user.name  git config --global user.name \"Your Name\"")
    git config user.email >/dev/null || MISSING+=("git user.email git config --global user.email you@example.com")
  fi
fi
if [[ -n "$GITHUB" ]]; then
  if ! command -v gh >/dev/null; then MISSING+=("gh (--github)  $PKG gh")
  elif ! gh auth status >/dev/null 2>&1; then MISSING+=("gh sign-in     gh auth login"); fi
fi
[[ "$MODE" == on ]] || command -v git >/dev/null || RECOMMEND+=("git        for --git history: $PKG git")
command -v pandoc    >/dev/null || RECOMMEND+=("pandoc     converts .docx, .epub, .html for ingest: $PKG pandoc")
command -v pdftotext >/dev/null || RECOMMEND+=("pdftotext  reads large or scanned PDFs: $PKG $(pkg poppler poppler-utils)")
[[ -n "$GITHUB" ]] || command -v gh >/dev/null || RECOMMEND+=("gh         for --github remotes: $PKG gh")

# Claude: not needed to set up, but needed to use the kb (CLI or desktop app)
HAS_CLI="" HAS_APP=""
command -v claude >/dev/null && HAS_CLI=1
[[ -d /Applications/Claude.app || -d "$HOME/Applications/Claude.app" ]] && HAS_APP=1
if [[ -z "$HAS_CLI$HAS_APP" ]]; then
  warn "Claude not found: not needed for setup, but needed to use the kb"
  printf '      %s\n' "install Claude Code (https://claude.com/claude-code) or the Claude desktop app"
fi
if [[ ${#RECOMMEND[@]} -gt 0 ]]; then
  warn "recommended, not installed:"; printf '      %s\n' "${RECOMMEND[@]}"
fi
if [[ ${#MISSING[@]} -gt 0 ]]; then
  warn "required, missing (nothing was changed):"; printf '      %s\n' "${MISSING[@]}"; exit 1
fi

GIT_NAME="$(git config user.name 2>/dev/null || true)"
KB_USER="${KB_USER:-${GIT_NAME%% *}}"
if [[ -z "$KB_USER" && -t 0 ]]; then read -rp "Your first name (the agent uses it in vault rules): " KB_USER; fi
[[ -n "$KB_USER" ]] || { echo "set KB_USER or git config user.name" >&2; exit 1; }
DOMAIN="$(tr '[:lower:]' '[:upper:]' <<< "${NAME:0:1}")${NAME:1}"
TITLE="$DOMAIN knowledge base" OWNER="$KB_USER's $DOMAIN knowledge base"
GIT_SETTING="${MODE:-off}"
TODAY="$(date +%Y-%m-%d)"
KNOWHOW="$REPO"
export NAME KB_USER KB_ROOT DOMAIN TITLE OWNER VAULT GIT_SETTING TODAY KNOWHOW

# fill: replace {{VAR}} with $VAR from the environment
fill() { perl -pe 's/\{\{(\w+)\}\}/exists $ENV{$1} ? $ENV{$1} : "{{$1}}"/ge' "$1"; }

CREATED=()  # vault files render made, to commit on git vaults
# render <template> <dest>  (skips if dest exists)
render() {
  if [[ -e "$2" ]]; then warn "exists, skipped: ${2#$HOME/}"; return; fi
  mkdir -p "$(dirname "$2")"
  fill "$1" > "$2"
  CREATED+=("${2#$VAULT/}")
  say "created: ${2#$HOME/}"
}

# record_push: note the push time in .kb-state (untracked, per machine)
record_push() {
  local f="$VAULT/.kb-state" now; now="$(date +%Y-%m-%dT%H:%M:%S%z)"
  if grep -q '^last_push:' "$f" 2>/dev/null; then perl -pi -e "s/^last_push:.*/last_push: $now/" "$f"
  else echo "last_push: $now" >> "$f"; fi
}

# iCloud corrupts .git and fights Obsidian Sync: refuse a synced kb folder.
icloud_on() { # icloud_on Desktop|Documents: is macOS "Desktop & Documents" sync on?
  [[ "$(defaults read com.apple.finder "FXICloudDrive$1" 2>/dev/null)" == 1 ]]; }
case "$KB_ROOT" in
  "$HOME/Library/Mobile Documents"*|"$HOME/Library/CloudStorage"*)
    warn "$KB_ROOT is in a cloud-synced folder; pick another KB_ROOT"; exit 1 ;;
  "$HOME/Documents"|"$HOME/Documents/"*|"$HOME/Desktop"|"$HOME/Desktop/"*)
    top="${KB_ROOT#$HOME/}"; top="${top%%/*}"
    if icloud_on "$top"; then
      warn "iCloud syncs ~/$top on this Mac; turn that off or set KB_ROOT elsewhere"; exit 1
    fi ;;
esac

# --- kb root -----------------------------------------------------------------
mkdir -p "$KB_ROOT/inbox"
ROOT_MD="$KB_ROOT/CLAUDE.md"
if [[ -L "$ROOT_MD" || -e "$ROOT_MD" ]]; then
  warn "exists, skipped: ${ROOT_MD#$HOME/}"
else
  ln -s "$TPL/root/CLAUDE.md" "$ROOT_MD"
  say "linked: ${ROOT_MD#$HOME/} -> ${TPL#$HOME/}/root/CLAUDE.md"
fi

# --- vault -------------------------------------------------------------------
# A git: on vault reaches other machines by git, never Obsidian Sync. One that
# is here without .git came by Sync (which skips .git): don't start a second,
# unrelated history for it.
if [[ "$MODE" == on && -z "$GIT_MODE$URL" && -f "$VAULT/CLAUDE.md" && ! -d "$VAULT/.git" ]]; then
  warn "$NAME has git: on but no .git here, so it probably came by Obsidian Sync."
  printf '      %s\n' "A git: on vault moves by git, not Sync. Either:" \
    "- move this copy aside and: setup-kb.sh $NAME --clone <its git url>" \
    "- or keep it on Sync: setup-kb.sh $NAME --no-git (where its history lives)"
  exit 1
fi
if [[ -n "$URL" ]]; then
  if [[ -e "$VAULT" ]]; then
    warn "$VAULT exists, not cloning"
  else
    git clone -q "$URL" "$VAULT" 2>/dev/null || { warn "couldn't clone $URL"; exit 1; }
    if ! git -C "$VAULT" rev-parse -q --verify HEAD >/dev/null; then
      # the remote's default branch doesn't exist (e.g. a bare repo on master, pushed main)
      b="$(git -C "$VAULT" for-each-ref --format='%(refname:lstrip=3)' refs/remotes/origin | grep -vx HEAD | grep -x main || true)"
      [[ -n "$b" ]] || b="$(git -C "$VAULT" for-each-ref --format='%(refname:lstrip=3)' refs/remotes/origin | grep -vx HEAD | head -1)"
      [[ -n "$b" ]] || { warn "$URL has no branches: nothing to clone (create the vault first)"; exit 1; }
      git -C "$VAULT" checkout -q -B "$b" --track "origin/$b"
    fi
    [[ -f "$VAULT/CLAUDE.md" ]] || { warn "$URL isn't a kb vault (no CLAUDE.md); left it at ${VAULT#$HOME/}"; exit 1; }
    say "cloned $URL -> ${VAULT#$HOME/}"
  fi
else
  mkdir -p "$VAULT/raw"
  touch "$VAULT/raw/.gitkeep"
  # templates/vault/** -> vault, with "dot-" path parts becoming "."
  # On an existing vault this only adds missing files (e.g. new skills).
  while IFS= read -r -d '' src; do
    rel="${src#$TPL/vault/}"
    dest="$VAULT/$(perl -pe 's{(^|/)dot-}{$1.}g' <<< "$rel")"
    render "$src" "$dest"
  done < <(find "$TPL/vault" -type f -print0)
fi

# --- git setting -------------------------------------------------------------
CHANGED=""
CURRENT="$(git_setting)"
if [[ -n "$GIT_MODE" && "$CURRENT" != "$GIT_MODE" ]]; then
  if [[ -n "$CURRENT" ]]; then
    GIT_MODE="$GIT_MODE" perl -pi -e 's/^- git: (on|off)\b/- git: $ENV{GIT_MODE}/' "$VAULT/CLAUDE.md"
  else
    # vault predates the setting: add the section
    printf '\n## Settings\n' >> "$VAULT/CLAUDE.md"
    perl -ne 'print if /^- git: / .. /^$/' <(GIT_SETTING="$GIT_MODE" fill "$TPL/vault/CLAUDE.md") \
      | sed '/^$/d' >> "$VAULT/CLAUDE.md"
  fi
  echo "$TODAY | setup | git $GIT_MODE" >> "$VAULT/log.md"
  CHANGED=1
  say "git setting: $GIT_MODE"
  [[ "$GIT_MODE" != on ]] || warn "git is how this vault reaches other machines now: take it out of Obsidian Sync"
elif [[ -z "$CURRENT" && -f "$VAULT/CLAUDE.md" ]]; then
  warn "vault has no git setting; re-run with --git or --no-git to set one"
fi

# --- git repo ----------------------------------------------------------------
if [[ "$MODE" == on ]]; then
  [[ -d "$VAULT/.git" ]] || { git -C "$VAULT" init -q -b main; say "git repo initialized"; }
  if ! git -C "$VAULT" rev-parse -q --verify HEAD >/dev/null; then
    git -C "$VAULT" add -A
    git -C "$VAULT" commit -qm "Initial vault"
    say "first commit made"
  elif [[ -n "$CHANGED" || ${#CREATED[@]} -gt 0 ]]; then
    paths=(${CREATED[@]+"${CREATED[@]}"}); [[ -z "$CHANGED" ]] || paths+=(CLAUDE.md log.md)
    git -C "$VAULT" add -- "${paths[@]}"
    msg="Add files from knowhow templates"; [[ -z "$CHANGED" ]] || msg="Turn git history on"
    if git -C "$VAULT" diff --cached --quiet -- "${paths[@]}"; then :
    else git -C "$VAULT" commit -qm "$msg" -- "${paths[@]}"; say "committed: ${paths[*]}"; fi
  fi
elif [[ "$MODE" == off && -n "$CHANGED" && -d "$VAULT/.git" ]]; then
  warn "git off: the agent stops committing; .git left in place (delete it yourself if you want)"
fi

# --- GitHub remote -----------------------------------------------------------
if [[ -n "$GITHUB" ]]; then
  if git -C "$VAULT" remote get-url origin >/dev/null 2>&1; then
    warn "origin already set ($(git -C "$VAULT" remote get-url origin)), skipped GitHub"
  elif ! git -C "$VAULT" rev-parse -q --verify HEAD >/dev/null; then
    warn "no commits yet, skipped GitHub"
  else
    gh repo create "$GH_REPO" --private --source "$VAULT" --remote origin --push
    record_push
    say "created private GitHub repo $GH_REPO and pushed"
  fi
fi

# --- global CLAUDE.md pointer ------------------------------------------------
GLOBAL="$HOME/.claude/CLAUDE.md"
MARKER="<!-- kb-pointer:root -->"
mkdir -p "$HOME/.claude"
if grep -qF "$MARKER" "$GLOBAL" 2>/dev/null; then
  warn "global CLAUDE.md already points to the kb"
else
  { printf '\n%s\n' "$MARKER"; fill "$TPL/global.md"; } >> "$GLOBAL"
  say "added kb pointer to ~/.claude/CLAUDE.md"
fi
if grep -qE '<!-- kb-pointer(:[a-z0-9-]+)? -->' "$GLOBAL" 2>/dev/null && grep -vF "$MARKER" "$GLOBAL" | grep -qE '<!-- kb-pointer'; then
  warn "~/.claude/CLAUDE.md has older per-vault kb pointers; remove those blocks"
fi

printf '\nDone. Next:\n'
if [[ -n "$HAS_CLI" || -z "$HAS_APP" ]]; then
  echo "  1. Drop files in $KB_ROOT/inbox/, then: cd \"$KB_ROOT\" && claude, \"ingest the inbox\""
else
  echo "  1. Drop files in $KB_ROOT/inbox/, then open $KB_ROOT in the Claude app (Code), \"ingest the inbox\""
fi
if [[ "$MODE" == on ]]; then
  echo "  2. Obsidian → Open folder as vault → $VAULT  (optional, for reading; not Obsidian Sync: git moves this vault)"
else
  echo "  2. Obsidian → Open folder as vault → $VAULT  (optional; add it to Obsidian Sync for other devices)"
fi
if [[ "$MODE" != on ]]; then
  echo "  3. History: re-run with --git (local) or --github (backed up)"
elif ! git -C "$VAULT" remote get-url origin >/dev/null 2>&1; then
  echo "  3. Back up: re-run with --github, or add your own remote; then ask the agent to push"
fi
