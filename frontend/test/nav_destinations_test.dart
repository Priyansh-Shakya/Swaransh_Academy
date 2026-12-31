import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/Core/auth/user_role.dart';
import 'package:swaransh_academy/features/navigation/presentation/nav_destinations.dart';

void main() {
  test('feed is first and courses is second for every role', () {
    expect(kAllDestinations[0].path, '/feed');
    expect(kAllDestinations[1].path, '/home');

    for (final role in UserRole.values) {
      final paths = destinationsForRole(
        role,
      ).map((destination) => destination.path);
      expect(paths, contains('/feed'));
      expect(paths, contains('/home'));
    }
  });

  test('students do not get the admission navigation destination', () {
    final studentPaths = destinationsForRole(
      UserRole.student,
    ).map((destination) => destination.path);

    expect(studentPaths, isNot(contains('/admission')));
    expect(studentPaths, contains('/home'));
    expect(studentPaths, contains('/profile'));
  });

  test('guests and admins retain the admission destination', () {
    for (final role in [UserRole.guest, UserRole.admin]) {
      final paths = destinationsForRole(
        role,
      ).map((destination) => destination.path);
      expect(paths, contains('/admission'));
    }
  });
}
