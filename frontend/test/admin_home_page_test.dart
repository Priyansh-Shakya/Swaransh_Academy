import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/Core/auth/auth_notifier.dart';
import 'package:swaransh_academy/Core/auth/user_role.dart';
import 'package:swaransh_academy/features/home/presentation/home_page.dart';

void main() {
  testWidgets('admin home displays the four navigation cards', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [currentRoleProvider.overrideWithValue(UserRole.admin)],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hello, Admin'), findsOneWidget);
    expect(find.text('Manage your academy from one place.'), findsOneWidget);
    expect(find.text('Feed'), findsOneWidget);
    expect(find.text('Courses'), findsOneWidget);
    expect(find.text('Students'), findsOneWidget);
    expect(find.text('Statistics'), findsOneWidget);
  });
}
