import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swaransh_academy/Core/enums/form_fields.dart';
import 'package:swaransh_academy/Core/utils/time_format.dart';
import 'package:swaransh_academy/features/subjects/data/subjects_api_service.dart';
import 'package:swaransh_academy/features/subjects/domain/subject.dart';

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
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          if (value.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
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
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label could not be loaded: $error'),
          TextButton(
            onPressed: () => ref.invalidate(subjectsProvider),
            child: const Text('Retry'),
          ),
        ],
      ),
      data: (subjects) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          ...value.indexed.map(
            (entry) => _EnrollmentCard(
              enrollment: entry.$2,
              index: entry.$1,
              subjects: subjects,
              usedIds: value
                  .where(
                    (enrollment) => enrollment.subjectId != entry.$2.subjectId,
                  )
                  .map((enrollment) => enrollment.subjectId)
                  .whereType<int>()
                  .toSet(),
              editable: editable,
              onChanged: (updated) {
                final next = [...value];
                next[entry.$1] = updated;
                onChanged(next);
              },
              onRemove: () => onChanged([
                for (var i = 0; i < value.length; i++)
                  if (i != entry.$1) value[i],
              ]),
            ),
          ),
          if (editable)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () =>
                    onChanged([...value, const SubjectEnrollment()]),
                icon: const Icon(Icons.add),
                label: const Text('Add subject'),
              ),
            ),
        ],
      ),
    );
  }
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
    final available = subjects.where(
      (subject) =>
          subject.id == resolvedSubjectId || !usedIds.contains(subject.id),
    );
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
      margin: const EdgeInsets.only(top: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: resolvedSubjectId,
                    decoration: const InputDecoration(labelText: 'Subject *'),
                    items: available
                        .map(
                          (subject) => DropdownMenuItem(
                            value: subject.id,
                            child: Text(subject.name),
                          ),
                        )
                        .toList(),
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
                ),
              ],
            ),
            DropdownButtonFormField<String>(
              initialValue: enrollment.batch.isEmpty ? null : enrollment.batch,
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
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: ValueKey(
                      'subject-$index-start-${enrollment.startTime}',
                    ),
                    initialValue: enrollment.startTime,
                    decoration: const InputDecoration(
                      labelText: 'Start time *',
                      hintText: 'HH:mm',
                    ),
                    onChanged: (time) =>
                        onChanged(enrollment.copyWith(startTime: time)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    key: ValueKey('subject-$index-end-${enrollment.endTime}'),
                    initialValue: enrollment.endTime,
                    decoration: const InputDecoration(
                      labelText: 'End time *',
                      hintText: 'HH:mm',
                    ),
                    onChanged: (time) =>
                        onChanged(enrollment.copyWith(endTime: time)),
                  ),
                ),
              ],
            ),
            TextFormField(
              key: ValueKey('subject-$index-fee-${enrollment.fee}'),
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
      ),
    );
  }
}
