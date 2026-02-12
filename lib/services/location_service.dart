import 'dart:async';
import 'dart:math';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  StreamSubscription<Position>? _positionStream;
  Position? currentPosition;
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  // Destination tracking
  double? _destLat;
  double? _destLng;
  String? _destName;
  bool _isTracking = false;
  bool _hasArrived = false;

  // Alert distance in meters
  static const double alertDistance = 500; // 500m

  // Callbacks
  Function(Position)? onPositionUpdate;
  Function(double distance)? onDistanceUpdate;
  Function()? onArrival;

  bool get isTracking => _isTracking;
  bool get hasArrived => _hasArrived;

  /// Initialize notifications
  Future<void> init() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const settings =
        InitializationSettings(android: androidSettings, iOS: iosSettings);
    await _notifications.initialize(settings);
  }

  /// Check & request location permission
  Future<bool> checkPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return false;
    }
    if (permission == LocationPermission.deniedForever) return false;

    return true;
  }

  /// Get current position
  Future<Position?> getCurrentPosition() async {
    final hasPermission = await checkPermission();
    if (!hasPermission) return null;

    currentPosition = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    return currentPosition;
  }

  /// Start tracking to destination
  Future<void> startTracking({
    required double destLat,
    required double destLng,
    required String destName,
  }) async {
    final hasPermission = await checkPermission();
    if (!hasPermission) return;

    _destLat = destLat;
    _destLng = destLng;
    _destName = destName;
    _isTracking = true;
    _hasArrived = false;

    // Location stream
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 50, // Update every 50m
    );

    _positionStream =
        Geolocator.getPositionStream(locationSettings: locationSettings)
            .listen((Position position) {
      currentPosition = position;
      onPositionUpdate?.call(position);

      // Calculate distance to destination
      final distance = _calculateDistance(
        position.latitude,
        position.longitude,
        _destLat!,
        _destLng!,
      );

      onDistanceUpdate?.call(distance);

      // Check if arrived (within alert distance)
      if (distance <= alertDistance && !_hasArrived) {
        _hasArrived = true;
        _showArrivalNotification();
        onArrival?.call();
      }
    });
  }

  /// Stop tracking
  void stopTracking() {
    _positionStream?.cancel();
    _positionStream = null;
    _isTracking = false;
    _destLat = null;
    _destLng = null;
    _destName = null;
  }

  /// Calculate distance between two points (Haversine formula)
  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const R = 6371000; // Earth radius in meters
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _toRad(double deg) => deg * (pi / 180);

  /// Format distance for display
  static String formatDistance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)} km';
    }
    return '${meters.toInt()} m';
  }

  /// Show arrival notification
  Future<void> _showArrivalNotification() async {
    const androidDetails = AndroidNotificationDetails(
      'destination_alert',
      'Destination Alerts',
      channelDescription: 'Alert when near destination',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    await _notifications.show(
      1,
      '🎉 ගමනාන්තයට ළඟයි!',
      '$_destName ට මීටර් ${alertDistance.toInt()} ක් ඇතුළත ඔබ සිටී',
      notificationDetails,
    );
  }

  void dispose() {
    stopTracking();
  }
}
