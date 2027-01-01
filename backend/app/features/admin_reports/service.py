import calendar
from datetime import date, datetime, time, timedelta
from decimal import Decimal, ROUND_HALF_UP
from zoneinfo import ZoneInfo

from app.features.admin_reports import model, repository
from app.features.payment import billing_settings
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
    billing_start_date: date,
    db,
) -> list[model.FeeStudentReportItem]:
    month_start, next_month, _, _ = _month_bounds(month)
    month_end = next_month - timedelta(days=1)
    if month_end < billing_start_date:
        return []

    cutoff = datetime.combine(next_month, time.min, tzinfo=_IST)
    student_rows = await db.fetch(
        repository.fee_students_report_query,
        next_month,
    )
    student_ids = [row['student_id'] for row in student_rows]
    today = billing.today_ist()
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
        legacy_paid_till = (
            student['fee_paid_till']
            if not student['has_cycle_history']
            else None
        )

        cursor, _ = billing.first_cycle_at_or_after(
            None,
            student['date_of_joining'],
            fee_type,
            billing_start_date,
        )
        this_month_due = Decimal(0)
        previous_due_by_month: dict[str, Decimal] = {}
        overdue_cycle_starts: set[date] = set()
        status = 'not_billed'
        due_date = None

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

            for offset in range(cycle_months):
                accrual_date = _month_offset(cycle_start, offset)
                if accrual_date > month_end:
                    break
                if legacy_paid_till and accrual_date <= legacy_paid_till:
                    allocated = monthly_cycle_fee
                else:
                    allocated = min(monthly_cycle_fee, remaining_payment)
                    remaining_payment -= allocated
                due = max(Decimal(0), monthly_cycle_fee - allocated)

                if (accrual_date.year, accrual_date.month) == (
                    month_start.year,
                    month_start.month,
                ):
                    this_month_due += due
                    due_date = accrual_date
                    if monthly_cycle_fee > 0 and allocated >= monthly_cycle_fee:
                        status = 'paid'
                    elif accrual_date <= today:
                        status = 'unpaid'
                    else:
                        status = 'upcoming'
                elif accrual_date < month_start:
                    if due > 0 and accrual_date <= today:
                        month_key = (
                            f'{accrual_date.year:04d}-{accrual_date.month:02d}'
                        )
                        previous_due_by_month[month_key] = (
                            previous_due_by_month.get(month_key, Decimal(0))
                            + due
                        )
                if due > 0 and accrual_date <= today:
                    overdue_cycle_starts.add(cycle_start)

            cursor = cycle_end + timedelta(days=1)

        this_month_due = _money(this_month_due)
        due_months = [
            model.FeeMonthDue(month=month_key, amount=_money(amount))
            for month_key, amount in sorted(
                previous_due_by_month.items(),
                reverse=True,
            )
            if amount > 0
        ]
        previous_due = _money(
            sum(previous_due_by_month.values(), start=Decimal(0))
        )
        amount_due = previous_due + (
            this_month_due if status == 'unpaid' else Decimal(0)
        )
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
                previous_due=previous_due,
                previous_due_by_month=due_months,
                paid_till=paid_till,
                due_date=due_date,
                status=status,
                overdue_cycles=len(overdue_cycle_starts),
            )
        )
    return items


async def get_fees_overview(month: str, db) -> model.FeesOverview:
    billing_start_date = await billing_settings.get_billing_start_date(db)
    students = await _get_fee_student_items(month, billing_start_date, db)
    _, next_month, _, _ = _month_bounds(month)
    billing_not_tracked = next_month - timedelta(days=1) < billing_start_date
    return model.FeesOverview(
        month=month,
        unpaid_students_count=sum(
            student.status == 'unpaid' for student in students
        ),
        previous_due_amount=_money(
            sum(
                (
                    _decimal(student.previous_due)
                    for student in students
                ),
                start=Decimal(0),
            )
        ),
        billing_start_date=billing_start_date,
        billing_not_tracked=billing_not_tracked,
    )


async def get_fees_report(month: str, db) -> model.FeesReport:
    month_start, next_month, _, _ = _month_bounds(month)
    month_end = next_month - timedelta(days=1)
    month_start_at = datetime.combine(month_start, time.min, tzinfo=_IST)
    next_month_at = datetime.combine(next_month, time.min, tzinfo=_IST)
    year_start_at = datetime(
        month_start.year,
        1,
        1,
        tzinfo=_IST,
    )
    billing_start_date = await billing_settings.get_billing_start_date(db)
    billing_not_tracked = month_end < billing_start_date
    students = await _get_fee_student_items(month, billing_start_date, db)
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
        billing_start_date=billing_start_date,
        billing_not_tracked=billing_not_tracked,
        amount_collected=_money(collected),
        amount_pending=_money(pending),
        paid_students_count=sum(
            student.status == 'paid' for student in students
        ),
        unpaid_students_count=sum(
            student.status == 'unpaid' for student in students
        ),
        upcoming_students_count=sum(
            student.status == 'upcoming' for student in students
        ),
        not_billed_students_count=sum(
            student.status == 'not_billed' for student in students
        ),
        year_to_date_revenue=_money(year_to_date_revenue),
        payment_modes=payment_modes,
        recent_payments=[
            model.RecentFeePayment(**dict(row)) for row in recent_rows
        ],
        overdue_students=[
            student
            for student in students
            if student.overdue_cycles >= 2 and student.previous_due > 0
        ],
        students=students,
    )


async def get_billing_start_date(db) -> model.BillingStartDate:
    return model.BillingStartDate(
        billing_start_date=await billing_settings.get_billing_start_date(db)
    )


async def preview_billing_start_date(
    month: str,
    proposed_start_date: date,
    db,
) -> model.BillingStartDatePreview:
    current_start_date = await billing_settings.get_billing_start_date(db)
    current_items = await _get_fee_student_items(month, current_start_date, db)
    proposed_items = await _get_fee_student_items(month, proposed_start_date, db)
    current_by_student = {
        item.student_id: item for item in current_items
    }
    proposed_by_student = {
        item.student_id: item for item in proposed_items
    }
    amount_delta = sum(
        (_decimal(item.amount_due) for item in current_items),
        start=Decimal(0),
    ) - sum(
        (_decimal(item.amount_due) for item in proposed_items),
        start=Decimal(0),
    )
    affected_students = 0
    for student_id in current_by_student.keys() | proposed_by_student.keys():
        current = current_by_student.get(student_id)
        proposed = proposed_by_student.get(student_id)
        if (
            current is None
            or proposed is None
            or current.status != proposed.status
            or _decimal(current.amount_due) != _decimal(proposed.amount_due)
        ):
            affected_students += 1
    return model.BillingStartDatePreview(
        current_billing_start_date=current_start_date,
        proposed_billing_start_date=proposed_start_date,
        month=month,
        affected_students_count=affected_students,
        amount_delta=float(_money(amount_delta)),
    )


async def update_billing_start_date(
    start_date: date,
    db,
) -> model.BillingStartDate:
    saved_date = await billing_settings.set_billing_start_date(db, start_date)
    return model.BillingStartDate(billing_start_date=saved_date)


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
