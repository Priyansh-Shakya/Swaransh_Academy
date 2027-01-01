from datetime import date
from decimal import Decimal

import pytest

from app.features.admin_reports import repository, service
from app.features.payment.billing_settings import BILLING_START_DATE_QUERY


def _student(
    *,
    student_id=41,
    fee_type='monthly',
    joining=date(2026, 12, 15),
    fee=Decimal('1200'),
    fee_paid_till=None,
    has_cycle_history=False,
):
    return {
        'student_id': student_id,
        'scholar_no': f'QA-{student_id}',
        'name': f'Student {student_id}',
        'contact': None,
        'fee_type': fee_type,
        'fee_paid_till': fee_paid_till,
        'date_of_joining': joining,
        'cycle_fee': fee,
        'subjects': ['QA Subject'],
        'has_cycle_history': has_cycle_history,
    }


class FeesReportDb:
    def __init__(
        self,
        *,
        cycle_rows=None,
        student_rows=None,
        billing_start_date=date(2027, 1, 1),
    ):
        self.cycle_rows = cycle_rows or []
        self.student_rows = (
            [_student(fee_type='quarterly', joining=date(2026, 10, 1),
                      fee=Decimal('3000'))]
            if student_rows is None
            else student_rows
        )
        self.billing_start_date = billing_start_date

    async def fetch(self, query, *args):
        if query == repository.fee_students_report_query:
            return [
                row for row in self.student_rows
                if row['date_of_joining'] < args[0]
            ]
        if query == repository.fee_student_cycles_report_query:
            student_ids, _, next_month = args
            return [
                row for row in self.cycle_rows
                if row['student_id'] in student_ids
                and row['cycle_start'] < next_month
            ]
        if query in (
            repository.fees_monthly_modes_query,
            repository.fees_recent_payments_query,
        ):
            return []
        raise AssertionError(f'Unexpected fetch query: {query}')

    async def fetchval(self, query, *args):
        if query == BILLING_START_DATE_QUERY:
            return self.billing_start_date.isoformat()
        assert query == repository.fees_year_to_date_revenue_query
        assert len(args) == 2
        return Decimal('0')


def _as_of(monkeypatch, today):
    monkeypatch.setattr(service.billing, 'today_ist', lambda: today)


@pytest.mark.asyncio
async def test_monthly_report_separates_current_due_and_previous_due(monkeypatch):
    _as_of(monkeypatch, date(2027, 6, 1))
    db = FeesReportDb()

    report = await service.get_fees_report('2027-05', db)

    student = report.students[0]
    assert student.status == 'unpaid'
    assert student.this_month_due == Decimal('1000.00')
    assert student.previous_due == Decimal('4000.00')
    assert student.amount_due == Decimal('5000.00')
    assert [item.month for item in student.previous_due_by_month] == [
        '2027-04',
        '2027-03',
        '2027-02',
        '2027-01',
    ]
    assert student.overdue_cycles == 2
    assert report.unpaid_students_count == 1
    assert report.paid_students_count == 0
    assert report.upcoming_students_count == 0
    assert report.not_billed_students_count == 0
    assert report.amount_pending == Decimal('5000.00')


@pytest.mark.asyncio
async def test_monthly_cycle_is_upcoming_before_joining_day_then_unpaid(monkeypatch):
    db = FeesReportDb(student_rows=[_student()])

    _as_of(monkeypatch, date(2027, 1, 1))
    upcoming = await service.get_fees_report('2027-01', db)
    student = upcoming.students[0]
    assert student.status == 'upcoming'
    assert student.due_date == date(2027, 1, 15)
    assert student.this_month_due == Decimal('1200.00')
    assert student.amount_due == Decimal('0.00')
    assert upcoming.upcoming_students_count == 1
    assert upcoming.unpaid_students_count == 0
    assert upcoming.amount_pending == Decimal('0.00')

    _as_of(monkeypatch, date(2027, 1, 15))
    due = await service.get_fees_report('2027-01', db)
    assert due.students[0].status == 'unpaid'
    assert due.students[0].amount_due == Decimal('1200.00')
    assert due.unpaid_students_count == 1
    assert due.upcoming_students_count == 0
    assert due.amount_pending == Decimal('1200.00')


@pytest.mark.asyncio
async def test_cycle_before_cutoff_is_not_billed_without_becoming_paid(monkeypatch):
    _as_of(monkeypatch, date(2027, 1, 20))
    db = FeesReportDb(
        student_rows=[_student(joining=date(2027, 1, 15))],
        billing_start_date=date(2027, 1, 16),
    )

    report = await service.get_fees_report('2027-01', db)

    student = report.students[0]
    assert student.status == 'not_billed'
    assert student.this_month_due == Decimal('0.00')
    assert student.due_date is None
    assert report.not_billed_students_count == 1
    assert report.paid_students_count == 0
    assert report.billing_not_tracked is False


@pytest.mark.asyncio
async def test_month_before_billing_start_is_untracked_and_has_no_student_rows():
    db = FeesReportDb(billing_start_date=date(2027, 2, 1))

    report = await service.get_fees_report('2027-01', db)
    overview = await service.get_fees_overview('2027-01', db)

    assert report.billing_not_tracked is True
    assert report.students == []
    assert report.paid_students_count == 0
    assert report.unpaid_students_count == 0
    assert report.upcoming_students_count == 0
    assert report.not_billed_students_count == 0
    assert overview.billing_not_tracked is True
    assert overview.unpaid_students_count == 0
    assert overview.previous_due_amount == Decimal('0.00')


@pytest.mark.asyncio
async def test_fees_overview_includes_previous_due_with_upcoming_status(monkeypatch):
    _as_of(monkeypatch, date(2027, 1, 1))
    db = FeesReportDb(
        student_rows=[
            _student(
                fee_type='monthly',
                joining=date(2026, 12, 15),
                fee=Decimal('1200'),
            )
        ],
        billing_start_date=date(2026, 12, 1),
    )

    overview = await service.get_fees_overview('2027-01', db)

    assert overview.unpaid_students_count == 0
    assert overview.previous_due_amount == Decimal('1200.00')


@pytest.mark.asyncio
async def test_completed_quarter_is_paid_in_each_month_it_covers(monkeypatch):
    _as_of(monkeypatch, date(2027, 1, 1))
    student = _student(
        fee_type='quarterly',
        joining=date(2027, 1, 1),
        fee=Decimal('3000'),
        has_cycle_history=True,
    )
    db = FeesReportDb(
        student_rows=[student],
        cycle_rows=[
            {
                'student_id': 41,
                'cycle_start': date(2027, 1, 1),
                'cycle_end': date(2027, 3, 31),
                'cycle_fee': Decimal('3000'),
                'amount_paid': Decimal('3000'),
            }
        ],
    )

    for month in ('2027-01', '2027-02', '2027-03'):
        report = await service.get_fees_report(month, db)
        assert report.students[0].status == 'paid'
        assert report.students[0].this_month_due == Decimal('0.00')
        assert report.paid_students_count == 1
        assert report.unpaid_students_count == 0


@pytest.mark.asyncio
async def test_previous_due_does_not_change_paid_status_for_current_month(monkeypatch):
    _as_of(monkeypatch, date(2027, 5, 1))
    db = FeesReportDb(
        student_rows=[
            _student(
                joining=date(2027, 1, 1),
                has_cycle_history=True,
            )
        ],
        cycle_rows=[
            {
                'student_id': 41,
                'cycle_start': date(2027, 4, 1),
                'cycle_end': date(2027, 4, 30),
                'cycle_fee': Decimal('1200'),
                'amount_paid': Decimal('1200'),
            }
        ],
    )

    report = await service.get_fees_report('2027-04', db)

    student = report.students[0]
    assert student.status == 'paid'
    assert student.this_month_due == Decimal('0.00')
    assert student.previous_due == Decimal('3600.00')
    assert student.amount_due == Decimal('3600.00')
    assert report.paid_students_count == 1
    assert report.unpaid_students_count == 0
    assert report.overdue_students == [student]


@pytest.mark.asyncio
async def test_students_who_join_after_report_month_are_excluded():
    db = FeesReportDb(
        student_rows=[
            _student(student_id=41, joining=date(2027, 1, 31)),
            _student(student_id=42, joining=date(2027, 2, 1)),
        ]
    )

    report = await service.get_fees_report('2027-01', db)

    assert [student.student_id for student in report.students] == [41]


@pytest.mark.asyncio
async def test_billing_cutoff_preview_reports_hidden_dues_without_mutating_data(
    monkeypatch,
):
    _as_of(monkeypatch, date(2027, 6, 1))
    db = FeesReportDb()

    preview = await service.preview_billing_start_date(
        '2027-05',
        date(2027, 4, 1),
        db,
    )

    assert preview.current_billing_start_date == date(2027, 1, 1)
    assert preview.proposed_billing_start_date == date(2027, 4, 1)
    assert preview.affected_students_count == 1
    assert preview.amount_delta == 3000
