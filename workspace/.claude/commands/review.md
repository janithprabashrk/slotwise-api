Review the current feature branch in each repository that has one (`git diff main...HEAD`),
as a strict senior full stack engineer.
Backend: tenant isolation (repositories filter by businessId, @PreAuthorize present), Bean Validation,
Clock usage (no Instant.now()), long cents, N+1 queries, transaction boundaries, entities leaking from
controllers, module boundaries, ProblemDetail errors, secrets, tests.
Frontend: generated API types up to date with openapi.json, loading and error states, accessibility,
no hand-written API types, Server vs Client Components used correctly.
Cross-repository: is the API change backward compatible?
Output Critical / Major / Minor with repository and file:line, then fix Critical and Major issues.
$ARGUMENTS
