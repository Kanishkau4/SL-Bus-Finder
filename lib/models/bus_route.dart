class BusRoute {
  final String id;
  final String routeNumber;
  final String from;
  final String to;
  final String? fromSi;
  final String? toSi;
  final double? normalFare;
  final double? expresswayFare;
  final List<String>? stops;
  final Map<String, dynamic>? schedule;

  BusRoute({
    required this.id,
    required this.routeNumber,
    required this.from,
    required this.to,
    this.fromSi,
    this.toSi,
    this.normalFare,
    this.expresswayFare,
    this.stops,
    this.schedule,
  });

  factory BusRoute.fromMap(String id, Map<String, dynamic> map) {
    return BusRoute(
      id: id,
      routeNumber: map['route_number'] ?? '',
      from: map['from'] ?? '',
      to: map['to'] ?? '',
      fromSi: map['from_si'],
      toSi: map['to_si'],
      normalFare: (map['normal_fare'] as num?)?.toDouble(),
      expresswayFare: (map['expressway_fare'] as num?)?.toDouble(),
      stops: (map['stops'] as List<dynamic>?)?.cast<String>(),
      schedule: map['schedule'] as Map<String, dynamic>?,
    );
  }

  String getDisplayName(bool isSinhala) {
    if (isSinhala && fromSi != null && toSi != null) {
      return '$fromSi → $toSi';
    }
    return '$from → $to';
  }

  // ✅ FIXED: Returns Map<String, double> so .entries works
  Map<String, double> getAvailableFares() {
    final fares = <String, double>{};
    if (normalFare != null) {
      fares['Normal'] = normalFare!;
    }
    if (expresswayFare != null) {
      fares['Expressway'] = expresswayFare!;
    }
    return fares;
  }

  static BusRoute fromFirestore(Map<String, dynamic> data, String id) {
    return BusRoute.fromMap(id, data);
  }

  Map<String, dynamic> toMap() {
    return {
      'route_number': routeNumber,
      'from': from,
      'to': to,
      'from_si': fromSi,
      'to_si': toSi,
      'normal_fare': normalFare,
      'expressway_fare': expresswayFare,
      'stops': stops,
      'schedule': schedule,
    };
  }
}
