import 'package:flutter/material.dart';

import '../../../Core/auth/user_role.dart';

/// One destination list, used to build BOTH the bottom nav bar (Android)
/// and the nav rail (Windows) - so they can never drift out of sync.
///
/// `/admission` is available to guests who can apply and admins who review
/// submitted forms. Students do not get an admission navigation entry.
class NavDestination {
  const NavDestination({
    required this.path,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.roles,
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Set<UserRole> roles;
}

const List<NavDestination> kAllDestinations = [
  NavDestination(
    path: '/feed',
    label: 'Feed',
    icon: Icons.dynamic_feed_outlined,
    selectedIcon: Icons.dynamic_feed,
    roles: {UserRole.student},
  ),
  NavDestination(
    path: '/home',
    label: 'Courses',
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book_outlined,
    roles: {UserRole.guest, UserRole.student, UserRole.admin},
  ),
  NavDestination(
    path: '/students',
    label: 'Students',
    icon: Icons.groups_outlined,
    selectedIcon: Icons.groups,
    roles: {
      UserRole.admin,
    }, //! ONLY FOR ADMINS {UserRole.student, UserRole.admin},
  ),
  NavDestination(
    path: '/admission',
    label: 'Admission',
    icon: Icons.assignment_outlined,
    selectedIcon: Icons.assignment,
    roles: {UserRole.guest, UserRole.admin},
  ),
  NavDestination(
    path: '/profile',
    label: 'Profile',
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
    roles: {UserRole.student},
  ),
  NavDestination(
    path: '/statistics',
    label: 'Stats',
    icon: Icons.query_stats_outlined,
    selectedIcon: Icons.query_stats,
    roles: {UserRole.admin},
  ),
  NavDestination(
    path: '/settings',
    label: 'Settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
    roles: {UserRole.guest, UserRole.student, UserRole.admin},
  ),
];

List<NavDestination> destinationsForRole(UserRole role) {
  final destinations = kAllDestinations
      .where((destination) => destination.roles.contains(role))
      .toList();

  if (role == UserRole.admin) {
    final adminDestinations = destinations
        .map(
          (destination) => destination.path == '/home'
              ? NavDestination(
                  path: destination.path,
                  label: 'Home',
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home,
                  roles: destination.roles,
                )
              : destination,
        )
        .toList();
    const adminOrder = [
      '/home',
      '/admission',
      '/students',
      '/statistics',
      '/settings',
    ];
    adminDestinations.sort(
      (first, second) => adminOrder
          .indexOf(first.path)
          .compareTo(adminOrder.indexOf(second.path)),
    );
    return adminDestinations;
  }

  return destinations;
}

int branchIndexForDestination(NavDestination destination) => kAllDestinations
    .indexWhere((candidate) => candidate.path == destination.path);

String defaultDestinationForRole(UserRole role) =>
    role == UserRole.student ? '/feed' : '/home';
