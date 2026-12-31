courses_report_summary_query = """
SELECT COUNT(*)::integer AS total_active_courses,
       COUNT(*) FILTER (
           WHERE created_at >= $1::date AND created_at < $2::date
       )::integer AS new_courses_count
FROM public.courses;
"""

new_courses_report_query = """
SELECT id, course_name, created_at
FROM public.courses
WHERE created_at >= $1::date AND created_at < $2::date
ORDER BY created_at DESC, id DESC;
"""

posts_report_summary_query = """
SELECT COUNT(*)::integer AS posts_created_count,
       COUNT(*) FILTER (WHERE posts.post_type = 'text')::integer AS text_posts_count,
       COUNT(*) FILTER (WHERE posts.post_type = 'photo')::integer AS photo_posts_count,
       COALESCE(
           SUM(COALESCE(like_totals.like_count, 0)),
           0
       )::integer AS likes_count
FROM public.posts AS posts
LEFT JOIN (
    SELECT post_id, COUNT(*)::integer AS like_count
    FROM public.post_likes
    GROUP BY post_id
) AS like_totals ON like_totals.post_id = posts.id
WHERE posts.created_at >= $1::date AND posts.created_at < $2::date;
"""

latest_posts_report_query = """
SELECT posts.id,
       COALESCE(
           NULLIF(btrim(posts.title), ''),
           NULLIF(btrim(posts.content), ''),
           CASE WHEN posts.post_type = 'photo' THEN 'Photo post' ELSE 'Text post' END
       ) AS title,
       posts.post_type,
       CASE
           WHEN posts.subject_id IS NULL AND posts.batch IS NULL THEN 'Everyone'
           ELSE concat_ws(
               ' · ',
               subjects.name,
               CASE
                   WHEN posts.batch IS NULL THEN NULL
                   ELSE initcap(lower(posts.batch))
               END
           )
       END AS audience,
       posts.created_at,
       (
           SELECT COUNT(*)::integer
           FROM public.post_likes AS likes
           WHERE likes.post_id = posts.id
       ) AS like_count
FROM public.posts AS posts
LEFT JOIN public.subjects AS subjects ON subjects.id = posts.subject_id
WHERE posts.created_at >= $1::date AND posts.created_at < $2::date
ORDER BY posts.created_at DESC, posts.id DESC
LIMIT 5;
"""

admissions_report_summary_query = """
SELECT COUNT(*) FILTER (
           WHERE date_of_joining >= $1::date AND date_of_joining < $2::date
       )::integer AS new_admissions_count,
       COUNT(*) FILTER (
           WHERE date_of_joining >= $3::date AND date_of_joining < $4::date
       )::integer AS last_month_new_admissions_count,
       COUNT(*) FILTER (WHERE lower(status::text) = 'active')::integer
           AS total_active_students
FROM public.students;
"""

active_students_by_subject_query = """
SELECT subjects.name AS subject_name,
       COUNT(DISTINCT students.id)::integer AS student_count
FROM public.students AS students
JOIN public.student_subjects AS enrollments
  ON enrollments.student_id = students.id
JOIN public.subjects AS subjects ON subjects.id = enrollments.subject_id
WHERE lower(students.status::text) = 'active'
GROUP BY subjects.id, subjects.name
ORDER BY subjects.name;
"""

active_students_by_batch_query = """
SELECT lower(enrollments.batch::text) AS batch,
       COUNT(DISTINCT students.id)::integer AS student_count
FROM public.students AS students
JOIN public.student_subjects AS enrollments
  ON enrollments.student_id = students.id
WHERE lower(students.status::text) = 'active'
GROUP BY lower(enrollments.batch::text)
ORDER BY lower(enrollments.batch::text);
"""

new_students_report_query = """
SELECT id, name, date_of_joining
FROM public.students
WHERE date_of_joining >= $1::date AND date_of_joining < $2::date
ORDER BY date_of_joining DESC, id DESC;
"""

new_students_subjects_report_query = """
SELECT enrollments.student_id,
       subjects.name AS subject_name,
       lower(enrollments.batch::text) AS batch
FROM public.student_subjects AS enrollments
JOIN public.subjects AS subjects ON subjects.id = enrollments.subject_id
WHERE enrollments.student_id = ANY($1::bigint[])
ORDER BY enrollments.student_id, subjects.name, lower(enrollments.batch::text);
"""

fee_students_report_query = """
SELECT students.id AS student_id,
       students.scholar_no,
       students.name,
       students.contact,
       students.fee_type::text AS fee_type,
       students.fee_paid_till,
       students.date_of_joining,
       COALESCE(SUM(enrollments.fee), 0)::numeric AS cycle_fee,
       COALESCE(
           array_agg(DISTINCT subjects.name ORDER BY subjects.name),
           ARRAY[]::text[]
       ) AS subjects,
       EXISTS (
           SELECT 1
           FROM public.payment AS history
           WHERE history.student_id = students.id
             AND history.cycle_start IS NOT NULL
             AND lower(history.payment_category::text) IN ('fee', 'admission')
       ) AS has_cycle_history
FROM public.students AS students
JOIN public.student_subjects AS enrollments
  ON enrollments.student_id = students.id
JOIN public.subjects AS subjects ON subjects.id = enrollments.subject_id
WHERE lower(students.status::text) = 'active'
  AND students.date_of_joining IS NOT NULL
  AND students.date_of_joining < $1::date
GROUP BY students.id
HAVING COALESCE(SUM(enrollments.fee), 0) > 0
ORDER BY students.name, students.id;
"""

fee_student_cycles_report_query = """
SELECT payments.student_id,
       payments.cycle_start,
       payments.cycle_end,
       MAX(payments.cycle_fee)::numeric AS cycle_fee,
       COALESCE(
           SUM(payments.amount) FILTER (WHERE payments.paid_on < $2::timestamptz),
           0
       )::numeric AS amount_paid
FROM public.payment AS payments
WHERE payments.student_id = ANY($1::bigint[])
  AND payments.cycle_start IS NOT NULL
  AND payments.cycle_start < $3::date
  AND COALESCE(payments.isactive, true)
  AND lower(payments.status::text) = 'active'
  AND lower(payments.payment_category::text) IN ('fee', 'admission')
GROUP BY payments.student_id, payments.cycle_start, payments.cycle_end
ORDER BY payments.student_id, payments.cycle_start;
"""

fees_monthly_modes_query = """
SELECT lower(mode::text) AS mode,
       COALESCE(SUM(amount), 0)::numeric AS amount
FROM public.payment
WHERE paid_on >= $1::timestamptz
  AND paid_on < $2::timestamptz
  AND COALESCE(isactive, true)
  AND lower(status::text) = 'active'
  AND lower(payment_category::text) IN ('fee', 'admission')
GROUP BY lower(mode::text)
ORDER BY lower(mode::text);
"""

fees_year_to_date_revenue_query = """
SELECT COALESCE(SUM(amount), 0)::numeric
FROM public.payment
WHERE paid_on >= $1::timestamptz
  AND paid_on < $2::timestamptz
  AND COALESCE(isactive, true)
  AND lower(status::text) = 'active'
  AND lower(payment_category::text) IN ('fee', 'admission');
"""

fees_recent_payments_query = """
SELECT payments.id,
       payments.student_id,
       students.name AS student_name,
       payments.amount::numeric AS amount,
       payments.paid_on,
       lower(payments.mode::text) AS mode
FROM public.payment AS payments
JOIN public.students AS students ON students.id = payments.student_id
WHERE payments.paid_on >= $1::timestamptz
  AND payments.paid_on < $2::timestamptz
  AND COALESCE(payments.isactive, true)
  AND lower(payments.status::text) = 'active'
  AND lower(payments.payment_category::text) IN ('fee', 'admission')
ORDER BY payments.paid_on DESC, payments.id DESC
LIMIT 5;
"""
