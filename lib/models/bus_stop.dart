class BusStop {
  final String name;
  final String sinhala;
  final double lat;
  final double lng;
  final double distanceFromStart;
  final int order;

  BusStop({
    required this.name,
    required this.sinhala,
    required this.lat,
    required this.lng,
    required this.distanceFromStart,
    required this.order,
  });

  factory BusStop.fromMap(Map<String, dynamic> map) {
    return BusStop(
      name: map['name'] ?? '',
      sinhala: map['sinhala'] ?? '',
      lat: (map['lat'] ?? 0).toDouble(),
      lng: (map['lng'] ?? 0).toDouble(),
      distanceFromStart: (map['distanceFromStart'] ?? 0).toDouble(),
      order: map['order'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'sinhala': sinhala,
      'lat': lat,
      'lng': lng,
      'distanceFromStart': distanceFromStart,
      'order': order,
    };
  }
}
