import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/features/courses/domain/course.dart';
import 'package:swaransh_academy/features/courses/presentation/widgets/course_card.dart';

void main() {
  testWidgets('capitalizes course tags with consistent chip colors', (
    tester,
  ) async {
    const course = Course(
      id: 1,
      courseName: 'Music course',
      duration: '1 year',
      fees: 1000,
      mode: 'hybrid',
      tag: 'instrumental',
      mapsToDepartment: 'music_video_production',
      mapsToSubject: 'Piano',
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: CourseCard(course: course, onTap: () {}),
          ),
        ),
      ),
    );

    expect(find.text('Music Video Production'), findsOneWidget);
    expect(find.text('Instrumental'), findsOneWidget);
    expect(find.text('Hybrid'), findsOneWidget);
    expect(course.tag, 'instrumental');
    expect(course.mode, 'hybrid');

    final tagContainers = tester.widgetList<Container>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).gradient != null &&
            (widget.decoration! as BoxDecoration).borderRadius != null,
      ),
    );
    expect(tagContainers, hasLength(3));
    for (final container in tagContainers) {
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.gradient, isA<LinearGradient>());
      expect((decoration.gradient! as LinearGradient).colors, [
        AppColors.ivory,
        AppColors.success.withValues(alpha: 0.18),
      ]);
    }
  });
}
