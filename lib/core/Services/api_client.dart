import 'dart:convert';
import 'package:http/http.dart' as http;

/// Central HTTP client for all AWS API Gateway calls.
/// Base URL points to the dev stage of the Lawyer App backend.
class ApiClient {
  static const String _baseUrl =
      'https://qcxgr1ncd6.execute-api.ap-south-1.amazonaws.com/dev';

  // ── helpers ──────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> _get(String path) async {
    final res = await http.get(Uri.parse('$_baseUrl$path'));
    return _handle(res);
  }

  static Future<Map<String, dynamic>> _post(
      String path, Map<String, dynamic> body) async {
    final res = await http.post(
      Uri.parse('$_baseUrl$path'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    return _handle(res);
  }

  static Map<String, dynamic> _handle(http.Response res) {
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    throw ApiException(data['error'] ?? 'Unknown error', res.statusCode);
  }

  // ── Client APIs ──────────────────────────────────────────────────────────

  /// POST /client/signup
  /// Creates a new client profile in DynamoDB.
  static Future<void> createClientProfile({
    required String firebaseUid,
    required String name,
    required String phone,
    required String city,
    required String state,
    required String pincode,
    String? email,
  }) async {
    await _post('/client/signup', {
      'firebaseUid': firebaseUid,
      'name': name,
      'phone': phone,
      'city': city,
      'state': state,
      'pincode': pincode,
      if (email != null && email.isNotEmpty) 'email': email,
    });
  }

  /// GET /client/{firebaseUid}
  /// Returns a client's profile. Throws ApiException(404) if not found.
  static Future<Map<String, dynamic>> getClientProfile(
      String firebaseUid) async {
    return _get('/client/$firebaseUid');
  }

  // ── Lawyer APIs ──────────────────────────────────────────────────────────

  /// POST /lawyer/signup
  /// Creates a new lawyer profile in DynamoDB (lawyer-lawyers table).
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
    String? profilePhoto,
  }) async {
    await _post('/lawyer/signup', {
      'firebaseUid': firebaseUid,
      'fullName': fullName,
      'phone': phone,
      'gender': gender,
      'dob': dob,
      'address': address,
      'city': city,
      'state': state,
      'pincode': pincode,
      if (profilePhoto != null) 'profilePhoto': profilePhoto,
    });
  }

  /// POST /lawyer/professional-details
  /// Submits lawyer professional info; sets verificationStatus = PENDING.
  static Future<void> submitProfessionalDetails({
    required String firebaseUid,
    required String barCouncilNumber,
    required String certificateUrl,
    required String aadhaarUrl,
    required String experience,
    required List<String> languages,
    required List<String> practiceAreas,
    required String availability,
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
    });
  }

  /// GET /lawyer/profile-status/{firebaseUid}
  /// Returns profileCompleted + verificationStatus.
  static Future<Map<String, dynamic>> getLawyerProfileStatus(
      String firebaseUid) async {
    return _get('/lawyer/profile-status/$firebaseUid');
  }

  /// GET /lawyer/{firebaseUid}
  /// Returns full lawyer info (basicDetails + professionalDetails).
  /// Throws ApiException(404) if not found.
  static Future<Map<String, dynamic>> getLawyerById(
      String firebaseUid) async {
    return _get('/lawyer/$firebaseUid');
  }

  /// GET /lawyer/list
  /// Returns all APPROVED lawyers.
  static Future<List<dynamic>> getApprovedLawyers() async {
    final res = await http.get(Uri.parse('$_baseUrl/lawyer/list'));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    final err = jsonDecode(res.body) as Map<String, dynamic>;
    throw ApiException(err['error'] ?? 'Unknown error', res.statusCode);
  }

  /// GET /lawyer/pending
  /// Returns all lawyers with verificationStatus = PENDING (Admin only).
  static Future<List<dynamic>> getPendingLawyers() async {
    final res = await http.get(Uri.parse('$_baseUrl/lawyer/pending'));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    final err = jsonDecode(res.body) as Map<String, dynamic>;
    throw ApiException(err['error'] ?? 'Unknown error', res.statusCode);
  }

  /// POST /lawyer/approve  — Admin action
  static Future<void> approveLawyer(String firebaseUid) async {
    await _post('/lawyer/approve', {'firebaseUid': firebaseUid});
  }

  /// POST /lawyer/reject  — Admin action
  static Future<void> rejectLawyer(
      {required String firebaseUid, required String reason}) async {
    await _post('/lawyer/reject', {
      'firebaseUid': firebaseUid,
      'reason': reason,
    });
  }

  // ── Slot / Availability APIs ─────────────────────────────────────────────

  /// GET /lawyer/available-slots/{firebaseUid}?date=YYYY-MM-DD
  static Future<Map<String, dynamic>> getAvailableSlots(
      {required String firebaseUid, required String date}) async {
    return _get('/lawyer/available-slots/$firebaseUid?date=$date');
  }

  /// GET /lawyer/availability/{firebaseUid}
  static Future<Map<String, dynamic>> getLawyerAvailability(
      String firebaseUid) async {
    return _get('/lawyer/availability/$firebaseUid');
  }

  // ── Appointment APIs ─────────────────────────────────────────────────────

  /// POST /appointment/book
  /// Creates a new appointment and returns appointment details.
  static Future<Map<String, dynamic>> bookAppointment({
    required String clientId,
    required String lawyerId,
    required String date,      // YYYY-MM-DD
    required String timeSlot,  // e.g. "10:00 AM"
    required String consultationType, // "video" | "audio" | "chat"
    required double fee,
    String? paymentId,
  }) async {
    return _post('/appointment/book', {
      'clientId': clientId,
      'lawyerId': lawyerId,
      'date': date,
      'timeSlot': timeSlot,
      'consultationType': consultationType,
      'fee': fee,
      if (paymentId != null) 'paymentId': paymentId,
    });
  }

  /// GET /appointment/client/{clientId}
  /// Returns all appointments for a client.
  static Future<List<dynamic>> getClientAppointments(String clientId) async {
    final res = await http.get(Uri.parse('$_baseUrl/appointment/client/$clientId'));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    final err = jsonDecode(res.body) as Map<String, dynamic>;
    throw ApiException(err['error'] ?? 'Unknown error', res.statusCode);
  }

  /// GET /appointment/lawyer/{lawyerId}
  /// Returns all appointments for a lawyer.
  static Future<List<dynamic>> getLawyerAppointments(String lawyerId) async {
    final res = await http.get(Uri.parse('$_baseUrl/appointment/lawyer/$lawyerId'));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    final err = jsonDecode(res.body) as Map<String, dynamic>;
    throw ApiException(err['error'] ?? 'Unknown error', res.statusCode);
  }

  // ── S3 Upload ────────────────────────────────────────────────────────────

  /// POST /upload/generate-url
  /// Returns { uploadUrl, fileUrl } — uploadUrl expires in 5 minutes.
  static Future<Map<String, dynamic>> generateUploadUrl({
    required String fileName,
    required String folder, // e.g. "lawyer-documents"
  }) async {
    return _post('/upload/generate-url', {
      'fileName': fileName,
      'folder': folder,
    });
  }

  /// Uploads a file to S3 using the pre-signed PUT URL.
  static Future<void> uploadToS3(
      {required String presignedUrl,
        required List<int> fileBytes,
        required String contentType}) async {
    final res = await http.put(
      Uri.parse(presignedUrl),
      headers: {'Content-Type': contentType},
      body: fileBytes,
    );
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw ApiException('S3 upload failed (${res.statusCode})', res.statusCode);
    }
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, this.statusCode);
  @override
  String toString() => 'ApiException($statusCode): $message';
}
