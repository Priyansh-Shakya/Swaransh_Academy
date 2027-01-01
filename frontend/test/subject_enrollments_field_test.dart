import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/Core/theme/app_typography.dart';
import 'package:swaransh_academy/Core/widgets/time_picker_field.dart';
import 'package:swaransh_academy/features/subjects/data/subjects_api_service.dart';
import 'package:swaransh_academy/features/subjects/domain/subject.dart';
import 'package:swaransh_academy/features/subjects/widgets/subject_enrollments_field.dart';

void main() {
  testWidgets('adds vertically arranged enrollments from the section header', (
    tester,
  ) async {
    var enrollments = <SubjectEnrollment>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subjectsProvider.overrideWith(
            (ref) async => const [Subject(id: 1, name: 'Violin')],
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Center(
                child: SizedBox(
                  width: 360,
                  child: StatefulBuilder(
                    builder: (context, setState) => SubjectEnrollmentsField(
                      value: enrollments,
                      onChanged: (value) => setState(() => enrollments = value),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final title = tester.widget<Text>(find.text('Subjects'));
    expect(title.style?.fontSize, AppTypography.titleLarge.fontSize);
    expect(title.style?.color, AppColors.gold);
    expect(enrollments, isEmpty);
    expect(find.byTooltip('Add subject'), findsOneWidget);
    expect(find.text('Add subject'), findsNothing);
    expect(find.byType(TimePickerField), findsNothing);

    await tester.tap(find.byTooltip('Add subject'));
    await tester.pumpAndSettle();
    expect(enrollments, hasLength(1));
    expect(find.text('Subject *'), findsOneWidget);
    expect(find.byType(TimePickerField), findsNWidgets(2));

    final batchDropdown = tester.widget<DropdownButton<String>>(
      find.descendant(
        of: find.byType(DropdownButtonFormField<String>),
        matching: find.byType(DropdownButton<String>),
      ),
    );
    expect(batchDropdown.style?.color, AppColors.navy);
    expect(batchDropdown.dropdownColor, AppColors.surface);
    final batchField = tester.widget<DropdownButtonFormField<String>>(
      find.byType(DropdownButtonFormField<String>),
    );
    expect(batchField.decoration.fillColor, AppColors.surface);

    final subjectSearch = find.byType(TextField).first;
    await tester.ensureVisible(subjectSearch);
    await tester.tap(subjectSearch);
    await tester.enterText(subjectSearch, 'iol');
    await tester.pumpAndSettle();
    expect(find.text('Violin'), findsOneWidget);
    await tester.tap(find.text('Violin').last);
    await tester.pumpAndSettle();
    expect(enrollments.single.subjectId, 1);

    final startTime = find.text('Select time').first;
    await tester.ensureVisible(startTime);
    await tester.tap(startTime);
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();

    final addButton = find.byTooltip('Add subject');
    await tester.ensureVisible(addButton);
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    expect(enrollments, hasLength(2));
    expect(find.byTooltip('Remove subject'), findsNWidgets(2));
    final horizontalScroll = find.byWidgetPredicate(
      (widget) =>
          widget is SingleChildScrollView &&
          widget.scrollDirection == Axis.horizontal,
    );
    expect(horizontalScroll, findsOneWidget);
    final viewport = tester.getRect(horizontalScroll);
    final newCardRemoveButton = tester.getCenter(
      find.byTooltip('Remove subject').last,
    );
    expect(
      newCardRemoveButton.dx,
      inInclusiveRange(viewport.left, viewport.right),
    );
  });

  testWidgets('read-only subject sections keep the gold heading', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SubjectEnrollmentsField(
            value: [],
            editable: false,
            onChanged: _ignore,
          ),
        ),
      ),
    );

    final title = tester.widget<Text>(find.text('Subjects'));
    expect(title.style?.color, AppColors.gold);
    expect(find.byTooltip('Add subject'), findsNothing);
  });

  testWidgets('typing zero in a fee field keeps focus in that field', (
    tester,
  ) async {
    var enrollments = const [
      SubjectEnrollment(subjectId: 1, subjectName: 'Violin', fee: 100),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subjectsProvider.overrideWith(
            (ref) async => const [Subject(id: 1, name: 'Violin')],
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (context, setState) => SubjectEnrollmentsField(
                  value: enrollments,
                  onChanged: (value) => setState(() => enrollments = value),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final feeField = find.byKey(const ValueKey('subject-0-fee'));
    await tester.ensureVisible(feeField);
    await tester.tap(feeField);
    await tester.enterText(feeField, '0');
    await tester.pumpAndSettle();

    expect(enrollments.single.fee, 0);
    final editableText = tester.widget<EditableText>(
      find.descendant(of: feeField, matching: find.byType(EditableText)),
    );
    expect(editableText.controller.text, '0');
    expect(editableText.focusNode.hasFocus, isTrue);
  });

  testWidgets('explains an empty subject catalog instead of a dead dropdown', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [subjectsProvider.overrideWith((ref) async => const [])],
        child: const MaterialApp(
          home: Scaffold(
            body: SubjectEnrollmentsField(value: [], onChanged: _ignore),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('No active subjects are configured'),
      findsOneWidget,
    );
    expect(
      tester.widget<IconButton>(find.byType(IconButton)).onPressed,
      isNull,
    );
  });
}

void _ignore(List<SubjectEnrollment> _) {}
