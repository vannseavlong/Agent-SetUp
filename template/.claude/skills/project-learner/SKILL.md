---
name: project-learner
description: Learn an existing codebase and write down its project structure, tech stack, architecture, conventions and best practices, with evidence for each claim, as a Markdown file and a visual artifact page. Use when joining or onboarding to a repo, when asked "how does this project work", "what stack is this", "where should this code go" or "document the architecture", when CLAUDE.md or Docs/architecture is empty or out of date, and before planning work in a repo nobody has profiled yet.
---

# Project learner

Study a repo, then leave a short profile that lets the next agent put code in the right place without studying it again. You read and document; you do not change product code. Docs and ownership rules: root `AGENTS.md`.

Paths below that start with `scripts/`, `references/` or `assets/` are inside this skill's folder.

## 1. Scope
- One repo = one profile. In a workspace with several repos, profile the one asked about; if none was named, do each product repo in turn.
- Pick the mode. **Learn:** no profile yet, do every step. **Refresh:** a profile exists, so run `git log --oneline <commit in profile>..HEAD --stat`, then recheck only the sections those changes touch. **Question:** the user only wants an answer, so read the profile first, check it against the code, and answer without writing files.

## 2. Scan
Run `bash scripts/scan.sh <repo>`. It is read-only and prints the tree, manifests, tooling, CI, tests, entry-point candidates and most-changed files. Use it to decide what to read; it is a list of leads, not findings.

Then read the README, the repo's `AGENTS.md`/`CLAUDE.md`, the manifests and the CI config. Treat docs as claims to check: code shows what is true today.

## 3. Learn, in this order
Each layer explains the next. `references/what-to-read.md` lists the files that matter for each stack; read only the sections that match.

1. **Tech stack.** Language, framework, data, auth, tests, build, deploy. Take versions from the lockfile when there is one, since a manifest range is not the installed version. Give each main choice its role in this project.
2. **Structure.** What each main folder is for, and the rule for where new code goes.
3. **Architecture.** Find the entry points, then trace **two real flows end to end**: one read and one write, such as screen → store → API client → handler → database. The traces show the real layers and dependency direction, which folder names can hide.
4. **Conventions.** Open three or more examples of the common unit (screen, endpoint, component). A pattern they share is a convention. If they differ, find which is newer with `git log` and name the one to copy.
5. **Best practices.** Use `references/best-practices.md`. Keep what the project does separate from what you recommend.

## 4. Write the outputs
A profile has two forms. The **Markdown file** is the source: agents read it and git tracks it. The **artifact page** is a view of it for people. Make both unless the user asks for only one. Always finish the Markdown first, so that the page never holds a fact the file lacks.

### Markdown
Copy `assets/profile-template.md` to `Docs/architecture/<repo>.md`. If there is no `Docs/`, use the repo's own docs folder, or `ARCHITECTURE.md` at its root. Update an existing architecture doc instead of adding a second one.

- Cite `path` or `path:line` for each claim about the code, so a reader can check it and a refresh can find what moved.
- Mark a claim you did not confirm as **(inferred)**. Put what you could not settle under Unknowns. A confident guess is worse than a gap, because later agents will build on it.
- Aim for under 200 lines. Leave out what one look at the code shows; keep what takes reading several files to learn.
- Layout and commands belong in `CLAUDE.md`. Add them if missing, link to the profile, and do not repeat them in it. Leave the user's own text there as it is.

### Artifact page
1. Copy `assets/profile-page.html` to `Docs/architecture/<repo>.html`, beside the Markdown. Replace the whole JSON block with facts from the profile, and set `<title>` and the `claude:search` description. The script draws the page, so the markup needs no edits.
2. Publish that file with the artifact tool you have, following its own guidance. If the Markdown header already has a page link, update that artifact instead of creating another, so the link people saved still works.
3. Put the link in the Markdown header. With no artifact tool, or if publishing fails, say so and give the path of the HTML file, which opens in any browser.

Publishing uploads the content to a hosting service, and anyone the page is later shared with can read all of it. Leave out secrets, personal data and internal hostnames. Describe a security gap by area and risk only, and keep its exact location in the Markdown.

## 5. Check
- Every cited path exists.
- The page shows no example data (`grep -i 'example shop' <page>` finds nothing) and matches the Markdown.
- Commands come from the manifest or CI. Say which ones you ran and which you only read.
- Placement test: choose a likely next feature and use only the profile to name the files it would touch. If you cannot, fix the Structure or Conventions section.

## 6. Report
Give the profile path and the page link, the project in three sentences, the top three best-practice gaps with their risk, and the unknowns that need a person. Offer to turn gaps into tasks with `task-planner`; do not fix them here.

## Principles
- Describe the project that exists, not the one its framework's docs recommend.
- Never open `.env` files, keys or credentials. Variable names from `.env.example` are enough.
- A read-only backend repo is evidence: never write a profile inside it. Its profile goes in the workspace's `Docs/architecture/`.
