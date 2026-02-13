import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../models/bus_route.dart';
import '../models/bus_stop.dart';
import '../services/firebase_service.dart';
import '../providers/language_provider.dart';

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

  final _fromFocus = FocusNode();
  final _toFocus = FocusNode();

  List<BusRoute> _fareResults = [];
  List<BusStop> _allStops = [];
  List<BusStop> _suggestions = [];
  String _activeField = ''; // 'from' or 'to'
  bool _isLoading = false;
  bool _hasSearched = false;
  bool _searchByRoute = false; // toggle between city/route search

  @override
  void initState() {
    super.initState();
    _loadStops();
    _fromController.addListener(() => _onSearchChanged('from'));
    _toController.addListener(() => _onSearchChanged('to'));
    _fromFocus.addListener(() => _onFocusChanged('from'));
    _toFocus.addListener(() => _onFocusChanged('to'));
  }

  Future<void> _loadStops() async {
    final stops = await _firebaseService.getAllStops();
    if (mounted) {
      setState(() => _allStops = stops);
    }
  }

  void _onSearchChanged(String field) {
    if (_searchByRoute) return;

    final query = field == 'from' ? _fromController.text : _toController.text;
    if (query.isEmpty) {
      setState(() => _suggestions = []);
      return;
    }

    final filtered = _allStops.where((stop) {
      final name = stop.name.toLowerCase();
      final nameSi = stop.nameSi;
      final q = query.toLowerCase();
      return name.contains(q) || nameSi.contains(query);
    }).toList();

    setState(() {
      _suggestions = filtered;
      _activeField = field;
    });
  }

  void _onFocusChanged(String field) {
    if (field == 'from' && !_fromFocus.hasFocus) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted && _activeField == 'from') {
          setState(() => _suggestions = []);
        }
      });
    }
    if (field == 'to' && !_toFocus.hasFocus) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted && _activeField == 'to') {
          setState(() => _suggestions = []);
        }
      });
    }
  }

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
      _suggestions = []; // Hide suggestions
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
    setState(() => _suggestions = []);
  }

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    _routeNumberController.dispose();
    _fromFocus.dispose();
    _toFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);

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
                    lang.getText('ගාස්තු ගණනය 💰', 'Fare Calculator 💰'),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    lang.getText('බස් ගාස්තුව සොයන්න', 'Find Bus Fare'),
                    style: const TextStyle(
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
                                lang.getText('නගරය අනුව', 'By City'),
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
                                lang.getText('මාර්ග අංකය', 'Route No.'),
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
                      hint: lang.getText('මාර්ග අංකය (උදා: 1, 32, E01)',
                          'Route No. (Ex: 1, 32, E01)'),
                      icon: Icons.tag_rounded,
                    ),
                  ] else ...[
                    _buildInputField(
                      controller: _fromController,
                      focusNode: _fromFocus,
                      hint: lang.getText(
                          'කොහෙන්ද? (උදා: Colombo)', 'From? (Ex: Colombo)'),
                      icon: Icons.trip_origin_rounded,
                    ),
                    if (_suggestions.isNotEmpty && _activeField == 'from')
                      _buildSuggestions(lang),
                    const SizedBox(height: 12),
                    Stack(
                      children: [
                        _buildInputField(
                          controller: _toController,
                          focusNode: _toFocus,
                          hint: lang.getText(
                              'කොහේටද? (උදා: Kandy)', 'To? (Ex: Kandy)'),
                          icon: Icons.location_on_rounded,
                        ),
                        if (_suggestions.isNotEmpty && _activeField == 'to')
                          Padding(
                            padding: const EdgeInsets.only(top: 56),
                            child: _buildSuggestions(lang),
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
                          : Text(
                              lang.getText(
                                  'ගාස්තුව සොයන්න 🔍', 'Search Fare 🔍'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ).animate().scale(delay: 400.ms),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1, end: 0),
          ),
          // Search Results
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_fareResults.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.all(24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _FareResultCard(
                        route: _fareResults[index],
                        isSinhala: lang.isSinhala,
                      ),
                    ).animate().fadeIn(delay: (index * 100).ms).slideX();
                  },
                  childCount: _fareResults.length,
                ),
              ),
            )
          else if (_hasSearched)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(48),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.search_off_rounded,
                        size: 80, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text(
                      lang.getText('ගාස්තු තොරතුරු හමු නොවීය',
                          'Fare information not found'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      lang.getText('වෙනත් නගර නම් භාවිතා කරන්න',
                          'Try using other city names'),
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
    FocusNode? focusNode,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        style: const TextStyle(
          color: Colors.black87,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
        cursorColor: AppTheme.deepGreen,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: Colors.grey.shade400,
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: Icon(icon, color: AppTheme.deepGreen.withOpacity(0.7)),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildSuggestions(LanguageProvider lang) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 200),
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ListView.separated(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          itemCount: _suggestions.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final stop = _suggestions[index];
            return ListTile(
              dense: true,
              leading: Icon(Icons.location_on_rounded,
                  size: 18, color: AppTheme.deepGreen.withOpacity(0.7)),
              title: Text(
                stop.getDisplayName(lang.isSinhala),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                stop.getDisplayName(!lang.isSinhala),
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              ),
              onTap: () {
                setState(() {
                  if (_activeField == 'from') {
                    _fromController.text = stop.name;
                  } else {
                    _toController.text = stop.name;
                  }
                  _suggestions = [];
                });
              },
            );
          },
        ),
      ),
    );
  }
}

// Fare Result Card - shows all fare types
class _FareResultCard extends StatelessWidget {
  final BusRoute route;
  final bool isSinhala;

  const _FareResultCard({required this.route, required this.isSinhala});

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
                      route.getDisplayName(isSinhala),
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
                            _getFareLabel(entry.key, isSinhala),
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
              isSinhala ? 'ගාස්තු තොරතුරු නැත' : 'No fare information',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
            ),
          ],
        ],
      ),
    );
  }

  String _getFareLabel(String type, bool isSi) {
    if (!isSi) return type;
    switch (type) {
      case 'Normal':
        return 'සාමාන්‍ය';
      case 'Semi Luxury':
        return 'අර්ධ සුඛෝපභෝගී';
      case 'A/C':
        return 'A/C';
      case 'Super Luxury':
        return 'අති සුඛෝපභෝගී';
      case 'Expressway':
        return 'අධිවේගී';
      default:
        return type;
    }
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
