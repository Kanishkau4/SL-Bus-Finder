import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/bus_route.dart';
import '../models/bus_stop.dart';
import '../models/timetable.dart';

class FirebaseService {
  final _db = FirebaseFirestore.instance;

  // ============================
  // 🚌 ROUTES
  // ============================

  /// Get ALL routes
  Future<List<BusRoute>> getAllRoutes() async {
    try {
      final snapshot =
          await _db.collection('routes').orderBy('route_number').get();

      // ✅ FIX: Explicit type in .map to avoid List<dynamic>
      return snapshot.docs.map<BusRoute>((doc) {
        return BusRoute.fromFirestore(doc.data(), doc.id);
      }).toList();
    } catch (e) {
      debugPrint('Error getting all routes: $e');
      return [];
    }
  }

  /// Get popular routes (for Home Screen)
  Future<List<BusRoute>> getPopularRoutes({required int limit}) async {
    try {
      final querySnapshot = await _db
          .collection('routes')
          .where('is_popular', isEqualTo: true)
          .limit(10)
          .get();

      return querySnapshot.docs.map<BusRoute>((doc) {
        return BusRoute.fromFirestore(doc.data(), doc.id);
      }).toList();
    } catch (e) {
      debugPrint('Error getting popular routes: $e');
      return [];
    }
  }

  /// Search routes by query (route number, from, to)
  Future<List<BusRoute>> searchRoutes(String query) async {
    try {
      final q = query.trim().toLowerCase();
      final results = <BusRoute>[];

      // 1. Search by exact keyword match (highest accuracy for city names)
      final keywordSnapshot = await _db
          .collection('routes')
          .where('search_keywords', arrayContains: q)
          .limit(30)
          .get();

      for (final doc in keywordSnapshot.docs) {
        results.add(BusRoute.fromFirestore(doc.data(), doc.id));
      }

      // 2. Search by Route Number prefix if numeric or no results
      final qUpper = query.trim().toUpperCase();
      final numberSnapshot = await _db
          .collection('routes')
          .where('route_number', isGreaterThanOrEqualTo: qUpper)
          .where('route_number', isLessThanOrEqualTo: '$qUpper\uf8ff')
          .limit(20)
          .get();

      for (final doc in numberSnapshot.docs) {
        if (!results.any((r) => r.id == doc.id)) {
          results.add(BusRoute.fromFirestore(doc.data(), doc.id));
        }
      }

      return results;
    } catch (e) {
      debugPrint('Error searching routes: $e');
      return [];
    }
  }

  // ✅ Search by route number exactly
  Future<List<BusRoute>> searchByRouteNumber(String routeNumber) async {
    return searchRoutes(routeNumber); // Reuse searchRoutes which handles both
  }

  /// Search fare by from city & to city
  Future<List<BusRoute>> searchFare(String from, String to) async {
    try {
      final fromLower = from.trim().toLowerCase();
      final toLower = to.trim().toLowerCase();

      // Query for first city and filter by second city locally
      final snapshot = await _db
          .collection('routes')
          .where('search_keywords', arrayContains: fromLower)
          .get();

      final results = <BusRoute>[];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final keywords = List<String>.from(data['search_keywords'] ?? []);
        final fromCity = (data['from'] as String? ?? '').toLowerCase();
        final toCity = (data['to'] as String? ?? '').toLowerCase();

        if (keywords.contains(toLower) ||
            fromCity.contains(toLower) ||
            toCity.contains(toLower)) {
          results.add(BusRoute.fromFirestore(data, doc.id));
        }
      }

      // Try reverse query if empty
      if (results.isEmpty) {
        final reverseSnapshot = await _db
            .collection('routes')
            .where('search_keywords', arrayContains: toLower)
            .get();

        for (final doc in reverseSnapshot.docs) {
          final data = doc.data();
          final fromCity = (data['from'] as String? ?? '').toLowerCase();
          final toCity = (data['to'] as String? ?? '').toLowerCase();
          final keywords = List<String>.from(data['search_keywords'] ?? []);

          if (keywords.contains(fromLower) ||
              fromCity.contains(fromLower) ||
              toCity.contains(fromLower)) {
            results.add(BusRoute.fromFirestore(data, doc.id));
          }
        }
      }

      return results;
    } catch (e) {
      debugPrint('Error searching fare: $e');
      return [];
    }
  }

  // ✅ FIX: Add findInterchangeRoutes for route_provider
  /// Find routes that connect two cities via an interchange point
  Future<List<Map<String, dynamic>>> findInterchangeRoutes(
    String from,
    String to,
  ) async {
    try {
      final fromLower = from.trim().toLowerCase();
      final toLower = to.trim().toLowerCase();
      final interchangeResults = <Map<String, dynamic>>[];

      // Common interchange cities in Sri Lanka
      final interchangeCities = [
        'colombo',
        'kandy',
        'kurunegala',
        'galle',
        'matara',
        'anuradhapura',
        'dambulla',
        'kaduwela',
        'pettah',
        'ratnapura',
        'badulla',
        'negombo',
        'chilaw',
        'hambantota',
        'trincomalee',
        'batticaloa',
        'jaffna',
        'kalmunai',
        'ampara',
        'polonnaruwa',
        'maharagama',
        'kottawa',
      ];

      for (final city in interchangeCities) {
        // Skip if interchange city is same as origin/destination
        if (city == fromLower || city == toLower) continue;

        // Find route: FROM → interchange city
        final leg1Results = await _db
            .collection('routes')
            .where('from_lower', isEqualTo: fromLower)
            .where('to_lower', isEqualTo: city)
            .limit(3)
            .get();

        // Also check reverse direction for leg 1
        QuerySnapshot<Map<String, dynamic>>? leg1Reverse;
        if (leg1Results.docs.isEmpty) {
          leg1Reverse = await _db
              .collection('routes')
              .where('from_lower', isEqualTo: city)
              .where('to_lower', isEqualTo: fromLower)
              .limit(3)
              .get();
        }

        final leg1Docs = leg1Results.docs.isNotEmpty
            ? leg1Results.docs
            : (leg1Reverse?.docs ?? []);

        if (leg1Docs.isEmpty) continue;

        // Find route: interchange city → TO
        final leg2Results = await _db
            .collection('routes')
            .where('from_lower', isEqualTo: city)
            .where('to_lower', isEqualTo: toLower)
            .limit(3)
            .get();

        // Also check reverse for leg 2
        QuerySnapshot<Map<String, dynamic>>? leg2Reverse;
        if (leg2Results.docs.isEmpty) {
          leg2Reverse = await _db
              .collection('routes')
              .where('from_lower', isEqualTo: toLower)
              .where('to_lower', isEqualTo: city)
              .limit(3)
              .get();
        }

        final leg2Docs = leg2Results.docs.isNotEmpty
            ? leg2Results.docs
            : (leg2Reverse?.docs ?? []);

        if (leg2Docs.isEmpty) continue;

        // Found a valid interchange!
        final leg1Route = BusRoute.fromFirestore(
          leg1Docs.first.data(),
          leg1Docs.first.id,
        );
        final leg2Route = BusRoute.fromFirestore(
          leg2Docs.first.data(),
          leg2Docs.first.id,
        );

        // Calculate combined fare
        final combinedNormalFare =
            (leg1Route.normalFare ?? 0) + (leg2Route.normalFare ?? 0);

        interchangeResults.add({
          'interchange_city': city[0].toUpperCase() + city.substring(1),
          'leg1': leg1Route,
          'leg2': leg2Route,
          'combined_normal_fare': combinedNormalFare,
        });

        // Limit to 5 interchange options
        if (interchangeResults.length >= 5) break;
      }

      // Sort by combined fare (cheapest first)
      interchangeResults.sort((a, b) => (a['combined_normal_fare'] as double)
          .compareTo(b['combined_normal_fare'] as double));

      return interchangeResults;
    } catch (e) {
      debugPrint('Error finding interchange routes: $e');
      return [];
    }
  }

  // ============================
  // 📍 STOPS
  // ============================

  Future<List<BusStop>> getStopsWithCoords() async {
    try {
      final snapshot =
          await _db.collection('stops').where('lat', isGreaterThan: 0).get();

      return snapshot.docs.map<BusStop>((doc) {
        return BusStop.fromMap(doc.id, doc.data());
      }).toList();
    } catch (e) {
      debugPrint('Error getting stops: $e');
      return [];
    }
  }

  Future<List<BusStop>> getAllStops() async {
    try {
      final snapshot = await _db.collection('stops').orderBy('name').get();

      return snapshot.docs.map<BusStop>((doc) {
        return BusStop.fromMap(doc.id, doc.data());
      }).toList();
    } catch (e) {
      debugPrint('Error getting all stops: $e');
      return [];
    }
  }

  // ============================
  // 📅 TIMETABLES
  // ============================

  Future<List<Timetable>> getAllTimetables() async {
    try {
      debugPrint('🔍 Starting timetable fetch...');

      final collectionsToTry = [
        'timetables',
        'timetable',
        'Timetables',
        'Timetable',
        'schedules'
      ];
      QuerySnapshot<Map<String, dynamic>>? snapshot;

      for (final coll in collectionsToTry) {
        try {
          debugPrint('🔎 Checking collection: $coll');
          final check = await _db.collection(coll).get();
          debugPrint('📊 Collection $coll has ${check.docs.length} documents');

          if (check.docs.isNotEmpty) {
            snapshot = check;
            debugPrint('✅ Found timetable data in collection: $coll');
            break;
          }
        } catch (e) {
          debugPrint('⚠️ accessing collection $coll failed: $e');
          // Continue to next collection name
        }
      }

      if (snapshot == null) {
        debugPrint('❌ No timetable collection found among common names');
        return [];
      }

      final results = <Timetable>[];
      for (var doc in snapshot.docs) {
        try {
          final data = doc.data();
          debugPrint('📄 Processing doc ${doc.id}: $data');

          // Title might be under 'title', 'name', or 'route_name'
          final timetable = Timetable.fromMap(doc.id, data);

          results.add(timetable);
          debugPrint('✅ Added timetable: ${timetable.title}');
        } catch (e) {
          debugPrint('❌ Error parsing timetable ${doc.id}: $e');
        }
      }

      debugPrint('✅ Returning ${results.length} timetables total');
      return results;
    } catch (e) {
      debugPrint('❌ Error getting timetables: $e');
      return [];
    }
  }

  Future<List<TimetableTrip>> getTimetableTrips(String timetableId) async {
    try {
      final snapshot = await _db
          .collection('timetables')
          .doc(timetableId)
          .collection('trips')
          .orderBy('order')
          .get();

      return snapshot.docs.map<TimetableTrip>((doc) {
        return TimetableTrip.fromMap(doc.id, doc.data());
      }).toList();
    } catch (e) {
      debugPrint('Error getting trips: $e');
      return [];
    }
  }

  // ============================
  // 📞 EMERGENCY CONTACTS
  // ============================

  // ✅ FIX: Add getEmergencyContacts (emergency_screen uses this name)
  Future<List<Map<String, dynamic>>> getEmergencyContacts() async {
    return getEmergencyNumbers();
  }

  Future<List<Map<String, dynamic>>> getEmergencyNumbers() async {
    try {
      final snapshot =
          await _db.collection('emergency_numbers').orderBy('order').get();

      if (snapshot.docs.isEmpty) {
        return _defaultEmergencyNumbers();
      }

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      debugPrint('Error getting emergency numbers: $e');
      return _defaultEmergencyNumbers();
    }
  }

  List<Map<String, dynamic>> _defaultEmergencyNumbers() {
    return [
      {
        'name': 'Police Emergency',
        'name_si': 'පොලිස් හදිසි ඇමතුම්',
        'number': '119',
        'icon': 'police',
        'category': 'police',
        'order': 1,
      },
      {
        'name': 'Ambulance / Fire',
        'name_si': 'ගිලන් රථ / ගිනි නිවීම',
        'number': '110',
        'icon': 'medical',
        'category': 'medical',
        'order': 2,
      },
      {
        'name': 'Accident Service (Colombo)',
        'name_si': 'අනතුරු සේවය (කොළඹ)',
        'number': '011-2691111',
        'icon': 'medical',
        'category': 'medical',
        'order': 3,
      },
      {
        'name': 'NTC Bus Complaints',
        'name_si': 'NTC බස් පැමිණිලි',
        'number': '1955',
        'icon': 'bus',
        'category': 'transport',
        'order': 4,
      },
      {
        'name': 'SLTB Information',
        'name_si': 'SLTB තොරතුරු',
        'number': '011-2581120',
        'icon': 'bus',
        'category': 'transport',
        'order': 5,
      },
      {
        'name': 'Tourist Police',
        'name_si': 'සංචාරක පොලිසිය',
        'number': '011-2421052',
        'icon': 'police',
        'category': 'police',
        'order': 6,
      },
    ];
  }

  // ============================
  // 🌱 SEED SAMPLE DATA
  // ============================

  Future<void> seedSampleData() async {
    try {
      final routeCheck = await _db.collection('routes').limit(1).get();
      if (routeCheck.docs.isNotEmpty) {
        debugPrint('✅ Data already exists, skipping seed');
        return;
      }

      debugPrint('🌱 Seeding sample data...');

      final sampleRoutes = [
        {
          'route_number': '1',
          'from': 'Colombo',
          'to': 'Kandy',
          'from_si': 'කොළඹ',
          'to_si': 'මහනුවර',
          'from_lower': 'colombo',
          'to_lower': 'kandy',
          'normal_fare': 390.0,
          'semi_luxury_fare': 550.0,
          'ac_fare': 750.0,
          'super_luxury_fare': null,
          'expressway_fare': null,
        },
        {
          'route_number': '2',
          'from': 'Colombo',
          'to': 'Galle',
          'from_si': 'කොළඹ',
          'to_si': 'ගාල්ල',
          'from_lower': 'colombo',
          'to_lower': 'galle',
          'normal_fare': 420.0,
          'semi_luxury_fare': 600.0,
          'ac_fare': 800.0,
          'super_luxury_fare': null,
          'expressway_fare': 850.0,
        },
        {
          'route_number': '4',
          'from': 'Colombo',
          'to': 'Jaffna',
          'from_si': 'කොළඹ',
          'to_si': 'යාපනය',
          'from_lower': 'colombo',
          'to_lower': 'jaffna',
          'normal_fare': 1200.0,
          'semi_luxury_fare': 1600.0,
          'ac_fare': 2200.0,
          'super_luxury_fare': 2500.0,
          'expressway_fare': null,
        },
        {
          'route_number': '15',
          'from': 'Colombo',
          'to': 'Kurunegala',
          'from_si': 'කොළඹ',
          'to_si': 'කුරුණෑගල',
          'from_lower': 'colombo',
          'to_lower': 'kurunegala',
          'normal_fare': 320.0,
          'semi_luxury_fare': 450.0,
          'ac_fare': 600.0,
          'super_luxury_fare': null,
          'expressway_fare': null,
        },
        {
          'route_number': '48',
          'from': 'Colombo',
          'to': 'Matara',
          'from_si': 'කොළඹ',
          'to_si': 'මාතර',
          'from_lower': 'colombo',
          'to_lower': 'matara',
          'normal_fare': 520.0,
          'semi_luxury_fare': 720.0,
          'ac_fare': 1000.0,
          'super_luxury_fare': null,
          'expressway_fare': 1050.0,
        },
        {
          'route_number': '99',
          'from': 'Kandy',
          'to': 'Nuwara Eliya',
          'from_si': 'මහනුවර',
          'to_si': 'නුවරඑළිය',
          'from_lower': 'kandy',
          'to_lower': 'nuwara eliya',
          'normal_fare': 270.0,
          'semi_luxury_fare': 380.0,
          'ac_fare': 500.0,
          'super_luxury_fare': null,
          'expressway_fare': null,
        },
        {
          'route_number': '57',
          'from': 'Kurunegala',
          'to': 'Jaffna',
          'from_si': 'කුරුණෑගල',
          'to_si': 'යාපනය',
          'from_lower': 'kurunegala',
          'to_lower': 'jaffna',
          'normal_fare': 900.0,
          'semi_luxury_fare': 1200.0,
          'ac_fare': 1600.0,
          'super_luxury_fare': null,
          'expressway_fare': null,
        },
        {
          'route_number': '32/1',
          'from': 'Kandy',
          'to': 'Matara',
          'from_si': 'මහනුවර',
          'to_si': 'මාතර',
          'from_lower': 'kandy',
          'to_lower': 'matara',
          'normal_fare': 680.0,
          'semi_luxury_fare': 900.0,
          'ac_fare': 1200.0,
          'super_luxury_fare': null,
          'expressway_fare': null,
        },
      ];

      final batch = _db.batch();

      for (final route in sampleRoutes) {
        batch.set(_db.collection('routes').doc(), route);
      }

      final sampleStops = [
        {
          'name': 'Colombo Fort',
          'name_si': 'කොළඹ කොටුව',
          'lat': 6.9344,
          'lng': 79.8428
        },
        {'name': 'Kandy', 'name_si': 'මහනුවර', 'lat': 7.2906, 'lng': 80.6337},
        {'name': 'Galle', 'name_si': 'ගාල්ල', 'lat': 6.0535, 'lng': 80.2210},
        {'name': 'Matara', 'name_si': 'මාතර', 'lat': 5.9485, 'lng': 80.5353},
        {'name': 'Jaffna', 'name_si': 'යාපනය', 'lat': 9.6615, 'lng': 80.0255},
        {
          'name': 'Kurunegala',
          'name_si': 'කුරුණෑගල',
          'lat': 7.4863,
          'lng': 80.3647
        },
        {
          'name': 'Nuwara Eliya',
          'name_si': 'නුවරඑළිය',
          'lat': 6.9497,
          'lng': 80.7891
        },
        {
          'name': 'Anuradhapura',
          'name_si': 'අනුරාධපුරය',
          'lat': 8.3114,
          'lng': 80.4037
        },
        {'name': 'Negombo', 'name_si': 'මීගමුව', 'lat': 7.2008, 'lng': 79.8737},
        {
          'name': 'Ratnapura',
          'name_si': 'රත්නපුර',
          'lat': 6.6828,
          'lng': 80.3992
        },
        {'name': 'Badulla', 'name_si': 'බදුල්ල', 'lat': 6.9934, 'lng': 81.0550},
        {
          'name': 'Hambantota',
          'name_si': 'හම්බන්තොට',
          'lat': 6.1429,
          'lng': 81.1212
        },
        {
          'name': 'Kaduwela',
          'name_si': 'කඩුවෙල',
          'lat': 6.9361,
          'lng': 79.9827
        },
        {
          'name': 'Maharagama',
          'name_si': 'මහරගම',
          'lat': 6.8468,
          'lng': 79.9260
        },
        {
          'name': 'Kottawa',
          'name_si': 'කොට්ටාව',
          'lat': 6.8415,
          'lng': 80.0596
        },
      ];

      for (final stop in sampleStops) {
        batch.set(_db.collection('stops').doc(), stop);
      }

      for (final num in _defaultEmergencyNumbers()) {
        batch.set(_db.collection('emergency_numbers').doc(), num);
      }

      // Timetable
      final ttRef = _db.collection('timetables').doc();
      batch.set(ttRef, {
        'title': 'Colombo - Kandy (Route 1)',
        'title_si': 'කොළඹ - මහනුවර (මාර්ගය 1)',
        'distance_km': 115,
        'travel_time_minutes': 210,
        'fare_rs': 390.0,
      });

      await batch.commit();

      // Trips (sub-collection)
      final trips = [
        {
          'departure': '04:30',
          'arrival': '08:00',
          'operator': 'SLTB',
          'order': 1
        },
        {
          'departure': '05:00',
          'arrival': '08:30',
          'operator': 'PRIVATE',
          'order': 2
        },
        {
          'departure': '05:30',
          'arrival': '09:00',
          'operator': 'SLTB',
          'order': 3
        },
        {
          'departure': '06:00',
          'arrival': '09:30',
          'operator': 'PRIVATE',
          'order': 4
        },
        {
          'departure': '07:00',
          'arrival': '10:30',
          'operator': 'SLTB',
          'order': 5
        },
        {
          'departure': '08:00',
          'arrival': '11:30',
          'operator': 'PRIVATE',
          'order': 6
        },
        {
          'departure': '10:00',
          'arrival': '13:30',
          'operator': 'SLTB',
          'order': 7
        },
        {
          'departure': '14:00',
          'arrival': '17:30',
          'operator': 'PRIVATE',
          'order': 8
        },
        {
          'departure': '16:00',
          'arrival': '19:30',
          'operator': 'SLTB',
          'order': 9
        },
        {
          'departure': '18:00',
          'arrival': '21:30',
          'operator': 'PRIVATE',
          'order': 10
        },
      ];

      final tripBatch = _db.batch();
      for (final trip in trips) {
        tripBatch.set(
          _db.collection('timetables').doc(ttRef.id).collection('trips').doc(),
          trip,
        );
      }
      await tripBatch.commit();

      debugPrint('✅ Sample data seeded!');
    } catch (e) {
      debugPrint('❌ Error seeding: $e');
    }
  }

  Future<BusRoute?> getRouteById(String id) async {
    try {
      final doc = await _db.collection('routes').doc(id).get();
      if (doc.exists && doc.data() != null) {
        return BusRoute.fromFirestore(doc.data()!, doc.id);
      }
      return null;
    } catch (e) {
      debugPrint('Error getting route by id: $e');
      return null;
    }
  }
}
