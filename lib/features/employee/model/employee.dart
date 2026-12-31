class OfficeConfig {
  const OfficeConfig({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMetres,
    required this.timezone,
    required this.standardWork,
  });

  factory OfficeConfig.fromJson(Map<String, dynamic> j) => OfficeConfig(
    name: j['name'] as String,
    latitude: (j['latitude'] as num).toDouble(),
    longitude: (j['longitude'] as num).toDouble(),
    radiusMetres: (j['radiusMetres'] as num).toInt(),
    timezone: j['timezone'] as String,
    standardWork: Duration(minutes: (j['standardWorkMinutes'] as num).toInt()),
  );

  final String name;
  final double latitude;
  final double longitude;
  final int radiusMetres;
  final String timezone;

  /// Length of a full day. Only used to draw the dashboard gauge.
  final Duration standardWork;
}

class Employee {
  const Employee({
    required this.id,
    required this.name,
    required this.department,
    required this.office,
  });

  factory Employee.fromJson(Map<String, dynamic> j) => Employee(
    id: j['id'] as String,
    name: j['name'] as String,
    department: j['department'] as String,
    office: OfficeConfig.fromJson(j['office'] as Map<String, dynamic>),
  );

  final String id;
  final String name;
  final String department;
  final OfficeConfig office;

  String get initials => name
      .split(' ')
      .where((p) => p.isNotEmpty)
      .take(2)
      .map((p) => p[0].toUpperCase())
      .join();
}
