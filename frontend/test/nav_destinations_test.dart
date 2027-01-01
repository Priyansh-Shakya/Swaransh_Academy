import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/Core/auth/user_role.dart';
import 'package:swaransh_academy/features/navigation/presentation/nav_destinations.dart';

void main() {
  test('navigation paths stay aligned with the router branch order', () {
    expect(kAllDestinations[0].path, '/feed');
    expect(kAllDestinations[1].path, '/home');
    expect(kAllDestinations[5].path, '/statistics');
    expect(kAllDestinations[6].path, '/settings');
  });

  test('guests start at Courses and do not have a Feed destination', () {
    final paths = destinationsForRole(
      UserRole.guest,
    ).map((destination) => destination.path);

    expect(defaultDestinationForRole(UserRole.guest), '/home');
    expect(paths.first, '/home');
    expect(paths, isNot(contains('/feed')));
    expect(paths, contains('/home'));
  });

  test('students keep Feed first and Courses available', () {
    final destinations = destinationsForRole(UserRole.student);

    expect(defaultDestinationForRole(UserRole.student), '/feed');
    expect(destinations.first.path, '/feed');
    expect(
      destinations.map((destination) => destination.path),
      containsAll(['/feed', '/home']),
    );
    expect(destinations.first.label, 'Feed');
    expect(
      destinations
          .firstWhere((destination) => destination.path == '/home')
          .label,
      'Courses',
    );
  });

  test('admins get Home first and use its dashboard for Feed and Courses', () {
    final destinations = destinationsForRole(UserRole.admin);
    final paths = destinations.map((destination) => destination.path).toList();

    expect(defaultDestinationForRole(UserRole.admin), '/home');
    expect(destinations.first.path, '/home');
    expect(destinations.first.label, 'Home');
    expect(paths, isNot(contains('/feed')));
    expect(paths, contains('/home'));
    expect(paths, contains('/statistics'));
    expect(paths.indexOf('/statistics'), lessThan(paths.indexOf('/settings')));
    expect(paths, [
      '/home',
      '/admission',
      '/students',
      '/statistics',
      '/settings',
    ]);
    expect(paths.where((path) => path == '/home'), hasLength(1));
    expect(
      branchIndexForDestination(destinations.first),
      kAllDestinations.indexWhere((destination) => destination.path == '/home'),
    );
    expect(
      destinations.map(branchIndexForDestination),
      everyElement(greaterThanOrEqualTo(0)),
    );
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
    final guestPaths = destinationsForRole(
      UserRole.guest,
    ).map((destination) => destination.path);
    final adminPaths = destinationsForRole(
      UserRole.admin,
    ).map((destination) => destination.path);

    expect(guestPaths, contains('/admission'));
    expect(adminPaths, contains('/admission'));
  });
}
