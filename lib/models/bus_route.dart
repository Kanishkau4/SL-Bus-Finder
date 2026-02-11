import 'package:cloud_firestore/cloud_firestore.dart';
import 'bus_stop.dart';

class BusRoute {
  final String id;
  final String routeNumber;
  final String routeName;
  final String type; // normal, semi_luxury, luxury, expressway
  final String operator_; // SLTB, Private
  final double totalDistance;
  final List<BusStop> stops;
  final bool isActive;

  BusRoute({
    required this.id,
    required this.routeNumber,
    required this.routeName,
    required this.type,
    required this.operator_,
    required this.totalDistance,
    required this.stops,
    this.isActive = true,
  });

  factory BusRoute.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BusRoute(
      id: doc.id,
      routeNumber: data['routeNumber'] ?? '',
      routeName: data['routeName'] ?? '',
      type: data['type'] ?? 'normal',
      operator_: data['operator'] ?? 'SLTB',
      totalDistance: (data['totalDistance'] ?? 0).toDouble(),
      stops: (data['stops'] as List<dynamic>? ?? [])
          .map((s) => BusStop.fromMap(s as Map<String, dynamic>))
          .toList(),
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'routeNumber': routeNumber,
      'routeName': routeName,
      'type': type,
      'operator': operator_,
      'totalDistance': totalDistance,
      'stops': stops.map((s) => s.toMap()).toList(),
      'isActive': isActive,
    };
  }

  // start එකත් end එකත් අතර distance ගන්න
  double getDistanceBetweenStops(String startStop, String endStop) {
    double startDist = 0;
    double endDist = 0;
    for (var stop in stops) {
      if (stop.name.toLowerCase() == startStop.toLowerCase() ||
          stop.sinhala == startStop) {
        startDist = stop.distanceFromStart;
      }
      if (stop.name.toLowerCase() == endStop.toLowerCase() ||
          stop.sinhala == endStop) {
        endDist = stop.distanceFromStart;
      }
    }
    return (endDist - startDist).abs();
  }

  // Route එකේ particular stop එකක් තියෙනවද check කරන එක
  bool hasStop(String stopName) {
    return stops.any((s) =>
        s.name.toLowerCase().contains(stopName.toLowerCase()) ||
        s.sinhala.contains(stopName));
  }

  String get typeDisplay {
    switch (type) {
      case 'normal':
        return '🚌 සාමාන්‍ය';
      case 'semi_luxury':
        return '🚍 අර්ධ සුපිරි';
      case 'luxury':
        return '🚎 සුපිරි';
      case 'expressway':
        return '🚐 අධිවේගී';
      default:
        return '🚌 සාමාන්‍ය';
    }
  }
}
