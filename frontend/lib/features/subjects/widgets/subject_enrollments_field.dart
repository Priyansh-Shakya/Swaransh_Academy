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

class SubjectEnrollmentsField extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    if (!editable) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(),
          if (value.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.sm),
              child: Text('No subjects enrolled'),
            ),
          ...value.indexed.map(
            (entry) => _EnrollmentCard(
              enrollment: entry.$2,
              index: entry.$1,
              subjects: const [],
              usedIds: const {},
              editable: false,
              onChanged: (_) {},
              onRemove: () {},
            ),
          ),
        ],
      );
    }
    final subjectsAsync = ref.watch(subjectsProvider);
    return subjectsAsync.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
      error: (error, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text('$label could not be loaded: $error'),
          ),
          TextButton(
            onPressed: () => ref.invalidate(subjectsProvider),
            child: const Text('Retry'),
          ),
        ],
      ),
      data: (subjects) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            onAdd: subjects.isEmpty
                ? null
                : () => onChanged([...value, const SubjectEnrollment()]),
          ),
          if (subjects.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.sm),
              child: Text('No active subjects are configured.'),
            ),
          if (value.isNotEmpty)
            _EnrollmentCardsList(
              value: value,
              subjects: subjects,
              editable: editable,
              onChanged: onChanged,
            ),
        ],
      ),
    );
  }

  Widget _sectionHeader({VoidCallback? onAdd}) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: AppTypography.titleLarge.copyWith(color: AppColors.gold),
        ),
      ),
      if (editable)
        IconButton.filled(
          tooltip: 'Add subject',
          onPressed: onAdd,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.gold,
            foregroundColor: AppColors.textOnGold,
            disabledBackgroundColor: AppColors.ivoryDeep,
            disabledForegroundColor: AppColors.textSecondary,
          ),
          icon: const Icon(Icons.add),
        ),
    ],
  );
}

class _EnrollmentCardsList extends StatefulWidget {
  const _EnrollmentCardsList({
    required this.value,
    required this.subjects,
    required this.editable,
    required this.onChanged,
  });

  final List<SubjectEnrollment> value;
  final List<Subject> subjects;
  final bool editable;
  final ValueChanged<List<SubjectEnrollment>> onChanged;

  @override
  State<_EnrollmentCardsList> createState() => _EnrollmentCardsListState();
}

class _EnrollmentCardsListState extends State<_EnrollmentCardsList> {
  final _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant _EnrollmentCardsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value.length > oldWidget.value.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients) return;
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final cardWidth = (constraints.maxWidth - AppSpacing.md)
          .clamp(0.0, 360.0)
          .toDouble();
      return SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final entry in widget.value.indexed) ...[
              SizedBox(
                width: cardWidth,
                child: _EnrollmentCard(
                  enrollment: entry.$2,
                  index: entry.$1,
                  subjects: widget.subjects,
                  usedIds: widget.value
                      .where(
                        (enrollment) =>
                            enrollment.subjectId != entry.$2.subjectId,
                      )
                      .map((enrollment) => enrollment.subjectId)
                      .whereType<int>()
                      .toSet(),
                  editable: widget.editable,
                  onChanged: (updated) {
                    final next = [...widget.value];
                    next[entry.$1] = updated;
                    widget.onChanged(next);
                  },
                  onRemove: () => widget.onChanged([
                    for (var i = 0; i < widget.value.length; i++)
                      if (i != entry.$1) widget.value[i],
                  ]),
                ),
              ),
              if (entry.$1 != widget.value.length - 1)
                const SizedBox(width: AppSpacing.md),
            ],
          ],
        ),
      );
    },
  );
}

class _EnrollmentCard extends StatelessWidget {
  const _EnrollmentCard({
    required this.enrollment,
    required this.index,
    required this.subjects,
    required this.usedIds,
    required this.editable,
    required this.onChanged,
    required this.onRemove,
  });

  final SubjectEnrollment enrollment;
  final int index;
  final List<Subject> subjects;
  final Set<int> usedIds;
  final bool editable;
  final ValueChanged<SubjectEnrollment> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final resolvedSubjectId =
        enrollment.subjectId ??
        subjects
            .where((subject) => subject.name == enrollment.subjectName)
            .firstOrNull
            ?.id;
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

    return Card(
      margin: const EdgeInsets.only(top: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: SearchableSubjectDropdown(
                    subjects: subjects
                        .where(
                          (subject) =>
                              subject.id == resolvedSubjectId ||
                              !usedIds.contains(subject.id),
                        )
                        .toList(),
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
                ),
                IconButton(
                  tooltip: 'Remove subject',
                  onPressed: onRemove,
                  icon: const Icon(Icons.remove_circle_outline),
                  color: AppColors.error,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: enrollment.batch.isEmpty ? null : enrollment.batch,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textPrimary,
              ),
              dropdownColor: AppColors.surface,
              decoration: const InputDecoration(
                labelText: 'Batch *',
                filled: true,
                fillColor: AppColors.surface,
              ),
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
              label: 'Start time *',
              value: enrollment.startTime,
              onChanged: (time) =>
                  onChanged(enrollment.copyWith(startTime: time)),
            ),
            const SizedBox(height: AppSpacing.md),
            TimePickerField(
              label: 'End time *',
              value: enrollment.endTime,
              onChanged: (time) =>
                  onChanged(enrollment.copyWith(endTime: time)),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              key: ValueKey('subject-$index-fee'),
              initialValue: enrollment.fee?.toString() ?? '',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Fee (₹) *',
                filled: true,
                fillColor: AppColors.surface,
              ),
              onChanged: (fee) => onChanged(
                enrollment.copyWith(
                  fee: double.tryParse(fee),
                  clearFee: fee.trim().isEmpty,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
