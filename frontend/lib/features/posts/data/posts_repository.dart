import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swaransh_academy/features/posts/data/posts_api_service.dart';
import 'package:swaransh_academy/features/posts/domain/post.dart';

class PostsNotifier extends AsyncNotifier<List<Post>> {
  @override
  Future<List<Post>> build() => ref.read(postsApiServiceProvider).getPosts();

  Future<void> refreshPosts() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(
        await ref.read(postsApiServiceProvider).getPosts(),
      );
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }

  Future<Post> createPost(PostDraft draft) async {
    final created = await ref.read(postsApiServiceProvider).createPost(draft);
    final current = state.valueOrNull ?? const <Post>[];
    state = AsyncValue.data([
      created,
      ...current.where((post) => post.id != created.id),
    ]);
    return created;
  }

  Future<void> setLike(Post post, {required bool liked}) async {
    final summary = await ref
        .read(postsApiServiceProvider)
        .setLike(post.id, liked: liked);
    final current = state.valueOrNull ?? const <Post>[];
    state = AsyncValue.data([
      for (final item in current)
        if (item.id == post.id)
          item.copyWith(
            likeCount: summary.likeCount,
            likedByMe: summary.likedByMe,
          )
        else
          item,
    ]);
  }
}

final postsProvider = AsyncNotifierProvider<PostsNotifier, List<Post>>(
  PostsNotifier.new,
);
