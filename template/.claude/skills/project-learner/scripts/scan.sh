#!/usr/bin/env bash
# Read-only overview of a repo for the project-learner skill.
# Prints file names and counts only; never prints file contents.
# Usage: scan.sh [repo-dir]
set -uo pipefail

cd "${1:-.}" 2>/dev/null || { echo "Not a directory: $1" >&2; exit 1; }

SKIP='(^|/)(node_modules|vendor|Pods|dist|build|out|target|coverage|\.git|\.next|\.nuxt|\.dart_tool|\.gradle|\.venv|venv|__pycache__|\.turbo|\.idea)/'
IS_GIT=0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 && IS_GIT=1

FILES="$(mktemp)"; trap 'rm -f "$FILES"' EXIT
if [ "$IS_GIT" = 1 ]; then
  git -c core.quotePath=false ls-files --cached --others --exclude-standard
else
  find . -type d \( -name node_modules -o -name .git -o -name .venv -o -name Pods -o -name .worktrees \) -prune -o -type f -print | sed 's|^\./||'
fi | grep -Ev "$SKIP" | sort -u > "$FILES"

section() { printf '\n## %s\n' "$1"; }
show() { # show <max> <regex>
  local hits; hits="$(grep -Ei "$2" "$FILES")"
  [ -n "$hits" ] || { echo "(none found)"; return; }
  printf '%s\n' "$hits" | head -n "$1"
  local n; n="$(printf '%s\n' "$hits" | wc -l | tr -d ' ')"
  [ "$n" -le "$1" ] || echo "... $((n - $1)) more"
}

echo "# Scan: $(basename "$PWD")"
echo "Files: $(wc -l < "$FILES" | tr -d ' ')"
[ "$IS_GIT" = 1 ] && echo "Commit: $(git rev-parse --short HEAD 2>/dev/null || echo none) on $(git branch --show-current)"

section "Nested repos (profile each separately)"
NESTED="$(find . -mindepth 2 -maxdepth 3 -name .git -not -path '*/node_modules/*' -not -path './.worktrees/*' 2>/dev/null | sed 's|^\./||; s|/\.git$||' | sort)"
echo "${NESTED:-(none found)}"

section "Folders by file count (two levels)"
awk -F/ 'NF==1{c["(root)"]++} NF==2{c[$1]++} NF>2{c[$1"/"$2]++} END{for(k in c) printf "%6d  %s\n", c[k], k}' "$FILES" | sort -rn | head -40

section "File types"
awk -F/ '{n=$NF; if (match(n, /\.[A-Za-z0-9]+$/)) c[substr(n, RSTART)]++} END{for(k in c) printf "%6d  %s\n", c[k], k}' "$FILES" | sort -rn | head -15

section "Manifests and lockfiles"
show 40 '(^|/)(package\.json|package-lock\.json|yarn\.lock|pnpm-lock\.yaml|pnpm-workspace\.yaml|bun\.lockb?|turbo\.json|nx\.json|melos\.yaml|pubspec\.(yaml|lock)|pyproject\.toml|requirements[^/]*\.txt|poetry\.lock|uv\.lock|Pipfile(\.lock)?|composer\.(json|lock)|go\.(mod|sum|work)|Cargo\.(toml|lock)|Gemfile(\.lock)?|pom\.xml|(build|settings)\.gradle(\.kts)?|Package\.swift|Podfile(\.lock)?|[^/]+\.(csproj|sln))$'

section "Docs and agent rules"
show 30 '(^|/)(README[^/]*|AGENTS\.md|CLAUDE\.md|CONTRIBUTING[^/]*|ARCHITECTURE[^/]*)$|(^|/)(adr|adrs|architecture)/[^/]+\.md$'

section "Tooling config"
show 40 '(^|/)(tsconfig[^/]*\.json|jsconfig\.json|\.?eslint[^/]*|\.prettierrc[^/]*|prettier\.config\.[a-z]+|biome\.jsonc?|analysis_options\.yaml|(vite|next|nuxt|svelte|tailwind|webpack|metro|babel)\.config\.[a-z]+|angular\.json|app\.config\.[a-z]+|ruff\.toml|mypy\.ini|phpstan[^/]*|\.golangci\.ya?ml|\.editorconfig|Makefile|justfile)$|(^|/)\.husky/'

section "CI, deploy and infrastructure"
show 30 '(^|/)\.github/workflows/|(^|/)(\.gitlab-ci\.yml|bitbucket-pipelines\.yml|Jenkinsfile|Dockerfile[^/]*|(docker-)?compose[^/]*\.ya?ml|vercel\.json|netlify\.toml|fly\.toml|serverless\.ya?ml|eas\.json|codemagic\.yaml)$|\.tf$|(^|/)(k8s|helm|fastlane)/'

section "Entry-point candidates"
show 30 '(^|/)(main|index|server|app|bootstrap|manage|wsgi|asgi|program|application)\.(ts|tsx|js|jsx|mjs|dart|py|go|rs|java|kt|cs|php|rb|swift|vue|svelte)$|(^|/)(routes?|router|urls)\.[a-z]+$|(^|/)routes/[^/]+$|(^|/)app/(layout|page)\.[a-z]+$'

section "Data: schemas and migrations"
show 20 '(^|/)(migrations?|migrate)/|(^|/)schema\.(prisma|rb|sql|graphql|ts)$|\.prisma$|(^|/)(openapi|swagger)[^/]*\.(ya?ml|json)$'

section "Tests"
TESTS="$(grep -Ec '(^|/)(tests?|__tests__|spec|e2e|integration_test)/|[._-](test|spec)\.[A-Za-z]+$|(^|/)test_[^/]+\.py$|Tests?\.(java|kt|cs|php|swift)$' "$FILES")"
echo "Test files: $TESTS"
show 10 '(^|/)(jest|vitest|playwright|cypress)\.config\.[a-z]+$|(^|/)(pytest\.ini|conftest\.py|phpunit\.xml[^/]*)$'

section "Environment files (names only; do not open real ones)"
show 15 '(^|/)\.env[^/]*$'

if [ "$IS_GIT" = 1 ]; then
  section "Most-changed files (last 500 commits)"
  HOT="$(git -c core.quotePath=false log -n 500 --no-merges --name-only --pretty=format: 2>/dev/null \
    | grep -Ev "$SKIP" | grep -Evi '(\.lock|-lock\.(json|yaml)|\.g\.dart|\.snap)$' | grep -v '^$' \
    | sort | uniq -c | sort -rn | head -20)"
  echo "${HOT:-(none found)}"
fi
exit 0
