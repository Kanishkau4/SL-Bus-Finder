class EmergencyContact {
  final String id;
  final String name;
  final String nameSi;
  final String number;
  final String category;
  final String icon;
  final int order;

  EmergencyContact({
    required this.id,
    required this.name,
    this.nameSi = '',
    required this.number,
    this.category = '',
    this.icon = 'phone',
    this.order = 0,
  });

  factory EmergencyContact.fromFirestore(
      Map<String, dynamic> data, String docId) {
    return EmergencyContact(
      id: docId,
      name: data['name'] ?? '',
      nameSi: data['name_si'] ?? '',
      number: data['number'] ?? '',
      category: data['category'] ?? '',
      icon: data['icon'] ?? 'phone',
      order: data['order'] ?? 0,
    );
  }

  String get nameSinhala => nameSi;

  String getDisplayName(bool isSinhala) {
    if (isSinhala && nameSi.isNotEmpty) return nameSi;
    return name;
  }
}
