import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:swaransh_academy/Core/fcm_service/tokenProvider.dart';
import 'package:swaransh_academy/Core/local_storage/shared_pref.dart';
import 'package:swaransh_academy/Core/local_storage/web_session_storage.dart';
import 'package:swaransh_academy/features/admission/ai_assistant/data/ai_assistant_notifier.dart';
import 'package:swaransh_academy/features/auth/data/provider.dart';
import 'package:swaransh_academy/features/auth/data/users_api_service.dart';
import 'package:swaransh_academy/features/auth/domain/user.dart' as model;
import 'package:swaransh_academy/features/role_select/presentation/selectedRoleprovider.dart';

import 'auth_user.dart';
import 'io_platform.dart'; // See Step 2 for why we do this
import 'user_role.dart';

final _supabase = supabase.Supabase.instance.client;

/// Set to a UserRole to bypass Supabase entirely during development.
/// Set to null to use real Supabase auth. Remove before production.
const UserRole? kDebugRole = null;

//! ADMIN Only Role Provider
final isAdminRoleProvider = StateProvider<UserRole>((ref) => UserRole.guest);

class AuthNotifier extends AsyncNotifier<AppUser> {
  // In AuthNotifier, add a field:

  @override
  Future<AppUser> build() async {
    if (kDebugRole != null) {
      debugPrint(
        "\n\n\n\nIMPORTANT!!!!!\nDEBUG USER ROLE IS SET TO $kDebugRole , AUTH FLOW IS DISTRUPTED\n\n\n\n",
      );
      debugPrint('[Auth] DEBUG override: $kDebugRole');
      return AppUser.debugUser(kDebugRole!);
    }

    // Update state directly from stream events — never call invalidateSelf()
    // inside the listener, that re-runs build() and causes an infinite loop.
    final subscription = _supabase.auth.onAuthStateChange.listen((event) async {
      debugPrint(
        "Handling AUTH ... From subscription function: $handlingAdminVerification",
      );
      if (handlingAdminVerification) {
        //? for admin purpose. ...
        debugPrint(
          '[Auth] Skipping state update — admin verification in progress',
        );
        return;
      }
      if (event.event == supabase.AuthChangeEvent.signedIn)
        return; // handled explicitly
      debugPrint('[Auth] Event: ${event.event}');
      final user = event.session?.user;
      if (user == null) {
        state = const AsyncValue.data(AppUser.guest);
      } else {
        try {
          state = AsyncValue.data(await _resolveUser(user));
        } catch (e, st) {
          state = AsyncValue.error(e, st);
        }
      }
    });
    ref.onDispose(subscription.cancel);

    // Initial state on cold start
    final session = _supabase.auth.currentSession;
    if (session == null) return AppUser.guest;
    return _resolveUser(session.user);
  }

  // ---- Public operations ----

  Future<void> signInWithEmail(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.user == null) throw Exception('Sign-in failed');
      state = AsyncValue.data(await _resolveUser(response.user!));
    } catch (e, st) {
      state = AsyncValue.error(_friendlyError(e), st);
      rethrow;
    }
  }

  Future<void> signUpWithEmail(
    String email,
    String password,
    String? displayName,
    String? role,
  ) async {
    state = const AsyncValue.loading();
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: displayName != null ? {'display_name': displayName} : null,
      );

      if (response.user == null) throw Exception('Sign-up failed');

      final fcmToken = ref.read(fcmTokenProvider);

      // Client NEVER sends 'admin' on user creation - always 'guest' or 'student'
      final safeRole = (role == 'admin') ? 'guest' : (role ?? 'guest');

      final user = model.User(
        email: email,
        userName: displayName,
        role: safeRole,
        fcmToken: fcmToken,
      );

      // Create DB entry BEFORE resolving user
      await ref.read(usersApiServiceProvider).createUser(user);

      state = AsyncValue.data(await _resolveUser(response.user!));
    } catch (e, st) {
      // If table creation fails, clean up the auth session
      await _supabase.auth.signOut();
      state = AsyncValue.error(_friendlyError(e), st);
      rethrow;
    }
  }

  Future<void> signInWithGoogle({String? targetPath}) async {
    state = const AsyncValue.loading();
    try {
      // 1. Check for Mobile safely (kIsWeb must be checked first)
      if (!kIsWeb && (isAndroid || isIOS)) {
        await _nativeGoogleSignIn();
      } else {
        // Save selected role to session storage so it survives web page reloads
        final selectedRole = ref.read(selectedRoleProvider);

        if (selectedRole == UserRole.admin) {
          WebSessionStorage.setItem('pending_role', 'admin');
          WebSessionStorage.setBool('pending_admin_prompt', true);
        } else if (selectedRole == UserRole.student) {
          WebSessionStorage.setItem('pending_role', 'student');
          WebSessionStorage.removeItem('pending_admin_prompt');
        } else {
          final existingRole = WebSessionStorage.getItem('pending_role');
          if (existingRole == 'admin') {
            WebSessionStorage.setBool('pending_admin_prompt', true);
          } else {
            WebSessionStorage.setItem('pending_role', existingRole ?? 'guest');
            WebSessionStorage.removeItem('pending_admin_prompt');
          }
        }

        // Determine target path for OAuth redirect
        String path = targetPath ?? '';
        if (path.isEmpty || path == '/auth') {
          final savedTarget = WebSessionStorage.getItem('pending_target_path');
          if (savedTarget != null && savedTarget.isNotEmpty) {
            path = savedTarget;
            WebSessionStorage.removeItem('pending_target_path');
          } else {
            path = Uri.base.path;
            if (path.isEmpty || path == '/auth') path = '/feed';
          }
        }

        final currentWebUrl = '${Uri.base.origin}$path';
        debugPrint("Google OAuth redirectTo: $currentWebUrl (role: ${WebSessionStorage.getItem('pending_role')})");
        await _supabase.auth.signInWithOAuth(
          supabase.OAuthProvider.google,
          redirectTo: currentWebUrl,
        );
      }
    } catch (e, st) {
      state = AsyncValue.error(_friendlyError(e), st);
      rethrow;
    }
  }

  Future<void> signOut() async {
    // 1. Sign out from Supabase first
    await _supabase.auth.signOut();

    // 2. Set state to guest (this triggers navigation/redirection away from protected screens)
    state = const AsyncValue.data(AppUser.guest);

    // 3. Invalidate dependent providers after the screen has unmounted / user is cleared
    ref.invalidate(isAdminRoleProvider);
    ref.invalidate(adminVerificationProvider);
    ref.invalidate(aiAssistantProvider);
  }

  // ---- Role resolution ----

  Future<AppUser> _resolveUser(supabase.User user) async {
    final isAdmin = ref.read(isAdminRoleProvider);
    if (isAdmin == UserRole.admin) {
      debugPrint("Switching to ADMIN MODE via adminRoleProvider");
      return _makeUser(user, UserRole.admin);
    }

    var user0 = await ref.read(usersApiServiceProvider).getCurrentUser();

    final selectedRole = ref.read(selectedRoleProvider);

    // Read saved pending_role from storage (for Web OAuth reloads)
    final savedRoleStr = WebSessionStorage.getItem('pending_role');

    final targetRoleStr = (selectedRole != null)
        ? selectedRole.name
        : (savedRoleStr != null && savedRoleStr.isNotEmpty)
            ? savedRoleStr
            : null;

    if (targetRoleStr == 'admin') {
      WebSessionStorage.setBool('pending_admin_prompt', true);
    }

    // If no row exists in public.users (e.g. new Google OAuth web sign in/sign up), auto-create record
    if (user0 == null) {
      debugPrint("No profile row found in DB for user ${user.id} — attempting auto-creation");
      try {
        final fcmToken = ref.read(fcmTokenProvider);
        final initialRole = targetRoleStr ?? 'guest';
        final newUser = model.User(
          email: user.email ?? '',
          userName: (user.userMetadata?['full_name'] as String?) ??
              (user.userMetadata?['name'] as String?) ??
              (user.userMetadata?['display_name'] as String?),
          role: initialRole,
          fcmToken: fcmToken,
        );
        debugPrint("Auto-creating user row for web auth: ${newUser.toJson()}");
        await ref.read(usersApiServiceProvider).createUser(newUser);
        user0 = await ref.read(usersApiServiceProvider).getCurrentUser();
      } catch (e) {
        debugPrint("Auto-create user row failed: $e");
      }
    }

    ref.read(currentUserProvider.notifier).state = user0;

    if (user0 == null) {
      debugPrint("No profile row found in DB — throwing UserNotFoundException");
      // Sign out from Supabase Auth so they don't remain logged in with an orphaned session
      await _supabase.auth.signOut();
      throw UserNotFoundException();
    }

    final role = await ref.read(usersApiServiceProvider).checkRole(user0);
    debugPrint("Role fetched from DB: ${role.name}");

    return _makeUser(user, role);
  }

  AppUser _makeUser(supabase.User user, UserRole role) => AppUser(
    supabaseUser: user,
    role: role,
    displayName:
        user.userMetadata?['full_name'] as String? ??
        user.userMetadata?['display_name'] as String?,
    avatarUrl: user.userMetadata?['avatar_url'] as String?,
  );

  Future<void> _nativeGoogleSignIn() async {
    const webClientId =
        "760961413610-l4qntn2n7gcfo7nu8blem899m4mgjsfs.apps.googleusercontent.com";

    final signIn = GoogleSignIn.instance;
    await signIn.initialize(serverClientId: webClientId);

    // authenticate() always shows the account chooser — no silent reuse
    final googleAccount = await signIn.authenticate();

    final googleAuthorization = await googleAccount.authorizationClient
        .authorizationForScopes(['email', 'profile']);

    final idToken = googleAccount.authentication.idToken;
    final accessToken = googleAuthorization?.accessToken;

    if (idToken == null) {
      throw Exception('Google sign-in failed — missing ID token');
    }

    debugPrint(
      "============================== Token: $idToken =================================",
    );

    final response = await _supabase.auth.signInWithIdToken(
      provider: supabase.OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );
    debugPrint(
      "============================== Response Access Token: ${response.session?.accessToken} =================================",
    );
    final user = response.user;

    debugPrint(
      "============================== User: $user =================================",
    );
    if (user != null) {
      final isNewUser = user.createdAt == user.lastSignInAt;
      final model.User? userExistsInTable = await ref
          .read(usersApiServiceProvider)
          .getCurrentUser();
      debugPrint(
        "====+======+=====+=======+========+======+=====+========== USER EXISTS ALREADY? : $userExistsInTable =============================",
      );
      if (isNewUser || userExistsInTable == null) {
        debugPrint(
          "============================================== New user (Sign Up) ==================================================",
        );
        final isAdmin = ref.read(adminVerificationProvider);
        final role = ref.read(selectedRoleProvider);
        final fcmToken = ref.read(fcmTokenProvider);
        debugPrint(
          "====================================== FCM TOKEN FROM USER NOTIFIER:\n${fcmToken == null ? "NULL" : fcmToken.substring(1, 5)}",
        );
        final role0 = isAdmin
            ? 'admin'
            : (role == UserRole.student)
            ? 'student'
            : 'guest';
        final newUser = model.User(
          email: googleAccount.email, // always populated by Google
          userName: googleAccount
              .displayName, // can be null for some accounts — fine if model.User allows String?
          role: role0, // no role selector in this flow, so default it
          fcmToken: fcmToken,
        );
        debugPrint(
          "---------------------------- CERATING USER FROM GOOGLE AUTH: ${newUser.toJson()}",
        );
        await ref.read(usersApiServiceProvider).createUser(newUser);
      } else {
        debugPrint("Old user (Sign In)");
      }

      state = AsyncValue.data(await _resolveUser(user));
    }
  }

  String _friendlyError(Object e) {
    if (e is supabase.AuthRetryableFetchException) {
      return 'Could not reach the authentication server. Check your network '
          'and Supabase URL, then try again.';
    }

    if (e is supabase.AuthException) {
      return switch (e.message.toLowerCase()) {
        String m when m.contains('invalid login') =>
          'Incorrect email or password.',
        String m when m.contains('email not confirmed') =>
          'Please confirm your email before signing in.',
        String m when m.contains('user already registered') =>
          'An account with this email already exists.',
        String m when m.contains('password') =>
          'Password must be at least 6 characters.',
        _ => e.message,
      };
    }
    return e.toString();
  }

  Future<void> refreshRole() async {
    debugPrint("Resolving user from refresh role function ...");
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    state = AsyncValue.data(await _resolveUser(user));
  }

  // In AuthNotifier, add a field:
  bool handlingAdminVerification = false;
  bool handlingSignUp = false;
  bool authFlowInProgress = false;
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AppUser>(
  AuthNotifier.new,
);

final currentRoleProvider = Provider<UserRole>((ref) {
  return ref.watch(authProvider).valueOrNull?.role ?? UserRole.guest;
});

// To (session-based — CORRECT):
final isSignedInProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).valueOrNull?.isAuthenticated ?? false;
});

class UserNotFoundException implements Exception {
  final String message;
  UserNotFoundException([
    this.message =
        'No account record found for this user. Please sign up first.',
  ]);
  @override
  String toString() => message;
}
