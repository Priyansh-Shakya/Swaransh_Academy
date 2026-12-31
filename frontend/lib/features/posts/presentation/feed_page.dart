import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swaransh_academy/Core/auth/auth_notifier.dart';
import 'package:swaransh_academy/Core/auth/user_role.dart';
import 'package:swaransh_academy/Core/service/supabase_object_storage/object_storage.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/Core/theme/app_spacing.dart';
import 'package:swaransh_academy/Core/theme/app_typography.dart';
import 'package:swaransh_academy/Core/widgets/image_picker_field.dart';
import 'package:swaransh_academy/features/posts/data/posts_repository.dart';
import 'package:swaransh_academy/features/posts/domain/post.dart';

class FeedPage extends ConsumerWidget {
  const FeedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsAsync = ref.watch(postsProvider);
    final role = ref.watch(currentRoleProvider);
    final isAdmin = role == UserRole.admin;
    final canLike = role == UserRole.student;
    final isWide = MediaQuery.sizeOf(context).width >= 700;

    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text('Feed'),
        centerTitle: !isWide,
        actions: [
          if (isAdmin)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: IconButton.filledTonal(
                tooltip: 'Create post',
                onPressed: () => context.push('/feed/new'),
                icon: const Icon(Icons.add_rounded),
              ),
            ),
        ],
      ),
      body: postsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.gold),
        ),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.wifi_off_rounded,
                  size: 42,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Could not load the feed.',
                  style: AppTypography.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  error.toString(),
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.tonal(
                  onPressed: () =>
                      ref.read(postsProvider.notifier).refreshPosts(),
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
        data: (posts) => RefreshIndicator(
          color: AppColors.gold,
          onRefresh: () => ref.read(postsProvider.notifier).refreshPosts(),
          child: posts.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    _FeedIntro(isWide: isWide, isAdmin: isAdmin),
                    const SizedBox(height: 72),
                    const _EmptyFeed(),
                  ],
                )
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                  itemCount: posts.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _FeedIntro(isWide: isWide, isAdmin: isAdmin);
                    }
                    return _PostCard(
                      key: ValueKey(posts[index - 1].id),
                      post: posts[index - 1],
                      canLike: canLike,
                      isWide: isWide,
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _FeedIntro extends StatelessWidget {
  const _FeedIntro({required this.isWide, required this.isAdmin});

  final bool isWide;
  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    final banner = Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.navy, AppColors.navy.withValues(alpha: 0.88)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.gold,
              size: 28,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: isAdmin
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'From the academy',
                        style: AppTypography.titleLarge.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Share updates, moments, and announcements.',
                        style: AppTypography.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  )
                : Text(
                    'Browse courses and Apply for admission',
                    style: AppTypography.titleLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          if (!isAdmin)
            const Icon(
              Icons.arrow_forward_rounded,
              color: AppColors.gold,
              size: 25,
            ),
        ],
      ),
    );

    return _FeedWidth(
      isWide: isWide,
      child: isAdmin
          ? banner
          : Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => context.go('/home'),
                child: banner,
              ),
            ),
    );
  }
}

class _FeedWidth extends StatelessWidget {
  const _FeedWidth({required this.isWide, required this.child});

  final bool isWide;
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: isWide ? 780 : double.infinity),
      child: child,
    ),
  );
}

class _PostCard extends ConsumerStatefulWidget {
  const _PostCard({
    super.key,
    required this.post,
    required this.canLike,
    required this.isWide,
  });

  final Post post;
  final bool canLike;
  final bool isWide;

  @override
  ConsumerState<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<_PostCard> {
  bool _liking = false;

  Future<void> _toggleLike() async {
    setState(() => _liking = true);
    try {
      await ref
          .read(postsProvider.notifier)
          .setLike(widget.post, liked: !widget.post.likedByMe);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Could not update like: $error')),
          );
      }
    } finally {
      if (mounted) setState(() => _liking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final initial = post.authorName.trim().isEmpty
        ? 'S'
        : post.authorName.trim().substring(0, 1).toUpperCase();

    return _FeedWidth(
      isWide: widget.isWide,
      child: Card(
        margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        color: Colors.white,
        elevation: 1.5,
        shadowColor: AppColors.navy.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: AppColors.divider.withValues(alpha: 0.7)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.gold.withValues(alpha: 0.2),
                    child: Text(
                      initial,
                      style: AppTypography.titleLarge.copyWith(
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post.authorName,
                          style: AppTypography.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _timeAgo(post.createdAt),
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (post.isPhoto)
                    const Icon(
                      Icons.photo_outlined,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                ],
              ),
              if (post.title != null && post.title!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  post.title!,
                  style: AppTypography.titleLarge.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              if (post.content != null && post.content!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  post.content!,
                  style: AppTypography.bodyMedium.copyWith(height: 1.5),
                ),
              ],
              if (post.isPhoto && post.attachment != null) ...[
                const SizedBox(height: AppSpacing.md),
                _PostPhoto(path: post.attachment!, isWide: widget.isWide),
              ],
              const SizedBox(height: AppSpacing.sm),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  if (widget.canLike)
                    TextButton.icon(
                      onPressed: _liking ? null : _toggleLike,
                      icon: _liking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              post.likedByMe
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: post.likedByMe
                                  ? AppColors.error
                                  : AppColors.textSecondary,
                            ),
                      label: Text(
                        post.likeCount == 0
                            ? 'Like'
                            : '${post.likeCount} ${post.likeCount == 1 ? 'like' : 'likes'}',
                      ),
                    )
                  else ...[
                    Icon(
                      Icons.favorite_border_rounded,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      '${post.likeCount} ${post.likeCount == 1 ? 'like' : 'likes'}',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PostPhoto extends ConsumerWidget {
  const _PostPhoto({required this.path, required this.isWide});

  final String path;
  final bool isWide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imageUrl = ref
        .read(supabaseStorageServiceProvider)
        .getPublicUrl(bucket: StorageBucket.postPhotos, path: path);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.network(
        imageUrl,
        width: double.infinity,
        height: isWide ? 380 : 270,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return SizedBox(
            height: isWide ? 380 : 270,
            child: const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => Container(
          height: isWide ? 380 : 270,
          color: AppColors.ivoryDeep,
          alignment: Alignment.center,
          child: const Icon(
            Icons.broken_image_outlined,
            size: 38,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Icon(
            Icons.dynamic_feed_outlined,
            size: 52,
            color: AppColors.navy.withValues(alpha: 0.35),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Nothing here yet', style: AppTypography.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'New academy posts will show up here.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

String _timeAgo(DateTime dateTime) {
  final difference = DateTime.now().difference(dateTime.toLocal());
  if (difference.inMinutes < 1) return 'Just now';
  if (difference.inHours < 1) return '${difference.inMinutes}m ago';
  if (difference.inDays < 1) return '${difference.inHours}h ago';
  if (difference.inDays < 7) return '${difference.inDays}d ago';
  return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
}
