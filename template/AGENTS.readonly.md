
## Read-only reference repos

These folders are cloned here as **evidence, never as a place to work**: {{READONLY_LIST}}. Typical examples are a backend, a shared library or a service that another team owns.
- Never edit, commit, push, branch, stash or run migrations, seeds or servers in them. Pull only. After cloning one, disable pushing once: `git -C <dir> remote set-url --push origin DISABLED`.
- Do not read or copy `.env` files, keys or credentials, and never paste secrets into docs, tasks or chat.
- Use them to write exact requests: before asking the owning team for something, check whether the route, field, function or rule already exists, and cite `path:line` in the request. When a reply arrives, check it against the code and note any mismatch.
- The code says what exists today; agreed contracts and requests say what should exist. If they differ, record it as a request or a doc fix. Never assume either one is right.
