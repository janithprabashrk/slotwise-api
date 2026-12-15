# SlotWise Roadmap
Tick tasks when done. One GitHub issue per task, created in the repository named in brackets.
[api] = slotwise-api, [web] = slotwise-web, [both] = issue in slotwise-api, pull requests in both.
Track all issues on one GitHub Project board that includes both repositories.

## Phase 0: Foundation
- [ ] [api] Spring Boot project (see PROMPTS.md kickoff), Flyway applies V1 + V2, `ddl-auto=validate`
- [ ] [api] Dev seed data (2 businesses, staff, services)
- [ ] [api] Clock bean, ProblemDetail handler (incl. 23P01 → 409), springdoc, Actuator health
- [ ] [api] Testcontainers base test, `ModularityTests`, `OpenApiExportTest`
- [ ] [api] GitHub Actions CI + Dependabot
- [ ] [web] Next.js app with Tailwind, shadcn/ui, `/api/*` rewrite, `pnpm gen:api`
- [ ] [web] GitHub Actions CI + Dependabot

## Phase 1: Identity and tenancy
- [ ] [both] Register, login, logout, refresh (JWT + rotating refresh cookie)
- [ ] [both] Email verification and password reset
- [ ] [both] Google OAuth2 login
- [ ] [both] Create business and onboarding; `TenantAccess` + cross-tenant 403 tests
- [ ] [both] Invitations

## Phase 2: Catalog and availability
- [ ] [both] Services CRUD + staff assignment
- [ ] [both] Staff CRUD, weekly availability editor, time off
- [ ] [api] SlotEngine (pure Java) with parameterized tests
- [ ] [api] Availability endpoint + Redis cache

## Phase 3: Booking
- [ ] [web] Public booking page flow
- [ ] [both] Create, cancel, reschedule, status; customer manage link
- [ ] [web] Dashboard calendar (day/week) + bookings list
- [ ] [both] Customers module

## Phase 4: Payments and notifications
- [ ] [both] Stripe deposits, webhook idempotency, hold expiry job
- [ ] [api] Domain events, Thymeleaf emails, reminder scheduler (ShedLock)

## Phase 5: Real-time, AI, analytics
- [ ] [both] STOMP WebSocket with per-business topics; live calendar
- [ ] [both] Spring AI assistant with tools + rate limiting
- [ ] [both] Analytics endpoints + charts

## Phase 6: Polish and ship
- [ ] [web] Playwright end-to-end tests for core flows
- [ ] [both] Sentry, structured logging, R2 uploads
- [ ] [api] Dockerfile, deploy to Koyeb/Render with Neon + Upstash
- [ ] [web] Deploy to Vercel, seeded demo account
- [ ] [both] README in each repository: architecture diagram, screenshots, demo video, decisions
