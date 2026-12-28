<div align="center">

<img src="docs/Me-logo-New.png" alt="VANN Seavlong" width="110">

# My Agent Setup

**A task board, a risk-based delivery pipeline and traffic rules for coding agents that work in parallel.**

Made by [VANN Seavlong](https://github.com/vannseavlong). Drop it into any project: a single repo, or a folder that holds several repos. Works with any stack and any agent that reads `AGENTS.md`. Agents pick a task, tier it by risk, work in their own worktree, pass only the checks that matter, and leave a changelog entry. Nobody steps on anybody.

[Visual guide](docs/index.html) · [Quick start](#quick-start) · [How it works](#how-it-works) · [Layouts](#two-layouts) · [Customise](#customise) · [FAQ](#faq)

</div>

---

## What you get

| Piece | What it does | Where |
|---|---|---|
| **Task board** | One file per task; the folder is the status | `Tasks/1-backlog … 6-deploy` |
| **Auto tier picker** | The agent rates each task T0–T3 from risk signals. It never asks you | `Tasks/PIPELINE.md` |
| **Delivery gates** | 11 checks (scope, lint, tests, run it, review, security, docs, PR message, human review, release, changelog). Each tier runs only what it needs | `Tasks/PIPELINE.md` |
| **Parallel-agent rules** | Claim a task, stay in your worktree, message other tasks through an inbox | `Tasks/README.md`, `Tasks/_inbox/` |
| **Project-learner skill** | Studies a repo and writes a cited profile (structure, stack, architecture, conventions, best-practice gaps) as Markdown and an artifact page | `.claude/skills/project-learner` |
| **Planner skill** | Turns a design and requirements into a plan and scoped task files | `.claude/skills/task-planner` |
| **Project-manager skill** | Starts, tiers, gates and closes a task | `.claude/skills/project-manager` |
| **One changelog** | A single root `CHANGELOG.md`, tagged by project | `CHANGELOG.md` |
| **Docs sync** *(on by default, `--no-docs` to skip)* | One home per fact: requirements, architecture, contracts, decisions, requests to other teams | `Docs/`, `AGENTS.md` |
| **Read-only reference repos** *(opt-in, `--readonly`)* | Agents may read another team's repo (a backend, a shared library) as evidence, never change it | `AGENTS.md` |

## How it works

```mermaid
flowchart LR
    A[Idea / design] --> B[task-planner<br/>plan + tasks]
    B --> C[2-todo]
    C --> D[project-manager<br/>claim + auto tier + worktree]
    D --> E[3-in-progress]
    E --> F[4-testing<br/>gates by tier]
    F --> G[5-done<br/>merge + changelog<br/>worktree removed]
    G --> H[6-deploy]
    E -. inbox note .-> I[(Tasks/_inbox)]
    I -. read at start .-> E
```

### Tiers: how much process a task gets

| Tier | For | Gates it passes |
|---|---|---|
| **T0** Trivial | Docs, copy, typos | Scope, PR message |
| **T1** Standard | Small change, one repo | + lint/typecheck, existing tests, quick run, changelog |
| **T2** Significant | New feature, shared code, new API call | + new tests, full run, code review by a fresh agent, docs sync |
| **T3** Critical | Money, auth, personal data, migrations, releases, shared contracts | + security review, human PR review, release plan |

The picker takes the **highest** signal that applies, re-checks on the real diff before testing, and only ever moves a task **up**. Skipping a gate needs a written reason in the task file.

## Two layouts

The installer picks one for you (`--layout auto`), and you can force either.

**Single repo** (`--layout repo`): the target is a git repo with no repos inside it. Everything is committed with your code, and task worktrees go in an ignored `.worktrees/` folder.

```
my-repo/
├── AGENTS.md  CLAUDE.md  CHANGELOG.md
├── Tasks/  Docs/  .claude/skills/
├── .worktrees/<short-name>/     ← one per task, ignored, removed after merge
└── src/ …                       your code, as before
```

**Workspace** (`--layout workspace`): the target is a folder that holds several repos. The root becomes its own local git repo with no remote, so plans and tasks have history without adding noise to any product repo. Its `.gitignore` is an allow-list, so sub-repos and worktrees are ignored automatically.

```
my-workspace/                    ← local root repo, no remote
├── AGENTS.md  CLAUDE.md  CHANGELOG.md   one changelog, tagged [web] [api] …
├── Tasks/
│   ├── README.md  PIPELINE.md  _TEMPLATE.md
│   ├── 1-backlog/ … 6-deploy/
│   ├── _plans/                  feature plans from the planner
│   └── _inbox/                  notes between parallel tasks
├── Docs/                        requirements · architecture · api · decisions · requests · responses · archive
├── .claude/skills/              project-manager · task-planner
├── web/                         ← product repo, own history and remote
├── api/
├── web-search-filters/          ← one worktree per task, deleted after merge
└── billing-service/             ← optional read-only reference (--readonly)
```

## Quick start

**1. Install**

```bash
git clone https://github.com/vannseavlong/Agent-SetUp.git ~/Agent-SetUp
~/Agent-SetUp/install.sh ~/code/my-project --dry-run   # see what it will do
~/Agent-SetUp/install.sh ~/code/my-project             # do it
```

Everything is detected: the layout, the project prefixes (sub-repo names, or the repo name), the branch tasks merge into, and the owner (`git config user.name`). It never overwrites an existing file, and it is safe to re-run.

<details>
<summary><b>All options</b></summary>

| Option | Default | Meaning |
|---|---|---|
| `--layout auto\|repo\|workspace` | `auto` | See [Two layouts](#two-layouts) |
| `--name` | target folder name | Project name used in the rules |
| `--prefixes "A,B,C"` | sub-repo names, or the repo name | Task file prefixes and changelog tags |
| `--owner` | `git config user.name` | Default task owner |
| `--main-branch` | detected from `origin/HEAD`, else `main` | Branch that tasks merge into |
| `--readonly "a,b"` | none | Folders that agents may read but never change; adds the read-only rules |
| `--no-docs` | docs on | Skip `Docs/` and the doc-sync rules |
| `--git` | off | Workspace only: `git init` the root (no remote) and commit |
| `--dry-run` | off | Show what would happen |

`--backend-dir` and `--no-backend-rules` from older versions still work: the first maps to `--readonly`, and the second is no longer needed.

</details>

Example for a workspace with another team's service cloned alongside:

```bash
~/Agent-SetUp/install.sh ~/code/acme --readonly billing-service --git
```

**2. Tell it about your project** (5 minutes)

1. `CLAUDE.md`: fill in the layout and commands table (install, run, lint, test) for each repo.
2. `Tasks/PIPELINE.md` → *Project signals*: add paths that are always high risk (deploy files, schema, migrations, payment or auth code).
3. `Docs/`: delete `requests/` and `responses/` if no other team is involved.
4. Seed `Tasks/` with work already in flight, one file per branch.

**3. Or let your agent do steps 1–2.** Copy `skills/agent-setup` into your agent's skills folder (for Claude Code: `~/.claude/skills/agent-setup`), then say:

> Set up the agent workflow in `~/code/my-project`.

The skill inspects the project, runs the installer with the right options, fills in layout and signals, seeds tasks, and verifies there are no leftover placeholders.

**4. Work**

> Learn the `api` repo with the project-learner skill.
> Plan "export orders as CSV" with the task-planner skill.
> Pick up `api-orders-csv` and deliver it.

## Rules in one glance

- **One agent, one task, one worktree.** Claim it with `Claimed by:` before editing.
- **Stay in your lane.** Edit only your worktree and the paths in `Touches`. Need something else? Leave a note in `Tasks/_inbox/<task>/`.
- **No blunt git in shared places:** no `git add -A`, `stash`, `reset --hard`.
- **Review by a fresh agent.** The one who wrote the code does not validate it.
- **Never claim a check you did not run.** Say what you skipped, and why.
- **One fact, one home.** Update the doc that owns it and link; do not copy.
- **Memory holds pointers, not status.** Task state lives in `Tasks/`.

## Customise

| Want to… | Change |
|---|---|
| Different stages | Rename folders in `Tasks/` and the table in `Tasks/README.md` |
| Stricter or looser tiers | Edit the signals and the gate matrix in `Tasks/PIPELINE.md` |
| Different branch/PR format | `Commit and PR message` section in `Tasks/PIPELINE.md` |
| More prefixes | Edit the prefix list in `AGENTS.md`, `Tasks/README.md` and `CHANGELOG.md` |
| No docs, or fewer doc folders | Install with `--no-docs`, or delete folders and their rows in `Docs/README.md` and `AGENTS.md` |
| Other agent tools | `AGENTS.md` is tool-neutral and read natively by Codex, Cursor and others; `CLAUDE.md` only imports it. Skills are plain Markdown in `.claude/skills/`, so any agent can open and follow them |

## FAQ

<details>
<summary><b>Why does the agent pick the tier, not me?</b></summary>
Asking a developer to rate every task is friction, and the answer is mostly mechanical: did it touch money, auth, personal data, a shared contract, a release file? The picker uses those signals, writes them next to the tier, and you can override any tier by editing the line.
</details>

<details>
<summary><b>Won't 11 gates slow everything down?</b></summary>
Only T3 runs all of them. A typo fix runs two. The tiers exist so that small work stays fast and risky work gets a second pair of eyes.
</details>

<details>
<summary><b>Why a root repo with no remote (workspace layout)?</b></summary>
In a workspace, task files and docs change constantly and span several product repos. A local-only repo gives you history (when a task moved, what a doc said last week) without pushing planning noise anywhere. Product repos keep their own history and remotes.
</details>

<details>
<summary><b>Why one changelog at the root?</b></summary>
Features often cross repos. One tagged list shows what shipped and who owned it, in one place.
</details>

<details>
<summary><b>Can I use it with a single repo?</b></summary>
Yes, that is the `repo` layout and it is picked automatically. Tasks and docs are committed with your code. To keep them out of the repo instead, put the repo inside a new folder and install the workspace layout there.
</details>

<details>
<summary><b>Does it assume a frontend, a backend, or a specific stack?</b></summary>
No. Tiers and gates are about risk (money, identity, data, releases, shared contracts), not about technology. The `Run it` gate means "see it work": a browser for a UI, a request for an API, a command for a CLI. Fill in your real commands in `CLAUDE.md`.
</details>

<details>
<summary><b>What is not covered?</b></summary>
Nothing here enforces the rules mechanically. They work because every agent reads `AGENTS.md`. If you want enforcement, add hooks or CI checks (for example: block `git add -A`, require a changelog line on merge) on top.
</details>

## Repo contents

```
Agent-SetUp/
├── README.md            this file
├── install.sh           the installer
├── docs/index.html      visual guide with a live tier picker
├── skills/agent-setup/  skill that installs and tailors the workflow
└── template/            everything the installer copies
```

## Origin

Extracted from a real multi-repo product workspace and generalised: nothing in the template refers to that project, and the installer fills in your names.

## Author and license

Built by [VANN Seavlong](https://github.com/vannseavlong). Released under the [MIT License](LICENSE).
