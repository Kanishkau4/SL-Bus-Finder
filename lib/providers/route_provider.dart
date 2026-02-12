import 'package:flutter/material.dart';
import '../models/bus_route.dart';
import '../services/firebase_service.dart';

class RouteProvider extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();

  List<BusRoute> _allRoutes = [];
  List<BusRoute> _searchResults = [];
  List<Map<String, dynamic>> _interchangeResults = [];
  bool _isLoading = false;
  String _error = '';

  List<BusRoute> get allRoutes => _allRoutes;
  List<BusRoute> get searchResults => _searchResults;
  List<Map<String, dynamic>> get interchangeResults => _interchangeResults;
  bool get isLoading => _isLoading;
  String get error => _error;

  Future<void> loadAllRoutes() async {
    _isLoading = true;
    notifyListeners();
    try {
      _allRoutes = await _firebaseService.getAllRoutes();
      _error = '';
    } catch (e) {
      _error = 'Routes load වෙන්න බැරි උණා: $e';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> searchRoutes(String start, String end) async {
    _isLoading = true;
    _interchangeResults = [];
    notifyListeners();
    try {
      // Search for routes containing start location
      final startResults = await _firebaseService.searchRoutes(start);

      // Filter results that also contain end location
      _searchResults = startResults.where((route) {
        final routeString = '${route.from} ${route.to}'.toLowerCase();
        return routeString.contains(end.toLowerCase());
      }).toList();

      // Direct route නැත්නම් interchange options හොයන්න
      if (_searchResults.isEmpty) {
        _interchangeResults =
            await _firebaseService.findInterchangeRoutes(start, end);
      }
      _error = '';
    } catch (e) {
      _error = 'Search failed: $e';
    }
    _isLoading = false;
    notifyListeners();
  }

  void clearSearch() {
    _searchResults = [];
    _interchangeResults = [];
    notifyListeners();
  }
}
