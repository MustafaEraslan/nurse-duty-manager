class AppConstants {
  AppConstants._();

  static const String supabaseUrlEnvKey = 'SUPABASE_URL';
  static const String supabaseAnonKeyEnvKey = 'SUPABASE_ANON_KEY';
}

enum UserRole {
  headNurse('head_nurse'),
  nurse('nurse');

  final String value;
  const UserRole(this.value);

  static UserRole fromString(String value) =>
      UserRole.values.firstWhere((e) => e.value == value);
}

enum ShiftStatus {
  scheduled('scheduled'),
  active('active'),
  completed('completed'),
  cancelled('cancelled');

  final String value;
  const ShiftStatus(this.value);

  static ShiftStatus fromString(String value) =>
      ShiftStatus.values.firstWhere((e) => e.value == value);
}

enum PatientStatus {
  arrived('arrived'),
  left('left');

  final String value;
  const PatientStatus(this.value);

  static PatientStatus fromString(String value) =>
      PatientStatus.values.firstWhere((e) => e.value == value);
}

enum AlertType {
  patientArrived('PATIENT_ARRIVED', '🚨 Hasta geldi!'),
  goingToSleep('GOING_TO_SLEEP', '😴 Uykuya gidiyorum'),
  canSleep('CAN_SLEEP', '✅ Uykuya gidebilirsin'),
  breakTime('BREAK_TIME', '☕ Molaya çıkabilirsin'),
  needHelp('NEED_HELP', '🆘 Yardıma ihtiyacım var'),
  allClear('ALL_CLEAR', '✅ Her şey yolunda');

  final String value;
  final String label;
  const AlertType(this.value, this.label);

  static AlertType fromString(String value) =>
      AlertType.values.firstWhere((e) => e.value == value);
}
