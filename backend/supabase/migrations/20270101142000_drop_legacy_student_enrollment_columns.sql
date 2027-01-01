ALTER TABLE public.students
    DROP COLUMN IF EXISTS subject,
    DROP COLUMN IF EXISTS batch,
    DROP COLUMN IF EXISTS start_time,
    DROP COLUMN IF EXISTS end_time,
    DROP COLUMN IF EXISTS fees;
