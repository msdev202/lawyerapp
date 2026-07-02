import '../../core/Services/api_client.dart';
import '../../core/utils/enums.dart';
import '../models/appointment_model.dart';

class AppointmentRepository {
  // ── Fetch ────────────────────────────────────────────────────────────────

  Future<List<AppointmentModel>> getClientAppointments(String clientId) async {
    print('📅 getClientAppointments($clientId)');
    final list = await ApiClient.getClientAppointments(clientId);
    print('📅 raw client appointments (${list.length}): $list');
    final parsed = list.map((j) => _fromJson(j as Map<String, dynamic>)).toList();
    // /booking/user/{userId} only returns lawyerId, not lawyerName — resolve
    // it here so the client's Appointments screen doesn't show a blank name.
    return _enrichLawyerNames(parsed);
  }

  Future<List<AppointmentModel>> getLawyerAppointments(String lawyerId) async {
    print('📅 getLawyerAppointments($lawyerId)');
    final list = await ApiClient.getLawyerAppointments(lawyerId);
    print('📅 raw lawyer appointments (${list.length}): $list');
    final parsed = list.map((j) => _fromJson(j as Map<String, dynamic>)).toList();
    // /booking/lawyer/{lawyerId} only returns userId, not clientName —
    // resolve it here so My Clients / Schedule / Chats show real names.
    return _enrichClientNames(parsed);
  }

  /// Fetches each unique client profile once and patches clientName in.
  Future<List<AppointmentModel>> _enrichClientNames(
      List<AppointmentModel> appointments) async {
    final ids = appointments
        .where((a) => a.clientName.isEmpty && a.clientId.isNotEmpty)
        .map((a) => a.clientId)
        .toSet();
    if (ids.isEmpty) return appointments;

    final names = <String, String>{};
    await Future.wait(ids.map((id) async {
      try {
        final profile = await ApiClient.getClientProfile(id);
        names[id] = profile['fullName'] as String? ??
            profile['name'] as String? ??
            '';
      } catch (e) {
        print('⚠️ Could not resolve client name for $id: $e');
      }
    }));

    return appointments
        .map((a) => names.containsKey(a.clientId) && names[a.clientId]!.isNotEmpty
        ? a.copyWith(clientName: names[a.clientId])
        : a)
        .toList();
  }

  /// Fetches each unique lawyer profile once and patches lawyerName in.
  Future<List<AppointmentModel>> _enrichLawyerNames(
      List<AppointmentModel> appointments) async {
    final ids = appointments
        .where((a) => a.lawyerName.isEmpty && a.lawyerId.isNotEmpty)
        .map((a) => a.lawyerId)
        .toSet();
    if (ids.isEmpty) return appointments;

    final names = <String, String>{};
    await Future.wait(ids.map((id) async {
      try {
        final json = await ApiClient.getLawyerById(id);
        final basic = json['basicDetails'] as Map<String, dynamic>? ?? json;
        names[id] = basic['fullName'] as String? ?? basic['name'] as String? ?? '';
      } catch (e) {
        print('⚠️ Could not resolve lawyer name for $id: $e');
      }
    }));

    return appointments
        .map((a) => names.containsKey(a.lawyerId) && names[a.lawyerId]!.isNotEmpty
        ? a.copyWith(lawyerName: names[a.lawyerId])
        : a)
        .toList();
  }

  // ── Book ─────────────────────────────────────────────────────────────────

  Future<AppointmentModel> bookAppointment({
    required String clientId,
    required String clientName,
    required String lawyerId,
    required String lawyerName,
    required DateTime date,
    required String timeSlot,
    required ConsultationType consultationType,
    required double fee,
    String caseType = 'General Consultation',
    String? paymentId,
  }) async {
    final slotDate =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    final res = await ApiClient.bookAppointment(
      userId: clientId,
      lawyerId: lawyerId,
      caseType: caseType,
      consultationType: fee > 0 ? 'Paid' : 'Free',
      consultationMode: consultationType.label,
      slotDate: slotDate,
      slotTime: timeSlot,
      amount: fee,
      paymentId: paymentId,
    );

    print('📅 bookAppointment response: $res');

    return AppointmentModel(
      id: res['bookingId'] as String? ?? '',
      clientId: clientId,
      clientName: clientName,
      lawyerId: lawyerId,
      lawyerName: lawyerName,
      appointmentDate: date,
      timeSlot: timeSlot,
      consultationType: consultationType,
      status: _parseStatus(res['bookingStatus']),
      fee: fee,
      paymentId: paymentId,
      createdAt: DateTime.now(),
    );
  }

  // ── JSON parser ──────────────────────────────────────────────────────────

  AppointmentModel _fromJson(Map<String, dynamic> j) {
    print('📅 parsing appointment: $j');

    final id = j['bookingId'] as String?
        ?? j['appointmentId'] as String?
        ?? j['id'] as String?
        ?? '';

    final rawDate = j['slotDate'] as String?
        ?? j['date'] as String?
        ?? j['appointmentDate'] as String?;

    final timeSlot = j['slotTime'] as String?
        ?? j['timeSlot'] as String?
        ?? j['time'] as String?
        ?? '';

    final appointmentDate = _combineDateAndTime(rawDate, timeSlot);

    final status = _parseStatus(j['bookingStatus'] ?? j['status']);
    final consultationType = _parseConsultationType(
        j['consultationMode'] ?? j['consultationType']);

    final model = AppointmentModel(
      id: id,
      clientId: j['userId'] as String? ?? j['clientId'] as String? ?? '',
      clientName: j['clientName'] as String? ?? j['userName'] as String? ?? '',
      lawyerId: j['lawyerId'] as String? ?? '',
      lawyerName: j['lawyerName'] as String? ?? '',
      lawyerPhotoUrl: j['lawyerPhotoUrl'] as String?,
      appointmentDate: appointmentDate,
      timeSlot: timeSlot,
      consultationType: consultationType,
      status: status,
      fee: (j['amount'] as num?)?.toDouble()
          ?? (j['fee'] as num?)?.toDouble()
          ?? 0.0,
      paymentId: j['paymentId'] as String?,
      roomId: j['roomId'] as String?,
      createdAt: j['createdAt'] != null
          ? DateTime.tryParse(j['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );

    print('📅 parsed → id=${model.id} client=${model.clientName} status=${model.status}');
    return model;
  }

  /// Combines a "YYYY-MM-DD" date string with a "h:mm AM/PM" time string
  /// into one DateTime. Previously appointmentDate only used the date,
  /// which meant every booking silently became "in the past" as soon as
  /// midnight ticked over on the appointment day — regardless of how many
  /// hours remained until the actual slot. That broke the Upcoming/Past
  /// tabs on both the client and lawyer Appointments screens.
  DateTime _combineDateAndTime(String? rawDate, String timeSlot) {
    final date = rawDate != null
        ? DateTime.tryParse(rawDate) ?? DateTime.now()
        : DateTime.now();

    final match = RegExp(r'(\d{1,2}):(\d{2})\s*([APap][Mm])')
        .firstMatch(timeSlot);
    if (match == null) return date;

    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final meridiem = match.group(3)!.toUpperCase();
    if (meridiem == 'PM' && hour != 12) hour += 12;
    if (meridiem == 'AM' && hour == 12) hour = 0;

    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  ConsultationType _parseConsultationType(dynamic v) {
    final s = v?.toString().toLowerCase() ?? '';
    if (s.contains('audio')) return ConsultationType.audio;
    if (s.contains('chat'))  return ConsultationType.chat;
    return ConsultationType.video;
  }

  AppointmentStatus _parseStatus(dynamic v) {
    switch (v?.toString().toLowerCase()) {
      case 'pending':     return AppointmentStatus.pending;
    // BUG FIX: backend uses 'APPROVED' (same convention as lawyer
    // verificationStatus), but this only checked for 'confirmed', so an
    // already-approved booking kept falling through to the default case
    // and showing up as "Pending" forever — causing repeat Approve taps
    // to fail with "Booking already approved".
      case 'approved':
      case 'confirmed':   return AppointmentStatus.confirmed;
      case 'completed':   return AppointmentStatus.completed;
      case 'rejected':
      case 'cancelled':   return AppointmentStatus.cancelled;
      case 'rescheduled': return AppointmentStatus.rescheduled;
      default:            return AppointmentStatus.pending;
    }
  }
}