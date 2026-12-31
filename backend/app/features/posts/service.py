from uuid import UUID

from fastapi import HTTPException

from app.core import fcm_service
from app.features.posts import model, repository


async def create_post(body: model.PostCreate, user: dict, db) -> model.PostRead:
    author_id = UUID(str(user['id']))
    batch = body.batch.value if body.batch else None
    if body.subject_id is not None and not await db.fetchval(
        repository.subject_exists_query,
        body.subject_id,
    ):
        raise HTTPException(status_code=422, detail='Selected subject is not active')

    recipients = await db.fetch(
        repository.notification_recipients_query,
        body.subject_id,
        batch,
    )
    row = await db.fetchrow(
        repository.create_post_query,
        author_id,
        body.post_type,
        body.title.strip() if body.title else None,
        body.content.strip() if body.content else None,
        body.attachment,
        body.subject_id,
        batch,
    )
    if row is None:
        raise HTTPException(status_code=500, detail='Could not create post')

    notification_message = (
        (body.title or '').strip()
        or (body.content or '').strip()
        or (
            'A new photo has been shared.'
            if body.post_type == 'photo'
            else 'A new post has been shared.'
        )
    )[:180]
    fcm_service.send_multiple_notifications(
        [dict(recipient) for recipient in recipients],
        'New academy post',
        notification_message,
        data={'type': 'new_post', 'post_id': str(row['id']), 'route': '/feed'},
    )
    return model.PostRead(**dict(row))


async def get_posts(
    db,
    viewer_id: UUID | None,
    viewer_role: str,
    limit: int,
    offset: int,
) -> list[model.PostRead]:
    rows = await db.fetch(
        repository.get_posts_query,
        viewer_id,
        limit,
        offset,
        viewer_role,
    )
    return [model.PostRead(**dict(row)) for row in rows]


async def set_post_like(
    post_id: UUID,
    student_id: UUID,
    liked: bool,
    db,
) -> model.PostLikeRead:
    if not await db.fetchval(repository.post_exists_query, post_id):
        raise HTTPException(status_code=404, detail='Post not found')
    if not await db.fetchval(
        repository.post_visible_to_student_query,
        post_id,
        student_id,
    ):
        raise HTTPException(status_code=404, detail='Post not found')

    if liked:
        await db.execute(repository.insert_like_query, post_id, student_id)
    else:
        await db.execute(repository.delete_like_query, post_id, student_id)

    summary = await db.fetchrow(
        repository.get_like_summary_query,
        post_id,
        student_id,
    )
    return model.PostLikeRead(**dict(summary))
