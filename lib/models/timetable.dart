class Timetable {
  final String id;
  final String title;
  final String titleSi;
  final int distanceKm;
  final int travelTimeMinutes;
  final double fareRs;

  Timetable({
    required this.id,
    required this.title,
    this.titleSi = '',
    this.distanceKm = 0,
    this.travelTimeMinutes = 0,
    this.fareRs = 0.0,
  });

  /// ✅ FIX: Add fromMap factory
  factory Timetable.fromMap(String id, Map<String, dynamic> data) {
    return Timetable(
      id: id,
      title: data['title'] ?? '',
      titleSi: data['title_si'] ?? '',
      distanceKm: (data['distance_km'] as num?)?.toInt() ?? 0,
      travelTimeMinutes: (data['travel_time_minutes'] as num?)?.toInt() ?? 0,
      fareRs: (data['fare_rs'] as num?)?.toDouble() ?? 0.0,
    );
  }

  String getDisplayTitle(bool isSinhala) {
    if (isSinhala && titleSi.isNotEmpty) return titleSi;
    return title;
  }

  String get formattedTravelTime {
    final hours = travelTimeMinutes ~/ 60;
    final mins = travelTimeMinutes % 60;
    if (hours > 0 && mins > 0) return '${hours}h ${mins}m';
    if (hours > 0) return '${hours}h';
    return '${mins}m';
  }
}

class TimetableTrip {
  final String id;
  final String departure;
  final String arrival;
  final String operator_;
  final int order;

  TimetableTrip({
    required this.id,
    required this.departure,
    required this.arrival,
    required this.operator_,
    this.order = 0,
  });

  factory TimetableTrip.fromMap(String id, Map<String, dynamic> data) {
    return TimetableTrip(
      id: id,
      departure: data['departure'] ?? '',
      arrival: data['arrival'] ?? '',
      operator_: data['operator'] ?? '',
      order: (data['order'] as num?)?.toInt() ?? 0,
    );
  }

  bool get isSLTB => operator_.toUpperCase() == 'SLTB';

  get busPlate => null;
}
