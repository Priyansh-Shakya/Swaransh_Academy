SELECT
    t.typname AS enum_name,
    e.enumlabel AS enum_value
FROM pg_type t
JOIN pg_enum e ON t.oid = e.enumtypid
WHERE t.typname IN (
    'admission_status',
    'student_gender',
    'education_qualification',
    'admission_type',
    'learning_mode',
    'department',
    'batch',
    'fee_type'
)
ORDER BY t.typname, e.enumsortorder;