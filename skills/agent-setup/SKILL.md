---
name: agent-setup
description: Set up the Agent-SetUp workflow (task board, risk-tiered delivery pipeline, parallel-agent rules, project-manager, task-planner and project-learner skills, docs sync) in a single repo or a multi-repo workspace. Use when the user wants agents to deliver tasks with clear stages, review gates and no overlap between parallel agents, or asks to "set up the agent workflow" in a project.
---

# Agent setup

Installs the workflow from this repo into a target project and tailors it to that project. Do the steps in order and report what you did.

## 1. Understand the project
- **Layout.** Is the target one git repo (`repo` layout: everything is committed with the code, worktrees go in `.worktrees/`), or a folder that holds several repos (`workspace` layout: the root becomes a local repo with no remote, and worktrees are sibling folders)? The installer detects this; check that its guess is right.
- **Read-only references.** Is any folder another team's code that agents may read but must not change (a backend, a shared library)? Those go in `--readonly`.
- **Prefixes.** By default they are the sub-repo names (workspace) or the repo name (repo). Use shorter or clearer names if the user prefers (e.g. `web,api`).
- **Docs.** Does the team want `Docs/`? Is another team involved (if not, `Docs/requests` and `Docs/responses` can go)?
- Infer all of this from the folder. Ask the user only for what you cannot infer.

## 2. Install
From this repo, first `./install.sh <target> --dry-run [options]` and read the summary line (layout, prefixes, main branch). Then run it for real with the same options: `--layout`, `--prefixes "<a,b>"`, `--owner "<name>"`, `--main-branch <b>`, `--readonly "<dir,...>"`, `--no-docs`, and `--git` (workspace only). The script never overwrites files; anything it skips must be merged by hand.

## 3. Tailor
- `CLAUDE.md`: fill in the layout and commands tables from the real repos (package files, Makefile, CI config, READMEs). Do not invent commands; leave a `TODO` where you could not find one. For a repo with existing code, follow the installed `project-learner` skill, which also writes its profile to `Docs/architecture/`.
- `Tasks/PIPELINE.md` "Project signals": replace the placeholder with this project's always-T3 paths (deploy and infrastructure files, CI workflows, schema and migrations, auth, payments). Find them by looking at the repo.
- `Docs/`: remove the folders the team does not need, and their rows in `Docs/README.md` and `AGENTS.md`.
- Seed `Tasks/` with work already in flight: one file per existing branch or worktree, in the right stage folder, with its tier.
- If `AGENTS.md` or `CLAUDE.md` already existed and were skipped, merge the rules from `template/AGENTS*.md` by hand and tell the user what you changed.

## 4. Verify
- `git worktree list` for each repo matches the seeded tasks.
- Every task file has Tier, Owner and Touches. No placeholders are left: `grep -rn "{{" AGENTS.md CLAUDE.md CHANGELOG.md Tasks Docs`.
- `git status` shows only the files you meant to add (in the workspace layout, sub-repos and worktrees must not appear).
- Tell the user how to start: plan a feature with `task-planner`, then deliver it with `project-manager`.

## Principles
- Never overwrite the user's files; merge by hand and say so.
- Keep the rules in one place (`AGENTS.md`); `CLAUDE.md` only imports it.
- Do not store task status or doc contents in agent memory.
