# slotwise-api (Backend)

Spring Boot backend for SlotWise, a multi-tenant booking SaaS. The frontend lives in a separate
repository (`slotwise-web`), usually cloned next to this one.
Product and architecture docs are in `docs/`.

## Tech stack (do not swap libraries without asking)
- Java 21, Spring Boot (latest stable from start.spring.io), Maven wrapper
- Spring Web, Spring Security (JWT access token + rotating refresh token in httpOnly cookies, Google OAuth2 login)
- Spring Data JPA (Hibernate) + PostgreSQL, Flyway migrations
- Spring Modulith (modular monolith; module boundaries verified by a test)
- Spring Data Redis (Upstash in production) for slot cache, Bucket4j for rate limiting
- Spring WebSocket (STOMP), Spring Mail + Thymeleaf email templates (Resend SMTP)
- Spring AI with tool calling (Gemini or an OpenAI-compatible provider such as Groq)
- stripe-java, springdoc-openapi, Actuator + Micrometer, Sentry
- Tests: JUnit 5, AssertJ, Mockito, Testcontainers (PostgreSQL), MockMvc

## Commands
- `docker compose up -d` starts PostgreSQL, Redis and Mailpit (emails at http://localhost:8025)
- `./mvnw spring-boot:run -Dspring-boot.run.profiles=dev`
- `./mvnw verify` runs all tests AND writes the API contract to `openapi/openapi.json`
- `./mvnw test -Dtest=ClassName` runs one test class
- A task is done only when `./mvnw verify` passes and `openapi/openapi.json` is committed if it changed.

## API contract
- `openapi/openapi.json` is committed and is the contract the frontend generates its types from.
- An `OpenApiExportTest` writes it during `./mvnw verify`; CI fails if the committed file is out of date.
- Changes must be backward compatible: add fields and endpoints; never rename or remove in the same release.

## Non-negotiable rules
1. Tenant isolation. Dashboard routes are `/api/businesses/{businessId}/...`. Access is checked with
   `@PreAuthorize("@tenantAccess.hasRole(#businessId, 'ADMIN')")`. Every repository method on a tenant
   table takes `businessId` and filters by it. Never trust a businessId from the request body.
2. Time. Store `Instant` / `timestamptz` (UTC). Use the business `ZoneId` only for display and slot
   generation. Inject `java.time.Clock`; never call `Instant.now()` or `LocalDate.now()` directly.
   `day_of_week` uses `java.time.DayOfWeek` values (1 = Monday).
3. Money. `long` cents only, never `double`. Snapshot prices onto bookings.
4. Double booking is prevented by the EXCLUDE constraint (`V2__booking_no_overlap.sql`).
   Map SQLState `23P01` to HTTP 409. Composite foreign keys block cross-tenant references.
5. Migrations. Schema changes only via new Flyway files `V<n>__description.sql`. Never edit an applied
   migration. `spring.jpa.hibernate.ddl-auto=validate`.
6. Errors. RFC 9457 `ProblemDetail` from one `@RestControllerAdvice`. No stack traces in responses.
7. Validation. Jakarta Bean Validation on request DTOs (`@Valid`).
8. Stripe webhooks verify the signature and are idempotent via the `stripe_events` table.
9. Secrets only via environment variables; update `.env.example` and `application.yml` together.
10. Modules talk through public APIs or domain events (`@ApplicationModuleListener`).
    Never import another module's `internal` package.

## Code style
- Package by feature: `com.slotwise.<module>` with `api` (controllers + DTO records) and `internal`
  (services, entities, repositories); public event records at the module root.
- DTOs are Java `record`s; never return JPA entities from controllers. No Lombok.
- Constructor injection only. Thin controllers; logic in services; queries in repositories.
- `@Transactional` on service methods, `readOnly = true` for reads. Avoid N+1 queries.
- Pure logic (slot engine, cancellation policy) in plain classes with no Spring dependencies.

## Testing
- Slot engine: parameterized unit tests incl. DST changes, Asia/Colombo (+05:30), breaks, buffers, min notice.
- Each module: Testcontainers integration tests.
- Security: a user of business A gets 403 on business B's endpoints.
- `ModularityTests` (`ApplicationModules.verify()`) must pass.

## Git
- Branch per issue: `feat/<issue#>-short-name`, `fix/...`, `chore/...`. Conventional Commits.
- Never commit to `main`, never force-push. PRs follow `.github/pull_request_template.md`.
