import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../config/theme.dart';
import '../models/bus_route.dart';
import '../services/firebase_service.dart';

class FareCalculatorScreen extends StatefulWidget {
  const FareCalculatorScreen({super.key});

  @override
  State<FareCalculatorScreen> createState() => _FareCalculatorScreenState();
}

class _FareCalculatorScreenState extends State<FareCalculatorScreen> {
  final _fromController = TextEditingController();
  final _toController = TextEditingController();
  final _routeNumberController = TextEditingController();
  final _firebaseService = FirebaseService();

  List<BusRoute> _fareResults = [];
  bool _isLoading = false;
  bool _hasSearched = false;
  bool _searchByRoute = false; // toggle between city/route search

  Future<void> _searchFare() async {
    if (_searchByRoute) {
      if (_routeNumberController.text.trim().isEmpty) return;
    } else {
      if (_fromController.text.trim().isEmpty ||
          _toController.text.trim().isEmpty) return;
    }

    setState(() {
      _isLoading = true;
      _hasSearched = true;
    });

    try {
      List<BusRoute> results;
      if (_searchByRoute) {
        results = await _firebaseService
            .searchByRouteNumber(_routeNumberController.text.trim());
      } else {
        results = await _firebaseService.searchFare(
          _fromController.text.trim(),
          _toController.text.trim(),
        );
      }
      setState(() => _fareResults = results);
    } catch (e) {
      debugPrint('Fare search error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _swapCities() {
    final temp = _fromController.text;
    _fromController.text = _toController.text;
    _toController.text = temp;
    setState(() {});
  }

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    _routeNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: CustomScrollView(
        slivers: [
          // ✨ Gradient Header
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 16,
                left: 24,
                right: 24,
                bottom: 28,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1B5E20), Color(0xFF388E3C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ගාස්තු ගණනය 💰',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'බස් ගාස්තුව සොයන්න',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Toggle: City vs Route Number
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _searchByRoute = false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: !_searchByRoute
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'නගරය අනුව',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: !_searchByRoute
                                      ? AppTheme.deepGreen
                                      : Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _searchByRoute = true),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _searchByRoute
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'මාර්ග අංකය',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _searchByRoute
                                      ? AppTheme.deepGreen
                                      : Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Search Inputs
                  if (_searchByRoute) ...[
                    _buildInputField(
                      controller: _routeNumberController,
                      hint: 'මාර්ග අංකය (උදා: 1, 32, E01)',
                      icon: Icons.tag_rounded,
                    ),
                  ] else ...[
                    _buildInputField(
                      controller: _fromController,
                      hint: 'කොහෙන්ද? (උදා: Colombo)',
                      icon: Icons.trip_origin_rounded,
                    ),
                    const SizedBox(height: 12),
                    Stack(
                      children: [
                        _buildInputField(
                          controller: _toController,
                          hint: 'කොහේටද? (උදා: Kandy)',
                          icon: Icons.location_on_rounded,
                        ),
                        Positioned(
                          right: 8,
                          top: 8,
                          child: GestureDetector(
                            onTap: _swapCities,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.swap_vert_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Search Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _searchFare,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppTheme.deepGreen,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.deepGreen,
                              ),
                            )
                          : const Text(
                              'ගාස්තුව සොයන්න 🔍',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1, end: 0),
          ),

          // Results
          if (_fareResults.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                child: Text(
                  'ප්‍රතිඵල (${_fareResults.length})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

          if (_fareResults.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final route = _fareResults[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _FareResultCard(route: route),
                    )
                        .animate()
                        .fadeIn(delay: (100 * index).ms, duration: 400.ms)
                        .slideY(begin: 0.1, end: 0);
                  },
                  childCount: _fareResults.length,
                ),
              ),
            )
          else if (_hasSearched && !_isLoading)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.search_off_rounded,
                        size: 64, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text(
                      'ගාස්තු තොරතුරු හමු නොවීය',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'වෙනත් නගර නම් භාවිතා කරන්න',
                      style:
                          TextStyle(fontSize: 14, color: Colors.grey.shade400),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
          prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.7)),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }
}

// Fare Result Card - shows all fare types
class _FareResultCard extends StatelessWidget {
  final BusRoute route;

  const _FareResultCard({required this.route});

  @override
  Widget build(BuildContext context) {
    final fares = route.getAvailableFares();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  route.routeNumber,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      route.getDisplayName(true),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '${route.from} → ${route.to}',
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (fares.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),

            // Fare Grid
            ...fares.entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _getFareIcon(entry.key),
                            size: 18,
                            color: _getFareColor(entry.key),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            entry.key,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _getFareColor(entry.key).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Rs. ${entry.value.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: _getFareColor(entry.key),
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
          ] else ...[
            const SizedBox(height: 12),
            Text(
              'ගාස්තු තොරතුරු නැත',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
            ),
          ],
        ],
      ),
    );
  }

  IconData _getFareIcon(String type) {
    switch (type) {
      case 'Normal':
        return Icons.directions_bus_rounded;
      case 'Semi Luxury':
        return Icons.airline_seat_recline_normal_rounded;
      case 'A/C':
        return Icons.ac_unit_rounded;
      case 'Super Luxury':
        return Icons.star_rounded;
      case 'Expressway':
        return Icons.speed_rounded;
      default:
        return Icons.payments_rounded;
    }
  }

  Color _getFareColor(String type) {
    switch (type) {
      case 'Normal':
        return AppTheme.deepGreen;
      case 'Semi Luxury':
        return Colors.orange.shade700;
      case 'A/C':
        return Colors.blue.shade700;
      case 'Super Luxury':
        return Colors.purple.shade700;
      case 'Expressway':
        return AppTheme.primaryRed;
      default:
        return Colors.grey.shade700;
    }
  }
}
