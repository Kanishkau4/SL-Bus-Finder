import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/material.dart';

class SavedRoutesService {
  static const String _savedRoutesKey = 'saved_routes';
  static const String _recentSearchesKey = 'recent_searches';

  // ============ SAVED ROUTES ============

  /// Route ID එකක් save කරන්න
  Future<bool> saveRoute(String routeId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedRoutes = getSavedRouteIds(prefs);

      if (!savedRoutes.contains(routeId)) {
        savedRoutes.add(routeId);
        await prefs.setStringList(_savedRoutesKey, savedRoutes);
      }
      return true;
    } catch (e) {
      debugPrint('Error saving route: $e');
      return false;
    }
  }

  /// Route ID එකක් remove කරන්න
  Future<bool> removeRoute(String routeId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedRoutes = getSavedRouteIds(prefs);

      savedRoutes.remove(routeId);
      await prefs.setStringList(_savedRoutesKey, savedRoutes);
      return true;
    } catch (e) {
      debugPrint('Error removing route: $e');
      return false;
    }
  }

  /// Save වෙලා තියෙනවද check කරන්න
  Future<bool> isRouteSaved(String routeId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedRoutes = getSavedRouteIds(prefs);
      return savedRoutes.contains(routeId);
    } catch (e) {
      return false;
    }
  }

  /// Saved route IDs ලිස්ට් එක ගන්න
  List<String> getSavedRouteIds(SharedPreferences prefs) {
    return prefs.getStringList(_savedRoutesKey) ?? [];
  }

  /// All saved route IDs
  Future<List<String>> getAllSavedRouteIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return getSavedRouteIds(prefs);
    } catch (e) {
      debugPrint('Error getting saved routes: $e');
      return [];
    }
  }

  /// Saved routes ඔක්කොම clear කරන්න
  Future<bool> clearAllSavedRoutes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_savedRoutesKey);
      return true;
    } catch (e) {
      debugPrint('Error clearing saved routes: $e');
      return false;
    }
  }

  // ============ RECENT SEARCHES ============

  /// Recent search එකක් save කරන්න
  Future<void> addRecentSearch({
    required String from,
    required String to,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final recentList = prefs.getStringList(_recentSearchesKey) ?? [];

      // JSON string එකක් විදියට save කරනවා
      final searchJson = jsonEncode({
        'from': from,
        'to': to,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      // Duplicate remove කරනවා
      recentList.removeWhere((item) {
        final decoded = jsonDecode(item);
        return decoded['from'] == from && decoded['to'] == to;
      });

      // මුලට add කරනවා
      recentList.insert(0, searchJson);

      // Max 10 ක් විතරක් තියා ගන්නවා
      if (recentList.length > 10) {
        recentList.removeRange(10, recentList.length);
      }

      await prefs.setStringList(_recentSearchesKey, recentList);
    } catch (e) {
      debugPrint('Error saving recent search: $e');
    }
  }

  /// Recent searches ගන්න
  Future<List<Map<String, String>>> getRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final recentList = prefs.getStringList(_recentSearchesKey) ?? [];

      return recentList.map((item) {
        final decoded = jsonDecode(item);
        return {
          'from': decoded['from'] as String,
          'to': decoded['to'] as String,
        };
      }).toList();
    } catch (e) {
      debugPrint('Error getting recent searches: $e');
      return [];
    }
  }

  /// Recent searches clear කරන්න
  Future<void> clearRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_recentSearchesKey);
    } catch (e) {
      debugPrint('Error clearing recent searches: $e');
    }
  }
}
