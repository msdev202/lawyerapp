import 'package:firebase_auth/firebase_auth.dart';
import '../../core/Services/firebase_auth_service.dart';
import '../../core/Services/api_client.dart';
import '../models/user_model.dart';
import '../../core/utils/enums.dart';

/// Handles all authentication flows:
/// 1. Firebase phone OTP
/// 2. Creating / fetching profiles in AWS DynamoDB after auth
class AuthRepository {
  // ── Phone OTP ────────────────────────────────────────────────────────────

  String? _verificationId;

  Future<void> sendOtp({
    required String phone, // 10-digit, no country code
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(String error) onError,
    required void Function() onAutoVerified,
  }) async {
    final fullPhone = '+91$phone';
    await FirebaseAuthService.sendOtp(
      phoneNumber: fullPhone,
      onAutoVerified: (credential) async {
        await _signInWithCredential(credential);
        onAutoVerified();
      },
      onFailed: (e) => onError(e.message ?? 'OTP failed'),
      onCodeSent: (id, token) {
        _verificationId = id;
        onCodeSent(id, token);
      },
      onTimeout: (_) => onError('OTP timeout. Try again.'),
    );
  }

  Future<User?> verifyOtp(String smsCode) async {
    if (_verificationId == null) throw Exception('No verificationId. Send OTP first.');
    return FirebaseAuthService.verifyOtp(
      verificationId: _verificationId!,
      smsCode: smsCode,
    );
  }

  Future<User?> _signInWithCredential(PhoneAuthCredential credential) async {
    final result = await FirebaseAuth.instance.signInWithCredential(credential);
    return result.user;
  }

  // ── Fetch existing user profile (login / session restore) ─────────────────

  /// Tries to load a user's profile from AWS given their Firebase UID.
  /// Checks client endpoint first, then lawyer endpoint.
  /// Returns null if no profile exists (new user who hasn't registered yet).
  Future<UserModel?> fetchUserProfile(String firebaseUid) async {
    // Try client profile first
    try {
      final data = await ApiClient.getClientProfile(firebaseUid);
      return _clientFromJson(firebaseUid, data);
    } on ApiException catch (e) {
      // 404 means not a client — try lawyer
      if (e.statusCode != 404) rethrow;
    }

    // Try lawyer profile
    try {
      final data = await ApiClient.getLawyerById(firebaseUid);
      return _lawyerFromJson(firebaseUid, data);
    } on ApiException catch (e) {
      if (e.statusCode != 404) rethrow;
    }

    // No profile found
    return null;
  }

  // ── Client registration ────────────────────────────────────────────────────

  /// POST /client/signup — persists client profile to AWS DynamoDB.
  Future<void> registerClient({
    required String firebaseUid,
    required String name,
    required String phone,
    required String city,
    required String state,
    required String pincode,
    String? email,
  }) async {
    await ApiClient.createClientProfile(
      firebaseUid: firebaseUid,
      name: name,
      phone: phone,
      city: city,
      state: state,
      pincode: pincode,
      email: email,
    );
  }

  // ── Lawyer registration ───────────────────────────────────────────────────

  /// Call after OTP verified for a lawyer signup.
  Future<void> registerLawyer({
    required String firebaseUid,
    required String fullName,
    required String phone,
    required String gender,
    required String dob,
    required String address,
    required String city,
    required String state,
    required String pincode,
    String? profilePhoto,
  }) async {
    await ApiClient.createLawyerProfile(
      firebaseUid: firebaseUid,
      fullName: fullName,
      phone: phone,
      gender: gender,
      dob: dob,
      address: address,
      city: city,
      state: state,
      pincode: pincode,
      profilePhoto: profilePhoto,
    );
  }

  // ── Lawyer profile status ────────────────────────────────────────────────

  Future<Map<String, dynamic>> getLawyerProfileStatus(String firebaseUid) {
    return ApiClient.getLawyerProfileStatus(firebaseUid);
  }

  // ── Misc ─────────────────────────────────────────────────────────────────

  String? get currentUid => FirebaseAuthService.currentUid;

  Future<void> signOut() => FirebaseAuthService.signOut();

  // ── JSON parsers ─────────────────────────────────────────────────────────

  UserModel _clientFromJson(String uid, Map<String, dynamic> j) {
    return UserModel(
      id: uid,
      name: j['name'] as String? ?? j['fullName'] as String? ?? '',
      phone: j['phone'] as String? ?? '',
      email: j['email'] as String?,
      city: j['city'] as String? ?? '',
      state: j['state'] as String? ?? '',
      pincode: j['pincode'] as String? ?? '',
      role: UserRole.client,
      createdAt: j['createdAt'] != null
          ? DateTime.tryParse(j['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  UserModel _lawyerFromJson(String uid, Map<String, dynamic> json) {
    // API returns { basicDetails: {...}, professionalDetails: {...} }
    final j = {
      ...(json['basicDetails'] as Map<String, dynamic>? ?? json),
      ...(json['professionalDetails'] as Map<String, dynamic>? ?? {}),
    };
    return UserModel(
      id: uid,
      name: j['fullName'] as String? ?? j['name'] as String? ?? '',
      phone: j['phone'] as String? ?? '',
      email: j['email'] as String?,
      city: j['city'] as String? ?? '',
      state: j['state'] as String? ?? '',
      pincode: j['pincode'] as String? ?? '',
      role: UserRole.lawyer,
      createdAt: j['createdAt'] != null
          ? DateTime.tryParse(j['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
