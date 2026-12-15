# SlotWise — Product Requirements

## Problem
Small service businesses take bookings by phone and chat apps, causing double bookings,
no-shows and wasted time. Existing tools are expensive or too complex.

## Users & roles
| Role | Can do |
|---|---|
| Owner | Everything, incl. settings, inviting members, deleting the business |
| Admin | Manage staff, services, bookings, customers |
| Staff | View and manage own calendar and bookings |
| Customer (public, no login needed) | Browse services, book, pay deposit, cancel/reschedule via emailed link |

## MVP features
1. **Auth & onboarding** — register (email/password), verify email, Google login, password reset;
   create business (name, slug, timezone, currency); invite members by email.
2. **Services** — CRUD: name, duration, buffer, price, deposit, active flag; assign staff.
3. **Staff & availability** — weekly hours per staff, time off / breaks.
4. **Slot engine** — available slots for (service, staff | any staff, date range) respecting weekly rules,
   time off, existing bookings, buffer, min notice, max advance days, slot interval.
5. **Public booking page** `/<slug>` — service → staff (or "any") → slot → details → (deposit) → confirmation.
6. **Bookings** — create, confirm, cancel (cancellation window), reschedule, mark completed / no-show.
7. **Payments** — Stripe PaymentIntent for deposits; a pending booking holds the slot for 15 minutes.
8. **Notifications** — confirmation email, 24h reminder, cancellation email.
9. **Real-time dashboard** — calendar updates live when bookings change.
10. **Customers** — list, search, history, private notes.
11. **AI assistant** — chat on the public page; tools: `listServices`, `checkAvailability`, `createBooking`.
12. **Analytics** — revenue, bookings per day, busiest hours, no-show rate, AI conversion rate.

## Non-functional
- Mobile-first public page, Lighthouse ≥ 90, accessible.
- p95 availability query < 300 ms (Redis cache, invalidated on booking events).
- Rate limit public endpoints and AI chat. OWASP basics (CSRF strategy, secure cookies, input validation).
- Runs on free tiers.

## Out of scope (v1)
SMS/WhatsApp, multi-location businesses, recurring bookings, native mobile apps.

## Stretch goals
Postgres Row-Level Security · GraalVM native image · Google Calendar sync · i18n · OpenTelemetry tracing.
