import '../../core/Services/api_client.dart';
import '../models/lawyer_model.dart';
import '../../core/utils/enums.dart';

class LawyerRepository {
  // ── Fetch lists ──────────────────────────────────────────────────────────

  /// GET /lawyer/list — All approved lawyers for client home/services screens.
  Future<List<LawyerModel>> getApprovedLawyers() async {
    final list = await ApiClient.getApprovedLawyers();
    return list.map((json) => _fromJson(json as Map<String, dynamic>)).toList();
  }

  /// GET /lawyer/pending — Pending lawyers for admin verification screen.
  Future<List<LawyerModel>> getPendingLawyers() async {
    final list = await ApiClient.getPendingLawyers();
    return list.map((json) => _fromJson(json as Map<String, dynamic>)).toList();
  }

  // ── Single lawyer ────────────────────────────────────────────────────────

  /// GET /lawyer/{firebaseUid}
  Future<LawyerModel> getLawyerById(String firebaseUid) async {
    final json = await ApiClient.getLawyerById(firebaseUid);
    // Response has { basicDetails: {...}, professionalDetails: {...} }
    final basic = json['basicDetails'] as Map<String, dynamic>? ?? json;
    final prof  = json['professionalDetails'] as Map<String, dynamic>? ?? {};
    return _fromMergedJson({...basic, ...prof});
  }

  // ── Availability / slots ─────────────────────────────────────────────────

  /// GET /lawyer/available-slots/{uid}?date=YYYY-MM-DD
  Future<List<String>> getAvailableSlots(
      {required String firebaseUid, required String date}) async {
    final res = await ApiClient.getAvailableSlots(
        firebaseUid: firebaseUid, date: date);
    final slots = res['availableSlots'];
    if (slots is List) return slots.cast<String>();
    return [];
  }

  // ── Admin actions ────────────────────────────────────────────────────────

  Future<void> approveLawyer(String firebaseUid) =>
      ApiClient.approveLawyer(firebaseUid);

  Future<void> rejectLawyer(
      {required String firebaseUid, required String reason}) =>
      ApiClient.rejectLawyer(firebaseUid: firebaseUid, reason: reason);

  // ── S3 document upload ───────────────────────────────────────────────────

  /// 1. Get pre-signed URL from backend
  /// 2. PUT file bytes directly to S3
  /// Returns the permanent fileUrl to store in DynamoDB.
  Future<String> uploadDocument({
    required String fileName,
    required List<int> fileBytes,
    required String contentType,
    String folder = 'lawyer-documents',
  }) async {
    final res = await ApiClient.generateUploadUrl(
        fileName: fileName, folder: folder);
    final uploadUrl = res['uploadUrl'] as String;
    final fileUrl   = res['fileUrl'] as String;
    await ApiClient.uploadToS3(
        presignedUrl: uploadUrl,
        fileBytes: fileBytes,
        contentType: contentType);
    return fileUrl;
  }

  // ── Professional details ─────────────────────────────────────────────────

  Future<void> submitProfessionalDetails({
    required String firebaseUid,
    required String barCouncilNumber,
    required String certificateUrl,
    required String aadhaarUrl,
    required String experience,
    required List<String> languages,
    required List<String> practiceAreas,
    required String availability,
  }) =>
      ApiClient.submitProfessionalDetails(
        firebaseUid: firebaseUid,
        barCouncilNumber: barCouncilNumber,
        certificateUrl: certificateUrl,
        aadhaarUrl: aadhaarUrl,
        experience: experience,
        languages: languages,
        practiceAreas: practiceAreas,
        availability: availability,
      );

  // ── JSON → LawyerModel ───────────────────────────────────────────────────

  LawyerModel _fromJson(Map<String, dynamic> json) => _fromMergedJson(json);

  LawyerModel _fromMergedJson(Map<String, dynamic> j) {
    // Parse case types / practice areas (API sends "practiceAreas")
    List<String> asList(dynamic v) {
      if (v == null) return [];
      if (v is List) return v.cast<String>();
      if (v is String) return [v];
      return [];
    }

    return LawyerModel(
      id: j['firebaseUid'] as String? ?? j['id'] as String? ?? '',
      name: j['fullName'] as String? ?? j['name'] as String? ?? '',
      phone: j['phone'] as String? ?? '',
      email: j['email'] as String? ?? '',
      city: j['city'] as String? ?? '',
      state: j['state'] as String? ?? '',
      pincode: j['pincode'] as String? ?? '',
      photoUrl: j['profilePhoto'] as String?,
      gender: _parseGender(j['gender']),
      barCouncilNo: j['barCouncilNumber'] as String?,
      govtIdUrl: j['aadhaarUrl'] as String?,
      barCertUrl: j['certificateUrl'] as String?,
      caseTypes: asList(j['practiceAreas']),
      languages: asList(j['languages']),
      yearsOfExperience: _parseExp(j['experience']),
      status: _parseStatus(j['verificationStatus']),
      rating: (j['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (j['reviewCount'] as num?)?.toInt() ?? 0,
      isOnline: j['isOnline'] as bool? ?? false,
      createdAt: j['createdAt'] != null
          ? DateTime.tryParse(j['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Gender _parseGender(dynamic v) {
    if (v == null) return Gender.male;
    return v.toString().toLowerCase() == 'female' ? Gender.female : Gender.male;
  }

  int _parseExp(dynamic v) {
    if (v == null) return 0;
    final s = v.toString().replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(s) ?? 0;
  }

  LawyerStatus _parseStatus(dynamic v) {
    switch (v?.toString().toUpperCase()) {
      case 'APPROVED':  return LawyerStatus.approved;
      case 'REJECTED':  return LawyerStatus.rejected;
      default:          return LawyerStatus.pendingVerification;
    }
  }
}