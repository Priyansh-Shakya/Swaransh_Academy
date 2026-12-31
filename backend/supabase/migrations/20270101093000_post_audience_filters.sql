ALTER TABLE public.posts
    ADD COLUMN subject_id BIGINT REFERENCES public.subjects(id),
    ADD COLUMN batch TEXT
        CHECK (batch IS NULL OR batch IN ('morning', 'evening'));

CREATE INDEX posts_audience_idx
    ON public.posts (subject_id, batch);
