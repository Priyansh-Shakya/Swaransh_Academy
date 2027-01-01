-- ============================================================================
-- SWARANSH ACADEMY - SEED DATA
-- Sample data up to 10 rows per table (excluding 'subjects' table)
-- ============================================================================

-- Ensure enum values match expected case
DO $$
DECLARE
    r RECORD;
    new_value TEXT;
BEGIN
    FOR r IN
        SELECT
            n.nspname AS schema_name,
            t.typname AS enum_name,
            e.enumlabel AS old_value
        FROM pg_type t
        JOIN pg_enum e ON t.oid = e.enumtypid
        JOIN pg_namespace n ON n.oid = t.typnamespace
        WHERE n.nspname = 'public'
    LOOP
        new_value := lower(r.old_value);

        IF new_value <> r.old_value THEN
            EXECUTE format(
                'ALTER TYPE %I.%I RENAME VALUE %L TO %L',
                r.schema_name,
                r.enum_name,
                r.old_value,
                new_value
            );
        END IF;
    END LOOP;
END $$;

