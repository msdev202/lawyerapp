import '../../core/utils/enums.dart';

class UserModel {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String city;
  final String state;
  final String pincode;
  final UserRole role;
  final String? govtIdUrl;
  final String? profilePhoto;
  final DateTime createdAt;
  /// For lawyers: 'PENDING' | 'APPROVED' | 'REJECTED'. Null for clients/admins.
  final String? verificationStatus;

  const UserModel({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    required this.city,
    required this.state,
    required this.pincode,
    required this.role,
    this.govtIdUrl,
    this.profilePhoto,
    required this.createdAt,
    this.verificationStatus,
  });

  bool get isLawyerApproved =>
      role == UserRole.lawyer &&
          (verificationStatus ?? '').toUpperCase() == 'APPROVED';

  UserModel copyWith({
    String? name, String? email, String? city,
    String? state, String? pincode, String? govtIdUrl,
    String? profilePhoto, String? verificationStatus,
  }) {
    return UserModel(
      id: id, phone: phone, role: role, createdAt: createdAt,
      name: name ?? this.name,
      email: email ?? this.email,
      city: city ?? this.city,
      state: state ?? this.state,
      pincode: pincode ?? this.pincode,
      govtIdUrl: govtIdUrl ?? this.govtIdUrl,
      profilePhoto: profilePhoto ?? this.profilePhoto,
      verificationStatus: verificationStatus ?? this.verificationStatus,
    );
  }
}