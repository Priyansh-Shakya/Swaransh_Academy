from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query

from app.core.auth.auth import (
    check_role,
    get_current_user,
    get_current_user_optional,
    require_admin,
)
from app.core.db import get_db
from app.features.posts import model, service

router = APIRouter(tags=['Posts'])


async def require_student(user=Depends(get_current_user), db=Depends(get_db)):
    if await check_role(user, db) != 'student':
        raise HTTPException(status_code=403, detail='Student access required')
    return user


@router.get('/posts', response_model=list[model.PostRead])
async def get_posts(
    limit: int = Query(default=50, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    user=Depends(get_current_user_optional),
    db=Depends(get_db),
) -> list[model.PostRead]:
    viewer_id = UUID(str(user['id'])) if user else None
    viewer_role = await check_role(user, db)
    return await service.get_posts(db, viewer_id, viewer_role, limit, offset)


@router.post('/posts', response_model=model.PostRead)
async def create_post(
    body: model.PostCreate,
    admin=Depends(require_admin),
    db=Depends(get_db),
) -> model.PostRead:
    return await service.create_post(body, admin, db)


@router.post('/posts/{post_id}/likes', response_model=model.PostLikeRead)
async def like_post(
    post_id: UUID,
    student=Depends(require_student),
    db=Depends(get_db),
) -> model.PostLikeRead:
    return await service.set_post_like(
        post_id,
        UUID(str(student['id'])),
        True,
        db,
    )


@router.delete('/posts/{post_id}/likes', response_model=model.PostLikeRead)
async def unlike_post(
    post_id: UUID,
    student=Depends(require_student),
    db=Depends(get_db),
) -> model.PostLikeRead:
    return await service.set_post_like(
        post_id,
        UUID(str(student['id'])),
        False,
        db,
    )
