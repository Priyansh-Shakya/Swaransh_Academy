from uuid import UUID
from decimal import Decimal

from app.core.enums import StudentStatus, UserRole
from app.core.fcm_service import send_multiple_notifications, send_notification
from app.core.helper import convert_enums_to_values
from app.features.admission import model, queries
from app.features.admission.helper import _migrate_admission_photo_to_student_bucket
from app.features.student import service as student_service
from fastapi import HTTPException

FIELDS = (
    "name",
    "dob",
    "gender",
    "father_name",
    "education_qualification",
    "contact",
    "email",
    "address",
    "religion",
    "caste",
    "admission_type",
    "learning_mode",
    "department",
    "batch",
    "start_time",
    "end_time",
    "subject",
    "courses",
    "fees",
    "fee_type",
    
)


async def create_admission_form(form: model.AdmissionFormCreate, user, db):
    """Create a new admission form"""
    raw_user_id = user['id']
    user_uuid = UUID(str(raw_user_id)) if isinstance(raw_user_id, str) else raw_user_id
    email = form.email or user.get('email') or ''
    name = form.name or ''

    data = form.model_dump(mode='python')
    data = convert_enums_to_values(data)
    subjects = [
        {
            **enrollment,
            "batch": enrollment["batch"].value
            if hasattr(enrollment["batch"], "value")
            else enrollment["batch"],
        }
        for enrollment in data.pop("subjects")
    ]
    if not subjects:
        legacy_fields = ("subject", "batch", "start_time", "end_time", "fees")
        if any(data.get(field) is None for field in legacy_fields):
            raise HTTPException(
                422,
                "At least one subject enrollment is required with its schedule and fee.",
            )
        legacy_subject = await db.fetchrow(
            "SELECT id FROM subjects WHERE name = btrim($1)", data["subject"]
        )
        if not legacy_subject:
            raise HTTPException(422, f"Unknown subject: {data['subject']}")
        legacy_batch = data["batch"]
        subjects = [{
            "subject_id": legacy_subject["id"],
            "batch": legacy_batch.value
            if hasattr(legacy_batch, "value")
            else legacy_batch,
            "start_time": data["start_time"],
            "end_time": data["end_time"],
            "fee": data["fees"],
        }]
    subject_names = await student_service.validate_subjects(subjects, db)
    subjects = [
        {**enrollment, "subject_name": subject_names[enrollment["subject_id"]]}
        for enrollment in subjects
    ]
    first = subjects[0]
    total_fee = sum((Decimal(str(item["fee"])) for item in subjects), Decimal(0))
    data.update(
        batch=first["batch"],
        start_time=first["start_time"],
        end_time=first["end_time"],
        subject=first["subject_name"],
        fees=total_fee,
    )
    values = [data[field] for field in FIELDS] + [user_uuid, data["image_url"]]

    async with db.transaction():
        user_exists = await db.fetchrow(
            "SELECT user_id FROM users WHERE user_id = $1", user_uuid
        )
        if not user_exists and email:
            email_user = await db.fetchrow(
                "SELECT user_id FROM users WHERE email = $1", email
            )
            if email_user:
                await db.execute(
                    "UPDATE users SET user_id = $1 WHERE email = $2", user_uuid, email
                )
                user_exists = await db.fetchrow(
                    "SELECT user_id FROM users WHERE user_id = $1", user_uuid
                )
        if not user_exists:
            await db.execute(
                """
                INSERT INTO users (user_id, user_name, email, role)
                VALUES ($1, $2, $3, 'guest')
                ON CONFLICT (user_id) DO NOTHING
                """,
                user_uuid, name, email,
            )

        row = await db.fetchrow(queries.create_addmision, *values)
        for enrollment in subjects:
            await db.execute(
                queries.insert_admission_subject_query,
                row["id"],
                enrollment["subject_id"],
                enrollment["batch"],
                enrollment["start_time"],
                enrollment["end_time"],
                Decimal(str(enrollment["fee"])),
            )

    # Send notification to admin safely
    try:
        admins = await db.fetch(
            "SELECT fcm_token FROM users WHERE role = 'admin' AND fcm_token IS NOT NULL"
        )
        tokens = [r["fcm_token"] for r in admins if r["fcm_token"]]
        if tokens:
            print("Sending Admission Application Notification TO admins.")
            send_multiple_notifications(
                tokens,
                "Admission Enquiry",
                "A new admission enquiry has occurred.",
                data={"route": "/admission"},
            )
    except Exception as e:
        print(f"[FCM NON-BLOCKING ERROR] Admin notification skipped: {e}")

    return await _admission_response(row, db)


async def _admission_response(row, db) -> dict:
    result = dict(row)
    if "id" in result and result["id"] is not None:
        result["subjects"] = [
            dict(enrollment)
            for enrollment in await db.fetch(
                queries.get_admission_subjects_query, result["id"]
            )
        ]
    return result


async def approve_form(admission_id: int, db, supabase):
    """Approve an admission form and create student record"""
    admission_row = await db.fetchrow("SELECT * FROM admissions WHERE id = $1", admission_id)
    if not admission_row:
        raise HTTPException(status_code=404, detail=f"Admission {admission_id} not found")

    admission = dict(admission_row)

    enrollments = await db.fetch(queries.get_admission_subjects_query, admission_id)
    if not enrollments:
        raise HTTPException(422, "Admission form has no subject enrollments.")

    # Move photo from public admission bucket into private student bucket
    # before building student_data, since we need the new path for the insert.
    new_image_path = await _migrate_admission_photo_to_student_bucket(
        admission.get("image_url"),  # path in admission-photos, if any
        student_token=str(admission_id),  # or a generated token — see note below
        storage_client=supabase,
    )

    print("NEW IMAGE PATH OBTAINED:\n", new_image_path)

    student_data = {
        'user_id': admission.get('user_id'),
        'name': admission['name'],
        'admission_type': admission['admission_type'],
        'learning_mode': admission['learning_mode'],
        'department': admission['department'],
        'education_qualification': admission['education_qualification'],
        'status': StudentStatus.pending_payment.value,
        'subjects': [
            {
                "subject_id": enrollment["subject_id"],
                "batch": enrollment["batch"],
                "start_time": enrollment["start_time"],
                "end_time": enrollment["end_time"],
                "fee": enrollment["fee"],
            }
            for enrollment in enrollments
        ],
        'courses': admission.get('courses'),
        'dob': admission['dob'],
        'father_name': admission['father_name'],
        'gender': admission['gender'],
        'address': admission['address'],
        'religion': admission.get('religion'),
        'caste': admission.get('caste'),
        'contact': admission.get('contact'),
        'email': admission['email'],
        'fee_type': admission['fee_type'],
        'image_url': new_image_path,  # <-- was missing entirely before
    }
    
    async with db.transaction():
        student = await student_service.create_student(student_data, db)
        await db.fetchrow(queries.approved_admission_form, admission_id)

    # Promote the user from guest → student only after
    # the student record has been created successfully.
    await db.execute(
        """
        UPDATE users
        SET role = $1
        WHERE user_id = $2
        AND role = 'guest'
        """,
        UserRole.student.value,
        admission["user_id"],
    )

    # Send approve notification safely
    try:
        row = await db.fetchrow("""
            SELECT u.fcm_token
            FROM admissions a
            JOIN users u ON a.user_id = u.user_id
            WHERE a.id = $1
        """, admission_id)
        
        if row and row["fcm_token"]:
            print("Sending approved notification ...")
            send_notification(
                row["fcm_token"],
                "Admission Approved",
                "Your admission has been approved!",
                data={"route": "/admission"},
            )
    except Exception as e:
        print(f"[FCM NON-BLOCKING ERROR] Approval notification skipped: {e}")

    return student


async def decline_form(admission_id: int, db):
    """Decline an admission form"""
    row = await db.fetchrow(queries.declined_admission_form, admission_id)
    if not row:
        raise HTTPException(status_code=404, detail=f"Admission {admission_id} not found")
    
    result = dict(row)

    # Send decline notification safely
    try:
        user_row = await db.fetchrow("""
            SELECT u.fcm_token
            FROM admissions a
            JOIN users u ON a.user_id = u.user_id
            WHERE a.id = $1
        """, admission_id)

        if user_row and user_row["fcm_token"]:
            print("Sending declined notification ...")
            send_notification(
                user_row["fcm_token"],
                "Admission Declined",
                "Your admission has been declined!",
                data={"route": "/admission"},
            )
    except Exception as e:
        print(f"[FCM NON-BLOCKING ERROR] Decline notification skipped: {e}")

    return result



async def get_form_me(user, db):
    """Get admission forms for current user"""
    user_uuid = UUID(str(user['id'])) if isinstance(user['id'], str) else user['id']
    rows = await db.fetch(queries.get_admission_me, user_uuid)
   
    return [await _admission_response(row, db) for row in rows]


async def get_all_admissions(db, status: str | None = None):
    """Get list of all admission forms (admin only)"""
    if status:
        query = "SELECT * FROM admissions WHERE status = $1"
        rows = await db.fetch(query, status)
    else:
        rows = await db.fetch(queries.get_admission_form_list)
    return [await _admission_response(row, db) for row in rows]