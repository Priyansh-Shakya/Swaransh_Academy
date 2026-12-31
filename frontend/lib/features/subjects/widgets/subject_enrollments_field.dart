import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swaransh_academy/Core/enums/form_fields.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/Core/theme/app_spacing.dart';
import 'package:swaransh_academy/Core/theme/app_typography.dart';
import 'package:swaransh_academy/Core/utils/time_format.dart';
import 'package:swaransh_academy/Core/widgets/time_picker_field.dart';
import 'package:swaransh_academy/features/subjects/data/subjects_api_service.dart';
import 'package:swaransh_academy/features/subjects/domain/subject.dart';
import 'package:swaransh_academy/features/subjects/widgets/searchable_subject_dropdown.dart';

class SubjectEnrollmentsField extends ConsumerStatefulWidget {
  const SubjectEnrollmentsField({
    super.key,
    required this.value,
    required this.onChanged,
    this.editable = true,
    this.label = 'Subjects',
  });

  final List<SubjectEnrollment> value;
  final ValueChanged<List<SubjectEnrollment>> onChanged;
  final bool editable;
  final String label;

  @override
  ConsumerState<SubjectEnrollmentsField> createState() =>
      _SubjectEnrollmentsFieldState();
}

class _SubjectEnrollmentsFieldState
    extends ConsumerState<SubjectEnrollmentsField> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<SubjectEnrollment> get _enrollments {
    if (widget.value.isNotEmpty || !widget.editable) return widget.value;
    return const [SubjectEnrollment(clientId: 'initial-subject')];
  }

  void _addEnrollment() {
    widget.onChanged([
      ..._enrollments,
      SubjectEnrollment(
        clientId: DateTime.now().microsecondsSinceEpoch.toString(),
      ),
    ]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final enrollments = _enrollments;
    final subjectsAsync = widget.editable ? ref.watch(subjectsProvider) : null;
    final Widget enrollmentContent;
    if (widget.editable) {
      enrollmentContent = subjectsAsync!.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.label} could not be loaded: $error'),
            TextButton(
              onPressed: () => ref.invalidate(subjectsProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
        data: (subjects) => subjects.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No active subjects are configured. An admin must '
                      'set up the subject catalog before continuing.',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(subjectsProvider),
                      child: const Text('Refresh subjects'),
                    ),
                  ],
                ),
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final availableWidth = constraints.maxWidth.isFinite
                      ? constraints.maxWidth
                      : MediaQuery.sizeOf(context).width;
                  final cardWidth = availableWidth > AppSpacing.lg
                      ? availableWidth - AppSpacing.lg
                      : availableWidth;

                  return SingleChildScrollView(
                    controller: _scrollController,
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final entry in enrollments.indexed) ...[
                          SizedBox(
                            width: cardWidth,
                            child: _EnrollmentCard(
                              key: ValueKey(
                                entry.$2.clientId ??
                                    entry.$2.subjectId ??
                                    'subject-${entry.$1}',
                              ),
                              enrollment: entry.$2,
                              index: entry.$1,
                              subjects: subjects,
                              usedIds: enrollments
                                  .where(
                                    (item) =>
                                        item.subjectId != entry.$2.subjectId,
                                  )
                                  .map((item) => item.subjectId)
                                  .whereType<int>()
                                  .toSet(),
                              onChanged: (updated) {
                                final next = [...enrollments];
                                next[entry.$1] = updated;
                                widget.onChanged(next);
                              },
                              onRemove: enrollments.length > 1
                                  ? () => widget.onChanged([
                                      for (
                                        var i = 0;
                                        i < enrollments.length;
                                        i++
                                      )
                                        if (i != entry.$1) enrollments[i],
                                    ])
                                  : null,
                            ),
                          ),
                          if (entry.$1 < enrollments.length - 1)
                            const SizedBox(width: AppSpacing.md),
                        ],
                      ],
                    ),
                  );
                },
              ),
      );
    } else {
      enrollmentContent = _buildReadOnlyEnrollments(enrollments);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.label,
                  style: AppTypography.titleLarge.copyWith(
                    color: AppColors.gold,
                  ),
                ),
              ),
              if (widget.editable)
                IconButton(
                  tooltip: 'Add subject',
                  onPressed: subjectsAsync?.valueOrNull?.isEmpty == true
                      ? null
                      : _addEnrollment,
                  icon: const Icon(Icons.add_circle_outline),
                  color: AppColors.gold,
                ),
            ],
          ),
        ),
        enrollmentContent,
        if (widget.editable && enrollments.length > 1) ...[
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: Text(
              'Swipe to view other subjects',
              style: AppTypography.caption,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }

  Widget _buildReadOnlyEnrollments(List<SubjectEnrollment> enrollments) {
    if (enrollments.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(bottom: AppSpacing.md),
        child: Text('No subjects enrolled'),
      );
    }

    return Column(
      children: [
        for (final enrollment in enrollments)
          _EnrollmentCard(
            enrollment: enrollment,
            index: 0,
            subjects: const [],
            usedIds: const {},
            editable: false,
            onChanged: (_) {},
            onRemove: null,
          ),
      ],
    );
  }
}

class _EnrollmentCard extends StatelessWidget {
  const _EnrollmentCard({
    super.key,
    required this.enrollment,
    required this.index,
    required this.subjects,
    required this.usedIds,
    required this.onChanged,
    required this.onRemove,
    this.editable = true,
  });

  final SubjectEnrollment enrollment;
  final int index;
  final List<Subject> subjects;
  final Set<int> usedIds;
  final ValueChanged<SubjectEnrollment> onChanged;
  final VoidCallback? onRemove;
  final bool editable;

  @override
  Widget build(BuildContext context) {
    if (!editable) {
      final time = [
        if (enrollment.batch.isNotEmpty) enrollment.batch,
        if (enrollment.startTime.isNotEmpty || enrollment.endTime.isNotEmpty)
          '${formatTime12Hour(enrollment.startTime)}–${formatTime12Hour(enrollment.endTime)}',
      ].join(' · ');
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(enrollment.subjectName),
        subtitle: Text(time.isEmpty ? 'Schedule not set' : time),
        trailing: Text('₹${(enrollment.fee ?? 0).toStringAsFixed(0)}'),
      );
    }

    final resolvedSubjectId =
        enrollment.subjectId ??
        subjects
            .where((subject) => subject.name == enrollment.subjectName)
            .firstOrNull
            ?.id;
    final available = subjects.where(
      (subject) =>
          subject.id == resolvedSubjectId || !usedIds.contains(subject.id),
    );
    final fieldId =
        enrollment.clientId ?? enrollment.subjectId?.toString() ?? '$index';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Enrollment ${index + 1}',
                  style: AppTypography.bodyLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (onRemove != null)
                IconButton(
                  tooltip: 'Remove subject',
                  onPressed: onRemove,
                  icon: const Icon(Icons.remove_circle_outline),
                  color: AppColors.textSecondary,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SearchableSubjectDropdown(
            subjects: available.toList(),
            selectedSubjectId: resolvedSubjectId,
            label: 'Subject *',
            onChanged: (id) {
              final selected = subjects
                  .where((subject) => subject.id == id)
                  .firstOrNull;
              onChanged(
                enrollment.copyWith(
                  subjectId: id,
                  subjectName: selected?.name ?? '',
                  clearSubject: id == null,
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            initialValue: enrollment.batch.isEmpty ? null : enrollment.batch,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.normal,
            ),
            decoration: const InputDecoration(labelText: 'Batch *'),
            items: AppOptions.batch
                .map(
                  (batch) => DropdownMenuItem(
                    value: batch.value,
                    child: Text(batch.label),
                  ),
                )
                .toList(),
            onChanged: (batch) =>
                onChanged(enrollment.copyWith(batch: batch ?? '')),
          ),
          const SizedBox(height: AppSpacing.md),
          TimePickerField(
            key: ValueKey('subject-$fieldId-start'),
            label: 'Start time *',
            value: enrollment.startTime,
            onChanged: (time) =>
                onChanged(enrollment.copyWith(startTime: time)),
          ),
          const SizedBox(height: AppSpacing.md),
          TimePickerField(
            key: ValueKey('subject-$fieldId-end'),
            label: 'End time *',
            value: enrollment.endTime,
            onChanged: (time) => onChanged(enrollment.copyWith(endTime: time)),
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: ValueKey('subject-$fieldId-fee'),
            initialValue: enrollment.fee?.toString() ?? '',
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Fee (₹) *'),
            onChanged: (fee) => onChanged(
              enrollment.copyWith(
                fee: double.tryParse(fee),
                clearFee: fee.trim().isEmpty,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
