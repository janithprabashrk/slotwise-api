# SlotWise Architecture

```
Browser ──► Next.js (Vercel) ──/api/* rewrite──► Spring Boot API (Koyeb / Render)
                 ▲                                    │
                 └──────── STOMP over WebSocket ──────┤
          ┌──────────────┬───────────┬───────────┬────┴──────┬──────────────┐
          ▼              ▼           ▼           ▼           ▼              ▼
     PostgreSQL       Upstash      Stripe     Resend      Gemini/Groq   Cloudflare R2
     (Neon)           Redis        webhooks   (SMTP)      (Spring AI)   (images)
```

## Repositories
Two separate Git repositories, cloned side by side in one parent folder:

```
slotwise/                      parent folder (NOT a Git repository)
├── CLAUDE.md                  copied from slotwise-api/workspace/ by scripts/setup-workspace.sh
├── .claude/commands/          copied the same way
├── slotwise-api/              Git repository: backend + product docs
│   ├── docs/                  PRD, ARCHITECTURE, ROADMAP, PROMPTS
│   ├── openapi/openapi.json   API contract (generated, committed)
│   ├── workspace/             versioned source of the parent folder files
│   ├── scripts/               setup-workspace.sh
│   └── src/main/java/com/slotwise/<module>/{api,internal}
└── slotwise-web/              Git repository: Next.js frontend
    └── src/lib/api/schema.d.ts  types generated from ../slotwise-api/openapi/openapi.json
```

Product docs live in the backend repository because the backend owns the data model and the API contract.

## Backend modules
`shared` (config, security, errors, Clock), `identity`, `business`, `catalog`, `availability`, `booking`,
`customer`, `payment`, `notification`, `assistant`, `analytics`, `realtime`.
Each module has `api/` (controllers and DTO records) and `internal/` (everything else).

## API contract between the repositories
1. The backend generates its OpenAPI specification with springdoc.
2. `OpenApiExportTest` writes it to `slotwise-api/openapi/openapi.json` during `./mvnw verify`.
   Backend CI fails if the committed file differs from the generated one.
3. The frontend runs `pnpm gen:api`, which reads `../slotwise-api/openapi/openapi.json` and writes
   `src/lib/api/schema.d.ts`. That file is committed, so frontend CI can type-check without the backend.

## Request flow (dashboard)
`JwtAuthFilter` (access token cookie) → `@PreAuthorize` with the `TenantAccess` bean (membership and role in
`{businessId}`) → controller → service (`@Transactional`) → repository (filters by businessId).

## Authentication
- Access token: JWT, 15 minutes, httpOnly Secure cookie. Refresh token: random 256-bit value, stored hashed,
  30 days, rotated on every refresh; reuse of a revoked token revokes the whole family.
- Next.js rewrites `/api/*` to the Spring API, so the browser sees one origin: cookies are first-party,
  `SameSite=Lax` works, and CORS is not needed in production.
- CSRF: SameSite cookies plus a required custom header (`X-Requested-With`) on mutating requests.

## Booking flow
1. `GET /api/public/{slug}/availability?serviceId&staffId&from&to`
2. SlotEngine: weekly rules (local time zone), minus time off, minus active bookings, split by interval,
   minus slots before the minimum notice. Cached in Redis per (staff, date).
3. `POST /api/public/{slug}/bookings`. The EXCLUDE constraint guarantees no overlap; a race returns 409.
4. Deposit required: status `PENDING`, `hold_expires_at = now + 15 minutes`, Stripe client secret returned.
5. Webhook `payment_intent.succeeded` → `CONFIRMED` → `BookingConfirmed` event.
6. Listeners after commit: schedule emails, evict slot cache, push to `/topic/business.{id}.bookings`.
7. `@Scheduled` jobs every minute (ShedLock): send due notifications, expire unpaid holds.

## AI assistant
Spring AI `ChatClient` with `@Tool` methods that call the same services as the REST API, so validation and
tenant rules apply. The business is fixed by the URL slug, never chosen by the model. Rate limited per IP.

## Deployment (free tiers)
Each repository deploys independently from its own `main` branch:
- `slotwise-web` → Vercel.
- `slotwise-api` → Docker image on Koyeb or Render (`-XX:MaxRAMPercentage=75`; GraalVM native image as a stretch goal).
- Neon PostgreSQL, Upstash Redis, Resend SMTP, Cloudflare R2.
Release order for API changes: deploy the backend first; keep changes backward compatible.
