Implement this SlotWise roadmap task / GitHub issue: $ARGUMENTS

1. Read the workspace CLAUDE.md, both repository CLAUDE.md files, and the relevant docs.
2. Decide which repositories this task touches (api, web, or both) and say so.
3. In each touched repository, create branch `feat/<issue#>-<short-name>` from an up-to-date main.
4. Propose a plan per repository: endpoints, DTO records, migrations, events, pages, tests. Wait for approval.
5. Backend first: implement with tests, run `./mvnw verify` (this also updates openapi/openapi.json).
6. Frontend second: `pnpm gen:api`, implement the UI, run `pnpm lint && pnpm typecheck && pnpm test`.
7. Commit in each repository with Conventional Commits referencing the issue.
8. Tick the task in slotwise-api/docs/ROADMAP.md.
9. Summarize per repository: what changed, how it was tested, follow-ups.
