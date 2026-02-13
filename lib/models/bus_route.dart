class BusRoute {
  final String id;
  final String routeNumber;
  final String from;
  final String to;
  final String? fromSi;
  final String? toSi;
  final double? normalFare;
  final double? semiLuxuryFare;
  final double? acFare;
  final double? superLuxuryFare;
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
    this.semiLuxuryFare,
    this.acFare,
    this.superLuxuryFare,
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
      semiLuxuryFare: (map['semi_luxury_fare'] as num?)?.toDouble(),
      acFare: (map['ac_fare'] as num?)?.toDouble(),
      superLuxuryFare: (map['super_luxury_fare'] as num?)?.toDouble(),
      expresswayFare: (map['expressway_fare'] as num?)?.toDouble(),
      stops: (map['stops'] as List<dynamic>?)?.cast<String>(),
      schedule: map['schedule'] as Map<String, dynamic>?,
    );
  }

  String getDisplayName(bool isSinhala) {
    if (isSinhala && (fromSi ?? '').isNotEmpty && (toSi ?? '').isNotEmpty) {
      return '$fromSi → $toSi';
    }
    return '$from → $to';
  }

  Map<String, double> getAvailableFares() {
    final fares = <String, double>{};
    if (normalFare != null && normalFare! > 0) {
      fares['Normal'] = normalFare!;
    }
    if (semiLuxuryFare != null && semiLuxuryFare! > 0) {
      fares['Semi Luxury'] = semiLuxuryFare!;
    }
    if (acFare != null && acFare! > 0) {
      fares['A/C'] = acFare!;
    }
    if (superLuxuryFare != null && superLuxuryFare! > 0) {
      fares['Super Luxury'] = superLuxuryFare!;
    }
    if (expresswayFare != null && expresswayFare! > 0) {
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
      'semi_luxury_fare': semiLuxuryFare,
      'ac_fare': acFare,
      'super_luxury_fare': superLuxuryFare,
      'expressway_fare': expresswayFare,
      'stops': stops,
      'schedule': schedule,
    };
  }
}
