class Ward {
  final String id;
  final String name;
  final String hospitalName;

  Ward({required this.id, required this.name, required this.hospitalName});

  factory Ward.fromJson(Map<String, dynamic> json) {
    return Ward(
      id: json['id'] as String,
      name: json['name'] as String,
      hospitalName: json['hospital_name'] as String,
    );
  }
}
