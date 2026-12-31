import pytest
from pydantic import ValidationError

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
