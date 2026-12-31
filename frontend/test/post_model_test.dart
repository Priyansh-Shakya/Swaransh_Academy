import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/features/posts/domain/post.dart';

void main() {
  test('parses API post fields and preserves like state', () {
    final post = Post.fromJson({
      'id': '00000000-0000-0000-0000-000000000001',
      'author_id': '00000000-0000-0000-0000-000000000002',
      'author_name': 'Academy Admin',
      'post_type': 'photo',
      'title': 'Recital',
      'content': null,
      'attachment': 'posts/admin/recital.jpg',
      'subject_id': 8,
      'batch': 'evening',
      'created_at': '2026-12-31T08:30:00Z',
      'updated_at': '2026-12-31T08:30:00Z',
      'like_count': 4,
      'liked_by_me': true,
    });

    expect(post.postType, PostType.photo);
    expect(post.attachment, 'posts/admin/recital.jpg');
    expect(post.subjectId, 8);
    expect(post.batch, 'evening');
    expect(post.likeCount, 4);
    expect(post.likedByMe, isTrue);
    final updated = post.copyWith(likeCount: 5);
    expect(updated.likedByMe, isTrue);
    expect(updated.subjectId, 8);
  });

  test('serializes optional audience filters for post creation', () {
    final draft = PostDraft(
      postType: PostType.text,
      content: 'Violin class update',
      subjectId: 8,
      batch: 'evening',
    );

    expect(draft.toJson(), {
      'post_type': 'text',
      'title': null,
      'content': 'Violin class update',
      'attachment': null,
      'subject_id': 8,
      'batch': 'evening',
    });
  });
}
