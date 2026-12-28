---
name: agent-setup
description: Set up the Agent-SetUp workflow (task board, risk-tiered delivery pipeline, parallel-agent rules, project-manager, task-planner and project-learner skills, docs sync) in a workspace. Use when the user wants agents to deliver tasks with clear stages, review gates and no overlap between parallel agents, or asks to "set up the agent workflow" in a project.
---

# Agent setup

Installs the workflow from this repo into a target workspace and tailors it to the project. Do the steps in order and report what you did.

## 1. Understand the workspace
- Is the target one repo, or a folder holding several repos (a "workspace")? The rules assume a root folder that is **its own local git repo** (no remote) holding `Tasks/`, `Docs/`, `AGENTS.md`, `CHANGELOG.md`, with product repos as ignored sub-folders. For a single repo, the root is that repo.
- Collect: workspace name, project prefixes (e.g. `Web,App,API`), owner name, whether a backend repo is available read-only (and its folder name), whether the team wants the `Docs/` structure.
- Infer from the folder and ask the user only for what cannot be inferred.

## 2. Install
Run from this repo: `./install.sh <target> --name <ws> --prefixes "<A,B,C>" --owner "<name>" [--backend-dir <dir>] [--no-docs] [--no-backend-rules] [--git]`. Use `--dry-run` first on a non-empty folder. The script never overwrites files.

## 3. Tailor
- `CLAUDE.md`: write the real layout and commands of each repo (do not invent them; read the repos). For a repo with existing code, follow the installed `project-learner` skill, which also writes its profile to `Docs/architecture/`.
- `.gitignore`: list every sub-repo and existing worktree folder.
- `Tasks/PIPELINE.md` "Project signals": add this project's always-T3 paths (deploy files, schema, payment code). Find them by looking at the repo.
- Seed `Tasks/` with the work already in flight: one file per existing branch or worktree, in the right stage folder, with its tier.

## 4. Verify
- `git worktree list` for each repo matches the seeded tasks.
- Every task file has Tier, Owner, Touches. No `{{...}}` placeholders left: `grep -rn "{{" .`
- Tell the user how to start: ask the agent to plan a feature with `task-planner`, then deliver it with `project-manager`.

## Principles
- Never overwrite the user's files; merge by hand and say so.
- Keep rules in one place (`AGENTS.md`); `CLAUDE.md` only imports it.
- Do not store task status or doc contents in agent memory.
