from datetime import date, datetime, timezone
from decimal import Decimal

import pytest

from app.features.admin_reports import repository, service


class FeesReportDb:
    def __init__(self, *, cycle_rows=None, student_rows=None):
        self.cycle_rows = cycle_rows or []
        self.student_rows = student_rows or [
            {
                'student_id': 41,
                'scholar_no': None,
                'name': 'Asha',
                'contact': '9876543210',
                'fee_type': 'quarterly',
                'fee_paid_till': None,
                'date_of_joining': date(2026, 10, 1),
                'cycle_fee': Decimal('3000'),
                'subjects': ['Sitar', 'Vocal'],
                'has_cycle_history': bool(cycle_rows),
            }
        ]

    async def fetch(self, query, *args):
        if query == repository.fee_students_report_query:
            return self.student_rows
        if query == repository.fee_student_cycles_report_query:
            return self.cycle_rows
        if query == repository.fees_monthly_modes_query:
            return [
                {'mode': 'cash', 'amount': Decimal('2000')},
                {'mode': 'upi', 'amount': Decimal('1000')},
            ]
        if query == repository.fees_recent_payments_query:
            return [
                {
                    'id': 600,
                    'student_id': 41,
                    'student_name': 'Asha',
                    'amount': Decimal('1000'),
                    'paid_on': datetime(2027, 5, 15, tzinfo=timezone.utc),
                    'mode': 'upi',
                }
            ]
        raise AssertionError(f'Unexpected fetch query: {query}')

    async def fetchval(self, query, *args):
        assert query == repository.fees_year_to_date_revenue_query
        return Decimal('7000')


@pytest.mark.asyncio
async def test_fees_report_monthly_equivalent_breakdown_and_overdue_cycles():
    db = FeesReportDb()

    report = await service.get_fees_report('2027-05', db)

    student = report.students[0]
    assert student.student_id == 41
    assert student.scholar_no is None
    assert isinstance(student.monthly_fee, float)
    assert student.monthly_fee == Decimal('1000.00')
    assert student.monthly_fee_note == 'Monthly equivalent from quarterly plan'
    assert student.this_month_due == Decimal('1000.00')
    assert student.arrears == Decimal('7000.00')
    assert student.amount_due == Decimal('8000.00')
    assert [(item.month, item.amount) for item in student.arrears_by_month] == [
        ('2027-04', Decimal('1000.00')),
        ('2027-03', Decimal('1000.00')),
        ('2027-02', Decimal('1000.00')),
        ('2027-01', Decimal('1000.00')),
        ('2026-12', Decimal('1000.00')),
        ('2026-11', Decimal('1000.00')),
        ('2026-10', Decimal('1000.00')),
    ]
    assert student.overdue_cycles == 3
    assert report.unpaid_students_count == 1
    assert report.paid_students_count == 0
    assert report.amount_pending == Decimal('8000.00')
    assert report.amount_collected == Decimal('3000.00')
    assert report.year_to_date_revenue == Decimal('7000.00')
    assert [payment.mode for payment in report.payment_modes] == [
        'cash',
        'upi',
        'bank_transfer',
        'card',
        'other',
    ]
    assert len(report.overdue_students) == 1


@pytest.mark.asyncio
async def test_fees_report_uses_completed_cycle_payments_as_paid_through_date():
    db = FeesReportDb(
        cycle_rows=[
            {
                'student_id': 41,
                'cycle_start': date(2026, 10, 1),
                'cycle_end': date(2026, 12, 31),
                'cycle_fee': Decimal('3000'),
                'amount_paid': Decimal('3000'),
            }
        ]
    )

    report = await service.get_fees_report('2026-12', db)

    student = report.students[0]
    assert student.paid_till == date(2026, 12, 31)
    assert student.status == 'paid'
    assert student.this_month_due == Decimal('0.00')
    assert student.arrears == Decimal('0.00')
    assert student.overdue_cycles == 0


@pytest.mark.asyncio
async def test_fees_overview_counts_unpaid_students():
    db = FeesReportDb()

    overview = await service.get_fees_overview('2027-05', db)

    assert overview.month == '2027-05'
    assert overview.unpaid_students_count == 1
