import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swaransh_academy/Core/auth/auth_notifier.dart';
import 'package:swaransh_academy/Core/auth/user_role.dart';
import 'package:swaransh_academy/Core/dio_client/dio_client_provider.dart';
import 'package:swaransh_academy/Core/enums/form_fields.dart';
import 'package:swaransh_academy/Core/service/supabase_object_storage/object_storage.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/Core/theme/app_spacing.dart';
import 'package:swaransh_academy/Core/theme/app_typography.dart';
import 'package:swaransh_academy/Core/widgets/image_picker_field.dart';
import 'package:swaransh_academy/features/posts/data/posts_repository.dart';
import 'package:swaransh_academy/features/posts/domain/post.dart';
import 'package:swaransh_academy/features/subjects/data/subjects_api_service.dart';
import 'package:swaransh_academy/features/subjects/widgets/searchable_subject_dropdown.dart';

class CreatePostPage extends ConsumerStatefulWidget {
  const CreatePostPage({super.key});

  @override
  ConsumerState<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends ConsumerState<CreatePostPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _photoController = ImagePickerController();
  PostType _postType = PostType.text;
  int? _subjectId;
  String? _batch;
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _photoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(currentRoleProvider) != UserRole.admin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Create post')),
        body: const Center(child: Text('Only admins can create posts.')),
      );
    }

    final isWide = MediaQuery.sizeOf(context).width >= 700;
    final subjectsAsync = ref.watch(subjectsProvider);
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(title: const Text('Create post')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Card(
              margin: EdgeInsets.zero,
              color: Colors.white,
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: AppColors.divider),
              ),
              child: Padding(
                padding: EdgeInsets.all(isWide ? AppSpacing.xl : AppSpacing.md),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Share with the community',
                        style: AppTypography.headlineMedium.copyWith(
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Post an academy update or a photo moment.',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Audience',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: AppColors.navy,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Leave both filters empty to share with everyone. '
                              'When both are selected, students must match both.',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            subjectsAsync.when(
                              loading: () => const Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: AppSpacing.sm,
                                ),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                              error: (error, _) => Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Could not load subject filters: $error',
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        ref.invalidate(subjectsProvider),
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                              data: (subjects) => subjects.isEmpty
                                  ? const Text(
                                      'No active subjects are available for filtering.',
                                    )
                                  : SearchableSubjectDropdown(
                                      subjects: subjects,
                                      selectedSubjectId: _subjectId,
                                      label: 'Subject filter',
                                      onChanged: (id) =>
                                          setState(() => _subjectId = id),
                                    ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            DropdownButtonFormField<String>(
                              initialValue: _batch ?? '',
                              isExpanded: true,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: AppColors.navy,
                                    fontWeight: FontWeight.normal,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Batch filter',
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: '',
                                  child: Text('All batches'),
                                ),
                                ...AppOptions.batch.map(
                                  (option) => DropdownMenuItem(
                                    value: option.value,
                                    child: Text(option.label),
                                  ),
                                ),
                              ],
                              onChanged: (batch) => setState(
                                () => _batch = batch == null || batch.isEmpty
                                    ? null
                                    : batch,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      SegmentedButton<PostType>(
                        segments: const [
                          ButtonSegment(
                            value: PostType.text,
                            icon: Icon(Icons.notes_rounded),
                            label: Text('Text post'),
                          ),
                          ButtonSegment(
                            value: PostType.photo,
                            icon: Icon(Icons.photo_camera_outlined),
                            label: Text('Photo post'),
                          ),
                        ],
                        selected: {_postType},
                        onSelectionChanged: (selection) {
                          setState(() => _postType = selection.first);
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (_postType == PostType.photo) ...[
                        Center(
                          child: ImagePickerField(
                            controller: _photoController,
                            label: 'Choose a post photo',
                            size: isWide ? 300 : 240,
                            shape: BoxShape.rectangle,
                            resolveDisplayUrl: (path) => Future.value(
                              ref
                                  .read(supabaseStorageServiceProvider)
                                  .getPublicUrl(
                                    bucket: StorageBucket.postPhotos,
                                    path: path,
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      TextFormField(
                        controller: _titleController,
                        maxLength: 160,
                        decoration: const InputDecoration(
                          labelText: 'Title (optional)',
                          hintText: 'Give your post a headline',
                          prefixIcon: Icon(Icons.title_rounded),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextFormField(
                        controller: _contentController,
                        minLines: 4,
                        maxLines: 10,
                        maxLength: 5000,
                        decoration: InputDecoration(
                          labelText: _postType == PostType.text
                              ? 'What would you like to share?'
                              : 'Caption (optional)',
                          hintText: _postType == PostType.text
                              ? 'Write an update for students and the community...'
                              : 'Add a little context to your photo...',
                          alignLabelWithHint: true,
                        ),
                        validator: (value) {
                          if (_postType == PostType.text &&
                              (value == null || value.trim().isEmpty)) {
                            return 'Write something before publishing.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _saving ? null : _publish,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                          label: Text(
                            _saving ? 'Publishing...' : 'Publish post',
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.navy,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) return;

    if (_postType == PostType.photo && !_photoController.hasLocalChange) {
      _showError('Choose a photo before publishing.');
      return;
    }

    final supabase = ref.read(supabaseProvider);
    final userId = supabase.auth.currentSession?.user.id;
    if (userId == null) {
      _showError('Your session expired. Sign in again to publish.');
      return;
    }

    setState(() => _saving = true);
    try {
      String? attachment;
      if (_postType == PostType.photo) {
        attachment = await _photoController.upload(
          ref: ref,
          bucket: StorageBucket.postPhotos,
          pathBuilder: () => StoragePath.postPhoto(
            userId,
            _photoController.pickedFileName ?? 'post.jpg',
          ),
        );
        if (attachment == null) {
          throw StateError('The selected photo was not uploaded.');
        }
      }

      await ref
          .read(postsProvider.notifier)
          .createPost(
            PostDraft(
              postType: _postType,
              title: _optionalText(_titleController.text),
              content: _optionalText(_contentController.text),
              attachment: attachment,
              subjectId: _subjectId,
              batch: _batch,
            ),
          );

      if (mounted) context.pop();
    } catch (error) {
      if (mounted) _showError('Could not publish post: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _optionalText(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
