import unittest
from datetime import date, time
from decimal import Decimal

from fastapi import HTTPException

from app.features.student.model import StudentUpdate
from app.features.student import service


class _Transaction:
    def __init__(self, db):
        self.db = db

    async def __aenter__(self):
        self.db.transaction_depth += 1

    async def __aexit__(self, exc_type, exc, traceback):
        self.db.transaction_depth -= 1


class _Database:
    def __init__(self):
        self.transaction_depth = 0
        self.inserted_enrollments = []
        self.subject_names = {1: "Piano", 2: "Violin"}
        self.student_insert_values = None
        self.student_update_query = None
        self.student_update_values = None
        self.student = {
            "id": 9,
            "name": "Student",
            "fee_type": "monthly",
        }

    def transaction(self):
        return _Transaction(self)

    async def fetch(self, query, *args):
        if "WHERE id = ANY" in query:
            return [
                {"id": subject_id, "name": self.subject_names[subject_id]}
                for subject_id in args[0]
                if subject_id in self.subject_names
            ]
        if "FROM student_subjects AS ss" in query:
            return [
                {
                    "subject_id": item["subject_id"],
                    "subject_name": self.subject_names[item["subject_id"]],
                    "batch": item["batch"],
                    "start_time": item["start_time"],
                    "end_time": item["end_time"],
                    "fee": item["fee"],
                }
                for item in self.inserted_enrollments
            ]
        raise AssertionError(f"Unexpected fetch query: {query}")

    async def fetchrow(self, query, *args):
        if query.startswith("SELECT id FROM subjects"):
            return {"id": 1}
        if query.lstrip().startswith("INSERT INTO students"):
            self.student_insert_values = args
            self.student["id"] = 9
            return dict(self.student)
        if query.lstrip().startswith("SELECT * FROM students"):
            return dict(self.student)
        if query.lstrip().startswith("UPDATE students SET"):
            self.student_update_query = query
            self.student_update_values = args
            return dict(self.student)
        raise AssertionError(f"Unexpected fetchrow query: {query}")

    async def execute(self, query, *args):
        normalized_query = query.lstrip()
        if normalized_query.startswith("DELETE FROM student_subjects"):
            self.inserted_enrollments.clear()
        elif normalized_query.startswith("INSERT INTO student_subjects"):
            self.inserted_enrollments.append(
                {
                    "subject_id": args[1],
                    "batch": args[2],
                    "start_time": args[3],
                    "end_time": args[4],
                    "fee": Decimal(str(args[5])),
                }
            )


class StudentServiceTests(unittest.IsolatedAsyncioTestCase):
    async def test_create_persists_multiple_enrollments_in_one_transaction(self):
        db = _Database()
        result = await service.create_student(
            {
                "name": "Student",
                "fee_type": "monthly",
                "subjects": [
                    {
                        "subject_id": 1,
                        "batch": "morning",
                        "start_time": time(9),
                        "end_time": time(10),
                        "fee": 1000,
                    },
                    {
                        "subject_id": 2,
                        "batch": "evening",
                        "start_time": time(16),
                        "end_time": time(17),
                        "fee": 500,
                    },
                ],
            },
            db,
        )

        self.assertEqual(db.transaction_depth, 0)
        self.assertEqual(
            [item.subject_name for item in result.subjects], ["Piano", "Violin"]
        )
        self.assertEqual(
            [item["fee"] for item in db.inserted_enrollments],
            [Decimal("1000"), Decimal("500")],
        )
        self.assertEqual(len(db.student_insert_values), 20)
        self.assertEqual(db.student_insert_values[18], "monthly")

    async def test_create_requires_normalized_subject_enrollments(self):
        db = _Database()
        with self.assertRaises(HTTPException) as error:
            await service.create_student({"name": "Student"}, db)
        self.assertEqual(error.exception.status_code, 422)

    async def test_update_replaces_enrollments_in_one_transaction(self):
        db = _Database()
        db.inserted_enrollments = [
            {
                "subject_id": 1,
                "batch": "morning",
                "start_time": time(9),
                "end_time": time(10),
                "fee": Decimal("1000"),
            }
        ]
        result = await service.update_student(
            9,
            StudentUpdate(
                dob=date(1990, 5, 6),
                date_of_joining=date(2026, 12, 31),
                subjects=[
                    {
                        "subject_id": 2,
                        "batch": "evening",
                        "start_time": time(16),
                        "end_time": time(17),
                        "fee": 500,
                    }
                ]
            ),
            db,
        )

        self.assertEqual(db.transaction_depth, 0)
        self.assertEqual(len(db.inserted_enrollments), 1)
        self.assertEqual(result.subjects[0].subject_name, "Violin")
        self.assertEqual(len(db.student_update_values), 22)
        self.assertEqual(db.student_update_values[9], date(1990, 5, 6))
        self.assertEqual(db.student_update_values[19], date(2026, 12, 31))
        for legacy_column in ("batch =", "start_time =", "end_time =", "subject =", "fees ="):
            self.assertNotIn(legacy_column, db.student_update_query)

    async def test_duplicate_subjects_are_rejected(self):
        db = _Database()
        with self.assertRaises(HTTPException) as error:
            await service.create_student(
                {
                    "subjects": [
                        {
                            "subject_id": 1,
                            "batch": "morning",
                            "start_time": time(9),
                            "end_time": time(10),
                            "fee": 1000,
                        },
                        {
                            "subject_id": 1,
                            "batch": "evening",
                            "start_time": time(16),
                            "end_time": time(17),
                            "fee": 500,
                        },
                    ]
                },
                db,
            )

        self.assertEqual(error.exception.status_code, 422)
        self.assertEqual(db.transaction_depth, 0)


if __name__ == "__main__":
    unittest.main()
