# Prompts for Claude Code

Always open the PARENT folder (`slotwise/`) in your IDE so Claude Code sees both repositories.
Start every non-trivial task in plan mode, approve the plan, then let it implement.
Use `/clear` between unrelated tasks. Commit often.

## 1. Kickoff (first session)
```
Read CLAUDE.md, slotwise-api/CLAUDE.md, slotwise-web/CLAUDE.md and slotwise-api/docs/.
Then do Phase 0 of slotwise-api/docs/ROADMAP.md. Remember these are two separate Git repositories.

Backend (slotwise-api): create the Spring Boot project in the repository root (Maven wrapper, Java 21,
group com.slotwise, artifact slotwise-api) using the latest stable Spring Boot that is compatible with
the latest Spring AI and Spring Modulith releases. Check start.spring.io and the official docs, and tell
me which versions you chose and why. Dependencies: Web, Security, OAuth2 Client, OAuth2 Resource Server,
Validation, Data JPA, PostgreSQL, Flyway, Data Redis, WebSocket, Mail, Thymeleaf, Actuator,
Spring Modulith, Testcontainers, springdoc-openapi, stripe-java, Bucket4j, ShedLock.
Keep the existing folders and the migrations V1__init.sql and V2__booking_no_overlap.sql unchanged.
Add OpenApiExportTest that writes openapi/openapi.json.

Frontend (slotwise-web): create a Next.js app in the repository root (TypeScript, Tailwind, App Router,
pnpm) with shadcn/ui, a rewrite from /api/* to the API_INTERNAL_URL environment variable, and a
`gen:api` script: openapi-typescript ../slotwise-api/openapi/openapi.json -o src/lib/api/schema.d.ts

Plan first: show the file tree for each repository, versions, application.yml profiles, and both CI
workflows. Wait for approval. Afterwards prove it works: docker compose up, run the API, ./mvnw verify,
pnpm gen:api, pnpm lint/typecheck/test. Commit in each repository separately. Tick Phase 0.
```

## 2. Generic feature prompt (or `/feature`)
```
Implement roadmap task "<task>" (issue <repo>#<n>).
Acceptance criteria:
- <criterion>
- <criterion>
Follow all CLAUDE.md rules. Backend first, export the contract, then regenerate frontend types.
Same branch name in both repositories. Plan first. Write tests.
```

## 3. Slot engine
```
Implement com.slotwise.availability.internal.SlotEngine in slotwise-api as a pure Java class (no Spring):
List<Slot> findSlots(SlotQuery q) where SlotQuery has: ZoneId zone, List<WeeklyRule> rules
(DayOfWeek, LocalTime start, LocalTime end), List<TimeRange> timeOff, List<TimeRange> busy,
int durationMinutes, int bufferAfterMinutes, int intervalMinutes, int minNoticeMinutes,
int maxAdvanceDays, Instant from, Instant to, Instant now. Output slots as UTC Instants.
Occupied length = duration + buffer; a slot must fit fully inside a rule window.
Write JUnit 5 @ParameterizedTest cases FIRST: normal day, lunch break via time off, booking at end of
day, buffer blocking the next slot, min-notice boundary, max-advance boundary, DST spring-forward and
fall-back in America/New_York, Asia/Colombo (+05:30), empty rules. Then implement until green.
Explain the algorithm and its complexity at the end.
```

## 4. Security review
```
Review slotwise-api identity/ and shared/security as a strict security engineer: JWT validation, cookie
flags, refresh rotation and reuse detection, CSRF strategy, reset token expiry, user enumeration, rate
limiting, tenant isolation (write a test proving business A cannot read business B).
List Critical / Major / Minor, then fix Critical and Major.
```

## 5. When stuck
```
Stop. Summarize what you tried, the exact error, and 2 or 3 hypotheses ranked by likelihood.
Do not change code until I pick one.
```

## 6. Learning mode (or `/explain`)
```
Explain how <feature> works end to end, from the Next.js page through the Spring Boot API to the
database and back. Then ask me 3 interview-style questions about it.
```
