-- SlotWise initial schema (PostgreSQL 16, Flyway)
-- Conventions:
--   * UUID primary keys, timestamptz in UTC, money as integer cents
--   * Enum-like columns are VARCHAR + CHECK (maps cleanly to JPA @Enumerated(EnumType.STRING))
--   * Every tenant table has business_id. Tenant tables expose UNIQUE (business_id, id) so that
--     bookings use COMPOSITE foreign keys: a booking can never reference another tenant's
--     staff, service or customer, even if application code has a bug.
--   * `version` columns support JPA optimistic locking (@Version)

-- =====================================================================
-- Identity
-- =====================================================================
CREATE TABLE users (
    id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    email           varchar(255) NOT NULL,
    name            varchar(120) NOT NULL,
    password_hash   varchar(100),                 -- NULL for Google-only accounts (BCrypt)
    email_verified  boolean      NOT NULL DEFAULT false,
    image_url       text,
    created_at      timestamptz  NOT NULL DEFAULT now(),
    updated_at      timestamptz  NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX users_email_uq ON users (lower(email));

-- Linked OAuth2 logins (e.g. Google)
CREATE TABLE user_identities (
    id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id           uuid         NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    provider          varchar(30)  NOT NULL,
    provider_user_id  varchar(255) NOT NULL,
    created_at        timestamptz  NOT NULL DEFAULT now(),
    UNIQUE (provider, provider_user_id)
);

-- Rotating refresh tokens. Only the SHA-256 hash is stored.
-- family_id groups a rotation chain: if a revoked token is reused, revoke the whole family.
CREATE TABLE refresh_tokens (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    family_id   uuid        NOT NULL,
    token_hash  char(64)    NOT NULL UNIQUE,
    expires_at  timestamptz NOT NULL,
    revoked_at  timestamptz,
    user_agent  text,
    ip_address  varchar(45),
    created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX refresh_tokens_user_idx   ON refresh_tokens (user_id);
CREATE INDEX refresh_tokens_family_idx ON refresh_tokens (family_id);

-- Email verification and password reset links
CREATE TABLE one_time_tokens (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    purpose     varchar(30) NOT NULL CHECK (purpose IN ('EMAIL_VERIFICATION', 'PASSWORD_RESET')),
    token_hash  char(64)    NOT NULL UNIQUE,
    expires_at  timestamptz NOT NULL,
    used_at     timestamptz,
    created_at  timestamptz NOT NULL DEFAULT now()
);

-- =====================================================================
-- Tenants
-- =====================================================================
CREATE TABLE businesses (
    id                         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name                       varchar(120) NOT NULL,
    slug                       varchar(60)  NOT NULL UNIQUE
                               CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    description                text,
    timezone                   varchar(64)  NOT NULL DEFAULT 'UTC',   -- IANA, e.g. Asia/Colombo
    currency                   char(3)      NOT NULL DEFAULT 'USD',
    logo_url                   text,
    phone                      varchar(30),
    address                    text,
    -- booking settings
    min_notice_minutes         integer NOT NULL DEFAULT 120 CHECK (min_notice_minutes >= 0),
    max_advance_days           integer NOT NULL DEFAULT 60  CHECK (max_advance_days BETWEEN 1 AND 365),
    slot_interval_minutes      integer NOT NULL DEFAULT 15  CHECK (slot_interval_minutes IN (5, 10, 15, 20, 30, 60)),
    cancellation_window_hours  integer NOT NULL DEFAULT 24  CHECK (cancellation_window_hours >= 0),
    require_deposit            boolean NOT NULL DEFAULT false,
    version                    bigint  NOT NULL DEFAULT 0,
    created_at                 timestamptz NOT NULL DEFAULT now(),
    updated_at                 timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE memberships (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id  uuid        NOT NULL REFERENCES businesses (id) ON DELETE CASCADE,
    user_id      uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    role         varchar(10) NOT NULL CHECK (role IN ('OWNER', 'ADMIN', 'STAFF')),
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),
    UNIQUE (business_id, user_id)
);
CREATE INDEX memberships_user_idx ON memberships (user_id);

CREATE TABLE invitations (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id  uuid         NOT NULL REFERENCES businesses (id) ON DELETE CASCADE,
    email        varchar(255) NOT NULL,
    role         varchar(10)  NOT NULL CHECK (role IN ('ADMIN', 'STAFF')),
    token_hash   char(64)     NOT NULL UNIQUE,
    invited_by   uuid         REFERENCES users (id) ON DELETE SET NULL,
    expires_at   timestamptz  NOT NULL,
    accepted_at  timestamptz,
    created_at   timestamptz  NOT NULL DEFAULT now()
);
CREATE INDEX invitations_business_idx ON invitations (business_id);

-- =====================================================================
-- Catalog
-- =====================================================================
CREATE TABLE staff (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id    uuid        NOT NULL REFERENCES businesses (id) ON DELETE CASCADE,
    membership_id  uuid        REFERENCES memberships (id) ON DELETE SET NULL,  -- staff may have no login
    display_name   varchar(80) NOT NULL,
    bio            text,
    avatar_url     text,
    is_active      boolean     NOT NULL DEFAULT true,
    version        bigint      NOT NULL DEFAULT 0,
    created_at     timestamptz NOT NULL DEFAULT now(),
    updated_at     timestamptz NOT NULL DEFAULT now(),
    UNIQUE (business_id, id)
);

CREATE TABLE services (
    id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id           uuid         NOT NULL REFERENCES businesses (id) ON DELETE CASCADE,
    name                  varchar(100) NOT NULL,
    description           text,
    duration_minutes      integer      NOT NULL CHECK (duration_minutes BETWEEN 5 AND 720),
    buffer_after_minutes  integer      NOT NULL DEFAULT 0 CHECK (buffer_after_minutes BETWEEN 0 AND 240),
    price_cents           integer      NOT NULL CHECK (price_cents >= 0),
    deposit_cents         integer      NOT NULL DEFAULT 0,
    is_active             boolean      NOT NULL DEFAULT true,
    version               bigint       NOT NULL DEFAULT 0,
    created_at            timestamptz  NOT NULL DEFAULT now(),
    updated_at            timestamptz  NOT NULL DEFAULT now(),
    UNIQUE (business_id, id),
    CHECK (deposit_cents BETWEEN 0 AND price_cents)
);

CREATE TABLE staff_services (
    staff_id    uuid NOT NULL REFERENCES staff (id) ON DELETE CASCADE,
    service_id  uuid NOT NULL REFERENCES services (id) ON DELETE CASCADE,
    PRIMARY KEY (staff_id, service_id)
);
CREATE INDEX staff_services_service_idx ON staff_services (service_id);

-- =====================================================================
-- Availability
-- =====================================================================
-- Weekly hours in the business's LOCAL time. day_of_week uses ISO / java.time.DayOfWeek: 1 = Monday … 7 = Sunday
CREATE TABLE availability_rules (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id  uuid     NOT NULL,
    staff_id     uuid     NOT NULL,
    day_of_week  smallint NOT NULL CHECK (day_of_week BETWEEN 1 AND 7),
    start_time   time     NOT NULL,
    end_time     time     NOT NULL,
    CHECK (start_time < end_time),
    FOREIGN KEY (business_id, staff_id) REFERENCES staff (business_id, id) ON DELETE CASCADE
);
CREATE INDEX availability_staff_day_idx ON availability_rules (staff_id, day_of_week);

-- One-off blocks: holidays, sick days, breaks
CREATE TABLE time_off (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id  uuid         NOT NULL,
    staff_id     uuid         NOT NULL,
    starts_at    timestamptz  NOT NULL,
    ends_at      timestamptz  NOT NULL,
    reason       varchar(200),
    created_at   timestamptz  NOT NULL DEFAULT now(),
    CHECK (starts_at < ends_at),
    FOREIGN KEY (business_id, staff_id) REFERENCES staff (business_id, id) ON DELETE CASCADE
);
CREATE INDEX time_off_staff_range_idx ON time_off (staff_id, starts_at);

-- =====================================================================
-- Customers & bookings
-- =====================================================================
-- A customer belongs to one business (same person at two salons = two rows)
CREATE TABLE customers (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id  uuid         NOT NULL REFERENCES businesses (id) ON DELETE CASCADE,
    user_id      uuid         REFERENCES users (id) ON DELETE SET NULL,
    name         varchar(120) NOT NULL,
    email        varchar(255) NOT NULL,
    phone        varchar(30),
    notes        text,                                 -- private staff notes
    created_at   timestamptz  NOT NULL DEFAULT now(),
    updated_at   timestamptz  NOT NULL DEFAULT now(),
    UNIQUE (business_id, id)
);
CREATE UNIQUE INDEX customers_business_email_uq ON customers (business_id, lower(email));

CREATE TABLE bookings (
    id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id        uuid        NOT NULL REFERENCES businesses (id) ON DELETE CASCADE,
    staff_id           uuid        NOT NULL,
    service_id         uuid        NOT NULL,
    customer_id        uuid        NOT NULL,
    starts_at          timestamptz NOT NULL,
    ends_at            timestamptz NOT NULL,          -- includes the service buffer
    status             varchar(12) NOT NULL DEFAULT 'PENDING'
                       CHECK (status IN ('PENDING', 'CONFIRMED', 'CANCELLED', 'COMPLETED', 'NO_SHOW')),
    source             varchar(15) NOT NULL DEFAULT 'PUBLIC_PAGE'
                       CHECK (source IN ('PUBLIC_PAGE', 'DASHBOARD', 'AI_ASSISTANT')),
    price_cents        integer     NOT NULL CHECK (price_cents >= 0),   -- snapshot at booking time
    deposit_cents      integer     NOT NULL DEFAULT 0 CHECK (deposit_cents >= 0),
    customer_note      text,
    hold_expires_at    timestamptz,                   -- unpaid PENDING bookings expire
    manage_token_hash  char(64)    UNIQUE,            -- hashed token for the customer's cancel/reschedule link
    cancelled_at       timestamptz,
    cancel_reason      text,
    version            bigint      NOT NULL DEFAULT 0,
    created_at         timestamptz NOT NULL DEFAULT now(),
    updated_at         timestamptz NOT NULL DEFAULT now(),
    CHECK (starts_at < ends_at),
    FOREIGN KEY (business_id, staff_id)    REFERENCES staff (business_id, id),
    FOREIGN KEY (business_id, service_id)  REFERENCES services (business_id, id),
    FOREIGN KEY (business_id, customer_id) REFERENCES customers (business_id, id)
);
CREATE INDEX bookings_business_starts_idx ON bookings (business_id, starts_at);
CREATE INDEX bookings_staff_starts_idx    ON bookings (staff_id, starts_at);
CREATE INDEX bookings_customer_idx        ON bookings (customer_id);
CREATE INDEX bookings_pending_hold_idx    ON bookings (hold_expires_at) WHERE status = 'PENDING';

-- =====================================================================
-- Payments (Stripe)
-- =====================================================================
CREATE TABLE payments (
    id                        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id               uuid        NOT NULL REFERENCES businesses (id) ON DELETE CASCADE,
    booking_id                uuid        NOT NULL REFERENCES bookings (id),
    stripe_payment_intent_id  text        NOT NULL UNIQUE,
    amount_cents              integer     NOT NULL CHECK (amount_cents >= 0),
    currency                  char(3)     NOT NULL,
    status                    varchar(20) NOT NULL DEFAULT 'REQUIRES_PAYMENT'
                              CHECK (status IN ('REQUIRES_PAYMENT', 'SUCCEEDED', 'FAILED', 'REFUNDED')),
    created_at                timestamptz NOT NULL DEFAULT now(),
    updated_at                timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX payments_booking_idx ON payments (booking_id);

-- Webhook idempotency: INSERT event id first; on conflict, the event was already processed
CREATE TABLE stripe_events (
    id            text PRIMARY KEY,                    -- evt_...
    type          text        NOT NULL,
    processed_at  timestamptz NOT NULL DEFAULT now()
);

-- =====================================================================
-- Notifications (scheduled emails)
-- =====================================================================
CREATE TABLE notifications (
    id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id          uuid        NOT NULL REFERENCES businesses (id) ON DELETE CASCADE,
    booking_id           uuid        NOT NULL REFERENCES bookings (id) ON DELETE CASCADE,
    type                 varchar(25) NOT NULL
                         CHECK (type IN ('BOOKING_CONFIRMATION', 'REMINDER_24H', 'BOOKING_CANCELLED')),
    status               varchar(10) NOT NULL DEFAULT 'SCHEDULED'
                         CHECK (status IN ('SCHEDULED', 'SENT', 'FAILED', 'SKIPPED')),
    scheduled_for        timestamptz NOT NULL,
    sent_at              timestamptz,
    attempts             integer     NOT NULL DEFAULT 0,
    provider_message_id  text,
    error                text,
    created_at           timestamptz NOT NULL DEFAULT now(),
    updated_at           timestamptz NOT NULL DEFAULT now(),
    UNIQUE (booking_id, type)                          -- never send the same email twice
);
CREATE INDEX notifications_due_idx ON notifications (scheduled_for) WHERE status = 'SCHEDULED';

-- =====================================================================
-- AI booking assistant
-- =====================================================================
CREATE TABLE ai_conversations (
    id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id           uuid        NOT NULL REFERENCES businesses (id) ON DELETE CASCADE,
    customer_id           uuid        REFERENCES customers (id) ON DELETE SET NULL,
    resulting_booking_id  uuid        REFERENCES bookings (id) ON DELETE SET NULL,  -- AI conversion metric
    created_at            timestamptz NOT NULL DEFAULT now(),
    updated_at            timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ai_conversations_business_idx ON ai_conversations (business_id, created_at);

CREATE TABLE ai_messages (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id  uuid        NOT NULL REFERENCES ai_conversations (id) ON DELETE CASCADE,
    role             varchar(10) NOT NULL CHECK (role IN ('USER', 'ASSISTANT', 'TOOL')),
    content          text        NOT NULL,
    tool_name        varchar(60),
    tool_payload     jsonb,
    created_at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ai_messages_conversation_idx ON ai_messages (conversation_id, created_at);
