import pytest
from pydantic import ValidationError

from app.core.enums import Batch
from app.features.posts.model import PostCreate


def test_text_post_requires_content():
    with pytest.raises(ValidationError):
        PostCreate(post_type='text', content='  ')


def test_photo_post_requires_attachment():
    with pytest.raises(ValidationError):
        PostCreate(post_type='photo', content='Caption only')


def test_photo_post_accepts_attachment_and_optional_caption():
    post = PostCreate(
        post_type='photo',
        attachment='posts/admin/photo.jpg',
        content='Spring recital',
    )

    assert post.post_type == 'photo'
    assert post.attachment == 'posts/admin/photo.jpg'


def test_post_audience_defaults_to_everyone():
    post = PostCreate(post_type='text', content='Academy update')

    assert post.subject_id is None
    assert post.batch is None


def test_post_accepts_subject_and_batch_audience_filters():
    post = PostCreate(
        post_type='text',
        content='Violin class update',
        subject_id=8,
        batch=Batch.evening,
    )

    assert post.subject_id == 8
    assert post.batch == Batch.evening
