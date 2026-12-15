# SlotWise Workspace

This parent folder is NOT a Git repository. It holds two separate repositories:

| Folder | Repository | Contents |
|---|---|---|
| `slotwise-api/` | github.com/janithprabashrk/slotwise-api | Spring Boot backend, database migrations, product docs |
| `slotwise-web/` | github.com/janithprabashrk/slotwise-web | Next.js frontend |

Product context: @slotwise-api/docs/PRD.md
Architecture: @slotwise-api/docs/ARCHITECTURE.md
Progress: @slotwise-api/docs/ROADMAP.md
Backend rules: @slotwise-api/CLAUDE.md
Frontend rules: @slotwise-web/CLAUDE.md

## Working across two repositories
- Every Git command must run inside the correct repository folder (`cd slotwise-api` or `cd slotwise-web`).
  Never run `git init` or commit in this parent folder.
- A feature that touches both sides uses the SAME branch name in both repositories,
  for example `feat/21-cancel-booking`, and gets one pull request in each repository.
  Each pull request links to the other one ("Related: janithprabashrk/slotwise-web#5").
- Order of work for a cross-repository feature:
  1. Backend change with tests in `slotwise-api`.
  2. Export the API contract: `./mvnw verify` updates `slotwise-api/openapi/openapi.json`.
  3. In `slotwise-web`, run `pnpm gen:api` to regenerate TypeScript types, then build the UI.
- Deployment order: merge and deploy the backend first. API changes must be backward compatible
  (add fields and endpoints; remove old ones only in a later release).

## How to work with me
- For anything larger than a small fix: propose a plan first, wait for approval, then implement.
- One roadmap task at a time; tick it in `slotwise-api/docs/ROADMAP.md` when done.
- If a requirement is unclear or a rule would be broken, stop and ask.
- After finishing: summarize what changed in EACH repository, how it was tested, and follow-ups.
  Explain any non-obvious concept in two or three sentences, because I am learning.
