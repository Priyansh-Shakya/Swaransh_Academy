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

-- Confirm the initial setting from the billing-start-date migration.
SELECT key, value
FROM public.config
WHERE key = 'billing_start_date';

-- Billing cutoff QA fixture.
-- Monthly cycle schedule: joining 2026-12-15; cycle starts are Dec 15, Jan 15, Feb 15...
-- Safe to rerun: inserts are keyed by this fixture's unique scholar number/subject name.
DO $$
DECLARE
    qa_subject_id BIGINT;
    qa_student_id BIGINT;
BEGIN
    INSERT INTO public.subjects (name, is_active)
    VALUES ('QA Billing Cutoff 2027', TRUE)
    ON CONFLICT (name) DO NOTHING;

    SELECT id INTO qa_subject_id
    FROM public.subjects
    WHERE name = 'QA Billing Cutoff 2027';
    IF qa_subject_id IS NULL THEN
        RAISE EXCEPTION 'Could not find the billing cutoff QA subject';
    END IF;

    INSERT INTO public.students (
        name,
        admission_type,
        learning_mode,
        department,
        batch,
        education_qualification,
        admission_status,
        status,
        start_time,
        end_time,
        subject,
        dob,
        father_name,
        gender,
        address,
        scholar_no,
        date_of_joining,
        contact,
        email,
        fees,
        fee_type,
        fee_paid_till
    )
    VALUES (
        'QA Billing Cutoff Student',
        'regular',
        'offline',
        'music',
        'morning',
        'high_school',
        'approved',
        'active',
        '09:00',
        '10:00',
        'QA Billing Cutoff 2027',
        '2005-04-04',
        'QA Parent',
        'female',
        'QA fixture; safe to remove after testing',
        'QA-BILLING-CUTOFF-2027',
        '2026-12-15',
        '9000000000',
        'qa.billing.cutoff.2027@example.invalid',
        1200,
        'monthly',
        NULL
    )
    ON CONFLICT (scholar_no) DO NOTHING;

    SELECT id INTO qa_student_id
    FROM public.students
    WHERE scholar_no = 'QA-BILLING-CUTOFF-2027'
      AND name = 'QA Billing Cutoff Student'
      AND email = 'qa.billing.cutoff.2027@example.invalid';
    IF qa_student_id IS NULL THEN
        RAISE EXCEPTION
            'Scholar number QA-BILLING-CUTOFF-2027 belongs to a different student';
    END IF;

    INSERT INTO public.student_subjects (
        student_id,
        subject_id,
        batch,
        start_time,
        end_time,
        fee
    )
    VALUES (
        qa_student_id,
        qa_subject_id,
        'morning',
        '09:00',
        '10:00',
        1200
    )
    ON CONFLICT (student_id, subject_id) DO NOTHING;
END $$;

-- Verify the fixture and its report fee before testing in the admin UI.
SELECT
    students.id,
    students.scholar_no,
    students.name,
    students.date_of_joining,
    students.fee_type::text AS fee_type,
    enrollments.fee AS subject_fee,
    students.fee_paid_till
FROM public.students AS students
JOIN public.student_subjects AS enrollments
    ON enrollments.student_id = students.id
JOIN public.subjects
    ON subjects.id = enrollments.subject_id
WHERE students.scholar_no = 'QA-BILLING-CUTOFF-2027'
  AND subjects.name = 'QA Billing Cutoff 2027';

