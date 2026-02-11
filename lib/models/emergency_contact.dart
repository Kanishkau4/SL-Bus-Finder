import 'package:cloud_firestore/cloud_firestore.dart';

class EmergencyContact {
  final String id;
  final String name;
  final String nameSinhala;
  final String number;
  final String category;
  final String icon;

  EmergencyContact({
    required this.id,
    required this.name,
    required this.nameSinhala,
    required this.number,
    required this.category,
    required this.icon,
  });

  factory EmergencyContact.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return EmergencyContact(
      id: doc.id,
      name: data['name'] ?? '',
      nameSinhala: data['nameSinhala'] ?? '',
      number: data['number'] ?? '',
      category: data['category'] ?? '',
      icon: data['icon'] ?? 'phone',
    );
  }
}
