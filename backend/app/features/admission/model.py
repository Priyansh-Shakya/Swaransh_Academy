from datetime import date, time
from uuid import UUID

from pydantic import BaseModel, EmailStr, Field

from ...core import enums
from ...core.enums import AdmissionStatus, StudentGender
from ...features.student.model import StudentSubjectRead, StudentSubjectWrite


class AdmissionFormCreate(BaseModel):
    name: str
    dob: date
    gender: StudentGender
    father_name: str
    education_qualification: enums.EducationQualification
    contact: str
    email: EmailStr = Field(
        ...,
        description="Required at submission time and used as the future student login key.",
    )
    address: str
    religion: str | None = None
    caste: str | None = None
    admission_type: enums.AdmissionType
    learning_mode: enums.LearningMode
    department: enums.Department
    subjects: list[StudentSubjectWrite] = Field(default_factory=list)
    courses: list[str] | None = None
    fee_type: enums.FeeType
    image_url: str | None = None
    subject: str | None = None
    batch: enums.Batch | None = None
    start_time: time | None = None
    end_time: time | None = None
    fees: float | None = None


class AdmissionForm(AdmissionFormCreate):
    id: int | None = None
    user_id: UUID | None = Field(None, description="Null if submitted anonymously.")
    status: AdmissionStatus | None = None
    subjects: list[StudentSubjectRead] = Field(default_factory=list)

    # Compatibility fields for older installed clients.
    subject: str | None = None
    batch: enums.Batch | None = None
    start_time: time | None = None
    end_time: time | None = None
    fees: float | None = None
