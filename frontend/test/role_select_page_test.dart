import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/Core/auth/auth_notifier.dart';
import 'package:swaransh_academy/Core/auth/auth_user.dart';
import 'package:swaransh_academy/features/role_select/presentation/role_select_page.dart';

void main() {
  testWidgets('Settings role change remains usable while auth is loading', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(_PendingAuthNotifier.new)],
        child: const MaterialApp(home: RoleSelectPage(allowRoleChange: true)),
      ),
    );
    await tester.pump();

    expect(find.text('How would you like to continue?'), findsOneWidget);
    expect(find.text('Explore as Guest'), findsOneWidget);
    expect(find.text("I'm a Student"), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}

class _PendingAuthNotifier extends AuthNotifier {
  @override
  Future<AppUser> build() => Completer<AppUser>().future;
}
