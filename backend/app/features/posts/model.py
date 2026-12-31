from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field, model_validator

from app.core.enums import Batch


class PostCreate(BaseModel):
    post_type: Literal['text', 'photo']
    title: str | None = Field(default=None, max_length=160)
    content: str | None = Field(default=None, max_length=5000)
    attachment: str | None = None
    subject_id: int | None = Field(default=None, gt=0)
    batch: Batch | None = None

    @model_validator(mode='after')
    def validate_content(self):
        if self.post_type == 'text' and not (self.content or '').strip():
            raise ValueError('Text posts require content')
        if self.post_type == 'photo' and not (self.attachment or '').strip():
            raise ValueError('Photo posts require an attachment')
        return self


class PostRead(BaseModel):
    id: UUID
    author_id: UUID
    author_name: str
    post_type: Literal['text', 'photo']
    title: str | None
    content: str | None
    attachment: str | None
    subject_id: int | None
    batch: Batch | None
    created_at: datetime
    updated_at: datetime
    like_count: int
    liked_by_me: bool


class PostLikeRead(BaseModel):
    like_count: int
    liked_by_me: bool
