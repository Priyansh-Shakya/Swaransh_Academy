create_post_query = """
WITH created AS (
    INSERT INTO public.posts (
        author_id, post_type, title, content, attachment, subject_id, batch
    )
    VALUES ($1, $2, $3, $4, $5, $6, $7)
    RETURNING *
)
SELECT created.*,
       COALESCE(users.user_name, 'Academy') AS author_name,
       0::integer AS like_count,
       false AS liked_by_me
FROM created
LEFT JOIN public.users ON users.user_id = created.author_id;
"""

get_posts_query = """
SELECT posts.*,
       COALESCE(users.user_name, 'Academy') AS author_name,
       COUNT(post_likes.post_id)::integer AS like_count,
       COALESCE(BOOL_OR(post_likes.student_id = $1), false) AS liked_by_me
FROM public.posts
LEFT JOIN public.users ON users.user_id = posts.author_id
LEFT JOIN public.post_likes ON post_likes.post_id = posts.id
WHERE $4 = 'admin'
   OR (posts.subject_id IS NULL AND posts.batch IS NULL)
   OR (
       $4 = 'student'
       AND EXISTS (
           SELECT 1
           FROM public.students AS student
           JOIN public.student_subjects AS enrollment
             ON enrollment.student_id = student.id
           WHERE student.user_id = $1
             AND (posts.subject_id IS NULL OR enrollment.subject_id = posts.subject_id)
             AND (
                 posts.batch IS NULL
                 OR lower(enrollment.batch::text) = lower(posts.batch)
             )
       )
   )
GROUP BY posts.id, users.user_name
ORDER BY posts.created_at DESC, posts.id DESC
LIMIT $2 OFFSET $3;
"""

subject_exists_query = """
SELECT EXISTS (
    SELECT 1 FROM public.subjects
    WHERE id = $1 AND is_active
);
"""

notification_recipients_query = """
SELECT user_id, user_name AS name, fcm_token
FROM public.users
WHERE role = 'admin'
  AND fcm_token IS NOT NULL
  AND btrim(fcm_token) <> ''
UNION
SELECT users.user_id, users.user_name AS name, users.fcm_token
FROM public.users
WHERE users.role = 'student'
  AND users.fcm_token IS NOT NULL
  AND btrim(users.fcm_token) <> ''
  AND (
      ($1::BIGINT IS NULL AND $2::TEXT IS NULL)
      OR EXISTS (
          SELECT 1
          FROM public.students AS student
          JOIN public.student_subjects AS enrollment
            ON enrollment.student_id = student.id
          WHERE student.user_id = users.user_id
            AND ($1::BIGINT IS NULL OR enrollment.subject_id = $1)
            AND (
                $2::TEXT IS NULL
                OR lower(enrollment.batch::text) = lower($2)
            )
      )
  );
"""

post_exists_query = """
SELECT EXISTS (SELECT 1 FROM public.posts WHERE id = $1);
"""

post_visible_to_student_query = """
SELECT EXISTS (
    SELECT 1
    FROM public.posts AS post
    WHERE post.id = $1
      AND (
          (post.subject_id IS NULL AND post.batch IS NULL)
          OR EXISTS (
              SELECT 1
              FROM public.students AS student
              JOIN public.student_subjects AS enrollment
                ON enrollment.student_id = student.id
              WHERE student.user_id = $2
                AND (
                    post.subject_id IS NULL
                    OR enrollment.subject_id = post.subject_id
                )
                AND (
                    post.batch IS NULL
                    OR lower(enrollment.batch::text) = lower(post.batch)
                )
          )
      )
);
"""

insert_like_query = """
INSERT INTO public.post_likes (post_id, student_id)
VALUES ($1, $2)
ON CONFLICT (post_id, student_id) DO NOTHING;
"""

delete_like_query = """
DELETE FROM public.post_likes
WHERE post_id = $1 AND student_id = $2;
"""

get_like_summary_query = """
SELECT COUNT(*)::integer AS like_count,
       EXISTS (
           SELECT 1
           FROM public.post_likes
           WHERE post_id = $1 AND student_id = $2
       ) AS liked_by_me
FROM public.post_likes
WHERE post_id = $1;
"""
