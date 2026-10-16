#!/usr/bin/env bash
# Agent-SetUp installer: copies the task board, pipeline, agent rules and skills into a workspace.
# Never overwrites an existing file. Run with --dry-run first if unsure.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T="$HERE/template"

usage() {
  cat <<USAGE
Usage: ./install.sh <target-dir> [options]

  --name <workspace>     Workspace folder name used in the rules (default: folder name of target)
  --prefixes "A,B,C"     Project prefixes for task files and changelog tags (default: "Web,App,API")
  --owner <name>         Default task owner (default: git user.name, else "Owner")
  --backend-dir <dir>    Read-only backend repo folder name (default: backend-api)
  --no-docs              Skip the Docs/ structure and doc-sync rules
  --no-backend-rules     Skip the read-only backend repo rules
  --git                  git init the target (local only, no remote) and make a first commit
  --dry-run              Print what would happen, change nothing
  -h, --help             This help
USAGE
}

[ $# -ge 1 ] || { usage; exit 1; }
case "$1" in -h|--help) usage; exit 0;; esac
TARGET="$1"; shift

NAME=""; PREFIXES="Web,App,API"; OWNER=""; BACKEND="backend-api"
DOCS=1; BACKEND_RULES=1; DO_GIT=0; DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --name) NAME="$2"; shift 2;;
    --prefixes) PREFIXES="$2"; shift 2;;
    --owner) OWNER="$2"; shift 2;;
    --backend-dir) BACKEND="$2"; shift 2;;
    --no-docs) DOCS=0; shift;;
    --no-backend-rules) BACKEND_RULES=0; shift;;
    --git) DO_GIT=1; shift;;
    --dry-run) DRY=1; shift;;
    -h|--help) usage; exit 0;;
    *) echo "Unknown option: $1"; usage; exit 1;;
  esac
done

mkdir -p "$TARGET"
TARGET="$(cd "$TARGET" && pwd)"
[ -n "$NAME" ] || NAME="$(basename "$TARGET")"
[ -n "$OWNER" ] || OWNER="$(git config user.name 2>/dev/null || true)"
[ -n "$OWNER" ] || OWNER="Owner"

# "Web,App" -> `Web`, `App`   and   `[Web]`/`[App]`
PREFIX_LIST=""; PREFIX_TAGS=""
IFS=',' read -r -a ARR <<< "$PREFIXES"
for p in "${ARR[@]}"; do
  p="$(echo "$p" | xargs)"
  [ -n "$p" ] || continue
  PREFIX_LIST="${PREFIX_LIST:+$PREFIX_LIST, }\`$p\`"
  PREFIX_TAGS="${PREFIX_TAGS:+$PREFIX_TAGS/}\`[$p]\`"
done

say() { printf '%s\n' "$*"; }
render() { # stdin -> stdout with placeholders replaced
  sed -e "s|{{WORKSPACE}}|$NAME|g" -e "s|{{OWNER}}|$OWNER|g" \
      -e "s|{{PREFIXES}}|$PREFIX_LIST|g" -e "s|{{PREFIX_TAGS}}|$PREFIX_TAGS|g" \
      -e "s|{{BACKEND_DIR}}|$BACKEND|g"
}
put() { # put <template-file> <dest-relative>
  local src="$1" dst="$TARGET/$2"
  if [ -e "$dst" ]; then say "  skip   $2 (exists)"; return; fi
  say "  create $2"
  [ "$DRY" = 1 ] && return
  mkdir -p "$(dirname "$dst")"
  case "$src" in
    *.md|*.snippet|*.tpl) render < "$src" > "$dst";;
    *) cp "$src" "$dst";;
  esac
}

say "Installing into $TARGET"
say "  workspace=$NAME  prefixes=$PREFIXES  owner=$OWNER  docs=$DOCS  backend-rules=$BACKEND_RULES"

# Core: Tasks board, changelog, skills
( cd "$T" && find Tasks .claude CHANGELOG.md -type f ) | while read -r f; do put "$T/$f" "$f"; done

# Docs module
if [ "$DOCS" = 1 ]; then
  ( cd "$T" && find Docs -type f ) | while read -r f; do put "$T/$f" "$f"; done
fi

# AGENTS.md assembled from modules
if [ -e "$TARGET/AGENTS.md" ]; then
  say "  skip   AGENTS.md (exists) - merge $T/AGENTS*.md by hand if you want the rules"
else
  say "  create AGENTS.md"
  if [ "$DRY" = 0 ]; then
    { cat "$T/AGENTS.md"
      [ "$DOCS" = 1 ] && cat "$T/AGENTS.docs.md"
      [ "$BACKEND_RULES" = 1 ] && cat "$T/AGENTS.backend.md"
      true
    } | render > "$TARGET/AGENTS.md"
  fi
fi

# CLAUDE.md: create or append the import
if [ -e "$TARGET/CLAUDE.md" ]; then
  if grep -q "@AGENTS.md" "$TARGET/CLAUDE.md"; then say "  skip   CLAUDE.md (already imports AGENTS.md)"
  else say "  append CLAUDE.md"; [ "$DRY" = 0 ] && render < "$T/CLAUDE.snippet.md" >> "$TARGET/CLAUDE.md"; fi
else
  say "  create CLAUDE.md"
  [ "$DRY" = 0 ] && { printf '# CLAUDE.md\n\nProject layout and commands go here.\n'; render < "$T/CLAUDE.snippet.md"; } > "$TARGET/CLAUDE.md"
fi

# .gitignore: add the snippet once
if [ -e "$TARGET/.gitignore" ] && grep -q "Sub-repos and worktrees" "$TARGET/.gitignore"; then
  say "  skip   .gitignore (snippet already there)"
else
  say "  append .gitignore"
  [ "$DRY" = 0 ] && { [ -e "$TARGET/.gitignore" ] && echo; render < "$T/gitignore.snippet"; } >> "$TARGET/.gitignore"
fi

if [ "$DO_GIT" = 1 ] && [ "$DRY" = 0 ]; then
  if [ -d "$TARGET/.git" ]; then say "  git    repo already exists, not committing"
  else
    ( cd "$TARGET" && git init -q -b main && git add -A && git commit -q -m "chore: agent task board, pipeline and rules" && say "  git    initialised, first commit made (no remote)" )
  fi
fi

say ""
say "Done. Next:"
say "  1. Open $TARGET/AGENTS.md and fill the project layout in CLAUDE.md."
say "  2. Add your sub-repos to .gitignore, and edit 'Project signals' in Tasks/PIPELINE.md."
say "  3. Ask your agent: \"plan <feature> with the task-planner skill\"."
