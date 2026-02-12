import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/theme.dart';
import '../models/bus_route.dart';
import '../providers/language_provider.dart';
import '../services/saved_routes_service.dart';

class RouteDetailScreen extends StatefulWidget {
  final BusRoute route;

  const RouteDetailScreen({super.key, required this.route});

  @override
  State<RouteDetailScreen> createState() => _RouteDetailScreenState();
}

class _RouteDetailScreenState extends State<RouteDetailScreen> {
  final _savedService = SavedRoutesService();
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _checkSaved();
  }

  Future<void> _checkSaved() async {
    final saved = await _savedService.isRouteSaved(widget.route.id);
    if (mounted) setState(() => _isSaved = saved);
  }

  Future<void> _toggleSave() async {
    if (_isSaved) {
      await _savedService.removeRoute(widget.route.id);
    } else {
      await _savedService.saveRoute(widget.route.id);
    }
    if (mounted) setState(() => _isSaved = !_isSaved);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(_isSaved ? 'මාර්ගය Save කරන ලදී ⭐' : 'මාර්ගය ඉවත් කරන ලදී'),
        backgroundColor: _isSaved ? AppTheme.deepGreen : Colors.grey.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    final lang = Provider.of<LanguageProvider>(context);
    final bool isExpressway = route.expresswayFare != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: CustomScrollView(
        slivers: [
          // ✨ Header
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 16,
                left: 24,
                right: 24,
                bottom: 32,
              ),
              decoration: BoxDecoration(
                gradient: isExpressway
                    ? const LinearGradient(
                        colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : AppTheme.primaryGradient,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Column(
                children: [
                  // Top Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          // Save Button
                          GestureDetector(
                            onTap: _toggleSave,
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                _isSaved
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                color: _isSaved ? Colors.amber : Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Share Button
                          GestureDetector(
                            onTap: () {
                              // Share functionality
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.share_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Route Number Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      route.routeNumber,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Route Name
                  Text(
                    route.getDisplayName(lang.isSinhala),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 8),

                  // Type Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      isExpressway
                          ? lang.getText('අධිවේගී මාර්ගය', 'Expressway Route')
                          : lang.getText('සාමාන්‍ය මාර්ගය', 'Normal Route'),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms),
          ),

          // ✨ Route Details
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // === Route Path Card ===
                  _DetailCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang.getText('මාර්ග විස්තර', 'Route Details'),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // From
                        _RoutePointRow(
                          icon: Icons.trip_origin_rounded,
                          color: AppTheme.deepGreen,
                          title: lang.getText('ආරම්භය', 'Start'),
                          value: lang.isSinhala
                              ? (route.fromSi ?? route.from)
                              : route.from,
                        ),
                        // Dotted Line
                        Padding(
                          padding: const EdgeInsets.only(left: 15),
                          child: Column(
                            children: List.generate(
                              3,
                              (_) => Container(
                                width: 2,
                                height: 8,
                                margin: const EdgeInsets.symmetric(vertical: 2),
                                color: Colors.grey.shade300,
                              ),
                            ),
                          ),
                        ),
                        // To
                        _RoutePointRow(
                          icon: Icons.location_on_rounded,
                          color: AppTheme.primaryRed,
                          title: lang.getText('ගමනාන්තය', 'Destination'),
                          value: lang.isSinhala
                              ? (route.toSi ?? route.to)
                              : route.to,
                        ),

                        // Stops
                        if (route.stops != null && route.stops!.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          const Divider(),
                          const SizedBox(height: 12),
                          Text(
                            lang.getText('නැවතුම් ස්ථාන', 'Bus Stops'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: route.stops!.map((stop) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.grey.shade200,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.circle,
                                      size: 6,
                                      color: Colors.grey.shade500,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      stop,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.05),

                  const SizedBox(height: 16),

                  // === Fare Card ===
                  _DetailCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang.getText('ගාස්තු තොරතුරු', 'Fare Information'),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Normal Fare
                        if (route.normalFare != null)
                          _FareRow(
                            label:
                                lang.getText('සාමාන්‍ය ගාස්තුව', 'Normal Fare'),
                            amount:
                                'Rs. ${route.normalFare!.toStringAsFixed(2)}',
                            icon: Icons.directions_bus_rounded,
                            color: AppTheme.deepGreen,
                          ),

                        if (route.normalFare != null &&
                            route.expresswayFare != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Divider(color: Colors.grey.shade200),
                          ),

                        // Expressway Fare
                        if (route.expresswayFare != null)
                          _FareRow(
                            label: lang.getText(
                                'අධිවේගී ගාස්තුව', 'Expressway Fare'),
                            amount:
                                'Rs. ${route.expresswayFare!.toStringAsFixed(2)}',
                            icon: Icons.speed_rounded,
                            color: Colors.blue.shade700,
                          ),

                        // No fare info
                        if (route.normalFare == null &&
                            route.expresswayFare == null)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                lang.getText(
                                  'ගාස්තු තොරතුරු නොමැත',
                                  'Fare information not available',
                                ),
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.05),

                  const SizedBox(height: 16),

                  // === Schedule Card ===
                  if (route.schedule != null) ...[
                    _DetailCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.getText('කාල සටහන', 'Schedule'),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (route.schedule!['first_bus'] != null)
                            _ScheduleRow(
                              icon: Icons.wb_sunny_rounded,
                              color: Colors.orange,
                              label: lang.getText('පළමු බස් එක', 'First Bus'),
                              value: route.schedule!['first_bus'] ?? '',
                            ),
                          const SizedBox(height: 12),
                          if (route.schedule!['last_bus'] != null)
                            _ScheduleRow(
                              icon: Icons.nightlight_round,
                              color: Colors.indigo,
                              label: lang.getText('අන්තිම බස් එක', 'Last Bus'),
                              value: route.schedule!['last_bus'] ?? '',
                            ),
                          const SizedBox(height: 12),
                          if (route.schedule!['frequency'] != null)
                            _ScheduleRow(
                              icon: Icons.timer_rounded,
                              color: AppTheme.primaryRed,
                              label: lang.getText('සංඛ්‍යාතය', 'Frequency'),
                              value: route.schedule!['frequency'] ?? '',
                            ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.05),
                    const SizedBox(height: 16),
                  ],

                  // === Map Preview Card ===
                  GestureDetector(
                    onTap: () {
                      _openInGoogleMaps(route.from, route.to);
                    },
                    child: _DetailCard(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.map_rounded,
                              color: Colors.blue.shade700,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lang.getText(
                                    'සිතියමේ බලන්න',
                                    'View on Map',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  lang.getText(
                                    'Google Maps මත මාර්ගය බලන්න',
                                    'View route on Google Maps',
                                  ),
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.open_in_new_rounded,
                            color: Colors.blue.shade700,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.05),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openInGoogleMaps(String from, String to) async {
    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=${Uri.encodeComponent(from + ", Sri Lanka")}'
      '&destination=${Uri.encodeComponent(to + ", Sri Lanka")}'
      '&travelmode=transit',
    );

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }
}

// ============ Sub Widgets ============

class _DetailCard extends StatelessWidget {
  final Widget child;

  const _DetailCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _RoutePointRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;

  const _RoutePointRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FareRow extends StatelessWidget {
  final String label;
  final String amount;
  final IconData icon;
  final Color color;

  const _FareRow({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Text(label, style: const TextStyle(fontSize: 14)),
          ],
        ),
        Text(
          amount,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _ScheduleRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Text(label, style: const TextStyle(fontSize: 14)),
          ],
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
