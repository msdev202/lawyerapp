import 'package:firebase_auth/firebase_auth.dart';

/// Wraps Firebase Auth for phone OTP verification.
/// The firebaseUid returned here is passed to every AWS API call.
class FirebaseAuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // ── Phone OTP ────────────────────────────────────────────────────────────

  /// Step 1: Send OTP to phone number (include country code, e.g. "+919876543210")
  static Future<void> sendOtp({
    required String phoneNumber,
    required void Function(PhoneAuthCredential) onAutoVerified,
    required void Function(FirebaseAuthException) onFailed,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(String verificationId) onTimeout,
  }) async {

    print("========== OTP START ==========");
    print("PHONE: $phoneNumber");

    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,

      verificationCompleted: (credential) {
        print("AUTO VERIFIED");
        onAutoVerified(credential);
      },

      verificationFailed: (e) {
        print("VERIFICATION FAILED");
        print("CODE: ${e.code}");
        print("MESSAGE: ${e.message}");
        onFailed(e);
      },

      codeSent: (verificationId, resendToken) {
        print("CODE SENT");
        print("VERIFICATION ID: $verificationId");
        onCodeSent(verificationId, resendToken);
      },

      codeAutoRetrievalTimeout: (verificationId) {
        print("TIMEOUT");
        onTimeout(verificationId);
      },

      timeout: const Duration(seconds: 60),
    );
  }

  /// Step 2: Verify the OTP entered by user.
  /// Returns the signed-in [User] on success.
  static Future<User?> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    final result = await _auth.signInWithCredential(credential);
    return result.user;
  }

  // ── Custom token (phone+password login) ──────────────────────────────────

  /// Signs into Firebase using a custom token minted by our backend after a
  /// successful phone+password login. This gives password-login users a real
  /// Firebase session, just like OTP users — so ApiClient's normal Firebase
  /// ID-token path covers every authenticated request, no separate session
  /// token storage needed.
  static Future<User?> signInWithCustomToken(String customToken) async {
    final result = await _auth.signInWithCustomToken(customToken);
    return result.user;
  }

  // ── Current user ─────────────────────────────────────────────────────────

  static User? get currentUser => _auth.currentUser;

  static String? get currentUid => _auth.currentUser?.uid;

  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  static Future<void> signOut() => _auth.signOut();
}