import 'package:hive/hive.dart';
import 'dart:convert';

class OfflineService {
  static const String savedRoutesBox = 'saved_routes';
  static const String cachedFaresBox = 'cached_fares';

  // Route එකක් save කරන එක offline access වලට
  static Future<void> saveRoute(Map<String, dynamic> routeData) async {
    final box = Hive.box(savedRoutesBox);
    await box.put(routeData['routeNumber'], json.encode(routeData));
  }

  // Saved routes ගන්න
  static List<Map<String, dynamic>> getSavedRoutes() {
    final box = Hive.box(savedRoutesBox);
    List<Map<String, dynamic>> routes = [];
    for (var key in box.keys) {
      final data = json.decode(box.get(key) as String);
      routes.add(Map<String, dynamic>.from(data));
    }
    return routes;
  }

  // Route එකක් save කරලා තියෙනවද check කරන එක
  static bool isRouteSaved(String routeNumber) {
    final box = Hive.box(savedRoutesBox);
    return box.containsKey(routeNumber);
  }

  // Save කරපු route එකක් delete කරන එක
  static Future<void> removeRoute(String routeNumber) async {
    final box = Hive.box(savedRoutesBox);
    await box.delete(routeNumber);
  }

  // Fare rate cache කරන එක
  static Future<void> cacheFareRates(Map<String, dynamic> fareData) async {
    final box = Hive.box(cachedFaresBox);
    await box.put('fares', json.encode(fareData));
  }

  static Map<String, dynamic>? getCachedFareRates() {
    final box = Hive.box(cachedFaresBox);
    final data = box.get('fares');
    if (data == null) return null;
    return Map<String, dynamic>.from(json.decode(data as String));
  }
}
