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
      'created_at': '2026-12-31T08:30:00Z',
      'updated_at': '2026-12-31T08:30:00Z',
      'like_count': 4,
      'liked_by_me': true,
    });

    expect(post.postType, PostType.photo);
    expect(post.attachment, 'posts/admin/recital.jpg');
    expect(post.likeCount, 4);
    expect(post.likedByMe, isTrue);
    expect(post.copyWith(likeCount: 5).likedByMe, isTrue);
  });
}
