import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'token_storage_service.dart';

/// Central HTTP client for all AWS API Gateway calls.
///
/// Auth header is a fresh Firebase ID Token for OTP-based sessions
/// (auto-refreshed by Firebase). For phone+password sessions — which never
/// touch Firebase Auth — it falls back to the backend-issued session token
/// stored by [TokenStorageService].
class ApiClient {
  static const String _baseUrl =
      'https://qcxgr1ncd6.execute-api.ap-south-1.amazonaws.com/dev';

  // ── helpers ──────────────────────────────────────────────────────────────

  /// Builds headers. When [auth] is true, fetches a FRESH Firebase ID token
  /// (forceRefresh: true) and attaches it as Bearer. This prevents stale
  /// cached tokens from being sent, which was causing 403s from API Gateway.
  static Future<Map<String, String>> _headers({bool auth = false}) async {
    final h = <String, String>{'Content-Type': 'application/json'};
    if (auth) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // forceRefresh: true — always get a fresh token, never a stale cached one
        final idToken = await user.getIdToken(true);
        if (idToken != null && idToken.isNotEmpty) {
          h['Authorization'] = 'Bearer $idToken';
          print('✅ Firebase ID token attached (fresh)');
          return h;
        }
      }

      // No Firebase session (e.g. user logged in with phone+password) —
      // fall back to the backend-issued session token, if we have one.
      final sessionToken = await TokenStorageService.getToken();
      if (sessionToken != null && sessionToken.isNotEmpty) {
        h['Authorization'] = 'Bearer $sessionToken';
        print('✅ Session token attached (password-login session)');
      } else {
        print('⚠️ No Firebase user and no session token — refusing to send unauthenticated request');
        throw ApiException(
          'Your session has expired. Please log in again.',
          401,
        );
      }
    }
    return h;
  }

  static Future<Map<String, dynamic>> _get(String path,
      {bool auth = false}) async {
    final res = await http.get(
      Uri.parse('$_baseUrl$path'),
      headers: await _headers(auth: auth),
    );
    return _handle(res);
  }

  static Future<Map<String, dynamic>> _post(
      String path, Map<String, dynamic> body,
      {bool auth = false}) async {
    final res = await http.post(
      Uri.parse('$_baseUrl$path'),
      headers: await _headers(auth: auth),
      body: jsonEncode(body),
    );
    print('🔴 POST $path → ${res.statusCode} → ${res.body}');
    return _handle(res);
  }

  static Map<String, dynamic> _handle(http.Response res) {
    print('🔴 _handle: status=${res.statusCode} body=${res.body}');
    Map<String, dynamic> data;
    try {
      data = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(
        'Server error (${res.statusCode}): ${res.body}',
        res.statusCode,
      );
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    final msg = data['error'] as String? ??
        data['message'] as String? ??
        'Unknown error (${res.statusCode})';
    throw ApiException(msg, res.statusCode);
  }

  // ── Client APIs ──────────────────────────────────────────────────────────

  /// POST /users/signup
  /// Phone is always stored with the +91 prefix so it matches the Firebase
  /// phone number and the login lookup.
  static Future<void> createClientProfile({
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
    final normalisedPhone = phone.startsWith('+91') ? phone : '+91$phone';
    await _post('/users/signup', {
      'firebaseUid': firebaseUid,
      'fullName': name,
      'phone': normalisedPhone,
      'city': city,
      'state': state,
      'pincode': pincode,
      if (email != null && email.isNotEmpty) 'email': email,
      if (password != null && password.isNotEmpty) 'password': password,
      if (profilePhoto != null && profilePhoto.isNotEmpty)
        'profilePhoto': profilePhoto,
    });
  }

  /// GET /users/{firebaseUid}
  static Future<Map<String, dynamic>> getClientProfile(
      String firebaseUid) async {
    return _get('/users/$firebaseUid', auth: true);
  }

  /// POST /users/login — phone + password (no token needed for login itself)
  /// Phone is stored in DynamoDB with the +91 prefix (set during OTP signup),
  /// so we must send it the same way here.
  static Future<Map<String, dynamic>> loginClient({
    required String phone,
    required String password,
  }) async {
    final normalised = phone.startsWith('+91') ? phone : '+91$phone';
    print('📤 /users/login → phone: $normalised');
    return _post('/users/login', {
      'phone': normalised,
      'password': password,
    });
  }

  // ── Lawyer APIs ──────────────────────────────────────────────────────────

  /// POST /lawyer/login — firebaseUid / phone / password
  /// Phone is stored with +91 prefix (set during OTP signup), normalise here.
  static Future<Map<String, dynamic>> loginLawyer({
    String? firebaseUid,
    String? phone,
    String? password,
  }) async {
    final body = <String, dynamic>{};
    if (firebaseUid != null) body['firebaseUid'] = firebaseUid;
    if (phone != null) {
      final normalised = phone.startsWith('+91') ? phone : '+91$phone';
      body['phone'] = normalised;
    }
    if (password != null) body['password'] = password;
    return _post('/lawyer/login', body);
  }

  /// POST /lawyer/signup
  static Future<void> createLawyerProfile({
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
    final normalisedPhone = phone.startsWith('+91') ? phone : '+91$phone';
    final payload = {
      'firebaseUid': firebaseUid,
      'fullName': fullName,
      'phone': normalisedPhone,
      'gender': gender,
      'dob': dob,
      'address': address,
      'city': city,
      'state': state,
      'pincode': pincode,
      'password': password,
      if (profilePhoto != null && profilePhoto.isNotEmpty)
        'profilePhoto': profilePhoto,
    };
    print('🟡 /lawyer/signup payload: $payload');
    await _post('/lawyer/signup', payload);
  }

  /// POST /lawyer/professional-details
  static Future<void> submitProfessionalDetails({
    required String firebaseUid,
    required String barCouncilNumber,
    required String certificateUrl,
    required String aadhaarUrl,
    required String experience,
    required List<String> languages,
    required List<String> practiceAreas,
    required Map<String, dynamic> availability,
  }) async {
    await _post('/lawyer/professional-details', {
      'firebaseUid': firebaseUid,
      'barCouncilNumber': barCouncilNumber,
      'certificateUrl': certificateUrl,
      'aadhaarUrl': aadhaarUrl,
      'experience': experience,
      'languages': languages,
      'practiceAreas': practiceAreas,
      'availability': availability,
    }, auth: true);
  }

  /// GET /lawyer/profile-status/{firebaseUid}
  static Future<Map<String, dynamic>> getLawyerProfileStatus(
      String firebaseUid) async {
    return _get('/lawyer/profile-status/$firebaseUid', auth: true);
  }

  /// GET /lawyer/{firebaseUid}
  static Future<Map<String, dynamic>> getLawyerById(
      String firebaseUid) async {
    return _get('/lawyer/$firebaseUid', auth: true);
  }

  /// GET /lawyer/list
  static Future<List<dynamic>> getApprovedLawyers() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/lawyer/list'),
      headers: await _headers(auth: true),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    final err = jsonDecode(res.body) as Map<String, dynamic>;
    throw ApiException(
      err['error'] as String? ?? err['message'] as String? ?? 'Unknown error',
      res.statusCode,
    );
  }

  // ── Slot / Availability APIs ─────────────────────────────────────────────

  /// GET /lawyer/slots/{firebaseUid}?date=YYYY-MM-DD
  static Future<Map<String, dynamic>> getAvailableSlots(
      {required String firebaseUid, required String date}) async {
    return _get('/lawyer/slots/$firebaseUid?date=$date', auth: false);
  }

  /// GET /lawyer/availability/{firebaseUid}
  static Future<Map<String, dynamic>> getLawyerAvailability(
      String firebaseUid) async {
    return _get('/lawyer/availability/$firebaseUid', auth: true);
  }

  // ── Appointment APIs ─────────────────────────────────────────────────────

  /// POST /booking/create
  static Future<Map<String, dynamic>> bookAppointment({
    required String userId,
    required String lawyerId,
    required String caseType,
    required String consultationType,
    required String consultationMode,
    required String slotDate,
    required String slotTime,
    required double amount,
    String? paymentId,
  }) async {
    return _post('/booking/create', {
      'userId': userId,
      'lawyerId': lawyerId,
      'caseType': caseType,
      'consultationType': consultationType,
      'consultationMode': consultationMode,
      'slotDate': slotDate,
      'slotTime': slotTime,
      'amount': amount,
      if (paymentId != null) 'paymentId': paymentId,
    }, auth: true);
  }

  static Future<List<dynamic>> getClientAppointments(String clientId) async {
    final res = await http.get(
      Uri.parse('$_baseUrl/booking/user/$clientId'),
      headers: await _headers(auth: true),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return _unwrapBookings(jsonDecode(res.body));
    }
    final err = jsonDecode(res.body) as Map<String, dynamic>;
    throw ApiException(
      err['error'] as String? ?? err['message'] as String? ?? 'Unknown error',
      res.statusCode,
    );
  }

  static Future<List<dynamic>> getLawyerAppointments(String lawyerId) async {
    final res = await http.get(
      Uri.parse('$_baseUrl/booking/lawyer/$lawyerId'),
      headers: await _headers(auth: true),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return _unwrapBookings(jsonDecode(res.body));
    }
    final err = jsonDecode(res.body) as Map<String, dynamic>;
    throw ApiException(
      err['error'] as String? ?? err['message'] as String? ?? 'Unknown error',
      res.statusCode,
    );
  }

  /// Lambda returns either a plain array or a wrapped object like
  /// {"count": 2, "bookings": [...]}. Handle both.
  static List<dynamic> _unwrapBookings(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      final inner = decoded['bookings'] ?? decoded['items'] ?? decoded['data'];
      if (inner is List) return inner;
    }
    return [];
  }

  /// POST /booking/approve
  /// Called by the lawyer to confirm a pending booking.
  /// Per the API contract this endpoint ONLY approves — it has no concept
  /// of a "status" field, so it must never be used for rejection.
  static Future<void> approveBooking(String bookingId) async {
    await _post('/booking/approve', {'bookingId': bookingId}, auth: true);
  }

  /// POST /booking/reject-refund
  /// Called by the lawyer to reject a pending booking. This is a SEPARATE
  /// endpoint from /booking/approve — it also triggers the payment refund.
  static Future<void> rejectBooking(String bookingId) async {
    await _post('/booking/reject-refund', {'bookingId': bookingId}, auth: true);
  }

  // ── S3 Upload ────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> generateUploadUrl({
    required String fileName,
    required String folder,
  }) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/lawyer/upload-url'),
      headers: await _headers(auth: true),
      body: jsonEncode({'fileName': fileName, 'folder': folder}),
    );
    print('🔴 generate-url response: ${res.statusCode} → ${res.body}');
    return _handle(res);
  }

  static Future<void> uploadToS3({
    required String presignedUrl,
    required String filePath,
    required String contentType,
  }) async {
    final file = File(filePath);
    final fileSize = await file.length();

    const maxBytes = 5 * 1024 * 1024;
    if (fileSize > maxBytes) {
      final sizeMb = (fileSize / (1024 * 1024)).toStringAsFixed(1);
      throw ApiException(
        'File too large ($sizeMb MB). Max allowed is 5 MB.',
        413,
      );
    }

    print('Uploading to S3: $fileSize bytes, type: $contentType');

    final httpClient = HttpClient()
      ..connectionTimeout = const Duration(seconds: 30)
      ..idleTimeout = const Duration(seconds: 300);

    final request = await httpClient
        .putUrl(Uri.parse(presignedUrl))
        .timeout(const Duration(seconds: 60));

    request.headers.set(HttpHeaders.contentTypeHeader, contentType);
    request.contentLength = fileSize;
    request.headers.removeAll(HttpHeaders.transferEncodingHeader);

    await request.addStream(file.openRead());
    final response =
    await request.close().timeout(const Duration(seconds: 300));
    await response.drain<void>();

    print('S3 PUT response: ${response.statusCode}');

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw ApiException(
        'S3 upload failed (${response.statusCode})',
        response.statusCode,
      );
    }
    httpClient.close();
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, this.statusCode);
  @override
  String toString() => 'ApiException($statusCode): $message';
}