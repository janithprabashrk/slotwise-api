Prepare pull requests for the current feature branch.
1. In each repository with changes, run its checks (`./mvnw verify` or `pnpm lint && pnpm typecheck && pnpm test`) and fix failures.
2. Write each PR description using that repository's .github/pull_request_template.md.
3. If both repositories changed, link the PRs to each other.
4. If the GitHub CLI (`gh`) is available, push and run `gh pr create` inside each repository folder.
   Open the backend PR first.
$ARGUMENTS
