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
  final DateTime createdAt;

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
    required this.createdAt,
  });

  UserModel copyWith({
    String? name, String? email, String? city,
    String? state, String? pincode, String? govtIdUrl,
  }) {
    return UserModel(
      id: id, phone: phone, role: role, createdAt: createdAt,
      name: name ?? this.name,
      email: email ?? this.email,
      city: city ?? this.city,
      state: state ?? this.state,
      pincode: pincode ?? this.pincode,
      govtIdUrl: govtIdUrl ?? this.govtIdUrl,
    );
  }
}
