import '../core/constants/app_constants.dart';

class Shift {
  final String id;
  final String nurseId;
  final String wardId;
  final DateTime startTime;
  final DateTime endTime;
  final ShiftStatus status;

  // Populated via joined queries; null when not requested.
  final String? nurseName;
  final String? wardName;

  Shift({
    required this.id,
    required this.nurseId,
    required this.wardId,
    required this.startTime,
    required this.endTime,
    required this.status,
    this.nurseName,
    this.wardName,
  });

  factory Shift.fromJson(Map<String, dynamic> json) {
    return Shift(
      id: json['id'] as String,
      nurseId: json['nurse_id'] as String,
      wardId: json['ward_id'] as String,
      startTime: DateTime.parse(json['start_time'] as String).toLocal(),
      endTime: DateTime.parse(json['end_time'] as String).toLocal(),
      status: ShiftStatus.fromString(json['status'] as String),
      nurseName: (json['profiles'] as Map<String, dynamic>?)?['full_name'] as String?,
      wardName: (json['wards'] as Map<String, dynamic>?)?['name'] as String?,
    );
  }
}
