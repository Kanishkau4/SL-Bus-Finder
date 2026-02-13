import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/bus_route.dart';
import 'firebase_service.dart';

/// Service class to handle all SharedPreferences operations for saved routes
/// This centralizes preference management and provides a clean API for route persistence
class PreferencesService {
  static const String _savedRoutesKey = 'saved_routes';
  static const String _lastSyncKey = 'last_sync_timestamp';
  static const String _favoriteStopsKey = 'favorite_stops';

  // Singleton pattern
  static final PreferencesService _instance = PreferencesService._internal();
  factory PreferencesService() => _instance;
  PreferencesService._internal();

  SharedPreferences? _prefs;

  /// Initialize the preferences instance
  /// Call this once at app startup
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// Get the SharedPreferences instance
  Future<SharedPreferences> get _preferences async {
    if (_prefs == null) {
      await init();
    }
    return _prefs!;
  }

  // ==================== SAVED ROUTES ====================

  /// Load all saved routes from SharedPreferences
  /// Returns a list of BusRoute objects
  Future<List<BusRoute>> getSavedRoutes() async {
    try {
      final prefs = await _preferences;
      final savedJson = prefs.getStringList(_savedRoutesKey) ?? [];
      final validRoutes = <BusRoute>[];
      final updatedJsonList = <String>[];
      bool needsUpdate = false;

      for (final item in savedJson) {
        try {
          // 1. Try to parse as JSON (New Format)
          if (item.trim().startsWith('{')) {
            final map = jsonDecode(item) as Map<String, dynamic>;
            final route = BusRoute.fromMap(map['id'] ?? '', map);
            validRoutes.add(route);
            updatedJsonList.add(item); // Keep existing valid JSON
          } else {
            // Not a JSON object, might be ID
            throw const FormatException('Not a JSON object');
          }
        } catch (e) {
          // 2. If JSON parse fails, assume it's an Old Format (ID string)
          if (item.trim().isNotEmpty && !item.trim().startsWith('{')) {
            debugPrint('⚠️ Migrating legacy route ID: $item');
            try {
              // Fetch full route details from Firebase
              final route = await FirebaseService().getRouteById(item);

              if (route != null) {
                validRoutes.add(route);

                // Create new JSON string for this route
                final routeJson = jsonEncode({
                  'id': route.id,
                  ...route.toMap(),
                });
                updatedJsonList.add(routeJson);
                needsUpdate = true;
                debugPrint('✅ Migration successful for: ${route.routeNumber}');
              } else {
                debugPrint('❌ Route ID not found in DB, removing: $item');
                needsUpdate = true; // Mark to remove this invalid ID
              }
            } catch (migrationError) {
              debugPrint('❌ Migration error for $item: $migrationError');
              needsUpdate = true;
            }
          }
        }
      }

      // 3. Save updated list if changes occurred
      if (needsUpdate) {
        await prefs.setStringList(_savedRoutesKey, updatedJsonList);
        debugPrint('💾 Saved routes list updated/migrated.');
      }

      return validRoutes;
    } catch (e) {
      debugPrint('Error loading saved routes: $e');
      return [];
    }
  }

  /// Save a new route to SharedPreferences
  /// Returns true if saved successfully, false if already exists or error
  Future<bool> saveRoute(BusRoute route) async {
    try {
      final prefs = await _preferences;
      final savedJson = prefs.getStringList(_savedRoutesKey) ?? [];

      // Check for duplicates
      final routeJson = jsonEncode({
        'id': route.id,
        ...route.toMap(),
      });

      final alreadySaved = savedJson.any((json) {
        final map = jsonDecode(json) as Map<String, dynamic>;
        return map['route_number'] == route.routeNumber &&
            map['from'] == route.from &&
            map['to'] == route.to;
      });

      if (alreadySaved) {
        return false; // Route already saved
      }

      savedJson.add(routeJson);
      await prefs.setStringList(_savedRoutesKey, savedJson);
      return true;
    } catch (e) {
      print('Error saving route: $e');
      return false;
    }
  }

  /// Remove a route at the specified index
  /// Returns true if removed successfully
  Future<bool> removeRoute(int index) async {
    try {
      final prefs = await _preferences;
      final savedJson = prefs.getStringList(_savedRoutesKey) ?? [];

      if (index < 0 || index >= savedJson.length) {
        return false;
      }

      savedJson.removeAt(index);
      await prefs.setStringList(_savedRoutesKey, savedJson);
      return true;
    } catch (e) {
      print('Error removing route: $e');
      return false;
    }
  }

  /// Remove a specific route by matching its properties
  /// Returns true if removed successfully
  Future<bool> removeRouteByDetails(BusRoute route) async {
    try {
      final prefs = await _preferences;
      final savedJson = prefs.getStringList(_savedRoutesKey) ?? [];

      final indexToRemove = savedJson.indexWhere((json) {
        final map = jsonDecode(json) as Map<String, dynamic>;
        return map['route_number'] == route.routeNumber &&
            map['from'] == route.from &&
            map['to'] == route.to;
      });

      if (indexToRemove == -1) {
        return false; // Route not found
      }

      savedJson.removeAt(indexToRemove);
      await prefs.setStringList(_savedRoutesKey, savedJson);
      return true;
    } catch (e) {
      print('Error removing route by details: $e');
      return false;
    }
  }

  /// Check if a route is already saved
  Future<bool> isRouteSaved(BusRoute route) async {
    try {
      final prefs = await _preferences;
      final savedJson = prefs.getStringList(_savedRoutesKey) ?? [];

      return savedJson.any((json) {
        final map = jsonDecode(json) as Map<String, dynamic>;
        return map['route_number'] == route.routeNumber &&
            map['from'] == route.from &&
            map['to'] == route.to;
      });
    } catch (e) {
      print('Error checking if route is saved: $e');
      return false;
    }
  }

  /// Clear all saved routes
  Future<bool> clearAllRoutes() async {
    try {
      final prefs = await _preferences;
      await prefs.remove(_savedRoutesKey);
      return true;
    } catch (e) {
      print('Error clearing all routes: $e');
      return false;
    }
  }

  /// Get the count of saved routes
  Future<int> getSavedRoutesCount() async {
    try {
      final prefs = await _preferences;
      final savedJson = prefs.getStringList(_savedRoutesKey) ?? [];
      return savedJson.length;
    } catch (e) {
      print('Error getting saved routes count: $e');
      return 0;
    }
  }

  // ==================== SYNC TIMESTAMP ====================

  /// Save the last sync timestamp
  Future<void> setLastSyncTimestamp(DateTime timestamp) async {
    final prefs = await _preferences;
    await prefs.setString(_lastSyncKey, timestamp.toIso8601String());
  }

  /// Get the last sync timestamp
  Future<DateTime?> getLastSyncTimestamp() async {
    try {
      final prefs = await _preferences;
      final timestampStr = prefs.getString(_lastSyncKey);
      if (timestampStr != null) {
        return DateTime.parse(timestampStr);
      }
      return null;
    } catch (e) {
      print('Error getting last sync timestamp: $e');
      return null;
    }
  }

  // ==================== FAVORITE STOPS ====================

  /// Save favorite bus stops (for future use)
  Future<bool> saveFavoriteStop(String stopName) async {
    try {
      final prefs = await _preferences;
      final favoriteStops = prefs.getStringList(_favoriteStopsKey) ?? [];

      if (!favoriteStops.contains(stopName)) {
        favoriteStops.add(stopName);
        await prefs.setStringList(_favoriteStopsKey, favoriteStops);
        return true;
      }
      return false;
    } catch (e) {
      print('Error saving favorite stop: $e');
      return false;
    }
  }

  /// Get all favorite stops
  Future<List<String>> getFavoriteStops() async {
    try {
      final prefs = await _preferences;
      return prefs.getStringList(_favoriteStopsKey) ?? [];
    } catch (e) {
      print('Error getting favorite stops: $e');
      return [];
    }
  }

  /// Remove a favorite stop
  Future<bool> removeFavoriteStop(String stopName) async {
    try {
      final prefs = await _preferences;
      final favoriteStops = prefs.getStringList(_favoriteStopsKey) ?? [];

      if (favoriteStops.remove(stopName)) {
        await prefs.setStringList(_favoriteStopsKey, favoriteStops);
        return true;
      }
      return false;
    } catch (e) {
      print('Error removing favorite stop: $e');
      return false;
    }
  }

  // ==================== GENERAL UTILITIES ====================

  /// Clear all preferences (use with caution)
  Future<void> clearAll() async {
    final prefs = await _preferences;
    await prefs.clear();
  }

  /// Export all saved routes as JSON string (for backup/sharing)
  Future<String?> exportSavedRoutes() async {
    try {
      final prefs = await _preferences;
      final savedJson = prefs.getStringList(_savedRoutesKey) ?? [];
      return jsonEncode(savedJson);
    } catch (e) {
      print('Error exporting saved routes: $e');
      return null;
    }
  }

  /// Import saved routes from JSON string (for restore)
  Future<bool> importSavedRoutes(String jsonString) async {
    try {
      final prefs = await _preferences;
      final List<dynamic> routesList = jsonDecode(jsonString);
      final stringList = routesList.map((e) => e.toString()).toList();
      await prefs.setStringList(_savedRoutesKey, stringList);
      return true;
    } catch (e) {
      print('Error importing saved routes: $e');
      return false;
    }
  }
}
