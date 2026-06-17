import '../../core/utils/enums.dart';

class TimeSlot {
  final String startTime; // e.g. "10:00 AM"
  final String endTime;   // e.g. "10:30 AM"
  const TimeSlot({required this.startTime, required this.endTime});
}

class LawyerModel {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String city;
  final String state;
  final String pincode;
  final String? photoUrl;
  final Gender gender;
  final String? barCouncilNo;
  final String? govtIdUrl;
  final String? barCertUrl;
  final String? advocateIdUrl;
  final List<String> courts;
  final List<String> caseTypes;
  final int yearsOfExperience;
  final List<String> languages;
  final List<String> workingDays;
  final List<TimeSlot> timeSlots;
  final int maxBookingsPerDay;
  final double consultationFee;
  final String? fullAddress;
  final String? lawFirmName;
  final LawyerStatus status;
  final double rating;
  final int reviewCount;
  final bool isOnline;
  final DateTime createdAt;

  const LawyerModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.city,
    required this.state,
    required this.pincode,
    this.photoUrl,
    required this.gender,
    this.barCouncilNo,
    this.govtIdUrl,
    this.barCertUrl,
    this.advocateIdUrl,
    this.courts = const [],
    this.caseTypes = const [],
    this.yearsOfExperience = 0,
    this.languages = const [],
    this.workingDays = const [],
    this.timeSlots = const [],
    this.maxBookingsPerDay = 5,
    this.consultationFee = 0,
    this.fullAddress,
    this.lawFirmName,
    required this.status,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.isOnline = false,
    required this.createdAt,
  });

  bool get isApproved => status == LawyerStatus.approved;
  bool get isPending => status == LawyerStatus.pendingVerification;
}
