<div align="center">

<img src="docs/Me-logo-New.png" alt="VANN Seavlong" width="110">

# My Agent Setup

**A task board, a risk-based delivery pipeline and traffic rules for coding agents that work in parallel.**

Made by [VANN Seavlong](https://github.com/vannseavlong) ([@vannseavlong](https://github.com/vannseavlong)). Drop it into any workspace. Agents pick a task, tier it by risk, work in their own worktree, pass only the checks that matter, and leave a changelog entry. Nobody steps on anybody.

[Visual guide](docs/index.html) · [Quick start](#quick-start) · [How it works](#how-it-works) · [Customise](#customise) · [FAQ](#faq)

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
| **One changelog** | A single root `CHANGELOG.md`, tagged by project, never one per repo | `CHANGELOG.md` |
| **Docs sync** *(optional)* | One home per fact: requests, replies, contract, architecture | `Docs/`, `AGENTS.md` |
| **Read-only backend rules** *(optional)* | Agents may read the backend repo as evidence, never change it | `AGENTS.md` |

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

### Folder layout after install

```
your-workspace/                 ← its own local git repo, no remote
├── AGENTS.md                   rules for every agent (CLAUDE.md just imports it)
├── CLAUDE.md
├── CHANGELOG.md                one changelog, tagged [Web] [App] …
├── Tasks/
│   ├── README.md  PIPELINE.md  _TEMPLATE.md
│   ├── 1-backlog/ 2-todo/ 3-in-progress/ 4-testing/ 5-done/ 6-deploy/
│   ├── _plans/                 feature plans from the planner
│   └── _inbox/                 notes between parallel tasks
├── Docs/                       (optional) requirements · architecture · api · requests · responses · archive
├── .claude/skills/             project-manager · task-planner
├── product-repo-a/             ← ignored by the root repo, has its own history
└── product-repo-a-feature-x/   ← one worktree per task, deleted after merge
```

## Quick start

**1. Install into a workspace**

```bash
git clone git@github.com:vannseavlong/Agent-SetUp.git ~/Agent-SetUp
cd ~/Agent-SetUp
./install.sh ~/work/my-workspace --prefixes "Web,App,API" --owner "Your Name" --git
```

It never overwrites an existing file. Use `--dry-run` first on a folder that already has content.

<details>
<summary><b>All options</b></summary>

| Option | Default | Meaning |
|---|---|---|
| `--name` | target folder name | Workspace name used in the rules |
| `--prefixes "A,B,C"` | `Web,App,API` | Task file prefixes and changelog tags |
| `--owner` | `git config user.name` | Default task owner |
| `--backend-dir` | `backend-api` | Folder of the read-only backend clone |
| `--no-docs` | docs on | Skip `Docs/` and the doc-sync rules |
| `--no-backend-rules` | rules on | Skip the read-only backend rules |
| `--git` | off | `git init` the target (no remote) and commit |
| `--dry-run` | off | Show what would happen |

</details>

**2. Tell it about your project** (5 minutes)

1. `CLAUDE.md`: write each repo's layout and commands.
2. `.gitignore`: list your sub-repos (the installer adds the pattern).
3. `Tasks/PIPELINE.md` → *Project signals*: add paths that are always high risk (deploy files, schema, payment code).
4. Seed `Tasks/` with work already in flight, one file per branch.

**3. Or let your agent do steps 1–2.** Copy `skills/agent-setup` into your agent's skills folder (for Claude Code: `~/.claude/skills/agent-setup`), then say:

> Set up the agent workflow in `~/work/my-workspace`.

The skill inspects the workspace, runs the installer with the right options, fills in layout and signals, seeds tasks, and verifies there are no leftover placeholders.

**4. Work**

> Learn the `web` repo with the project-learner skill.
> Plan "customer referral screen" with the task-planner skill.
> Pick up `Web-referral-list` and deliver it.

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
| More prefixes | Re-run the installer with `--prefixes` on a new folder and copy the line, or edit `AGENTS.md` |
| Other agent tools | `AGENTS.md` is tool-neutral; `CLAUDE.md` only imports it. Point your tool's rules file at `AGENTS.md` |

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
<summary><b>Why a root repo with no remote?</b></summary>
Task files and docs change constantly and span several product repos. A local-only repo gives you history (when a task moved, what a doc said last week) without pushing planning noise anywhere. Product repos keep their own history and remotes.
</details>

<details>
<summary><b>Why one changelog at the root?</b></summary>
Features often cross repos. One tagged list shows what shipped and who owned it, in one place.
</details>

<details>
<summary><b>Can I use it with a single repo?</b></summary>
Yes. Run the installer in the repo itself. The "root repo" and the product repo are then the same.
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

Extracted from a multi-repo product workspace (mobile app, admin portal, mini-app, landing page, with a backend owned by another team). Names are generic here; the installer fills yours in. The installer is tested on a clean folder and is safe to re-run.

## Author and license

Built by [VANN Seavlong](https://github.com/vannseavlong). Released under the [MIT License](LICENSE).
