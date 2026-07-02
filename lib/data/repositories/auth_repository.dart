import 'package:firebase_auth/firebase_auth.dart';
import '../../core/Services/firebase_auth_service.dart';
import '../../core/Services/api_client.dart';
import '../../core/Services/token_storage_service.dart';
import '../models/user_model.dart';
import '../../core/utils/enums.dart';

class AuthRepository {
  String? _verificationId;

  // ── Phone OTP (used for registrations) ───────────────────────────────────

  Future<void> sendOtp({
    required String phone,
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

  // ── Client Login ─────────────────────────────────────────────────────────

  Future<UserModel?> loginClientWithPassword({
    required String phone,
    required String password,
  }) async {
    try {
      final data = await ApiClient.loginClient(phone: phone, password: password);
      print('🔑 /users/login raw response: $data');
      final user = data['data'] as Map<String, dynamic>? ?? data;

      final customToken = data['customToken'] as String?;
      if (customToken != null && customToken.isNotEmpty) {
        await FirebaseAuthService.signInWithCustomToken(customToken);
      } else {
        print('⚠️ No customToken from /users/login — backend needs to mint one.');
      }

      // Always prefer the Firebase UID directly after sign-in.
      // This guarantees user.id == FirebaseAuth.instance.currentUser.uid everywhere.
      final uid = FirebaseAuth.instance.currentUser?.uid
          ?? user['firebaseUid'] as String?
          ?? user['uid'] as String?
          ?? '';

      print('🔑 Client login uid: $uid');

      // /users/login only returns auth fields (uid, token, maybe name/phone) —
      // it does NOT include city/state/pincode/email. Fetch the canonical
      // profile from /users/{firebaseUid} so the Profile screen isn't blank.
      try {
        final fullProfile = await ApiClient.getClientProfile(uid);
        return _clientFromJson(uid, fullProfile);
      } catch (e) {
        print('⚠️ Could not fetch full client profile after login, '
            'falling back to login payload: $e');
        return _clientFromJson(uid, user);
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 404 || e.statusCode == 403) return null;
      rethrow;
    }
  }

  // ── Lawyer Login: phone + password ────────────────────────────────────────

  Future<UserModel?> loginLawyerWithPassword({
    required String phone,
    required String password,
  }) async {
    try {
      final data = await ApiClient.loginLawyer(phone: phone, password: password);

      if (data['login'] == false) return null;

      if (data['subscriptionRequired'] == true) {
        throw LawyerSubscriptionRequiredException(
          data['message'] as String? ?? 'Please subscribe to continue.',
        );
      }

      print('🔑 /lawyer/login raw response: $data');

      // Step 1: sign into Firebase with the custom token the backend minted.
      // After this, FirebaseAuth.instance.currentUser?.uid == the lawyer's firebaseUid.
      final customToken = data['customToken'] as String?;
      if (customToken != null && customToken.isNotEmpty) {
        await FirebaseAuthService.signInWithCustomToken(customToken);
        print('✅ Firebase session established via customToken');
      } else {
        print('⚠️ /lawyer/login did not return customToken — '
            'authenticated API calls will fail. '
            'Fix: have the Lambda call admin.auth().createCustomToken(firebaseUid).');
      }

      // Step 2: read the UID directly from Firebase after sign-in.
      // This is ALWAYS the full firebaseUid — never a shortened or generated ID.
      // Falls back to the 'firebaseUid' key in the response (backend sends this
      // after the rename from 'lawyerId' to 'firebaseUid').
      final uid = FirebaseAuth.instance.currentUser?.uid
          ?? data['firebaseUid'] as String?
          ?? data['lawyerId'] as String?   // kept for backward compat during rollout
          ?? '';

      print('🔑 Lawyer login uid: $uid');

      // Step 3: persist so pending screen and session restore work even after
      // a cold start without a Firebase session.
      if (uid.isNotEmpty) {
        await TokenStorageService.saveSession(
          token: customToken ?? '',
          uid: uid,
          role: 'lawyer',
        );
      }

      // /lawyer/login only returns auth fields — it does NOT reliably include
      // city/state/pincode/email. Fetch the canonical profile from
      // /lawyer/{firebaseUid} (same source the Pending screen and session
      // restore already trust) so the Profile screen isn't blank.
      try {
        final fullProfile = await ApiClient.getLawyerById(uid);
        return _lawyerFromJson(uid, fullProfile);
      } catch (e) {
        print('⚠️ Could not fetch full lawyer profile after login, '
            'falling back to login payload: $e');
        return UserModel(
          id: uid,
          name: data['fullName'] as String? ?? '',
          phone: phone,
          role: UserRole.lawyer,
          createdAt: DateTime.now(),
          city: data['city'] as String? ?? '',
          state: data['state'] as String? ?? '',
          pincode: data['pincode'] as String? ?? '',
          verificationStatus: data['verificationStatus'] as String?,
        );
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 404 || e.statusCode == 403) return null;
      rethrow;
    }
  }

  // ── Lawyer Login: Firebase OTP ────────────────────────────────────────────

  Future<void> sendLawyerOtp({
    required String phone,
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

  Future<UserModel?> loginLawyerAfterOtp() async {
    // Firebase OTP flow: currentUser is already set — uid is the firebaseUid.
    final uid = FirebaseAuthService.currentUid;
    if (uid == null) throw Exception('Firebase session missing. Try again.');

    try {
      final data = await ApiClient.loginLawyer(firebaseUid: uid);

      if (data['login'] == false) {
        await FirebaseAuthService.signOut();
        return null;
      }

      if (data['subscriptionRequired'] == true) {
        throw LawyerSubscriptionRequiredException(
          data['message'] as String? ?? 'Please subscribe to continue.',
        );
      }

      // OTP flow already has a Firebase session — no customToken needed.
      // Persist uid for the pending screen fallback.
      await TokenStorageService.saveSession(
        token: '',   // no password-session token in OTP flow; Firebase handles auth
        uid: uid,
        role: 'lawyer',
      );

      return UserModel(
        id: uid,
        name: data['fullName'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
        role: UserRole.lawyer,
        createdAt: DateTime.now(),
        city: data['city'] as String? ?? '',
        state: data['state'] as String? ?? '',
        pincode: data['pincode'] as String? ?? '',
        verificationStatus: data['verificationStatus'] as String?,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 401) return null;
      rethrow;
    }
  }

  // ── Fetch existing user profile (session restore) ─────────────────────────

  Future<UserModel?> fetchUserProfile(String firebaseUid) async {
    try {
      final data = await ApiClient.getClientProfile(firebaseUid);
      return _clientFromJson(firebaseUid, data);
    } on ApiException catch (e) {
      if (e.statusCode != 404) rethrow;
    }

    try {
      final data = await ApiClient.getLawyerById(firebaseUid);
      return _lawyerFromJson(firebaseUid, data);
    } on ApiException catch (e) {
      if (e.statusCode != 404) rethrow;
    }

    return null;
  }

  // ── Client Registration ────────────────────────────────────────────────────

  Future<void> registerClient({
    required String firebaseUid,
    required String name,
    required String phone,
    required String city,
    required String state,
    required String pincode,
    String? email,
    String? password,
    String? profilePhoto,
  }) async {
    await ApiClient.createClientProfile(
      firebaseUid: firebaseUid,
      name: name,
      phone: phone,
      city: city,
      state: state,
      pincode: pincode,
      email: email,
      password: password,
      profilePhoto: profilePhoto,
    );
  }

  Future<String> uploadProfilePhoto({
    required String fileName,
    required String filePath,
    required String contentType,
    String folder = 'client-profile-photos',
  }) async {
    final res = await ApiClient.generateUploadUrl(fileName: fileName, folder: folder);
    final uploadUrl = res['uploadUrl'] as String;
    final fileUrl   = res['fileUrl'] as String;
    await ApiClient.uploadToS3(
        presignedUrl: uploadUrl, filePath: filePath, contentType: contentType);
    return fileUrl;
  }

  // ── Lawyer Registration ───────────────────────────────────────────────────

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
    required String password,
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
      password: password,
      profilePhoto: profilePhoto,
    );
  }

  // ── Lawyer profile status ─────────────────────────────────────────────────

  Future<Map<String, dynamic>> getLawyerProfileStatus(String firebaseUid) {
    return ApiClient.getLawyerProfileStatus(firebaseUid);
  }

  // ── Misc ──────────────────────────────────────────────────────────────────

  /// Returns the current lawyer's ID — always the Firebase UID.
  String? get currentUid => FirebaseAuthService.currentUid;

  Future<void> signOut() async {
    await FirebaseAuthService.signOut();
    await TokenStorageService.clear();
  }

  Future<String?> get storedSessionUid => TokenStorageService.getUid();
  Future<bool>   get hasStoredSession  => TokenStorageService.hasSession();

  // ── JSON parsers ──────────────────────────────────────────────────────────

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
      profilePhoto: j['profilePhoto'] as String?,
      createdAt: j['createdAt'] != null
          ? DateTime.tryParse(j['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  UserModel _lawyerFromJson(String uid, Map<String, dynamic> json) {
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
      profilePhoto: j['profilePhoto'] as String?,
      createdAt: j['createdAt'] != null
          ? DateTime.tryParse(j['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      // BUG FIX: this was missing entirely, so isLawyerApproved was always
      // false on session restore (and now after login too), regardless of
      // the real verificationStatus — sending approved lawyers back to the
      // Pending screen.
      verificationStatus: json['verificationStatus'] as String?
          ?? j['verificationStatus'] as String?,
    );
  }
}

/// Thrown when a lawyer account exists but subscription has expired.
class LawyerSubscriptionRequiredException implements Exception {
  final String message;
  const LawyerSubscriptionRequiredException(this.message);
  @override
  String toString() => message;
}