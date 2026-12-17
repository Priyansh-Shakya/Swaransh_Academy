import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swaransh_academy/Core/local_storage/shared_pref.dart';
import 'package:swaransh_academy/Core/local_storage/web_session_storage.dart';
import 'package:swaransh_academy/features/auth/data/provider.dart';
import 'package:swaransh_academy/features/auth/data/users_api_service.dart';
import 'package:swaransh_academy/features/auth/presentation/widgets/adminCodePannel.dart';
import 'package:swaransh_academy/features/role_select/presentation/selectedRoleprovider.dart';

import '../../../Core/auth/auth_notifier.dart';
import '../../../Core/auth/user_role.dart';
import '../../../Core/theme/app_colors.dart';
import '../../../Core/theme/app_spacing.dart';
import '../../../Core/theme/app_typography.dart';
import '../../../Core/theme/staff_line_divider.dart';

class RoleSelectPage extends ConsumerWidget {
  const RoleSelectPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    // Show loading spinner while AuthNotifier is resolving initial session
    if (authState.isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.ivory,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.navy),
        ),
      );
    }

    final currentRole = ref.watch(currentRoleProvider);
    final isSignedIn = ref.watch(isSignedInProvider);
    debugPrint("ROLE SELECT PAGE: isSignedIn = $isSignedIn, currentRole = $currentRole");

    // Check if returning from Web Google OAuth needing post-auth Admin Password Verification
    if (isSignedIn) {
      final pendingAdminPrompt = LocalStoragePref.pref.getBool('pending_admin_prompt') ?? false;
      if (pendingAdminPrompt && currentRole != UserRole.admin) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          LocalStoragePref.pref.remove('pending_admin_prompt');
          if (!context.mounted) return;
          final code = await showDialog<String>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => const AdminCodeDialog(),
          );
          if (code != null && code.isNotEmpty && context.mounted) {
            try {
              final isVerified = await ref.read(usersApiServiceProvider).verifyAdmin(code);
              if (isVerified && context.mounted) {
                await ref.read(authProvider.notifier).refreshRole();
                context.go('/home');
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Incorrect Admin Password'),
                    backgroundColor: Color(0xFFC1473B),
                  ),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Verification error: $e'),
                    backgroundColor: const Color(0xFFC1473B),
                  ),
                );
              }
            }
          }
        });
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            context.go('/home');
          }
        });
      }
    }

    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 700;

            final innerContent = Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/app_logo.png',
                    width: isWide ? 90 : 120,
                    height: isWide ? 90 : 120,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Swaransh Academy',
                    style: AppTypography.headlineLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'How would you like to continue?',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const StaffLineDivider(width: 56),
                  const SizedBox(height: AppSpacing.lg),
                  _RoleCard(
                    icon: Icons.explore_outlined,
                    iconColor: AppColors.deptActing,
                    title: 'Explore as Guest',
                    subtitle:
                        'Browse courses and academy info without signing in.',
                    onTap: () {
                      ref.read(selectedRoleProvider.notifier).state =
                          UserRole.guest;
                      WebSessionStorage.setItem('pending_role', 'guest');
                      WebSessionStorage.removeItem('pending_admin_prompt');
                      context.go('/home');
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _RoleCard(
                    icon: Icons.school_outlined,
                    iconColor: AppColors.gold,
                    title: "I'm a Student",
                    subtitle:
                        'Sign in to view your profile, fees, and fellow students.',
                    onTap: () {
                      ref.read(selectedRoleProvider.notifier).state =
                          UserRole.student;
                      WebSessionStorage.setItem('pending_role', 'student');
                      WebSessionStorage.removeItem('pending_admin_prompt');
                      context.push('/auth');
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _RoleCard(
                    icon: Icons.admin_panel_settings_outlined,
                    iconColor: AppColors.navy,
                    title: 'Admin Access',
                    subtitle:
                        'Manage students, admissions, and academy settings.',
                    onTap: () async {
                      final code = await showDialog<String>(
                        context: context,
                        barrierDismissible: false,
                        builder: (ctx) => const AdminCodeDialog(),
                      );
                      if (code != null && code.isNotEmpty && context.mounted) {
                        ref.read(selectedRoleProvider.notifier).state =
                            UserRole.admin;
                        ref.read(pendingAdminCodeProvider.notifier).state = code;
                        WebSessionStorage.setItem('pending_admin_code', code);
                        WebSessionStorage.setItem('pending_role', 'admin');
                        context.push('/auth');
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Your role is verified automatically after sign-in.',
                    style: AppTypography.caption,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );

            if (isWide) {
              return Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 600),
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.xl,
                    horizontal: AppSpacing.lg,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.divider),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 32,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(child: innerContent),
                ),
              );
            }

            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(child: innerContent),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTypography.titleLarge),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTypography.bodySmall),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
