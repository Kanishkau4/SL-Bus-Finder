import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/bus_route.dart';
import '../models/fare_rate.dart';
import '../models/schedule.dart';
import '../models/emergency_contact.dart';

class FirebaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ========== ROUTES ==========

  // සියලුම routes ගන්න
  Future<List<BusRoute>> getAllRoutes() async {
    final snapshot =
        await _db.collection('routes').where('isActive', isEqualTo: true).get();
    return snapshot.docs.map((doc) => BusRoute.fromFirestore(doc)).toList();
  }

  // Start සහ End stops දුන්නම matching routes හොයන එක
  Future<List<BusRoute>> searchRoutes(String startStop, String endStop) async {
    final allRoutes = await getAllRoutes();
    return allRoutes.where((route) {
      bool hasStart = route.hasStop(startStop);
      bool hasEnd = route.hasStop(endStop);
      if (hasStart && hasEnd) {
        // start stop එක end stop එකට කලින් ආවද check කරන්න
        int startIdx = route.stops.indexWhere((s) =>
            s.name.toLowerCase().contains(startStop.toLowerCase()) ||
            s.sinhala.contains(startStop));
        int endIdx = route.stops.indexWhere((s) =>
            s.name.toLowerCase().contains(endStop.toLowerCase()) ||
            s.sinhala.contains(endStop));
        return startIdx < endIdx;
      }
      return false;
    }).toList();
  }

  // Interchange routes හොයන එක - direct route නැත්නම්
  Future<List<Map<String, dynamic>>> findInterchangeRoutes(
      String startStop, String endStop) async {
    final allRoutes = await getAllRoutes();
    List<Map<String, dynamic>> interchangeOptions = [];

    // Start stop තියෙන routes
    final startRoutes = allRoutes.where((r) => r.hasStop(startStop)).toList();
    // End stop තියෙන routes
    final endRoutes = allRoutes.where((r) => r.hasStop(endStop)).toList();

    for (var sRoute in startRoutes) {
      for (var eRoute in endRoutes) {
        if (sRoute.id == eRoute.id) continue;

        // Common stops (interchange points) හොයන එක
        for (var sStop in sRoute.stops) {
          for (var eStop in eRoute.stops) {
            if (sStop.name == eStop.name) {
              // start route එකේ order check
              int startOrderInFirstRoute = sRoute.stops.indexWhere((s) =>
                  s.name.toLowerCase().contains(startStop.toLowerCase()));
              int interchangeOrderInFirstRoute =
                  sRoute.stops.indexWhere((s) => s.name == sStop.name);
              int interchangeOrderInSecondRoute =
                  eRoute.stops.indexWhere((s) => s.name == sStop.name);
              int endOrderInSecondRoute = eRoute.stops.indexWhere(
                  (s) => s.name.toLowerCase().contains(endStop.toLowerCase()));

              if (startOrderInFirstRoute < interchangeOrderInFirstRoute &&
                  interchangeOrderInSecondRoute < endOrderInSecondRoute) {
                interchangeOptions.add({
                  'firstRoute': sRoute,
                  'secondRoute': eRoute,
                  'interchangeStop': sStop.name,
                  'interchangeStopSinhala': sStop.sinhala,
                });
              }
            }
          }
        }
      }
    }
    return interchangeOptions;
  }

  // ========== FARE RATES ==========

  Future<List<FareRate>> getFareRates() async {
    final snapshot = await _db
        .collection('fare_rates')
        .where('isActive', isEqualTo: true)
        .get();
    return snapshot.docs.map((doc) => FareRate.fromFirestore(doc)).toList();
  }

  Future<FareRate?> getFareRateByType(String type) async {
    final snapshot = await _db
        .collection('fare_rates')
        .where('type', isEqualTo: type)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return null;
    return FareRate.fromFirestore(snapshot.docs.first);
  }

  // ========== SCHEDULES ==========

  Future<List<BusSchedule>> getSchedulesForRoute(String routeNumber) async {
    final snapshot = await _db
        .collection('schedules')
        .where('routeNumber', isEqualTo: routeNumber)
        .orderBy('departureTime')
        .get();
    return snapshot.docs.map((doc) => BusSchedule.fromFirestore(doc)).toList();
  }

  // ========== EMERGENCY ==========

  Future<List<EmergencyContact>> getEmergencyContacts() async {
    final snapshot = await _db.collection('emergency_contacts').get();
    return snapshot.docs
        .map((doc) => EmergencyContact.fromFirestore(doc))
        .toList();
  }

  // ========== SAMPLE DATA SEEDER ==========
  // මුලින්ම app එක run කරනකොට sample data add කරන්න මේක call කරන්න
  Future<void> seedSampleData() async {
    // Check if data already exists
    final existingRoutes = await _db.collection('routes').limit(1).get();
    if (existingRoutes.docs.isNotEmpty) return;

    // Sample Routes
    final routes = [
      {
        'routeNumber': '1',
        'routeName': 'Colombo Fort - Kandy',
        'type': 'normal',
        'operator': 'SLTB',
        'totalDistance': 116.0,
        'isActive': true,
        'stops': [
          {
            'name': 'Colombo Fort',
            'sinhala': 'කොළඹ කොටුව',
            'lat': 6.9344,
            'lng': 79.8428,
            'distanceFromStart': 0.0,
            'order': 0
          },
          {
            'name': 'Kadawatha',
            'sinhala': 'කඩවත',
            'lat': 7.0012,
            'lng': 79.9528,
            'distanceFromStart': 15.0,
            'order': 1
          },
          {
            'name': 'Nittambuwa',
            'sinhala': 'නිට්ටඹුව',
            'lat': 7.0833,
            'lng': 80.0833,
            'distanceFromStart': 28.0,
            'order': 2
          },
          {
            'name': 'Warakapola',
            'sinhala': 'වරකාපොල',
            'lat': 7.2333,
            'lng': 80.2000,
            'distanceFromStart': 48.0,
            'order': 3
          },
          {
            'name': 'Kegalle',
            'sinhala': 'කෑගල්ල',
            'lat': 7.2523,
            'lng': 80.3466,
            'distanceFromStart': 65.0,
            'order': 4
          },
          {
            'name': 'Mawanella',
            'sinhala': 'මාවනැල්ල',
            'lat': 7.2553,
            'lng': 80.4526,
            'distanceFromStart': 78.0,
            'order': 5
          },
          {
            'name': 'Kadugannawa',
            'sinhala': 'කඩුගන්නාව',
            'lat': 7.2548,
            'lng': 80.5245,
            'distanceFromStart': 92.0,
            'order': 6
          },
          {
            'name': 'Peradeniya',
            'sinhala': 'පේරාදෙණිය',
            'lat': 7.2710,
            'lng': 80.5940,
            'distanceFromStart': 104.0,
            'order': 7
          },
          {
            'name': 'Kandy',
            'sinhala': 'මහනුවර',
            'lat': 7.2906,
            'lng': 80.6337,
            'distanceFromStart': 116.0,
            'order': 8
          },
        ],
      },
      {
        'routeNumber': '2',
        'routeName': 'Colombo Fort - Galle',
        'type': 'normal',
        'operator': 'SLTB',
        'totalDistance': 126.0,
        'isActive': true,
        'stops': [
          {
            'name': 'Colombo Fort',
            'sinhala': 'කොළඹ කොටුව',
            'lat': 6.9344,
            'lng': 79.8428,
            'distanceFromStart': 0.0,
            'order': 0
          },
          {
            'name': 'Moratuwa',
            'sinhala': 'මොරටුව',
            'lat': 6.7731,
            'lng': 79.8821,
            'distanceFromStart': 18.0,
            'order': 1
          },
          {
            'name': 'Panadura',
            'sinhala': 'පානදුර',
            'lat': 6.7139,
            'lng': 79.9046,
            'distanceFromStart': 25.0,
            'order': 2
          },
          {
            'name': 'Kalutara',
            'sinhala': 'කළුතර',
            'lat': 6.5854,
            'lng': 79.9607,
            'distanceFromStart': 40.0,
            'order': 3
          },
          {
            'name': 'Aluthgama',
            'sinhala': 'අළුත්ගම',
            'lat': 6.4306,
            'lng': 80.0026,
            'distanceFromStart': 58.0,
            'order': 4
          },
          {
            'name': 'Ambalangoda',
            'sinhala': 'අම්බලන්ගොඩ',
            'lat': 6.2364,
            'lng': 80.0535,
            'distanceFromStart': 82.0,
            'order': 5
          },
          {
            'name': 'Hikkaduwa',
            'sinhala': 'හික්කඩුව',
            'lat': 6.1395,
            'lng': 80.1010,
            'distanceFromStart': 98.0,
            'order': 6
          },
          {
            'name': 'Galle',
            'sinhala': 'ගාල්ල',
            'lat': 6.0535,
            'lng': 80.2210,
            'distanceFromStart': 126.0,
            'order': 7
          },
        ],
      },
      {
        'routeNumber': '32',
        'routeName': 'Kandy - Nuwara Eliya',
        'type': 'normal',
        'operator': 'SLTB',
        'totalDistance': 80.0,
        'isActive': true,
        'stops': [
          {
            'name': 'Kandy',
            'sinhala': 'මහනුවර',
            'lat': 7.2906,
            'lng': 80.6337,
            'distanceFromStart': 0.0,
            'order': 0
          },
          {
            'name': 'Peradeniya',
            'sinhala': 'පේරාදෙණිය',
            'lat': 7.2710,
            'lng': 80.5940,
            'distanceFromStart': 6.0,
            'order': 1
          },
          {
            'name': 'Gampola',
            'sinhala': 'ගම්පොල',
            'lat': 7.1644,
            'lng': 80.5767,
            'distanceFromStart': 20.0,
            'order': 2
          },
          {
            'name': 'Nawalapitiya',
            'sinhala': 'නාවලපිටිය',
            'lat': 7.0494,
            'lng': 80.5350,
            'distanceFromStart': 35.0,
            'order': 3
          },
          {
            'name': 'Ginigathena',
            'sinhala': 'ගිනිගත්හේන',
            'lat': 7.0000,
            'lng': 80.4833,
            'distanceFromStart': 45.0,
            'order': 4
          },
          {
            'name': 'Hatton',
            'sinhala': 'හැටන්',
            'lat': 6.8916,
            'lng': 80.5966,
            'distanceFromStart': 55.0,
            'order': 5
          },
          {
            'name': 'Nanu Oya',
            'sinhala': 'නානු ඔය',
            'lat': 6.9364,
            'lng': 80.7522,
            'distanceFromStart': 72.0,
            'order': 6
          },
          {
            'name': 'Nuwara Eliya',
            'sinhala': 'නුවරඑළිය',
            'lat': 6.9497,
            'lng': 80.7891,
            'distanceFromStart': 80.0,
            'order': 7
          },
        ],
      },
      {
        'routeNumber': 'E01',
        'routeName': 'Colombo - Kandy (Expressway)',
        'type': 'expressway',
        'operator': 'SLTB',
        'totalDistance': 90.0,
        'isActive': true,
        'stops': [
          {
            'name': 'Colombo Fort',
            'sinhala': 'කොළඹ කොටුව',
            'lat': 6.9344,
            'lng': 79.8428,
            'distanceFromStart': 0.0,
            'order': 0
          },
          {
            'name': 'Kadawatha',
            'sinhala': 'කඩවත',
            'lat': 7.0012,
            'lng': 79.9528,
            'distanceFromStart': 15.0,
            'order': 1
          },
          {
            'name': 'Kandy',
            'sinhala': 'මහනුවර',
            'lat': 7.2906,
            'lng': 80.6337,
            'distanceFromStart': 90.0,
            'order': 2
          },
        ],
      },
    ];

    for (var route in routes) {
      await _db.collection('routes').add(route);
    }

    // Fare Rates
    final fares = [
      {
        'type': 'normal',
        'baseFare': 40.0,
        'perKmRate': 2.50,
        'effectiveDate': Timestamp.now(),
        'isActive': true
      },
      {
        'type': 'semi_luxury',
        'baseFare': 60.0,
        'perKmRate': 3.80,
        'effectiveDate': Timestamp.now(),
        'isActive': true
      },
      {
        'type': 'luxury',
        'baseFare': 80.0,
        'perKmRate': 5.50,
        'effectiveDate': Timestamp.now(),
        'isActive': true
      },
      {
        'type': 'expressway',
        'baseFare': 100.0,
        'perKmRate': 7.00,
        'effectiveDate': Timestamp.now(),
        'isActive': true
      },
    ];

    for (var fare in fares) {
      await _db.collection('fare_rates').add(fare);
    }

    // Schedules
    final schedules = [
      {
        'routeId': '',
        'routeNumber': '1',
        'departureTime': '05:30',
        'arrivalTime': '09:00',
        'departureStop': 'Colombo Fort',
        'arrivalStop': 'Kandy',
        'frequency': 'Every 30 mins',
        'daysOfWeek': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        'type': 'normal'
      },
      {
        'routeId': '',
        'routeNumber': '1',
        'departureTime': '06:00',
        'arrivalTime': '09:30',
        'departureStop': 'Colombo Fort',
        'arrivalStop': 'Kandy',
        'frequency': 'Every 30 mins',
        'daysOfWeek': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        'type': 'normal'
      },
      {
        'routeId': '',
        'routeNumber': '2',
        'departureTime': '05:00',
        'arrivalTime': '08:30',
        'departureStop': 'Colombo Fort',
        'arrivalStop': 'Galle',
        'frequency': 'Every 20 mins',
        'daysOfWeek': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        'type': 'normal'
      },
      {
        'routeId': '',
        'routeNumber': '32',
        'departureTime': '06:30',
        'arrivalTime': '09:00',
        'departureStop': 'Kandy',
        'arrivalStop': 'Nuwara Eliya',
        'frequency': 'Every 45 mins',
        'daysOfWeek': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        'type': 'normal'
      },
    ];

    for (var schedule in schedules) {
      await _db.collection('schedules').add(schedule);
    }

    // Emergency Contacts
    final contacts = [
      {
        'name': 'Police Emergency',
        'nameSinhala': 'පොලිස් හදිසි ඇමතුම',
        'number': '119',
        'category': 'police',
        'icon': 'police'
      },
      {
        'name': 'Ambulance',
        'nameSinhala': 'ගිලන්රථ',
        'number': '1990',
        'category': 'medical',
        'icon': 'medical'
      },
      {
        'name': 'NTC Hotline',
        'nameSinhala': 'NTC දුරකථන අංකය',
        'number': '1955',
        'category': 'transport',
        'icon': 'bus'
      },
      {
        'name': 'Fire Brigade',
        'nameSinhala': 'ගිනි නිවීම',
        'number': '110',
        'category': 'fire',
        'icon': 'fire'
      },
      {
        'name': 'Accident Service',
        'nameSinhala': 'අනතුරු සේවය',
        'number': '011-2691111',
        'category': 'medical',
        'icon': 'medical'
      },
      {
        'name': 'Women Helpline',
        'nameSinhala': 'කාන්තා උපකාර',
        'number': '1938',
        'category': 'helpline',
        'icon': 'helpline'
      },
    ];

    for (var contact in contacts) {
      await _db.collection('emergency_contacts').add(contact);
    }

    // Stops Index
    final stopsIndex = [
      {
        'name': 'Colombo Fort',
        'sinhala': 'කොළඹ කොටුව',
        'lat': 6.9344,
        'lng': 79.8428,
        'routeNumbers': ['1', '2', 'E01']
      },
      {
        'name': 'Kadawatha',
        'sinhala': 'කඩවත',
        'lat': 7.0012,
        'lng': 79.9528,
        'routeNumbers': ['1', 'E01']
      },
      {
        'name': 'Kandy',
        'sinhala': 'මහනුවර',
        'lat': 7.2906,
        'lng': 80.6337,
        'routeNumbers': ['1', '32', 'E01']
      },
      {
        'name': 'Peradeniya',
        'sinhala': 'පේරාදෙණිය',
        'lat': 7.2710,
        'lng': 80.5940,
        'routeNumbers': ['1', '32']
      },
      {
        'name': 'Galle',
        'sinhala': 'ගාල්ල',
        'lat': 6.0535,
        'lng': 80.2210,
        'routeNumbers': ['2']
      },
      {
        'name': 'Nuwara Eliya',
        'sinhala': 'නුවරඑළිය',
        'lat': 6.9497,
        'lng': 80.7891,
        'routeNumbers': ['32']
      },
    ];

    for (var stop in stopsIndex) {
      await _db.collection('stops_index').add(stop);
    }
  }
}
