import 'package:flutter/material.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/Core/theme/app_spacing.dart';
import 'package:swaransh_academy/features/subjects/domain/subject.dart';

class SearchableSubjectDropdown extends StatefulWidget {
  const SearchableSubjectDropdown({
    super.key,
    required this.subjects,
    required this.selectedSubjectId,
    required this.onChanged,
    required this.label,
  });

  final List<Subject> subjects;
  final int? selectedSubjectId;
  final ValueChanged<int?> onChanged;
  final String label;

  @override
  State<SearchableSubjectDropdown> createState() =>
      _SearchableSubjectDropdownState();
}

class _SearchableSubjectDropdownState extends State<SearchableSubjectDropdown> {
  Subject? get _selectedSubject {
    for (final subject in widget.subjects) {
      if (subject.id == widget.selectedSubjectId) return subject;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final selectedSubject = _selectedSubject;
    final textStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
      color: AppColors.navy,
      fontWeight: FontWeight.normal,
    );

    return Autocomplete<Subject>(
      initialValue: TextEditingValue(text: selectedSubject?.name ?? ''),
      displayStringForOption: (subject) => subject.name,
      optionsBuilder: (value) {
        final query = value.text.trim().toLowerCase();
        return widget.subjects.where(
          (subject) => subject.name.toLowerCase().contains(query),
        );
      },
      onSelected: (subject) => widget.onChanged(subject.id),
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) =>
          TextField(
            controller: controller,
            focusNode: focusNode,
            style: textStyle,
            decoration: InputDecoration(
              labelText: widget.label,
              hintText: 'Search subjects',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: selectedSubject == null
                  ? null
                  : IconButton(
                      tooltip: 'Clear subject',
                      onPressed: () {
                        controller.clear();
                        widget.onChanged(null);
                      },
                      icon: const Icon(Icons.clear),
                    ),
            ),
            onChanged: (query) {
              if (selectedSubject != null &&
                  query.trim().toLowerCase() !=
                      selectedSubject.name.toLowerCase()) {
                widget.onChanged(null);
              }
            },
            onSubmitted: (_) => onFieldSubmitted(),
          ),
      optionsViewBuilder: (context, onSelected, options) => Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240),
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            shrinkWrap: true,
            children: [
              for (final subject in options)
                ListTile(
                  title: Text(subject.name, style: textStyle),
                  onTap: () => onSelected(subject),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
