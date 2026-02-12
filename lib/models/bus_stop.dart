class BusStop {
  final String id;
  final String name;
  final String nameSi;
  final double lat;
  final double lng;
  final bool hasCoords;

  BusStop({
    required this.id,
    required this.name,
    this.nameSi = '',
    this.lat = 0.0,
    this.lng = 0.0,
    this.hasCoords = false,
  });

  factory BusStop.fromFirestore(Map<String, dynamic> data, String docId) {
    return BusStop(
      id: docId,
      name: data['name'] ?? '',
      nameSi: data['name_si'] ?? '',
      lat: (data['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (data['lng'] as num?)?.toDouble() ?? 0.0,
      hasCoords: data['has_coords'] ?? false,
    );
  }

  String getDisplayName(bool isSinhala) {
    if (isSinhala && nameSi.isNotEmpty) return nameSi;
    return name;
  }

  static BusStop fromMap(String id, Map<String, dynamic> data) {
    return BusStop(
      id: id,
      name: data['name'] ?? '',
      nameSi: data['name_si'] ?? '',
      lat: (data['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (data['lng'] as num?)?.toDouble() ?? 0.0,
      hasCoords: data['has_coords'] ?? false,
    );
  }
}
