# SlotWise API

Backend for SlotWise, a multi-tenant booking SaaS for small service businesses.
Frontend repository: https://github.com/janithprabashrk/slotwise-web

**Live demo:** coming soon · **Demo video:** coming soon

## Tech stack
Java 21 · Spring Boot · Spring Security (JWT + OAuth2) · Spring Data JPA · Flyway · Spring Modulith ·
Spring AI · WebSocket (STOMP) · PostgreSQL · Redis · Stripe · Testcontainers · Docker · GitHub Actions

## Highlights
- Double booking prevented at database level (PostgreSQL EXCLUDE constraint, HTTP 409 on conflict)
- Cross-tenant references blocked by composite foreign keys; tenant access via method security
- Modular monolith with Spring Modulith and event-driven side effects
- Time-zone-correct slot engine with DST tests
- Idempotent Stripe webhooks; rotating refresh tokens with reuse detection
- AI assistant that books through the same validated services as the REST API

## Getting started
```bash
docker compose up -d
./mvnw spring-boot:run -Dspring-boot.run.profiles=dev
```
Product and architecture documents: `docs/`.
