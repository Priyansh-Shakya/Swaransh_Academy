enum PostType { text, photo }

class Post {
  const Post({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.postType,
    required this.createdAt,
    required this.updatedAt,
    required this.likeCount,
    required this.likedByMe,
    this.title,
    this.content,
    this.attachment,
    this.subjectId,
    this.batch,
  });

  final String id;
  final String authorId;
  final String authorName;
  final PostType postType;
  final String? title;
  final String? content;
  final String? attachment;
  final int? subjectId;
  final String? batch;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int likeCount;
  final bool likedByMe;

  bool get isPhoto => postType == PostType.photo;

  Post copyWith({int? likeCount, bool? likedByMe}) => Post(
    id: id,
    authorId: authorId,
    authorName: authorName,
    postType: postType,
    title: title,
    content: content,
    attachment: attachment,
    subjectId: subjectId,
    batch: batch,
    createdAt: createdAt,
    updatedAt: updatedAt,
    likeCount: likeCount ?? this.likeCount,
    likedByMe: likedByMe ?? this.likedByMe,
  );

  factory Post.fromJson(Map<String, dynamic> json) => Post(
    id: json['id'] as String,
    authorId: json['author_id'] as String,
    authorName: json['author_name'] as String? ?? 'Academy',
    postType: PostType.values.byName(json['post_type'] as String),
    title: json['title'] as String?,
    content: json['content'] as String?,
    attachment: json['attachment'] as String?,
    subjectId: json['subject_id'] as int?,
    batch: json['batch'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
    likeCount: (json['like_count'] as num).toInt(),
    likedByMe: json['liked_by_me'] as bool,
  );
}

class PostDraft {
  const PostDraft({
    required this.postType,
    this.title,
    this.content,
    this.attachment,
    this.subjectId,
    this.batch,
  });

  final PostType postType;
  final String? title;
  final String? content;
  final String? attachment;
  final int? subjectId;
  final String? batch;

  Map<String, dynamic> toJson() => {
    'post_type': postType.name,
    'title': title,
    'content': content,
    'attachment': attachment,
    'subject_id': subjectId,
    'batch': batch,
  };
}

class PostLikeSummary {
  const PostLikeSummary({required this.likeCount, required this.likedByMe});

  final int likeCount;
  final bool likedByMe;

  factory PostLikeSummary.fromJson(Map<String, dynamic> json) =>
      PostLikeSummary(
        likeCount: (json['like_count'] as num).toInt(),
        likedByMe: json['liked_by_me'] as bool,
      );
}
