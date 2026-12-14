class BeatModel {
  final int id;
  final String name;
  final String code;
  final String? dayOfWeek;
  final String? territory;
  final String status;
  final int retailersCount;

  const BeatModel({
    required this.id,
    required this.name,
    required this.code,
    this.dayOfWeek,
    this.territory,
    required this.status,
    this.retailersCount = 0,
  });

  factory BeatModel.fromJson(Map<String, dynamic> json) {
    return BeatModel(
      id: _toInt(json['id']),
      name: (json['beat_name'] ?? json['name'] ?? '').toString(),
      code: (json['beat_code'] ?? json['code'] ?? '').toString(),
      dayOfWeek: (json['day_of_week'] ?? json['dayOfWeek'])?.toString(),
      territory: json['territory']?.toString(),
      status: (json['status'] ?? 'active').toString(),
      retailersCount:
          _toInt(json['retailers_count'] ?? json['retailersCount']),
    );
  }
}

int _toInt(dynamic v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
