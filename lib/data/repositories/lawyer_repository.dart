import '../../core/Services/api_client.dart';
import '../models/lawyer_model.dart';
import '../../core/utils/enums.dart';

class LawyerRepository {
  // ── Fetch lists ──────────────────────────────────────────────────────────

  Future<List<LawyerModel>> getApprovedLawyers() async {
    final list = await ApiClient.getApprovedLawyers();
    print('✅ /lawyer/list returned ${list.length} lawyers');
    for (final item in list) {
      final j = item as Map<String, dynamic>;
      print('  → name=${j['fullName']} | practiceAreas=${j['practiceAreas']} | status=${j['verificationStatus']}');
    }
    return list.map((json) => _fromJson(json as Map<String, dynamic>)).toList();
  }

  // ── Single lawyer ────────────────────────────────────────────────────────

  Future<LawyerModel> getLawyerById(String firebaseUid) async {
    final json = await ApiClient.getLawyerById(firebaseUid);
    print('🟡 RAW getLawyerById response: $json');
    final basic = json['basicDetails'] as Map<String, dynamic>? ?? json;
    final prof  = json['professionalDetails'] as Map<String, dynamic>? ?? {};
    // The 'firebaseUid' key may not actually exist inside basicDetails on
    // every deployment of this endpoint. If it's missing, _fromMergedJson's
    // id falls back to '' — which never equals the real lawyerId used to
    // navigate here, and that mismatch caused an infinite rebuild loop in
    // booking_screen.dart (selectedLawyer.id != lawyerId forever).
    // Force-feed the firebaseUid we already know is correct so id is never empty.
    return _fromMergedJson({...basic, ...prof, 'firebaseUid': firebaseUid});
  }

  // ── Availability / slots ─────────────────────────────────────────────────

  Future<List<String>> getAvailableSlots(
      {required String firebaseUid, required String date}) async {
    final res = await ApiClient.getAvailableSlots(
        firebaseUid: firebaseUid, date: date);
    final slots = res['availableSlots'];
    if (slots is List) return slots.cast<String>();
    return [];
  }

  // ── S3 document upload ───────────────────────────────────────────────────

  Future<String> uploadDocument({
    required String fileName,
    required String filePath,
    required String contentType,
    String folder = 'lawyer-documents',
  }) async {
    final res = await ApiClient.generateUploadUrl(
        fileName: fileName, folder: folder);
    final uploadUrl = res['uploadUrl'] as String;
    final fileUrl   = res['fileUrl'] as String;
    await ApiClient.uploadToS3(
        presignedUrl: uploadUrl,
        filePath: filePath,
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
    required Map<String, dynamic> availability,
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

  LawyerModel _fromJson(Map<String, dynamic> json) {
    // /lawyer/list returns nested structure — flatten exactly like getLawyerById does
    final basic = json['basicDetails'] as Map<String, dynamic>? ?? json;
    final prof  = json['professionalDetails'] as Map<String, dynamic>? ?? {};
    final uid   = json['firebaseUid'] as String?
        ?? basic['firebaseUid'] as String?
        ?? basic['id'] as String?
        ?? '';
    return _fromMergedJson({...basic, ...prof, 'firebaseUid': uid});
  }

  LawyerModel _fromMergedJson(Map<String, dynamic> j) {
    List<String> asList(dynamic v) {
      if (v == null) return [];
      if (v is List) return v.cast<String>();
      if (v is String) return [v];
      return [];
    }

    // ── Parse availability ────────────────────────────────────────────────
    // API returns: { sunday: { available: true, startTime: "10:00 AM", endTime: "06:00 PM" }, ... }
    final availRaw = j['availability'];

    List<String> workingDays = [];
    List<TimeSlot> timeSlots = [];

    // Day order for display
    const dayOrder = [
      'monday', 'tuesday', 'wednesday', 'thursday',
      'friday', 'saturday', 'sunday'
    ];

    if (availRaw is Map) {
      // Extract working days where available == true
      workingDays = dayOrder
          .where((day) {
        final dayData = availRaw[day];
        if (dayData is Map) {
          return dayData['available'] == true;
        }
        return false;
      })
          .map((day) =>
      day[0].toUpperCase() + day.substring(1)) // capitalize
          .toList();

      // Extract time slot from the first available day
      for (final day in dayOrder) {
        final dayData = availRaw[day];
        if (dayData is Map && dayData['available'] == true) {
          final start = dayData['startTime'] as String?;
          final end   = dayData['endTime']   as String?;
          if (start != null && end != null) {
            timeSlots = [TimeSlot(startTime: start, endTime: end)];
          }
          break;
        }
      }
    }

    // ── Parse fee ─────────────────────────────────────────────────────────
    final fee = (j['consultationFee'] as num?)?.toDouble()
        ?? (j['fee'] as num?)?.toDouble()
        ?? 0.0;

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
      workingDays: workingDays,    // ✅ Fixed
      timeSlots: timeSlots,        // ✅ Fixed
      consultationFee: fee,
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