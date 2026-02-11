import 'package:cloud_firestore/cloud_firestore.dart';

class FareRate {
  final String id;
  final String type;
  final double baseFare;
  final double perKmRate;
  final DateTime effectiveDate;
  final bool isActive;

  FareRate({
    required this.id,
    required this.type,
    required this.baseFare,
    required this.perKmRate,
    required this.effectiveDate,
    this.isActive = true,
  });

  factory FareRate.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FareRate(
      id: doc.id,
      type: data['type'] ?? 'normal',
      baseFare: (data['baseFare'] ?? 0).toDouble(),
      perKmRate: (data['perKmRate'] ?? 0).toDouble(),
      effectiveDate: (data['effectiveDate'] as Timestamp).toDate(),
      isActive: data['isActive'] ?? true,
    );
  }

  // Fare calculate කරන formula
  double calculateFare(double distanceKm) {
    if (distanceKm <= 0) return baseFare;
    return baseFare + (distanceKm * perKmRate);
  }
}
