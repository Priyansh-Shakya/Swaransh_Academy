import calendar
from datetime import date, datetime, time, timedelta
from decimal import Decimal, ROUND_HALF_UP
from zoneinfo import ZoneInfo

from app.features.admin_reports import model, repository
from app.features.payment.razorpay import billing

_IST = ZoneInfo('Asia/Kolkata')
_CENT = Decimal('0.01')
_PAYMENT_MODES = ('cash', 'upi', 'bank_transfer', 'card', 'other')


def _month_bounds(month: str) -> tuple[date, date, date, date]:
    start = date.fromisoformat(f'{month}-01')
    next_month = (start.replace(day=28) + timedelta(days=4)).replace(day=1)
    previous_month = start - timedelta(days=1)
    previous_start = previous_month.replace(day=1)
    return start, next_month, previous_start, start


def _money(amount: Decimal) -> Decimal:
    return amount.quantize(_CENT, rounding=ROUND_HALF_UP)


def _decimal(value) -> Decimal:
    return Decimal(str(value or 0))


def _month_offset(start: date, months: int) -> date:
    month_index = start.month - 1 + months
    year = start.year + month_index // 12
    month = month_index % 12 + 1
    day = min(start.day, calendar.monthrange(year, month)[1])
    return date(year, month, day)


async def _get_fee_student_items(
    month: str,
    db,
) -> list[model.FeeStudentReportItem]:
    month_start, next_month, _, _ = _month_bounds(month)
    month_end = next_month - timedelta(days=1)
    cutoff = datetime.combine(next_month, time.min, tzinfo=_IST)
    student_rows = await db.fetch(
        repository.fee_students_report_query,
        next_month,
    )
    student_ids = [row['student_id'] for row in student_rows]
    cycle_rows = (
        await db.fetch(
            repository.fee_student_cycles_report_query,
            student_ids,
            cutoff,
            next_month,
        )
        if student_ids
        else []
    )

    cycles_by_student: dict[int, dict[tuple[date, date], dict]] = {
        student_id: {} for student_id in student_ids
    }
    for row in cycle_rows:
        cycles_by_student[row['student_id']][
            (row['cycle_start'], row['cycle_end'])
        ] = {
            'cycle_fee': _decimal(row['cycle_fee']),
            'amount_paid': _decimal(row['amount_paid']),
        }

    items = []
    for student in student_rows:
        student_id = student['student_id']
        fee_type = billing.normalize_fee_type(student['fee_type'])
        cycle_months = billing.FEE_TYPE_MONTHS[fee_type]
        current_cycle_fee = _decimal(student['cycle_fee'])
        monthly_fee = current_cycle_fee / cycle_months
        student_cycles = cycles_by_student[student_id]
        fully_paid_ends = [
            cycle_end
            for (_, cycle_end), cycle in student_cycles.items()
            if cycle['cycle_fee'] > 0
            and cycle['amount_paid'] >= cycle['cycle_fee']
        ]
        paid_till = max(fully_paid_ends, default=None)
        if paid_till is None and not student['has_cycle_history']:
            paid_till = student['fee_paid_till']

        cursor = (
            paid_till + timedelta(days=1)
            if paid_till
            else student['date_of_joining']
        )
        this_month_due = Decimal(0)
        arrears_by_month: dict[str, Decimal] = {}
        overdue_cycles = 0

        while cursor <= month_end:
            cycle_start, cycle_end = billing.coverage(
                cursor - timedelta(days=1),
                student['date_of_joining'],
                fee_type,
                cycles=1,
            )
            cycle = student_cycles.get((cycle_start, cycle_end), {})
            cycle_fee = cycle.get('cycle_fee') or current_cycle_fee
            cycle_paid = cycle.get('amount_paid', Decimal(0))
            monthly_cycle_fee = cycle_fee / cycle_months
            remaining_payment = cycle_paid

            if cycle_paid < cycle_fee:
                overdue_cycles += 1

            for offset in range(cycle_months):
                accrual_date = _month_offset(cycle_start, offset)
                if accrual_date > month_end:
                    break
                allocated = min(monthly_cycle_fee, remaining_payment)
                due = max(Decimal(0), monthly_cycle_fee - allocated)
                remaining_payment -= allocated
                if (accrual_date.year, accrual_date.month) == (
                    month_start.year,
                    month_start.month,
                ):
                    this_month_due += due
                elif accrual_date < month_start:
                    month_key = f'{accrual_date.year:04d}-{accrual_date.month:02d}'
                    arrears_by_month[month_key] = (
                        arrears_by_month.get(month_key, Decimal(0)) + due
                    )

            cursor = cycle_end + timedelta(days=1)

        this_month_due = _money(this_month_due)
        due_months = [
            model.FeeMonthDue(month=month_key, amount=_money(amount))
            for month_key, amount in sorted(arrears_by_month.items(), reverse=True)
            if amount > 0
        ]
        arrears = _money(sum(arrears_by_month.values(), start=Decimal(0)))
        amount_due = this_month_due + arrears
        normalized_type = fee_type.replace('_', '-')
        monthly_fee_note = (
            None
            if cycle_months == 1
            else f'Monthly equivalent from {normalized_type} plan'
        )
        items.append(
            model.FeeStudentReportItem(
                student_id=student_id,
                scholar_no=student['scholar_no'],
                name=student['name'],
                subjects=list(student['subjects']),
                contact=student['contact'],
                monthly_fee=_money(monthly_fee),
                monthly_fee_note=monthly_fee_note,
                amount_due=amount_due,
                this_month_due=this_month_due,
                arrears=arrears,
                arrears_by_month=due_months,
                paid_till=paid_till,
                status='unpaid' if amount_due > 0 else 'paid',
                overdue_cycles=overdue_cycles,
            )
        )
    return items


async def get_fees_overview(month: str, db) -> model.FeesOverview:
    students = await _get_fee_student_items(month, db)
    return model.FeesOverview(
        month=month,
        unpaid_students_count=sum(
            student.status == 'unpaid' for student in students
        ),
    )


async def get_fees_report(month: str, db) -> model.FeesReport:
    month_start, next_month, _, _ = _month_bounds(month)
    month_start_at = datetime.combine(month_start, time.min, tzinfo=_IST)
    next_month_at = datetime.combine(next_month, time.min, tzinfo=_IST)
    year_start_at = datetime(
        month_start.year,
        1,
        1,
        tzinfo=_IST,
    )
    students = await _get_fee_student_items(month, db)
    mode_rows = await db.fetch(
        repository.fees_monthly_modes_query,
        month_start_at,
        next_month_at,
    )
    payments_by_mode = {
        row['mode']: _decimal(row['amount']) for row in mode_rows
    }
    payment_modes = [
        model.FeePaymentModeSummary(
            mode=mode,
            amount=_money(payments_by_mode.get(mode, Decimal(0))),
        )
        for mode in _PAYMENT_MODES
    ]
    recent_rows = await db.fetch(
        repository.fees_recent_payments_query,
        month_start_at,
        next_month_at,
    )
    year_to_date_revenue = _decimal(
        await db.fetchval(
            repository.fees_year_to_date_revenue_query,
            year_start_at,
            next_month_at,
        )
    )
    unpaid_students = [
        student for student in students if student.status == 'unpaid'
    ]
    collected = sum(
        (_decimal(mode.amount) for mode in payment_modes),
        start=Decimal(0),
    )
    pending = sum(
        (_decimal(student.amount_due) for student in students),
        start=Decimal(0),
    )
    return model.FeesReport(
        month=month,
        amount_collected=_money(collected),
        amount_pending=_money(pending),
        paid_students_count=len(students) - len(unpaid_students),
        unpaid_students_count=len(unpaid_students),
        year_to_date_revenue=_money(year_to_date_revenue),
        payment_modes=payment_modes,
        recent_payments=[
            model.RecentFeePayment(**dict(row)) for row in recent_rows
        ],
        overdue_students=[
            student for student in unpaid_students if student.overdue_cycles >= 2
        ],
        students=students,
    )


async def get_courses_report(month: str, db) -> model.CoursesReport:
    start, end, _, _ = _month_bounds(month)
    summary = await db.fetchrow(
        repository.courses_report_summary_query,
        start,
        end,
    )
    new_courses = await db.fetch(
        repository.new_courses_report_query,
        start,
        end,
    )
    return model.CoursesReport(
        month=month,
        **dict(summary),
        new_courses=[model.CourseReportItem(**dict(row)) for row in new_courses],
    )


async def get_posts_report(month: str, db) -> model.PostsReport:
    start, end, _, _ = _month_bounds(month)
    summary = dict(
        await db.fetchrow(
            repository.posts_report_summary_query,
            start,
            end,
        )
    )
    latest_posts = await db.fetch(
        repository.latest_posts_report_query,
        start,
        end,
    )
    return model.PostsReport(
        month=month,
        posts_created_count=summary['posts_created_count'],
        likes_count=summary['likes_count'],
        posts_by_type=[
            model.PostTypeCount(post_type='text', count=summary['text_posts_count']),
            model.PostTypeCount(post_type='photo', count=summary['photo_posts_count']),
        ],
        latest_posts=[
            model.PostReportItem(**dict(row)) for row in latest_posts
        ],
    )


async def get_admissions_report(month: str, db) -> model.AdmissionsReport:
    start, end, previous_start, previous_end = _month_bounds(month)
    summary = dict(
        await db.fetchrow(
            repository.admissions_report_summary_query,
            start,
            end,
            previous_start,
            previous_end,
        )
    )
    subject_counts = await db.fetch(repository.active_students_by_subject_query)
    batch_counts = await db.fetch(repository.active_students_by_batch_query)
    student_rows = await db.fetch(
        repository.new_students_report_query,
        start,
        end,
    )

    student_ids = [row['id'] for row in student_rows]
    subject_rows = (
        await db.fetch(
            repository.new_students_subjects_report_query,
            student_ids,
        )
        if student_ids
        else []
    )
    subjects_by_student: dict[int, list[model.StudentSubjectReportItem]] = {
        student_id: [] for student_id in student_ids
    }
    for row in subject_rows:
        subjects_by_student[row['student_id']].append(
            model.StudentSubjectReportItem(
                subject_name=row['subject_name'],
                batch=row['batch'],
            )
        )

    return model.AdmissionsReport(
        month=month,
        **summary,
        students_by_subject=[
            model.SubjectStudentCount(**dict(row)) for row in subject_counts
        ],
        students_by_batch=[
            model.BatchStudentCount(**dict(row)) for row in batch_counts
        ],
        new_students=[
            model.NewStudentReportItem(
                **dict(row),
                subjects=subjects_by_student[row['id']],
            )
            for row in student_rows
        ],
    )
