import '../core/constants/app_constants.dart';

class Profile {
  final String id;
  final String fullName;
  final UserRole role;
  final String? wardId;
  final String? fcmToken;

  Profile({
    required this.id,
    required this.fullName,
    required this.role,
    this.wardId,
    this.fcmToken,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      fullName: json['full_name'] as String,
      role: UserRole.fromString(json['role'] as String),
      wardId: json['ward_id'] as String?,
      fcmToken: json['fcm_token'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'role': role.value,
        'ward_id': wardId,
        'fcm_token': fcmToken,
      };
}
