-- Prevent double-booking at the database level.
-- Two active bookings for the same staff member can never overlap, even when two customers
-- click "Book" at the same millisecond. '[)' lets 10:00-11:00 and 11:00-12:00 coexist.
CREATE EXTENSION IF NOT EXISTS btree_gist;

ALTER TABLE bookings
    ADD CONSTRAINT bookings_no_overlap
    EXCLUDE USING gist (
        staff_id WITH =,
        tstzrange(starts_at, ends_at, '[)') WITH &&
    )
    WHERE (status IN ('PENDING', 'CONFIRMED'));

-- In Java: catch DataIntegrityViolationException whose root SQLState is 23P01
-- (exclusion_violation) and return 409 ProblemDetail "This slot was just taken".
