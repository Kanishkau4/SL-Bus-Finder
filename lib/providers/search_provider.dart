import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SearchProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  List<Map<String, dynamic>> _suggestions = [];
  bool _isSearching = false;

  List<Map<String, dynamic>> get suggestions => _suggestions;
  bool get isSearching => _isSearching;

  // Stop name suggestions ගන්න - autocomplete වලට
  Future<void> searchStops(String query) async {
    if (query.length < 2) {
      _suggestions = [];
      notifyListeners();
      return;
    }

    _isSearching = true;
    notifyListeners();

    try {
      final snapshot = await _db.collection('stops_index').get();
      _suggestions = snapshot.docs
          .map((doc) => doc.data())
          .where((stop) =>
              (stop['name'] as String)
                  .toLowerCase()
                  .contains(query.toLowerCase()) ||
              (stop['sinhala'] as String).contains(query))
          .toList();
    } catch (e) {
      _suggestions = [];
    }

    _isSearching = false;
    notifyListeners();
  }

  void clearSuggestions() {
    _suggestions = [];
    notifyListeners();
  }
}
