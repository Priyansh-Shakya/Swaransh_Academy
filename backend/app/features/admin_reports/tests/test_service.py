from datetime import date, datetime, timezone
from uuid import uuid4

import pytest

from app.features.admin_reports import repository, service


class ReportDb:
    def __init__(self):
        self.calls = []

    async def fetchrow(self, query, *args):
        self.calls.append((query, args))
        if query == repository.courses_report_summary_query:
            return {"total_active_courses": 12, "new_courses_count": 2}
        if query == repository.posts_report_summary_query:
            return {
                "posts_created_count": 3,
                "text_posts_count": 2,
                "photo_posts_count": 1,
                "likes_count": 9,
            }
        if query == repository.admissions_report_summary_query:
            return {
                "new_admissions_count": 4,
                "last_month_new_admissions_count": 2,
                "total_active_students": 18,
            }
        raise AssertionError(f"Unexpected fetchrow query: {query}")

    async def fetch(self, query, *args):
        self.calls.append((query, args))
        if query == repository.new_courses_report_query:
            return [
                {
                    "id": 5,
                    "course_name": "Violin",
                    "created_at": datetime(2026, 12, 12, tzinfo=timezone.utc),
                }
            ]
        if query == repository.latest_posts_report_query:
            return [
                {
                    "id": uuid4(),
                    "title": "December recital",
                    "post_type": "photo",
                    "audience": "Everyone",
                    "created_at": datetime(2026, 12, 15, tzinfo=timezone.utc),
                    "like_count": 9,
                }
            ]
        if query == repository.active_students_by_subject_query:
            return [{"subject_name": "Violin", "student_count": 8}]
        if query == repository.active_students_by_batch_query:
            return [{"batch": "morning", "student_count": 11}]
        if query == repository.new_students_report_query:
            return [
                {
                    "id": 45,
                    "name": "Student One",
                    "date_of_joining": date(2026, 12, 3),
                }
            ]
        if query == repository.new_students_subjects_report_query:
            return [
                {
                    "student_id": 45,
                    "subject_name": "Violin",
                    "batch": "morning",
                },
                {
                    "student_id": 45,
                    "subject_name": "Piano",
                    "batch": "evening",
                },
            ]
        raise AssertionError(f"Unexpected fetch query: {query}")


@pytest.mark.asyncio
async def test_courses_report_uses_selected_calendar_month():
    db = ReportDb()

    report = await service.get_courses_report("2026-12", db)

    assert report.month == "2026-12"
    assert report.total_active_courses == 12
    assert report.new_courses_count == 2
    assert report.new_courses[0].course_name == "Violin"
    assert db.calls[0][1] == (date(2026, 12, 1), date(2027, 1, 1))


@pytest.mark.asyncio
async def test_posts_report_includes_stored_types_likes_and_audience():
    db = ReportDb()

    report = await service.get_posts_report("2026-12", db)

    assert report.posts_created_count == 3
    assert report.likes_count == 9
    assert [(item.post_type, item.count) for item in report.posts_by_type] == [
        ("text", 2),
        ("photo", 1),
    ]
    assert report.latest_posts[0].audience == "Everyone"
    assert report.latest_posts[0].like_count == 9


@pytest.mark.asyncio
async def test_admissions_report_groups_active_students_and_loads_new_student_subjects():
    db = ReportDb()

    report = await service.get_admissions_report("2026-01", db)

    assert report.new_admissions_count == 4
    assert report.last_month_new_admissions_count == 2
    assert report.total_active_students == 18
    assert report.students_by_subject[0].student_count == 8
    assert report.students_by_batch[0].batch == "morning"
    assert len(report.new_students) == 1
    assert [subject.subject_name for subject in report.new_students[0].subjects] == [
        "Violin",
        "Piano",
    ]
    assert db.calls[0][1] == (
        date(2026, 1, 1),
        date(2026, 2, 1),
        date(2025, 12, 1),
        date(2026, 1, 1),
    )
    assert "COUNT(DISTINCT students.id)" in repository.active_students_by_subject_query
    assert "COUNT(DISTINCT students.id)" in repository.active_students_by_batch_query
    assert "lower(students.status::text) = 'active'" in (
        repository.active_students_by_subject_query
    )
    assert "lower(students.status::text) = 'active'" in (
        repository.active_students_by_batch_query
    )
