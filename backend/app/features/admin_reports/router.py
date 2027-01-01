from fastapi import APIRouter, Depends, Query

from app.core.auth.auth import require_admin
from app.core.db import get_db
from app.features.admin_reports import model, service

router = APIRouter(tags=['Admin reports'])

_MONTH_PATTERN = r'^\d{4}-(0[1-9]|1[0-2])$'


@router.get(
    '/admin/reports/courses',
    response_model=model.CoursesReport,
)
async def get_courses_report(
    month: str = Query(..., pattern=_MONTH_PATTERN),
    _admin=Depends(require_admin),
    db=Depends(get_db),
) -> model.CoursesReport:
    return await service.get_courses_report(month, db)


@router.get(
    '/admin/reports/posts',
    response_model=model.PostsReport,
)
async def get_posts_report(
    month: str = Query(..., pattern=_MONTH_PATTERN),
    _admin=Depends(require_admin),
    db=Depends(get_db),
) -> model.PostsReport:
    return await service.get_posts_report(month, db)


@router.get(
    '/admin/reports/admissions',
    response_model=model.AdmissionsReport,
)
async def get_admissions_report(
    month: str = Query(..., pattern=_MONTH_PATTERN),
    _admin=Depends(require_admin),
    db=Depends(get_db),
) -> model.AdmissionsReport:
    return await service.get_admissions_report(month, db)


@router.get(
    '/admin/reports/fees/overview',
    response_model=model.FeesOverview,
)
async def get_fees_overview(
    month: str = Query(..., pattern=_MONTH_PATTERN),
    _admin=Depends(require_admin),
    db=Depends(get_db),
) -> model.FeesOverview:
    return await service.get_fees_overview(month, db)


@router.get(
    '/admin/reports/fees/billing-start',
    response_model=model.BillingStartDate,
)
async def get_billing_start_date(
    _admin=Depends(require_admin),
    db=Depends(get_db),
) -> model.BillingStartDate:
    return await service.get_billing_start_date(db)


@router.post(
    '/admin/reports/fees/billing-start/preview',
    response_model=model.BillingStartDatePreview,
)
async def preview_billing_start_date(
    body: model.BillingStartDatePreviewRequest,
    _admin=Depends(require_admin),
    db=Depends(get_db),
) -> model.BillingStartDatePreview:
    return await service.preview_billing_start_date(
        body.month,
        body.billing_start_date,
        db,
    )


@router.put(
    '/admin/reports/fees/billing-start',
    response_model=model.BillingStartDate,
)
async def update_billing_start_date(
    body: model.BillingStartDate,
    _admin=Depends(require_admin),
    db=Depends(get_db),
) -> model.BillingStartDate:
    return await service.update_billing_start_date(body.billing_start_date, db)


@router.get(
    '/admin/reports/fees',
    response_model=model.FeesReport,
)
async def get_fees_report(
    month: str = Query(..., pattern=_MONTH_PATTERN),
    _admin=Depends(require_admin),
    db=Depends(get_db),
) -> model.FeesReport:
    return await service.get_fees_report(month, db)
