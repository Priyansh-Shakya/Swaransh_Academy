import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swaransh_academy/Core/local_storage/shared_pref.dart';
import 'package:swaransh_academy/Core/local_storage/web_session_storage.dart';
import 'package:swaransh_academy/Core/service/api_exceptions.dart';
import 'package:swaransh_academy/features/auth/data/provider.dart';
import 'package:swaransh_academy/features/auth/data/users_api_service.dart';
import 'package:swaransh_academy/features/auth/presentation/widgets/adminCodePannel.dart';
import 'package:swaransh_academy/features/role_select/presentation/selectedRoleprovider.dart';

import '../../../Core/auth/auth_notifier.dart';
import '../../../Core/auth/user_role.dart';
import '../../../Core/theme/app_colors.dart';
import '../../../Core/theme/app_spacing.dart';
import '../../../Core/theme/app_typography.dart';
import 'widgets/google_logo.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.onSuccess});

  /// Called after auth + role verification completes successfully.
  /// Defaults to context.go('/home') if null.
  final VoidCallback? onSuccess;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _busy = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  void _toggleMode() {
    setState(() {
      _isSignUp = !_isSignUp;
      _formKey.currentState?.reset();
    });
  }

  Future<void> _submitEmail() async {
    debugPrint(
      "Name ${_nameCtrl.text} , email ${_emailCtrl.text} , pass ${_passwordCtrl.text}",
    );
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);

    final selectedRole = ref.read(selectedRoleProvider);
    ref.read(authProvider.notifier).authFlowInProgress = true;

    try {
      // If Admin role was chosen, prompt for code if not collected yet
      if (selectedRole == UserRole.admin) {
        var code = ref.read(pendingAdminCodeProvider) ??
            WebSessionStorage.getItem('pending_admin_code');
        if (code == null || code.isEmpty) {
          final enteredCode = await showDialog<String>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => const AdminCodeDialog(),
          );
          if (enteredCode == null || enteredCode.isEmpty) {
            if (mounted) setState(() => _busy = false);
            return;
          }
          ref.read(pendingAdminCodeProvider.notifier).state = enteredCode;
          WebSessionStorage.setItem('pending_admin_code', enteredCode);
        }
      }

      if (_isSignUp) {
        ref.read(authProvider.notifier).handlingSignUp = true;

        final role = selectedRole?.name ?? UserRole.guest.name;
        debugPrint("Signing UP ...");
        await ref
            .read(authProvider.notifier)
            .signUpWithEmail(
              _emailCtrl.text.trim(),
              _passwordCtrl.text,
              _nameCtrl.text.trim(),
              role,
            );
        if (!mounted) return;

        await ref.read(authProvider.notifier).refreshRole();
        ref.read(authProvider.notifier).handlingSignUp = false;
        if (!mounted) return;
      } else {
        // Sign-in
        await ref
            .read(authProvider.notifier)
            .signInWithEmail(_emailCtrl.text.trim(), _passwordCtrl.text);
        if (!mounted) return;
      }

      // AFTER authentication completes: check if a pending admin code is held in memory/storage
      final pendingCode =
          ref.read(pendingAdminCodeProvider) ??
          WebSessionStorage.getItem('pending_admin_code');
      if (pendingCode != null && pendingCode.isNotEmpty) {
        try {
          final isVerified = await ref
              .read(usersApiServiceProvider)
              .verifyAdmin(pendingCode);
          ref.read(pendingAdminCodeProvider.notifier).state = null;
          WebSessionStorage.removeItem('pending_admin_code');
          if (isVerified) {
            await ref.read(authProvider.notifier).refreshRole();
          } else {
            if (mounted) _showError('Invalid Admin Code');
            return;
          }
        } catch (e) {
          ref.read(pendingAdminCodeProvider.notifier).state = null;
          WebSessionStorage.removeItem('pending_admin_code');
          if (mounted) _showError('Admin verification failed: $e');
          return;
        }
      }

      ref.read(selectedRoleProvider.notifier).state = null;
      _onSuccess();
    } catch (e) {
      debugPrint("ERROR: $e");
      if (mounted) _showError(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitGoogle() async {
    if (_busy) return;
    setState(() => _busy = true);
    final authNotifier = ref.read(authProvider.notifier);
    final selectedRole = ref.read(selectedRoleProvider);
    debugPrint("Selected ROLE: $selectedRole");

    try {
      authNotifier.authFlowInProgress = true;

      // If Admin role was chosen, prompt for code if not collected yet
      if (selectedRole == UserRole.admin) {
        var code = ref.read(pendingAdminCodeProvider) ??
            WebSessionStorage.getItem('pending_admin_code');
        if (code == null || code.isEmpty) {
          final enteredCode = await showDialog<String>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => const AdminCodeDialog(),
          );
          if (enteredCode == null || enteredCode.isEmpty) {
            if (mounted) setState(() => _busy = false);
            return;
          }
          ref.read(pendingAdminCodeProvider.notifier).state = enteredCode;
          WebSessionStorage.setItem('pending_admin_code', enteredCode);
        }
      }

      // Automatically launch Google Auth immediately!
      debugPrint("========== ABOUT TO CALL GOOGLE AUTH ==========");
      await authNotifier.signInWithGoogle();
      debugPrint("========== GOOGLE AUTH COMPLETED ==========");

      if (!mounted) return;

      if (kIsWeb) {
        // On Web, signInWithOAuth redirects browser to Google.
        // Post-auth admin verification will run in AppShell after returning from Google redirect.
        return;
      }

      // 2. Mobile flow: Auth succeeded in-place. Verify held admin code post-auth
      final pendingCode =
          ref.read(pendingAdminCodeProvider) ??
          WebSessionStorage.getItem('pending_admin_code');
      if (pendingCode != null && pendingCode.isNotEmpty) {
        try {
          final isVerified = await ref
              .read(usersApiServiceProvider)
              .verifyAdmin(pendingCode);
          ref.read(pendingAdminCodeProvider.notifier).state = null;
          WebSessionStorage.removeItem('pending_admin_code');
          if (isVerified) {
            await ref.read(authProvider.notifier).refreshRole();
          } else {
            if (mounted) _showError('Invalid Admin Code');
            return;
          }
        } catch (e) {
          ref.read(pendingAdminCodeProvider.notifier).state = null;
          WebSessionStorage.removeItem('pending_admin_code');
          if (mounted) _showError('Admin verification failed: $e');
          return;
        }
      }

      ref.read(selectedRoleProvider.notifier).state = null;
      _onSuccess();
    } catch (e, stack) {
      debugPrint("GOOGLE AUTH ERROR: $e");
      debugPrintStack(stackTrace: stack);
      if (mounted) _showError(e.toString());
    } finally {
      authNotifier.authFlowInProgress = false;
      if (mounted) setState(() => _busy = false);
    }
  }

  /// After Supabase auth succeeds, check if admin code is needed.
  Future<bool> _handlePostAuth() async {
    debugPrint("SHOWING Password Screen ...");

    final verified = await _showAdminCodeDialog();

    debugPrint("Entered Password: $verified");

    return verified;
  }

  Future<bool> _showAdminCodeDialog() async {
    debugPrint("Password Screen Function Called");
    debugPrint("mounted before dialog = $mounted");

    final code = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const AdminCodeDialog(),
    );

    debugPrint("dialog returned");

    if (code == null || code.isEmpty) {
      return false;
    }

    debugPrint("Code received");

    try {
      final isVerified = await ref
          .read(usersApiServiceProvider)
          .verifyAdmin(code);

      debugPrint("Verification: $isVerified");

      ref.read(adminVerificationProvider.notifier).state = isVerified;

      if (isVerified) {
        await LocalStoragePref.pref.setString('pending_role', 'admin');
      } else {
        if (mounted) {
          setState(() => _busy = false);

          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text(
                  "Incorrect Password",
                  textAlign: TextAlign.center,
                ),
                backgroundColor: Color(0xFFC1473B),
              ),
            );
        }
      }

      return isVerified;
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _showError(e.message);
      }

      return false;
    }
  }

  void _onSuccess() {
    debugPrint("onSuccess is null? ${widget.onSuccess == null}");
    if (widget.onSuccess != null) {
      widget.onSuccess!();
    } else {
      context.go('/home');
    }
  }

  void _showError(String message) {
    debugPrint(
      "-------------------------------------- AUTH ERROR: $message ---------------------------------------",
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedRole = ref.watch(selectedRoleProvider);
    final isAdminFlow = selectedRole == UserRole.admin;
    final isStudentFlow = selectedRole == UserRole.student;
    final isWide = MediaQuery.sizeOf(context).width >= 700;

    final innerContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.md),
        Center(
          child: Column(
            children: [
              Image.asset(
                'assets/app_logo.png',
                width: isWide ? 110 : 180,
                height: isWide ? 110 : 180,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.music_note,
                  size: 56,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text('Swaransh Academy', style: AppTypography.headlineLarge),
              const SizedBox(height: 4),
              Center(
                child: FractionallySizedBox(
                  widthFactor: 0.85,
                  child: Text(
                    isAdminFlow
                        ? 'Admin sign-in'
                        : _isSignUp
                        ? 'Create your account'
                        : isStudentFlow
                        ? "Use same email which you filled in admission form to access your student profile"
                        : "Welcome Back",
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

              if (isAdminFlow) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.navy.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.admin_panel_settings_outlined,
                        size: 14,
                        color: AppColors.navy,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Admin flow — code required after sign-in',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.xl),

        Form(
          key: _formKey,
          child: Column(
            children: [
              if (_isSignUp) ...[
                _Field(
                  controller: _nameCtrl,
                  label: 'Full Name',
                  icon: Icons.person_outline,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Please enter your name'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              _Field(
                controller: _emailCtrl,
                label: 'Email address',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  if (v == null || v.trim().isEmpty)
                    return 'Please enter your email';
                  if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(v))
                    return 'Enter a valid email';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              _Field(
                controller: _passwordCtrl,
                label: 'Password',
                icon: Icons.lock_outline,
                obscureText: _obscurePassword,
                suffix: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Please enter a password';
                  if (_isSignUp && v.length < 6)
                    return 'Password must be at least 6 characters';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy ? null : _submitEmail,
                  child: _busy
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs,
                          ),
                          child: Text(_isSignUp ? 'Create Account' : 'Sign In'),
                        ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(
                'or',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _busy ? null : _submitGoogle,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppColors.divider),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const GoogleLogo(size: 20),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Continue with Google',
                  style: AppTypography.button.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: AppSpacing.xl),
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isSignUp
                    ? 'Already have an account? '
                    : "Don't have an account? ",
                style: AppTypography.bodySmall,
              ),
              GestureDetector(
                onTap: _toggleMode,
                child: Text(
                  _isSignUp ? 'Sign In' : 'Sign Up',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: TextButton(
            onPressed: () {
              ref.read(selectedRoleProvider.notifier).state = null;
              context.canPop() ? context.pop() : context.go('/home');
            },
            child: Text(
              'Continue as Guest',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );

    if (isWide) {
      return Scaffold(
        backgroundColor: AppColors.ivory,
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 580),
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
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 32,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: SingleChildScrollView(child: innerContent),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: innerContent,
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
    this.suffix,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffix;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20, color: AppColors.textSecondary),
        suffixIcon: suffix,
      ),
    );
  }
}
