import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/utils/enums.dart';
import '../core/Services/api_client.dart';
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

  // ── Session restore ────────────────────────────────────────────────────────

  Future<void> _restoreSession() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    // Path 1: OTP-based session — Firebase still has the user.
    if (firebaseUser != null) {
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
          await _repo.signOut();
          state = const AuthState();
        }
      } catch (_) {
        state = const AuthState();
      }
      return;
    }

    // Path 2: password-login session — no Firebase user, but we may have
    // a stored backend session token from a previous phone+password login.
    final storedUid = await _repo.storedSessionUid;
    if (storedUid == null) return; // nothing to restore

    state = state.copyWith(isLoading: true);
    try {
      final profile = await _repo.fetchUserProfile(storedUid);
      if (profile != null) {
        state = AuthState(
          isLoading: false,
          isLoggedIn: true,
          role: profile.role,
          user: profile,
        );
      } else {
        // Token present but profile lookup failed/empty — stale session.
        await _repo.signOut();
        state = const AuthState();
      }
    } catch (_) {
      // Token expired/invalid (401/403) — drop it and require re-login.
      await _repo.signOut();
      state = const AuthState();
    }
  }

  // ── OTP Flow (used for Lawyer login & both registrations) ─────────────────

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

  // ── Client Login: POST /users/login (phone + password) ────────────────────

  Future<void> loginClientWithPassword({
    required String phone,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await _repo.loginClientWithPassword(
        phone: phone,
        password: password,
      );

      if (profile == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'Invalid phone number or password.',
        );
        return;
      }

      state = AuthState(
        isLoading: false,
        isLoggedIn: true,
        role: UserRole.client,
        user: profile,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _friendlyError(e.toString()),
      );
    }
  }

  // ── Lawyer Login: phone + password → AWS, no OTP ─────────────────────────

  Future<void> loginLawyerWithPassword({
    required String phone,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await _repo.loginLawyerWithPassword(
        phone: phone,
        password: password,
      );

      if (profile == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'Invalid phone number or password.',
        );
        return;
      }

      state = AuthState(
        isLoading: false,
        isLoggedIn: true,
        role: UserRole.lawyer,
        user: profile,
      );
    } on LawyerSubscriptionRequiredException catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _friendlyError(e.toString()),
      );
    }
  }

  // ── Lawyer Login: Firebase OTP then AWS profile fetch ─────────────────────

  Future<void> sendOtpForLogin({
    required String phone,
    required String password,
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
        onAutoVerified: () async {
          await loginAfterOtp(role: role);
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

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
    required String password,
    String? profilePhoto,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final uid = _repo.currentUid;
      if (uid == null) {
        state = state.copyWith(isLoading: false, error: 'Session expired. Please verify OTP again.');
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
        password: password,
        profilePhoto: profilePhoto,
      );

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
      state = state.copyWith(isLoading: false, error: _friendlyError(e.toString()));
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
    String? password,
    String? profilePhoto,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final uid = _repo.currentUid;
      if (uid == null) {
        state = state.copyWith(isLoading: false, error: 'Session expired. Please verify OTP again.');
        return false;
      }

      await _repo.registerClient(
        firebaseUid: uid,
        name: name,
        phone: phone,
        city: city,
        state: state_,
        pincode: pincode,
        email: email,
        password: password,
        profilePhoto: profilePhoto,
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
      state = state.copyWith(isLoading: false, error: _friendlyError(e.toString()));
      return false;
    }
  }

  // ── Sign Out ───────────────────────────────────────────────────────────────

  Future<void> logout() async {
    await _repo.signOut();
    // Firebase ID token is ephemeral — no manual clear needed
    state = const AuthState();
  }

  Future<void> signOut() => logout();

  // Exposes the persisted UID for screens that need it (e.g. LawyerPendingScreen)
  Future<String?> get storedSessionUid => _repo.storedSessionUid;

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