import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/Core/theme/app_typography.dart';
import 'package:swaransh_academy/features/subjects/data/subjects_api_service.dart';
import 'package:swaransh_academy/features/subjects/domain/subject.dart';
import 'package:swaransh_academy/features/subjects/widgets/subject_enrollments_field.dart';

void main() {
  testWidgets('starts with an enrollment and adds horizontal subject cards', (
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
            body: Center(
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
    );
    await tester.pumpAndSettle();

    final title = tester.widget<Text>(find.text('Subjects'));
    expect(title.style?.fontSize, AppTypography.titleLarge.fontSize);
    expect(title.style?.color, AppColors.gold);
    expect(find.text('Enrollment 1'), findsOneWidget);
    expect(find.text('Subject *'), findsOneWidget);
    expect(find.byTooltip('Add subject'), findsOneWidget);
    final batchDropdown = tester.widget<DropdownButton<String>>(
      find.descendant(
        of: find.byType(DropdownButtonFormField<String>),
        matching: find.byType(DropdownButton<String>),
      ),
    );
    expect(batchDropdown.style?.color, AppColors.navy);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is SingleChildScrollView &&
            widget.scrollDirection == Axis.horizontal,
      ),
      findsOneWidget,
    );

    final subjectSearch = find.byType(TextField).first;
    await tester.tap(subjectSearch);
    await tester.enterText(subjectSearch, 'iol');
    await tester.pumpAndSettle();
    expect(find.text('Violin'), findsOneWidget);
    await tester.tap(find.text('Violin').last);
    await tester.pumpAndSettle();
    expect(enrollments.single.subjectId, 1);

    await tester.tap(find.text('Select time').first);
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add subject'));
    await tester.pumpAndSettle();

    expect(enrollments, hasLength(2));
    expect(find.text('Enrollment 2'), findsOneWidget);
    expect(find.byTooltip('Remove subject'), findsNWidgets(2));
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
