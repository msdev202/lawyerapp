import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/utils/enums.dart';
import '../data/models/user_model.dart';
import '../data/repositories/auth_repository.dart';

// ── State ─────────────────────────────────────────────────────────────────────

class AuthState {
  final bool isLoading;
  final bool isLoggedIn;
  final UserRole? role;
  final UserModel? user;
  final String? error;

  const AuthState({
    this.isLoading = false,
    this.isLoggedIn = false,
    this.role,
    this.user,
    this.error,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isLoggedIn,
    UserRole? role,
    UserModel? user,
    String? error,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      role: role ?? this.role,
      user: clearUser ? null : (user ?? this.user),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repo;

  AuthNotifier(this._repo) : super(const AuthState()) {
    _restoreSession();
  }

  // ── Session restore on cold launch ─────────────────────────────────────────

  /// Called once on startup. If Firebase already has a signed-in user,
  /// fetch their profile from AWS and restore the session.
  Future<void> _restoreSession() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) return;

    state = state.copyWith(isLoading: true);
    try {
      final profile = await _repo.fetchUserProfile(firebaseUser.uid);
      if (profile != null) {
        state = AuthState(
          isLoading: false,
          isLoggedIn: true,
          role: profile.role,
          user: profile,
        );
      } else {
        // Firebase session exists but no AWS profile — treat as logged out
        await _repo.signOut();
        state = const AuthState();
      }
    } catch (_) {
      // Network error on restore — fail silently, let user log in manually
      state = const AuthState();
    }
  }

  // ── OTP Flow ───────────────────────────────────────────────────────────────

  /// Sends OTP to the given phone number.
  Future<void> sendOtp({
    required String phone,
    required UserRole role,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.sendOtp(
        phone: phone,
        onCodeSent: (verificationId, resendToken) {
          state = state.copyWith(isLoading: false, clearError: true);
        },
        onError: (error) {
          state = state.copyWith(isLoading: false, error: error);
        },
        onAutoVerified: () {
          state = state.copyWith(
            isLoading: false,
            isLoggedIn: true,
            role: role,
            clearError: true,
          );
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Verifies the OTP entered by the user.
  /// Returns true on success, false on failure.
  Future<bool> verifyOtp(String smsCode) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.verifyOtp(smsCode);
      if (user == null) {
        state = state.copyWith(isLoading: false, error: 'OTP verification failed');
        return false;
      }
      state = state.copyWith(isLoading: false, clearError: true);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  // ── Login (returning user) ─────────────────────────────────────────────────

  /// Called from OtpScreen when the user arrives via LoginScreen (not register).
  /// Fetches the user's existing profile from AWS and sets session.
  /// Returns true on success, false if no account found.
  Future<bool> loginAfterOtp({required UserRole role}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final uid = _repo.currentUid;
      if (uid == null) {
        state = state.copyWith(isLoading: false, error: 'Session expired. Please try again.');
        return false;
      }

      final profile = await _repo.fetchUserProfile(uid);
      if (profile == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'No account found for this number. Please register first.',
        );
        // Sign out from Firebase so the user is back to a clean state
        await _repo.signOut();
        return false;
      }

      state = AuthState(
        isLoading: false,
        isLoggedIn: true,
        role: profile.role,
        user: profile,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _friendlyError(e.toString()));
      return false;
    }
  }

  // ── Lawyer Registration ────────────────────────────────────────────────────

  Future<bool> registerLawyer({
    required String fullName,
    required String phone,
    required String gender,
    required String dob,
    required String address,
    required String city,
    required String state_,
    required String pincode,
    String? profilePhoto,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final uid = _repo.currentUid;
      if (uid == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'Session expired. Please verify OTP again.',
        );
        return false;
      }

      await _repo.registerLawyer(
        firebaseUid: uid,
        fullName: fullName,
        phone: phone,
        gender: gender,
        dob: dob,
        address: address,
        city: city,
        state: state_,
        pincode: pincode,
        profilePhoto: profilePhoto,
      );

      // Build a minimal UserModel for immediate use (full profile loads on next open)
      final userModel = UserModel(
        id: uid,
        name: fullName,
        phone: phone,
        city: city,
        state: state_,
        pincode: pincode,
        role: UserRole.lawyer,
        createdAt: DateTime.now(),
      );

      state = state.copyWith(
        isLoading: false,
        isLoggedIn: true,
        role: UserRole.lawyer,
        user: userModel,
        clearError: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _friendlyError(e.toString()),
      );
      return false;
    }
  }

  // ── Client Registration ────────────────────────────────────────────────────

  Future<bool> registerClient({
    required String name,
    required String phone,
    required String city,
    required String state_,
    required String pincode,
    String? email,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final uid = _repo.currentUid;
      if (uid == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'Session expired. Please verify OTP again.',
        );
        return false;
      }

      // POST to AWS — persists client data in DynamoDB
      await _repo.registerClient(
        firebaseUid: uid,
        name: name,
        phone: phone,
        city: city,
        state: state_,
        pincode: pincode,
        email: email,
      );

      final userModel = UserModel(
        id: uid,
        name: name,
        phone: phone,
        email: email,
        city: city,
        state: state_,
        pincode: pincode,
        role: UserRole.client,
        createdAt: DateTime.now(),
      );

      state = state.copyWith(
        isLoading: false,
        isLoggedIn: true,
        role: UserRole.client,
        user: userModel,
        clearError: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _friendlyError(e.toString()),
      );
      return false;
    }
  }

  // ── Sign Out ───────────────────────────────────────────────────────────────

  Future<void> logout() async {
    await _repo.signOut();
    state = const AuthState();
  }

  // Keep old name as alias so existing call-sites don't break
  Future<void> signOut() => logout();

  // ── Helpers ────────────────────────────────────────────────────────────────

  String _friendlyError(String raw) {
    if (raw.contains('ApiException')) {
      final match = RegExp(r'ApiException\(\d+\): (.+)').firstMatch(raw);
      return match?.group(1) ?? 'Something went wrong. Please try again.';
    }
    if (raw.contains('network') || raw.contains('SocketException')) {
      return 'No internet connection. Please check your network.';
    }
    return raw;
  }
}

// ── Provider ──────────────────────────────────────────────────────────────────

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authRepositoryProvider));
});
