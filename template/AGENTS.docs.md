
## Docs (keep in sync)

`Docs/README.md` is the index. Each fact lives in one place: update it there and link to it. Never copy it.

| Fact | Its one home |
|---|---|
| What we build and why | `Docs/requirements/` |
| How the system works | `Docs/architecture/` |
| Interfaces and contracts (APIs, events, schemas, CLI) and their live status | `Docs/api/` |
| Decisions and their reasons | `Docs/decisions/` (one short file per decision) |
| Open asks to another team, service or vendor | `Docs/requests/` (open items only; later items in `backlog.md`) |
| What they replied, and what is live | `Docs/responses/` (the newest dated file wins) |

When something changes, do all of these in the same session:
1. **A reply arrives:** delete the answered item from the open request, update the status in `api/`, and add the reply to `responses/`.
2. **Our behaviour changes** (new parameter, call, header, event): update `api/` or `architecture/`, and add or close the matching request.
3. **A real choice was made** (library, pattern, trade-off): add a file to `decisions/` saying what was chosen, what else was considered, and why.
4. **A doc is finished or replaced:** move it to `archive/` with a one-line banner that points to its replacement.
5. Put `Updated: <date>` at the top of any request file you edit. Keep no history logs inside docs; git and the response files hold the history.

Do not save doc contents, status or dates in agent memory. Memory holds only pointers to the index above.
