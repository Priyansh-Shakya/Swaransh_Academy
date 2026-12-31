"""Repository for Student data access"""

create_student_query = """
INSERT INTO students (
    user_id, name, admission_type, learning_mode, department, batch,
    education_qualification, admission_status, status, start_time, end_time,
    subject, courses, dob, father_name, gender, address, religion, caste,
    date_of_joining, contact, email, fees, fee_type, image_url
)
VALUES (
    $1, $2, $3, $4, $5, $6, $7, $8, $9, $10,
    $11, $12, $13, $14, $15, $16, $17, $18,
    $19, $20, $21, $22, $23, $24, $25
)
RETURNING *;
"""

get_student_by_id_query = "SELECT * FROM students WHERE id = $1;"
get_all_students_query = "SELECT * FROM students;"

update_student_query = """
UPDATE students SET
    user_id = COALESCE($1, user_id),
    name = COALESCE($2, name),
    admission_type = COALESCE($3, admission_type),
    learning_mode = COALESCE($4, learning_mode),
    department = COALESCE($5, department),
    batch = COALESCE($6, batch),
    education_qualification = COALESCE($7, education_qualification),
    admission_status = COALESCE($8, admission_status),
    status = COALESCE($9, status),
    start_time = COALESCE($10, start_time),
    end_time = COALESCE($11, end_time),
    subject = COALESCE($12, subject),
    courses = COALESCE($13, courses),
    dob = COALESCE($14, dob),
    father_name = COALESCE($15, father_name),
    gender = COALESCE($16, gender),
    address = COALESCE($17, address),
    religion = COALESCE($18, religion),
    caste = COALESCE($19, caste),
    contact = COALESCE($20, contact),
    email = COALESCE($21, email),
    fees = COALESCE($22, fees),
    fee_type = COALESCE($23, fee_type),
    fee_paid_till = COALESCE($24, fee_paid_till),
    image_url = COALESCE($25, image_url),
    updated_at = now()
WHERE id = $26
RETURNING *;
"""

delete_student_query = "DELETE FROM students WHERE id = $1;"

get_students_filtered_query = """
SELECT s.*
FROM students AS s
WHERE
    ($1::department IS NULL OR s.department = $1) AND
    ($2::admission_type IS NULL OR s.admission_type = $2) AND
    ($3::learning_mode IS NULL OR s.learning_mode = $3) AND
    ($4::fee_type IS NULL OR s.fee_type = $4) AND
    ($5::batch IS NULL OR EXISTS (
        SELECT 1 FROM student_subjects ss
        WHERE ss.student_id = s.id AND ss.batch = $5
    )) AND
    ($6::float IS NULL OR (
        SELECT COALESCE(SUM(ss.fee), 0) FROM student_subjects ss
        WHERE ss.student_id = s.id
    ) >= $6) AND
    ($7::float IS NULL OR (
        SELECT COALESCE(SUM(ss.fee), 0) FROM student_subjects ss
        WHERE ss.student_id = s.id
    ) <= $7) AND
    ($8::date IS NULL OR s.date_of_joining >= $8) AND
    ($9::date IS NULL OR s.date_of_joining <= $9) AND
    ($10::text IS NULL OR s.name ILIKE '%' || $10 || '%' OR s.email ILIKE '%' || $10 || '%')
ORDER BY s.created_at DESC;
"""

get_subjects_query = """
SELECT id, name, is_active
FROM subjects
WHERE is_active
ORDER BY name;
"""

get_student_subjects_query = """
SELECT ss.subject_id, subjects.name AS subject_name, ss.batch::text AS batch,
       ss.start_time, ss.end_time, ss.fee
FROM student_subjects AS ss
JOIN subjects ON subjects.id = ss.subject_id
WHERE ss.student_id = $1
ORDER BY subjects.name;
"""

get_subjects_for_students_query = """
SELECT ss.student_id, ss.subject_id, subjects.name AS subject_name,
       ss.batch::text AS batch, ss.start_time, ss.end_time, ss.fee
FROM student_subjects AS ss
JOIN subjects ON subjects.id = ss.subject_id
WHERE ss.student_id = ANY($1::bigint[])
ORDER BY ss.student_id, subjects.name;
"""

get_subject_ids_query = """
SELECT id, name
FROM subjects
WHERE id = ANY($1::bigint[]);
"""

insert_student_subject_query = """
INSERT INTO student_subjects (student_id, subject_id, batch, start_time, end_time, fee)
VALUES ($1, $2, $3::batch, $4, $5, $6);
"""
