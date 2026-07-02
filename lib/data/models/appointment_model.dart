import '../../core/utils/enums.dart';

class AppointmentModel {
  final String id;
  final String clientId;
  final String clientName;
  final String lawyerId;
  final String lawyerName;
  final String? lawyerPhotoUrl;
  final DateTime appointmentDate;
  final String timeSlot;        // e.g. "10:00 AM - 10:30 AM"
  final ConsultationType consultationType;
  final AppointmentStatus status;
  final double fee;
  final String? paymentId;
  final String? roomId;         // 100ms room id
  final DateTime createdAt;

  const AppointmentModel({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.lawyerId,
    required this.lawyerName,
    this.lawyerPhotoUrl,
    required this.appointmentDate,
    required this.timeSlot,
    required this.consultationType,
    required this.status,
    required this.fee,
    this.paymentId,
    this.roomId,
    required this.createdAt,
  });

  bool get isUpcoming =>
      status == AppointmentStatus.confirmed &&
          appointmentDate.isAfter(DateTime.now());

  bool get canJoin {
    final diff = appointmentDate.difference(DateTime.now()).inMinutes;
    return status == AppointmentStatus.confirmed && diff <= 10 && diff >= -60;
  }

  AppointmentModel copyWith({
    String? clientName,
    String? lawyerName,
    String? lawyerPhotoUrl,
  }) {
    return AppointmentModel(
      id: id,
      clientId: clientId,
      clientName: clientName ?? this.clientName,
      lawyerId: lawyerId,
      lawyerName: lawyerName ?? this.lawyerName,
      lawyerPhotoUrl: lawyerPhotoUrl ?? this.lawyerPhotoUrl,
      appointmentDate: appointmentDate,
      timeSlot: timeSlot,
      consultationType: consultationType,
      status: status,
      fee: fee,
      paymentId: paymentId,
      roomId: roomId,
      createdAt: createdAt,
    );
  }
}