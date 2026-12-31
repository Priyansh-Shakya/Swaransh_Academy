from uuid import UUID

from fastapi import HTTPException

from app.features.posts import model, repository


async def create_post(body: model.PostCreate, user: dict, db) -> model.PostRead:
    author_id = UUID(str(user['id']))
    row = await db.fetchrow(
        repository.create_post_query,
        author_id,
        body.post_type,
        body.title.strip() if body.title else None,
        body.content.strip() if body.content else None,
        body.attachment,
    )
    if row is None:
        raise HTTPException(status_code=500, detail='Could not create post')
    return model.PostRead(**dict(row))


async def get_posts(
    db,
    viewer_id: UUID | None,
    limit: int,
    offset: int,
) -> list[model.PostRead]:
    rows = await db.fetch(
        repository.get_posts_query,
        viewer_id,
        limit,
        offset,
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
