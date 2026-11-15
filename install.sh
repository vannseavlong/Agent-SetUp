#!/usr/bin/env bash
# Agent-SetUp installer: copies the task board, delivery pipeline, agent rules and skills into a project.
# Works for a single git repo or for a workspace folder that holds several repos.
# Never overwrites an existing file. Run with --dry-run first if unsure.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T="$HERE/template"

usage() {
  cat <<USAGE
Usage: ./install.sh <target-dir> [options]

  --layout <auto|repo|workspace>
                         repo:      the target is one git repo; worktrees go in .worktrees/
                         workspace: the target is a folder of repos; it becomes its own local
                                    root repo and worktrees are sibling folders
                         auto (default): workspace if the target holds git repos,
                                    else repo if it is one, else workspace
  --name <name>          Project name used in the rules (default: target folder name)
  --prefixes "A,B,C"     Task file prefixes and changelog tags
                         (default: sub-repo names in a workspace, the repo name in a repo)
  --owner <name>         Default task owner (default: git user.name, else "Owner")
  --main-branch <name>   Branch that tasks merge into (default: detected, else "main")
  --readonly "a,b"       Folders that are read-only references (e.g. another team's backend).
                         Adds the read-only rules. Default: none
  --no-docs              Skip the Docs/ structure and the doc-sync rules
  --git                  workspace layout only: git init the root (no remote) and commit
  --dry-run              Print what would happen, change nothing
  -h, --help             This help
USAGE
}

[ $# -ge 1 ] || { usage; exit 1; }
case "$1" in -h|--help) usage; exit 0;; esac
TARGET="$1"; shift

need() { [ $# -ge 2 ] && [ -n "$2" ] || { echo "Option $1 needs a value"; exit 1; }; }
LAYOUT="auto"; NAME=""; PREFIXES=""; OWNER=""; MAIN=""; READONLY=""
DOCS=1; DO_GIT=0; DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --layout) need "$@"; LAYOUT="$2"; shift 2;;
    --name) need "$@"; NAME="$2"; shift 2;;
    --prefixes) need "$@"; PREFIXES="$2"; shift 2;;
    --owner) need "$@"; OWNER="$2"; shift 2;;
    --main-branch) need "$@"; MAIN="$2"; shift 2;;
    --readonly) need "$@"; READONLY="${READONLY:+$READONLY,}$2"; shift 2;;
    --backend-dir) need "$@"; echo "note: --backend-dir is deprecated, use --readonly"; READONLY="${READONLY:+$READONLY,}$2"; shift 2;;
    --no-backend-rules) echo "note: --no-backend-rules is deprecated; read-only rules are off unless --readonly is given"; shift;;
    --no-docs) DOCS=0; shift;;
    --git) DO_GIT=1; shift;;
    --dry-run) DRY=1; shift;;
    -h|--help) usage; exit 0;;
    *) echo "Unknown option: $1"; usage; exit 1;;
  esac
done

if [ "$DRY" = 1 ] && [ ! -d "$TARGET" ]; then
  TARGET="$(cd "$(dirname "$TARGET")" 2>/dev/null && pwd)/$(basename "$TARGET")"
else
  mkdir -p "$TARGET"; TARGET="$(cd "$TARGET" && pwd)"
fi
[ -n "$NAME" ] || NAME="$(basename "$TARGET")"
[ -n "$OWNER" ] || OWNER="$(git config user.name 2>/dev/null || true)"
[ -n "$OWNER" ] || OWNER="Owner"

trim() { local s="$1"; s="${s#"${s%%[![:space:]]*}"}"; printf '%s' "${s%"${s##*[![:space:]]}"}"; }
split() { local IFS=','; local out=() x; for x in $1; do x="$(trim "$x")"; x="${x%/}"; [ -n "$x" ] && out+=("$x"); done; printf '%s\n' "${out[@]+"${out[@]}"}"; }
in_list() { local n="$1"; shift; local x; for x in "$@"; do [ "$x" = "$n" ] && return 0; done; return 1; }

# Layout
has_child_repos() { local d; for d in "$TARGET"/*/; do [ -d "${d}.git" ] && return 0; done; return 1; }
if [ "$LAYOUT" = auto ]; then
  # A folder holding git repos is a workspace (even if the root is a repo too); otherwise a repo if it is one.
  if [ -d "$TARGET" ] && has_child_repos; then LAYOUT=workspace
  elif [ -e "$TARGET/.git" ]; then LAYOUT=repo
  else LAYOUT=workspace; fi
fi
case "$LAYOUT" in repo|workspace) ;; *) echo "--layout must be auto, repo or workspace"; exit 1;; esac

RO_ARR=(); while IFS= read -r x; do [ -n "$x" ] && RO_ARR+=("$x"); done < <(split "$READONLY")

# Sub-repos in a workspace (direct children that are git repos)
SUBREPOS=()
if [ "$LAYOUT" = workspace ] && [ -d "$TARGET" ]; then
  for d in "$TARGET"/*/; do
    [ -e "${d}.git" ] || continue
    n="$(basename "$d")"
    # skip worktrees (their .git is a file) and read-only references
    [ -f "${d}.git" ] && continue
    in_list "$n" "${RO_ARR[@]+"${RO_ARR[@]}"}" && continue
    SUBREPOS+=("$n")
  done
fi

# Default prefixes
if [ -z "$PREFIXES" ]; then
  if [ ${#SUBREPOS[@]} -gt 0 ]; then PREFIXES="$(IFS=,; echo "${SUBREPOS[*]}")"; else PREFIXES="$NAME"; fi
fi

# Main branch
if [ -z "$MAIN" ]; then
  probe=""
  if [ "$LAYOUT" = repo ]; then probe="$TARGET"; elif [ ${#SUBREPOS[@]} -gt 0 ]; then probe="$TARGET/${SUBREPOS[0]}"; fi
  if [ -n "$probe" ]; then
    MAIN="$(git -C "$probe" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true)"
    [ -n "$MAIN" ] || MAIN="$(git -C "$probe" branch --show-current 2>/dev/null || true)"
  fi
  [ -n "$MAIN" ] || MAIN="main"
fi

# Placeholder values
PREFIX_LIST=""; PREFIX_TAGS=""
while IFS= read -r p; do
  [ -n "$p" ] || continue
  PREFIX_LIST="${PREFIX_LIST:+$PREFIX_LIST, }\`$p\`"
  PREFIX_TAGS="${PREFIX_TAGS:+$PREFIX_TAGS/}\`[$p]\`"
done < <(split "$PREFIXES")
[ -n "$PREFIX_LIST" ] || { echo "No usable prefixes in --prefixes"; exit 1; }

READONLY_LIST=""
for r in "${RO_ARR[@]+"${RO_ARR[@]}"}"; do READONLY_LIST="${READONLY_LIST:+$READONLY_LIST, }\`$r/\`"; done

if [ "$LAYOUT" = repo ]; then
  WORKTREE_PATH=".worktrees/<short-name>/"
  ROOT_REPO_NOTE="\`Tasks/\`, \`Docs/\`, \`AGENTS.md\`, \`CLAUDE.md\` and \`CHANGELOG.md\` live in this repo and are committed with it. Worktrees live in \`.worktrees/\`, which is ignored."
else
  WORKTREE_PATH="$NAME/<repo>-<short-name>/"
  ROOT_REPO_NOTE="The workspace root is its own local git repo (no remote). It tracks only \`Tasks/\`, \`Docs/\`, \`AGENTS.md\`, \`CLAUDE.md\`, \`CHANGELOG.md\` and \`.claude/skills/\`; its \`.gitignore\` is an allow-list, so sub-repos and worktrees are ignored automatically."
fi

esc() { printf '%s' "$1" | sed -e 's/[\\|&]/\\&/g'; }
render() { # stdin -> stdout with placeholders replaced
  sed -e "s|{{WORKSPACE}}|$(esc "$NAME")|g" -e "s|{{OWNER}}|$(esc "$OWNER")|g" \
      -e "s|{{PREFIXES}}|$(esc "$PREFIX_LIST")|g" -e "s|{{PREFIX_TAGS}}|$(esc "$PREFIX_TAGS")|g" \
      -e "s|{{MAIN_BRANCH}}|$(esc "$MAIN")|g" -e "s|{{WORKTREE_PATH}}|$(esc "$WORKTREE_PATH")|g" \
      -e "s|{{ROOT_REPO_NOTE}}|$(esc "$ROOT_REPO_NOTE")|g" -e "s|{{READONLY_LIST}}|$(esc "$READONLY_LIST")|g"
}

say() { printf '%s\n' "$*"; }
put() { # put <template-file> <dest-relative>
  local src="$1" dst="$TARGET/$2"
  if [ -e "$dst" ]; then say "  skip   $2 (exists)"; return; fi
  say "  create $2"
  [ "$DRY" = 1 ] && return
  mkdir -p "$(dirname "$dst")"
  case "$src" in
    *.md|*.tpl) render < "$src" > "$dst";;
    *) cp "$src" "$dst";;
  esac
}

say "Installing into $TARGET"
say "  layout=$LAYOUT  name=$NAME  prefixes=$PREFIXES  owner=$OWNER  main=$MAIN"
say "  docs=$DOCS  readonly=${READONLY:-none}${SUBREPOS[0]+  sub-repos=$(IFS=,; echo "${SUBREPOS[*]}")}"
[ "$DRY" = 1 ] && say "  (dry run: nothing will be written)"

# Core: task board, changelog, skills
( cd "$T" && find Tasks .claude CHANGELOG.md -type f | sort ) | while read -r f; do put "$T/$f" "$f"; done

# Docs module
if [ "$DOCS" = 1 ]; then
  ( cd "$T" && find Docs -type f | sort ) | while read -r f; do put "$T/$f" "$f"; done
fi

# AGENTS.md assembled from modules
if [ -e "$TARGET/AGENTS.md" ]; then
  say "  skip   AGENTS.md (exists): merge $T/AGENTS*.md into it by hand if you want the rules"
else
  say "  create AGENTS.md"
  if [ "$DRY" = 0 ]; then
    { cat "$T/AGENTS.md"
      [ "$DOCS" = 1 ] && cat "$T/AGENTS.docs.md"
      [ ${#RO_ARR[@]} -gt 0 ] && cat "$T/AGENTS.readonly.md"
      true
    } | render > "$TARGET/AGENTS.md"
  fi
fi

# CLAUDE.md: create it, or append the import
if [ -e "$TARGET/CLAUDE.md" ]; then
  if grep -q "@AGENTS.md" "$TARGET/CLAUDE.md"; then say "  skip   CLAUDE.md (already imports AGENTS.md)"
  else say "  append CLAUDE.md (import of AGENTS.md)"; [ "$DRY" = 0 ] && render < "$T/CLAUDE.snippet.md" >> "$TARGET/CLAUDE.md"; fi
else
  say "  create CLAUDE.md"
  [ "$DRY" = 0 ] && { render < "$T/CLAUDE.md.tpl"; render < "$T/CLAUDE.snippet.md"; } > "$TARGET/CLAUDE.md"
fi

# .gitignore
GI="$TARGET/.gitignore"
if [ -e "$GI" ] && grep -q "^# Agent-SetUp:" "$GI"; then
  say "  skip   .gitignore (Agent-SetUp block already there)"
else
  say "  append .gitignore ($LAYOUT rules)"
  if [ "$LAYOUT" = workspace ] && [ -s "$GI" ]; then
    say "         note: the workspace block is an allow-list ('/*'); check your existing rules still make sense"
  fi
  if [ "$DRY" = 0 ]; then
    { [ -s "$GI" ] && echo
      cat "$T/gitignore.$LAYOUT.snippet"
      if [ "$LAYOUT" = repo ]; then for r in "${RO_ARR[@]+"${RO_ARR[@]}"}"; do echo "/$r/"; done; fi
    } >> "$GI"
  fi
fi

# Optional root repo for a workspace
if [ "$DO_GIT" = 1 ]; then
  if [ "$LAYOUT" = repo ]; then say "  git    skipped: --git only applies to the workspace layout (this is already a repo)"
  elif [ "$DRY" = 1 ]; then say "  git    would init a local root repo and commit"
  elif [ -e "$TARGET/.git" ]; then say "  git    repo already exists, not committing"
  else
    paths=(.gitignore AGENTS.md CLAUDE.md CHANGELOG.md Tasks .claude/skills); [ -d "$TARGET/Docs" ] && paths+=(Docs)
    ( cd "$TARGET" && git init -q -b "$MAIN" \
      && git add "${paths[@]}" \
      && git commit -q -m "chore: add agent task board, pipeline and rules" \
      && say "  git    initialised, first commit made (no remote)" )
  fi
fi

say ""
say "Done. Next:"
say "  1. Fill in CLAUDE.md with the real layout and commands of each repo."
say "  2. Add always-high-risk paths under 'Project signals' in Tasks/PIPELINE.md."
[ "$DOCS" = 1 ] && say "  3. No other team involved? Delete Docs/requests and Docs/responses (see Docs/README.md)."
say "  Then ask your agent: \"Plan <feature> with the task-planner skill.\""
