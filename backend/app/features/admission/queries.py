
create_addmision = """
INSERT INTO admissions (
    name,
    dob,
    gender,
    father_name,
    education_qualification,
    contact,
    email,
    address,
    religion,
    caste,
    admission_type,
    learning_mode,
    department,
    batch,
    start_time,
    end_time,
    subject,
    courses,
    fees,
    fee_type,
    user_id,
    image_url
)
VALUES (
    $1,$2,$3,$4,$5,$6,$7,$8,$9,$10,
    $11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21,$22
)
RETURNING *;
"""

# USED BY /admissionForm/me  , 
get_admission_me = """
SELECT * FROM admissions WHERE user_id = $1;
"""

# Update status to approved
approved_admission_form = """
UPDATE admissions SET status = 'approved' WHERE id = $1 RETURNING *;
"""

# update status to declined
declined_admission_form = """
UPDATE admissions SET status = 'declined' WHERE id = $1 RETURNING *;
"""

# get list of all admission forms  (ADMIN)
get_admission_form_list = """
SELECT * FROM admissions;
"""

get_admission_subjects_query = """
SELECT admission_subjects.subject_id, subjects.name AS subject_name,
       admission_subjects.batch::text AS batch, admission_subjects.start_time,
       admission_subjects.end_time, admission_subjects.fee
FROM admission_subjects
JOIN subjects ON subjects.id = admission_subjects.subject_id
WHERE admission_subjects.admission_id = $1
ORDER BY subjects.name;
"""

insert_admission_subject_query = """
INSERT INTO admission_subjects (admission_id, subject_id, batch, start_time, end_time, fee)
VALUES ($1, $2, $3::batch, $4, $5, $6);
"""