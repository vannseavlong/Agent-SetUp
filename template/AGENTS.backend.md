
## Backend repo (read-only reference)

When `{{BACKEND_DIR}}/` is cloned here, it is **evidence, never a place to work**.
- Never edit, commit, push, branch, stash or run migrations/seeds/servers in it. Pull only. After cloning, run once: `git -C {{BACKEND_DIR}} remote set-url --push origin DISABLED`.
- Do not read or copy `.env`, keys or credentials, and never paste secrets into docs, tasks or chat.
- Use it to write exact requests: before asking for something, check whether the route, field or rule already exists, and cite `path:line` in the request. After a reply, verify it against the code and note mismatches in `backend-response/`.
- Code beats docs for what exists today; the contract in `api/` and agreed requests beat code for what should exist. If they differ, record it as a request or a doc fix, never assume.
