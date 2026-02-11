import 'package:cloud_firestore/cloud_firestore.dart';

class BusSchedule {
  final String id;
  final String routeId;
  final String routeNumber;
  final String departureTime;
  final String arrivalTime;
  final String departureStop;
  final String arrivalStop;
  final String frequency;
  final List<String> daysOfWeek;
  final String type;

  BusSchedule({
    required this.id,
    required this.routeId,
    required this.routeNumber,
    required this.departureTime,
    required this.arrivalTime,
    required this.departureStop,
    required this.arrivalStop,
    required this.frequency,
    required this.daysOfWeek,
    required this.type,
  });

  factory BusSchedule.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BusSchedule(
      id: doc.id,
      routeId: data['routeId'] ?? '',
      routeNumber: data['routeNumber'] ?? '',
      departureTime: data['departureTime'] ?? '',
      arrivalTime: data['arrivalTime'] ?? '',
      departureStop: data['departureStop'] ?? '',
      arrivalStop: data['arrivalStop'] ?? '',
      frequency: data['frequency'] ?? '',
      daysOfWeek: List<String>.from(data['daysOfWeek'] ?? []),
      type: data['type'] ?? 'normal',
    );
  }
}
