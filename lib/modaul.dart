class ParkSession {
  final double lat;
  final double lng;
  final String timeText;
  final String note;
  final String? photoPath;

  ParkSession({
    required this.lat,
    required this.lng,
    required this.timeText,
    required this.note,
    this.photoPath,
  });

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lng': lng,
        'timeText': timeText,
        'note': note,
        'photoPath': photoPath,
      };

  factory ParkSession.fromJson(Map<String, dynamic> json) => ParkSession(
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        timeText: json['timeText'] as String? ?? '',
        note: json['note'] as String? ?? '',
        photoPath: json['photoPath'] as String?,
      );
}