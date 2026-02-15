import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../config/theme.dart';
import '../models/bus_route.dart';
import '../providers/language_provider.dart';
import '../services/firebase_service.dart';
import '../services/location_service.dart';

class MapScreen extends StatefulWidget {
  final BusRoute? initialRoute;
  const MapScreen({super.key, this.initialRoute});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _firebaseService = FirebaseService();
  final _locationService = LocationService();
  final MapController _mapController = MapController();

  // State
  List<BusRoute> _routes = [];
  bool _isLoading = true;
  bool _isLocating = false;
  LatLng? _currentLocation;
  BusRoute? _selectedRoute;
  List<LatLng> _routePoints = [];
  bool _isFetchingRoute = false;

  // Navigation state
  bool _isNavigationMode = false;
  List<Map<String, dynamic>> _navigationSteps = [];
  double _totalDistance = 0;
  double _totalDuration = 0;
  int _currentStepIndex = 0;

  // Route markers (geocoded from/to locations)
  final Map<String, LatLng> _routeFromMarkers = {};
  final Map<String, LatLng> _routeToMarkers = {};

  // Sri Lanka center
  static const LatLng _sriLankaCenter = LatLng(7.8731, 80.7718);

  @override
  void initState() {
    super.initState();
    if (widget.initialRoute != null) {
      _routes = [widget.initialRoute!];
      _selectedRoute = widget.initialRoute;
      _isLoading = false;
      _geocodeRoutes(_routes);
    } else {
      _loadRoutes();
    }
    _getCurrentLocation();
  }

  // ============ LOAD ROUTES ============
  Future<void> _loadRoutes() async {
    try {
      final routes = await _firebaseService.getPopularRoutes(limit: 20);
      if (mounted) {
        setState(() {
          _routes = routes;
          _isLoading = false;
        });
        // Geocode route endpoints for markers
        _geocodeRoutes(routes);
      }
    } catch (e) {
      debugPrint('Error loading routes: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ============ GEOCODE ROUTES ============
  Future<void> _geocodeRoutes(List<BusRoute> routes) async {
    for (final route in routes) {
      // Skip if already geocoded
      if (_routeFromMarkers.containsKey(route.id) &&
          _routeToMarkers.containsKey(route.id)) continue;

      try {
        // SMALL DELAY to prevent "Geocoding failed ... Timeout"
        await Future.delayed(const Duration(milliseconds: 200));

        // Geocode FROM
        final fromLocations = await locationFromAddress(
          '${route.from}, Sri Lanka',
        ).timeout(const Duration(seconds: 5));

        if (fromLocations.isNotEmpty) {
          _routeFromMarkers[route.id] = LatLng(
            fromLocations.first.latitude,
            fromLocations.first.longitude,
          );
        }

        // Another small delay
        await Future.delayed(const Duration(milliseconds: 100));

        // Geocode TO
        final toLocations = await locationFromAddress(
          '${route.to}, Sri Lanka',
        ).timeout(const Duration(seconds: 5));

        if (toLocations.isNotEmpty) {
          _routeToMarkers[route.id] = LatLng(
            toLocations.first.latitude,
            toLocations.first.longitude,
          );
        }

        if (mounted) setState(() {}); // Update markers on map as they load
      } catch (e) {
        debugPrint(
            'Geocoding failed for ${route.routeNumber} (${route.from} to ${route.to}): $e');
        // If it's a timeout OR IO error, we might want to stop or retry later,
        // but for now we just continue to the next route to prevent blocking all markers.
      }
    }
  }

  // ============ GET CURRENT LOCATION ============
  Future<void> _getCurrentLocation() async {
    setState(() => _isLocating = true);

    try {
      final position = await _locationService.getCurrentPosition();

      if (position != null && mounted) {
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
          _isLocating = false;
        });
        // Move map to current location
        _mapController.move(_currentLocation!, 14);
      } else {
        if (mounted) {
          setState(() => _isLocating = false);
          _showLocationDisabledDialog();
        }
      }
    } catch (e) {
      debugPrint('Location error: $e');
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _showLocationDisabledDialog() {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(lang.getText('Location Off', 'Location Off')),
        content: Text(
          lang.getText(
            'කරුණාකර Location service ON කරන්න',
            'Please enable location services',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(lang.getText('හරි', 'OK')),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Geolocator.openLocationSettings();
            },
            child: Text(lang.getText('Settings', 'Settings')),
          ),
        ],
      ),
    );
  }

  // ============ SELECT ROUTE → FIT BOUNDS ============
  Future<void> _selectRoute(BusRoute route) async {
    setState(() {
      _selectedRoute = route;
      _routePoints = [];
    });

    final from = _routeFromMarkers[route.id];
    final to = _routeToMarkers[route.id];

    if (from != null && to != null) {
      // Fetch actual road path
      _fetchRoadPoints(from, to);

      // Fit map to show both points
      final bounds = LatLngBounds.fromPoints([from, to]);
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(80),
        ),
      );
    } else if (from != null) {
      _mapController.move(from, 13);
    } else if (to != null) {
      _mapController.move(to, 13);
    }
  }

  // ============ FETCH ROAD POINTS (OSRM) ============
  Future<void> _fetchRoadPoints(LatLng start, LatLng end) async {
    setState(() => _isFetchingRoute = true);
    try {
      final url = 'https://router.project-osrm.org/route/v1/driving/'
          '${start.longitude},${start.latitude};${end.longitude},${end.latitude}'
          '?overview=full&geometries=geojson&steps=true';

      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final route = data['routes'][0];
        final List coordinates = route['geometry']['coordinates'];

        // Extract navigation steps
        final List<Map<String, dynamic>> steps = [];
        if (route['legs'] != null && route['legs'].isNotEmpty) {
          for (var leg in route['legs']) {
            if (leg['steps'] != null) {
              for (var step in leg['steps']) {
                steps.add({
                  'instruction': step['maneuver']['modifier'] ?? 'continue',
                  'type': step['maneuver']['type'] ?? 'turn',
                  'distance': step['distance']?.toDouble() ?? 0.0,
                  'duration': step['duration']?.toDouble() ?? 0.0,
                  'name': step['name'] ?? 'Unknown road',
                });
              }
            }
          }
        }

        if (mounted) {
          setState(() {
            _routePoints = coordinates
                .map((c) => LatLng(c[1].toDouble(), c[0].toDouble()))
                .toList();
            _navigationSteps = steps;
            _totalDistance = route['distance']?.toDouble() ?? 0.0;
            _totalDuration = route['duration']?.toDouble() ?? 0.0;
            _isFetchingRoute = false;
          });
        }
      } else {
        if (mounted) setState(() => _isFetchingRoute = false);
      }
    } catch (e) {
      debugPrint('Error fetching route: $e');
      if (mounted) setState(() => _isFetchingRoute = false);
    }
  }

  // ============ START NAVIGATION ============
  void _startNavigation() {
    if (_selectedRoute == null || _routePoints.isEmpty) return;
    setState(() {
      _isNavigationMode = true;
      _currentStepIndex = 0;
    });

    // Move map to current location if available
    if (_currentLocation != null) {
      _mapController.move(_currentLocation!, 16);
    }
  }

  // ============ STOP NAVIGATION ============
  void _stopNavigation() {
    setState(() {
      _isNavigationMode = false;
      _currentStepIndex = 0;
    });
  }

  // ============ GET NAVIGATION ICON ============
  IconData _getNavigationIcon(String type, String? modifier) {
    switch (type) {
      case 'turn':
        if (modifier?.contains('left') == true) return Icons.turn_left;
        if (modifier?.contains('right') == true) return Icons.turn_right;
        return Icons.straight;
      case 'arrive':
        return Icons.location_on;
      case 'depart':
        return Icons.navigation;
      case 'roundabout':
        return Icons.roundabout_left;
      default:
        return Icons.straight;
    }
  }

  // ============ FORMAT DURATION ============
  String _formatDuration(double seconds) {
    final minutes = (seconds / 60).round();
    if (minutes < 60) {
      return '$minutes min';
    }
    final hours = (minutes / 60).floor();
    final remainingMinutes = minutes % 60;
    return '${hours}h ${remainingMinutes}m';
  }

  // ============ FORMAT DISTANCE ============
  String _formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  // ============ BUILD MARKERS ============
  List<Marker> _buildMarkers() {
    final markers = <Marker>[];

    // Current location marker
    if (_currentLocation != null) {
      markers.add(
        Marker(
          point: _currentLocation!,
          width: 50,
          height: 50,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: Colors.blue.shade600,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.4),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Route FROM markers (green)
    _routeFromMarkers.forEach((routeId, latLng) {
      final route = _routes.firstWhere(
        (r) => r.id == routeId,
        orElse: () => _routes.first,
      );
      final isSelected = _selectedRoute?.id == routeId;

      markers.add(
        Marker(
          point: latLng,
          width: isSelected ? 48 : 40,
          height: isSelected ? 48 : 40,
          child: GestureDetector(
            onTap: () => _selectRoute(route),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF43A047), Color(0xFF66BB6A)],
                ),
                borderRadius: BorderRadius.circular(12),
                border: isSelected
                    ? Border.all(color: Colors.white, width: 3)
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withOpacity(0.4),
                    blurRadius: isSelected ? 12 : 6,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  route.routeNumber,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      );
    });

    // Route TO markers (red)
    _routeToMarkers.forEach((routeId, latLng) {
      final isSelected = _selectedRoute?.id == routeId;

      markers.add(
        Marker(
          point: latLng,
          width: isSelected ? 40 : 32,
          height: isSelected ? 40 : 32,
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.primaryRed,
              shape: BoxShape.circle,
              border:
                  isSelected ? Border.all(color: Colors.white, width: 3) : null,
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withOpacity(0.4),
                  blurRadius: isSelected ? 10 : 4,
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.location_on,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ),
      );
    });

    return markers;
  }

  // ============ BUILD POLYLINES ============
  List<Polyline> _buildPolylines() {
    final lines = <Polyline>[];

    // If a route is selected and we have road points, show them
    if (_selectedRoute != null && _routePoints.isNotEmpty) {
      lines.add(
        Polyline(
          points: _routePoints,
          strokeWidth: 5.0,
          color: AppTheme.primaryRed,
        ),
      );
      return lines;
    }

    // Draw straight lines for all routes if none selected or if points loading
    final routesToDraw = _selectedRoute != null ? [_selectedRoute!] : _routes;

    for (final route in routesToDraw) {
      final from = _routeFromMarkers[route.id];
      final to = _routeToMarkers[route.id];

      if (from != null && to != null) {
        final isSelected = _selectedRoute?.id == route.id;
        lines.add(
          Polyline(
            points: [from, to],
            strokeWidth: isSelected ? 4.0 : 2.0,
            color: isSelected
                ? AppTheme.primaryRed.withOpacity(0.5)
                : Colors.blue.shade400.withOpacity(0.5),
            pattern: isSelected
                ? const StrokePattern.solid()
                : const StrokePattern.dotted(),
          ),
        );
      }
    }

    return lines;
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      body: SizedBox.expand(
        // ✅ FIX 1
        child: Stack(
          children: [
            // ============ MAP ============
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentLocation ?? _sriLankaCenter,
                initialZoom: _currentLocation != null ? 14 : 8,
                minZoom: 6,
                maxZoom: 18,
                onTap: (_, __) {
                  setState(() => _selectedRoute = null);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName:
                      'com.kanishkau4.sl_bus_finder', // Match your package name
                  maxZoom: 19,
                  tileProvider: NetworkTileProvider(),
                  // Add fallback or error handling if possible
                ),
                PolylineLayer(polylines: _buildPolylines()),
                MarkerLayer(markers: _buildMarkers()),
              ],
            ),

            // ============ TOP BAR ============
            Positioned(
              top: MediaQuery.of(context).padding.top + 12,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new,
                        size: 20,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.map_rounded,
                              color: Colors.blue.shade700, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              lang.getText('බස් මාර්ග සිතියම', 'Bus Route Map'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          if (_isFetchingRoute)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation(AppTheme.primaryRed),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.2),
            ),

            // ============ RIGHT SIDE BUTTONS ============
            Positioned(
              right: 16,
              bottom: 280,
              child: Column(
                children: [
                  _MapButton(
                    icon: _isLocating
                        ? Icons.hourglass_top_rounded
                        : Icons.my_location_rounded,
                    color: Colors.blue.shade700,
                    isLoading: _isLocating,
                    onTap: _getCurrentLocation,
                  ),
                  const SizedBox(height: 10),
                  _MapButton(
                    icon: Icons.near_me_rounded,
                    color: Colors.green.shade700,
                    onTap: () {
                      if (_currentLocation != null) {
                        _mapController.move(_currentLocation!, 16);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  _MapButton(
                    icon: Icons.fit_screen_rounded,
                    color: Colors.orange.shade700,
                    onTap: () {
                      setState(() => _selectedRoute = null);
                      if (_routeFromMarkers.isNotEmpty) {
                        final allPoints = [
                          ..._routeFromMarkers.values,
                          ..._routeToMarkers.values,
                        ];
                        final bounds = LatLngBounds.fromPoints(allPoints);
                        _mapController.fitCamera(
                          CameraFit.bounds(
                            bounds: bounds,
                            padding: const EdgeInsets.all(60),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ).animate().fadeIn(delay: 300.ms).slideX(begin: 0.3),
            ),

            // ============ SELECTED ROUTE INFO ============
            if (_selectedRoute != null && !_isNavigationMode)
              Positioned(
                left: 16,
                right: 16,
                bottom: 260,
                child: _SelectedRouteInfo(
                  route: _selectedRoute!,
                  isSinhala: lang.isSinhala,
                  distance: _totalDistance,
                  duration: _totalDuration,
                  hasRouteData: _routePoints.isNotEmpty,
                  onClose: () => setState(() => _selectedRoute = null),
                  onNavigate: _startNavigation,
                ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.2),
              ),

            // ============ NAVIGATION PANEL ============
            if (_isNavigationMode && _navigationSteps.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _NavigationPanel(
                  steps: _navigationSteps,
                  currentStepIndex: _currentStepIndex,
                  totalDistance: _totalDistance,
                  totalDuration: _totalDuration,
                  isSinhala: lang.isSinhala,
                  onStop: _stopNavigation,
                  getNavigationIcon: _getNavigationIcon,
                  formatDistance: _formatDistance,
                  formatDuration: _formatDuration,
                ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.3),
              ),

            // ============ BOTTOM ROUTE LIST ============
            Positioned.fill(
              // ✅ FIX 2: gives full bounded constraints
              child: _BottomRouteList(
                routes: _routes,
                isLoading: _isLoading,
                selectedRoute: _selectedRoute,
                isSinhala: lang.isSinhala,
                lang: lang,
                onRouteSelected: _selectRoute,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============ MAP BUTTON ============
class _MapButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool isLoading;

  const _MapButton({
    required this.icon,
    required this.color,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: isLoading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              )
            : Icon(icon, color: color, size: 22),
      ),
    );
  }
}

// ============ SELECTED ROUTE INFO CARD ============
class _SelectedRouteInfo extends StatelessWidget {
  final BusRoute route;
  final bool isSinhala;
  final double distance;
  final double duration;
  final bool hasRouteData;
  final VoidCallback onClose;
  final VoidCallback onNavigate;

  const _SelectedRouteInfo({
    required this.route,
    required this.isSinhala,
    required this.distance,
    required this.duration,
    required this.hasRouteData,
    required this.onClose,
    required this.onNavigate,
  });

  String _formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  String _formatDuration(double seconds) {
    final minutes = (seconds / 60).round();
    if (minutes < 60) {
      return '$minutes min';
    }
    final hours = (minutes / 60).floor();
    final remainingMinutes = minutes % 60;
    return '${hours}h ${remainingMinutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final isExpressway = route.expresswayFare != null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Route Badge
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: isExpressway
                      ? LinearGradient(
                          colors: [Colors.blue.shade700, Colors.blue.shade400])
                      : AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    route.routeNumber,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      route.getDisplayName(isSinhala),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isExpressway
                                ? Colors.blue.withOpacity(0.1)
                                : AppTheme.deepGreen.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isExpressway
                                ? (isSinhala ? 'අධිවේගී' : 'Expressway')
                                : (isSinhala ? 'සාමාන්‍ය' : 'Normal'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isExpressway
                                  ? Colors.blue.shade700
                                  : AppTheme.deepGreen,
                            ),
                          ),
                        ),
                        if (route.normalFare != null ||
                            route.expresswayFare != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            'Rs.${(route.expresswayFare ?? route.normalFare ?? 0).toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Close
              GestureDetector(
                onTap: onClose,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child:
                      Icon(Icons.close, size: 18, color: Colors.grey.shade600),
                ),
              ),
            ],
          ),

          // Route stats and navigation button
          if (hasRouteData) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.straighten,
                            size: 18, color: Colors.blue.shade700),
                        const SizedBox(width: 6),
                        Text(
                          _formatDistance(distance),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.blue.shade700,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Icon(Icons.access_time,
                            size: 18, color: Colors.blue.shade700),
                        const SizedBox(width: 6),
                        Text(
                          _formatDuration(duration),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: onNavigate,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue.shade600, Colors.blue.shade400],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.navigation, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      isSinhala ? 'යාත්‍රාව ආරම්භ කරන්න' : 'Start Navigation',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============ BOTTOM ROUTE LIST (Draggable Sheet) ============
class _BottomRouteList extends StatelessWidget {
  final List<BusRoute> routes;
  final bool isLoading;
  final BusRoute? selectedRoute;
  final bool isSinhala;
  final LanguageProvider lang;
  final Function(BusRoute) onRouteSelected;

  const _BottomRouteList({
    required this.routes,
    required this.isLoading,
    required this.selectedRoute,
    required this.isSinhala,
    required this.lang,
    required this.onRouteSelected,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.30,
      minChildSize: 0.12,
      maxChildSize: 0.65,
      snap: true,
      snapSizes: const [0.12, 0.30, 0.65],
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(28),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: ListView(
            controller: scrollController,
            padding: EdgeInsets.zero,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Title
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      lang.getText('බස් මාර්ග', 'Bus Routes'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryRed.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${routes.length} ${lang.getText("මාර්ග", "routes")}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryRed,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Legend
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                child: Row(
                  children: [
                    _LegendDot(
                      color: Colors.green,
                      label: lang.getText('ආරම්භය', 'Start'),
                    ),
                    const SizedBox(width: 16),
                    _LegendDot(
                      color: AppTheme.primaryRed,
                      label: lang.getText('ගමනාන්තය', 'End'),
                    ),
                    const SizedBox(width: 16),
                    _LegendDot(
                      color: Colors.blue,
                      label: lang.getText('ඔබ', 'You'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Loading
              if (isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                )
              // Routes
              else if (routes.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      lang.getText('මාර්ග නොමැත', 'No routes found'),
                      style: TextStyle(color: Colors.grey.shade500),
                    ),
                  ),
                )
              else
                ...routes.map((route) {
                  final isSelected = selectedRoute?.id == route.id;
                  final isExpressway = route.expresswayFare != null;

                  return GestureDetector(
                    onTap: () => onRouteSelected(route),
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 5),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primaryRed.withOpacity(0.08)
                            : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: isSelected
                            ? Border.all(
                                color: AppTheme.primaryRed.withOpacity(0.3),
                                width: 1.5,
                              )
                            : Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          // Badge
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              gradient: isExpressway
                                  ? LinearGradient(colors: [
                                      Colors.blue.shade700,
                                      Colors.blue.shade400,
                                    ])
                                  : AppTheme.primaryGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                route.routeNumber,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  route.getDisplayName(isSinhala),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: isSelected
                                        ? AppTheme.primaryRed
                                        : Colors.black87,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${route.from} → ${route.to}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          Icon(
                            isSelected
                                ? Icons.gps_fixed_rounded
                                : Icons.chevron_right_rounded,
                            color: isSelected
                                ? AppTheme.primaryRed
                                : Colors.grey.shade400,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  );
                }),

              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }
}

// ============ LEGEND DOT ============
class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}

// ============ NAVIGATION PANEL ============
class _NavigationPanel extends StatelessWidget {
  final List<Map<String, dynamic>> steps;
  final int currentStepIndex;
  final double totalDistance;
  final double totalDuration;
  final bool isSinhala;
  final VoidCallback onStop;
  final IconData Function(String, String?) getNavigationIcon;
  final String Function(double) formatDistance;
  final String Function(double) formatDuration;

  const _NavigationPanel({
    required this.steps,
    required this.currentStepIndex,
    required this.totalDistance,
    required this.totalDuration,
    required this.isSinhala,
    required this.onStop,
    required this.getNavigationIcon,
    required this.formatDistance,
    required this.formatDuration,
  });

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();

    final currentStep =
        currentStepIndex < steps.length ? steps[currentStepIndex] : steps.last;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Current Step Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade700, Colors.blue.shade500],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(28),
                topRight: Radius.circular(28),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    // Navigation Icon
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        getNavigationIcon(
                          currentStep['type'] ?? 'turn',
                          currentStep['instruction'],
                        ),
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Instruction
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentStep['name'] ?? 'Continue',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formatDistance(currentStep['distance'] ?? 0.0),
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Stop Button
                    GestureDetector(
                      onTap: onStop,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ETA and Distance
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.access_time,
                              color: Colors.white, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            formatDuration(totalDuration),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        width: 1,
                        height: 20,
                        color: Colors.white.withOpacity(0.3),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.straighten,
                              color: Colors.white, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            formatDistance(totalDistance),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Upcoming Steps
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              shrinkWrap: true,
              itemCount: steps.length > currentStepIndex + 1
                  ? (steps.length - currentStepIndex - 1).clamp(0, 3)
                  : 0,
              itemBuilder: (context, index) {
                final stepIndex = currentStepIndex + index + 1;
                if (stepIndex >= steps.length) return const SizedBox.shrink();

                final step = steps[stepIndex];
                return Container(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        getNavigationIcon(
                          step['type'] ?? 'turn',
                          step['instruction'],
                        ),
                        color: Colors.grey.shade600,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          step['name'] ?? 'Continue',
                          style: TextStyle(
                            color: Colors.grey.shade800,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        formatDistance(step['distance'] ?? 0.0),
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
