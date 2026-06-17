import '../../core/Services/api_client.dart';
import '../../core/utils/enums.dart';
import '../models/appointment_model.dart';

class AppointmentRepository {
  // ── Fetch ────────────────────────────────────────────────────────────────

  Future<List<AppointmentModel>> getClientAppointments(String clientId) async {
    final list = await ApiClient.getClientAppointments(clientId);
    return list
        .map((j) => _fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<List<AppointmentModel>> getLawyerAppointments(String lawyerId) async {
    final list = await ApiClient.getLawyerAppointments(lawyerId);
    return list
        .map((j) => _fromJson(j as Map<String, dynamic>))
        .toList();
  }

  // ── Book ─────────────────────────────────────────────────────────────────

  /// Books an appointment and returns the created AppointmentModel.
  Future<AppointmentModel> bookAppointment({
    required String clientId,
    required String clientName,
    required String lawyerId,
    required String lawyerName,
    required DateTime date,
    required String timeSlot,
    required ConsultationType consultationType,
    required double fee,
    String? paymentId,
  }) async {
    final res = await ApiClient.bookAppointment(
      clientId: clientId,
      lawyerId: lawyerId,
      date: '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      timeSlot: timeSlot,
      consultationType: consultationType.name,
      fee: fee,
      paymentId: paymentId,
    );
    return _fromJson(res);
  }

  // ── JSON parser ──────────────────────────────────────────────────────────

  AppointmentModel _fromJson(Map<String, dynamic> j) {
    return AppointmentModel(
      id: j['id'] as String? ?? j['appointmentId'] as String? ?? '',
      clientId: j['clientId'] as String? ?? '',
      clientName: j['clientName'] as String? ?? '',
      lawyerId: j['lawyerId'] as String? ?? '',
      lawyerName: j['lawyerName'] as String? ?? '',
      lawyerPhotoUrl: j['lawyerPhotoUrl'] as String?,
      appointmentDate: j['date'] != null
          ? DateTime.tryParse(j['date'].toString()) ?? DateTime.now()
          : DateTime.now(),
      timeSlot: j['timeSlot'] as String? ?? '',
      consultationType: _parseConsultationType(j['consultationType']),
      status: _parseStatus(j['status']),
      fee: (j['fee'] as num?)?.toDouble() ?? 0.0,
      paymentId: j['paymentId'] as String?,
      roomId: j['roomId'] as String?,
      createdAt: j['createdAt'] != null
          ? DateTime.tryParse(j['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  ConsultationType _parseConsultationType(dynamic v) {
    switch (v?.toString().toLowerCase()) {
      case 'audio': return ConsultationType.audio;
      case 'chat':  return ConsultationType.chat;
      default:      return ConsultationType.video;
    }
  }

  AppointmentStatus _parseStatus(dynamic v) {
    switch (v?.toString().toLowerCase()) {
      case 'confirmed':   return AppointmentStatus.confirmed;
      case 'completed':   return AppointmentStatus.completed;
      case 'cancelled':   return AppointmentStatus.cancelled;
      case 'rescheduled': return AppointmentStatus.rescheduled;
      default:            return AppointmentStatus.pending;
    }
  }
}
