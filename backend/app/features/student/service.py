"""Service for Student operations"""

from datetime import date
from decimal import Decimal

from app.core import enums
from app.core.helper import convert_enums_to_values
from app.features.student import model, repository
from fastapi import HTTPException


async def validate_subjects(subjects: list[dict], db) -> dict[int, str]:
    ids = [subject["subject_id"] for subject in subjects]
    if len(ids) != len(set(ids)):
        raise HTTPException(422, "A subject can only be selected once per student.")
    rows = await db.fetch(repository.get_subject_ids_query, ids)
    names = {row["id"]: row["name"] for row in rows}
    if len(names) != len(ids):
        raise HTTPException(422, "One or more selected subjects do not exist.")
    return names


async def _legacy_subject_enrollment(data: dict, db) -> list[dict]:
    required = ("subject", "batch", "start_time", "end_time", "fees")
    if any(data.get(field) is None for field in required):
        raise HTTPException(
            422,
            "At least one subject enrollment is required with its schedule and fee.",
        )
    row = await db.fetchrow(
        "SELECT id FROM subjects WHERE name = btrim($1)",
        data["subject"],
    )
    if not row:
        raise HTTPException(422, f"Unknown subject: {data['subject']}")
    batch = data["batch"]
    return [{
        "subject_id": row["id"],
        "batch": batch.value if isinstance(batch, enums.Batch) else batch,
        "start_time": data["start_time"],
        "end_time": data["end_time"],
        "fee": data["fees"],
    }]


def _legacy_enrollment_fields(subjects: list[dict]) -> tuple:
    first = subjects[0]
    total_fee = sum((Decimal(str(item["fee"])) for item in subjects), Decimal(0))
    return (
        first["batch"],
        first["start_time"],
        first["end_time"],
        first.get("subject_name"),
        float(total_fee),
    )


async def _replace_subjects(student_id: int, subjects: list[dict], db) -> None:
    await db.execute("DELETE FROM student_subjects WHERE student_id = $1", student_id)
    for enrollment in subjects:
        await db.execute(
            repository.insert_student_subject_query,
            student_id,
            enrollment["subject_id"],
            enrollment["batch"],
            enrollment["start_time"],
            enrollment["end_time"],
            Decimal(str(enrollment["fee"])),
        )


async def _read_student(row, db) -> model.StudentFullRead:
    student = dict(row)
    student["subjects"] = [
        dict(enrollment)
        for enrollment in await db.fetch(repository.get_student_subjects_query, student["id"])
    ]
    return model.StudentFullRead(**student)


async def _read_students(rows, db) -> list[model.StudentFullRead]:
    if not rows:
        return []
    students = [dict(row) for row in rows]
    student_ids = [student["id"] for student in students]
    enrollments = await db.fetch(repository.get_subjects_for_students_query, student_ids)
    by_student: dict[int, list[dict]] = {student_id: [] for student_id in student_ids}
    for enrollment in enrollments:
        by_student[enrollment["student_id"]].append(dict(enrollment))
    return [
        model.StudentFullRead(**{**student, "subjects": by_student[student["id"]]})
        for student in students
    ]


async def get_subjects(db) -> list[model.SubjectRead]:
    rows = await db.fetch(repository.get_subjects_query)
    return [model.SubjectRead(**dict(row)) for row in rows]


async def read_student_row(row, db) -> model.StudentFullRead:
    """Build the public student response from a base row and its enrollments."""
    return await _read_student(row, db)


async def create_student(student_data: dict, db) -> model.StudentFullRead:
    """Create a student and all of their subject enrollments atomically."""
    data = convert_enums_to_values(student_data)
    subjects = [
        {
            **enrollment,
            "batch": enrollment["batch"].value
            if isinstance(enrollment["batch"], enums.Batch)
            else enrollment["batch"],
        }
        for enrollment in data.get("subjects", [])
    ]
    if not subjects:
        subjects = await _legacy_subject_enrollment(data, db)
    names = await validate_subjects(subjects, db)
    subjects = [
        {**enrollment, "subject_name": names[enrollment["subject_id"]]}
        for enrollment in subjects
    ]
    batch, start_time, end_time, legacy_subject, total_fee = _legacy_enrollment_fields(subjects)
    values = [
        data.get("user_id"),
        data.get("name"),
        data.get("admission_type"),
        data.get("learning_mode"),
        data.get("department"),
        batch,
        data.get("education_qualification"),
        data.get("admission_status", "approved"),
        data.get("status") or "active",
        start_time,
        end_time,
        legacy_subject,
        data.get("courses"),
        data.get("dob"),
        data.get("father_name"),
        data.get("gender"),
        data.get("address"),
        data.get("religion"),
        data.get("caste"),
        data.get("date_of_joining") or date.today(),
        data.get("contact"),
        data.get("email"),
        total_fee,
        data.get("fee_type"),
        data.get("image_url"),
    ]

    async with db.transaction():
        row = await db.fetchrow(repository.create_student_query, *values)
        await _replace_subjects(row["id"], subjects, db)

        if data.get("email"):
            user = await db.fetchrow(
                "SELECT user_id FROM users WHERE email = $1",
                data["email"],
            )
            if user:
                await db.execute(
                    "UPDATE students SET user_id = $1 WHERE id = $2",
                    user["user_id"],
                    row["id"],
                )
                await db.execute(
                    "UPDATE users SET role = 'student' WHERE user_id = $1",
                    user["user_id"],
                )
                row = await db.fetchrow(repository.get_student_by_id_query, row["id"])

        return await _read_student(row, db)


async def get_student(student_id: int, db) -> model.StudentFullRead:
    row = await db.fetchrow(repository.get_student_by_id_query, student_id)
    if not row:
        raise ValueError(f"Student {student_id} not found")
    return await _read_student(row, db)


async def update_student(
    student_id: int, student_update: model.StudentUpdate, db
) -> model.StudentFullRead:
    """Update student fields and replace subject enrollments in one transaction."""
    data = student_update.model_dump(exclude_unset=True, mode="python")
    data = convert_enums_to_values(data)
    subjects = data.pop("subjects", None)

    async with db.transaction():
        existing = await db.fetchrow(repository.get_student_by_id_query, student_id)
        if not existing:
            raise HTTPException(404, "Student not found")

        if subjects is None and any(
            field in data for field in ("subject", "batch", "start_time", "end_time", "fees")
        ):
            legacy_data = {
                "subject": data.get("subject", existing["subject"]),
                "batch": data.get("batch", existing["batch"]),
                "start_time": data.get("start_time", existing["start_time"]),
                "end_time": data.get("end_time", existing["end_time"]),
                "fees": data.get("fees", existing["fees"]),
            }
            subjects = await _legacy_subject_enrollment(legacy_data, db)

        if subjects is not None:
            if not subjects:
                raise HTTPException(422, "A student must have at least one subject.")
            subjects = [
                {
                    **enrollment,
                    "batch": enrollment["batch"].value
                    if isinstance(enrollment["batch"], enums.Batch)
                    else enrollment["batch"],
                }
                for enrollment in subjects
            ]
            names = await validate_subjects(subjects, db)
            subjects = [
                {**enrollment, "subject_name": names[enrollment["subject_id"]]}
                for enrollment in subjects
            ]
            batch, start_time, end_time, legacy_subject, total_fee = _legacy_enrollment_fields(subjects)
            data.update(
                batch=batch,
                start_time=start_time,
                end_time=end_time,
                subject=legacy_subject,
                fees=total_fee,
            )

        values = [
            data.get("user_id"),
            data.get("name"),
            data.get("admission_type"),
            data.get("learning_mode"),
            data.get("department"),
            data.get("batch"),
            data.get("education_qualification"),
            data.get("admission_status"),
            data.get("status"),
            data.get("start_time"),
            data.get("end_time"),
            data.get("subject"),
            data.get("courses"),
            data.get("dob"),
            data.get("father_name"),
            data.get("gender"),
            data.get("address"),
            data.get("religion"),
            data.get("caste"),
            data.get("contact"),
            data.get("email"),
            data.get("fees"),
            data.get("fee_type"),
            data.get("fee_paid_till"),
            data.get("image_url"),
            student_id,
        ]
        row = await db.fetchrow(repository.update_student_query, *values)
        if subjects is not None:
            await _replace_subjects(student_id, subjects, db)

        if data.get("email"):
            user = await db.fetchrow(
                "SELECT user_id FROM users WHERE email = $1",
                data["email"],
            )
            if user:
                await db.execute(
                    "UPDATE students SET user_id = $1 WHERE id = $2",
                    user["user_id"],
                    student_id,
                )
                await db.execute(
                    "UPDATE users SET role = 'student' WHERE user_id = $1",
                    user["user_id"],
                )
                row = await db.fetchrow(repository.get_student_by_id_query, student_id)

        return await _read_student(row, db)


async def delete_student(student_id: int, db) -> None:
    await db.execute(repository.delete_student_query, student_id)


async def get_students_list(
    db,
    department: enums.Department | None = None,
    admission_type: enums.AdmissionType | None = None,
    learning_mode: enums.LearningMode | None = None,
    fee_type: enums.FeeType | None = None,
    batch: enums.Batch | None = None,
    fees_min: float | None = None,
    fees_max: float | None = None,
    joined_after: date | None = None,
    joined_before: date | None = None,
    search: str | None = None,
) -> list[model.StudentFullRead]:
    rows = await db.fetch(
        repository.get_students_filtered_query,
        department.value if department else None,
        admission_type.value if admission_type else None,
        learning_mode.value if learning_mode else None,
        fee_type.value if fee_type else None,
        batch.value if batch else None,
        fees_min,
        fees_max,
        joined_after,
        joined_before,
        search,
    )
    if not rows:
        raise HTTPException(status_code=404, detail="No students found.")
    return await _read_students(rows, db)
