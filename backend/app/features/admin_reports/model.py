from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel


class CourseReportItem(BaseModel):
    id: int
    course_name: str
    created_at: datetime


class CoursesReport(BaseModel):
    month: str
    total_active_courses: int
    new_courses_count: int
    new_courses: list[CourseReportItem]


class PostTypeCount(BaseModel):
    post_type: str
    count: int


class PostReportItem(BaseModel):
    id: UUID
    title: str
    post_type: str
    audience: str
    created_at: datetime
    like_count: int


class PostsReport(BaseModel):
    month: str
    posts_created_count: int
    likes_count: int
    posts_by_type: list[PostTypeCount]
    latest_posts: list[PostReportItem]


class SubjectStudentCount(BaseModel):
    subject_name: str
    student_count: int


class BatchStudentCount(BaseModel):
    batch: str
    student_count: int


class StudentSubjectReportItem(BaseModel):
    subject_name: str
    batch: str


class NewStudentReportItem(BaseModel):
    id: int
    name: str
    date_of_joining: date
    subjects: list[StudentSubjectReportItem]


class AdmissionsReport(BaseModel):
    month: str
    new_admissions_count: int
    last_month_new_admissions_count: int
    total_active_students: int
    students_by_subject: list[SubjectStudentCount]
    students_by_batch: list[BatchStudentCount]
    new_students: list[NewStudentReportItem]


class FeesOverview(BaseModel):
    month: str
    unpaid_students_count: int


class FeePaymentModeSummary(BaseModel):
    mode: str
    amount: float


class RecentFeePayment(BaseModel):
    id: int
    student_id: int
    student_name: str
    amount: float
    paid_on: datetime
    mode: str


class FeeMonthDue(BaseModel):
    month: str
    amount: float


class FeeStudentReportItem(BaseModel):
    student_id: int
    scholar_no: str | None
    name: str
    subjects: list[str]
    contact: str | None
    monthly_fee: float
    monthly_fee_note: str | None
    amount_due: float
    this_month_due: float
    arrears: float
    arrears_by_month: list[FeeMonthDue]
    paid_till: date | None
    status: Literal['paid', 'unpaid']
    overdue_cycles: int


class FeesReport(BaseModel):
    month: str
    amount_collected: float
    amount_pending: float
    paid_students_count: int
    unpaid_students_count: int
    year_to_date_revenue: float
    payment_modes: list[FeePaymentModeSummary]
    recent_payments: list[RecentFeePayment]
    overdue_students: list[FeeStudentReportItem]
    students: list[FeeStudentReportItem]
