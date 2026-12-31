CREATE TABLE public.posts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    author_id UUID NOT NULL REFERENCES auth.users(id),
    post_type TEXT NOT NULL CHECK (post_type IN ('text', 'photo')),
    title TEXT,
    content TEXT,
    attachment TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX posts_created_at_idx ON public.posts (created_at DESC, id DESC);
CREATE INDEX posts_author_id_idx ON public.posts (author_id);

CREATE TABLE public.post_likes (
    post_id UUID NOT NULL REFERENCES public.posts(id) ON DELETE CASCADE,
    student_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (post_id, student_id)
);

CREATE INDEX post_likes_student_id_idx ON public.post_likes (student_id);

ALTER TABLE public.posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.post_likes ENABLE ROW LEVEL SECURITY;

GRANT SELECT ON public.posts TO anon, authenticated;
GRANT INSERT ON public.posts TO authenticated;
GRANT INSERT, DELETE ON public.post_likes TO authenticated;

CREATE POLICY "Anyone can read posts"
ON public.posts
FOR SELECT
TO public
USING (true);

CREATE POLICY "Admins can create posts"
ON public.posts
FOR INSERT
TO authenticated
WITH CHECK (
    author_id = auth.uid()
    AND EXISTS (
        SELECT 1
        FROM public.users
        WHERE user_id = auth.uid()
          AND role = 'admin'
    )
);

CREATE POLICY "Students can like posts"
ON public.post_likes
FOR INSERT
TO authenticated
WITH CHECK (
    student_id = auth.uid()
    AND EXISTS (
        SELECT 1
        FROM public.users
        WHERE user_id = auth.uid()
          AND role = 'student'
    )
);

CREATE POLICY "Students can remove their own likes"
ON public.post_likes
FOR DELETE
TO authenticated
USING (
    student_id = auth.uid()
    AND EXISTS (
        SELECT 1
        FROM public.users
        WHERE user_id = auth.uid()
          AND role = 'student'
    )
);

INSERT INTO storage.buckets (id, name, public)
VALUES ('post-images', 'post-images', true)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY "Anyone can read post images"
ON storage.objects
FOR SELECT
TO public
USING (bucket_id = 'post-images');

CREATE POLICY "Admins can upload post images"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
    bucket_id = 'post-images'
    AND EXISTS (
        SELECT 1
        FROM public.users
        WHERE user_id = auth.uid()
          AND role = 'admin'
    )
);
