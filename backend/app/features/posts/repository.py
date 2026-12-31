create_post_query = """
WITH created AS (
    INSERT INTO public.posts (author_id, post_type, title, content, attachment)
    VALUES ($1, $2, $3, $4, $5)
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
GROUP BY posts.id, users.user_name
ORDER BY posts.created_at DESC, posts.id DESC
LIMIT $2 OFFSET $3;
"""

post_exists_query = """
SELECT EXISTS (SELECT 1 FROM public.posts WHERE id = $1);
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
