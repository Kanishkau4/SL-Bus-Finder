import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../models/timetable.dart';
import '../services/firebase_service.dart';
import '../providers/language_provider.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  final _firebaseService = FirebaseService();
  List<Timetable> _timetables = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTimetables();
  }

  Future<void> _loadTimetables() async {
    try {
      final timetables = await _firebaseService.getAllTimetables();
      setState(() {
        _timetables = timetables;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading timetables: $e');
      setState(() => _isLoading = false);
    }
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
                  colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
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
                    lang.getText('කාල සටහන ⏰', 'Timetable ⏰'),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    lang.getText('බස් වේලාවන්', 'Bus Timings'),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    lang.getText('ප්‍රධාන මාර්ගවල බස් පිටත්වීමේ වේලාවන්',
                        'Bus departure times on main routes'),
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1, end: 0),
          ),

          if (_isLoading)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFF1565C0)),
              ),
            )
          else if (_timetables.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.schedule_rounded,
                        size: 64, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text(
                      lang.getText('කාල සටහන් නැත', 'No timetables found'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      lang.getText('ඉක්මනින් එකතු වේ', 'Coming soon'),
                      style:
                          TextStyle(fontSize: 14, color: Colors.grey.shade400),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final tt = _timetables[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _TimetableCard(
                        timetable: tt,
                        onTap: () => _showTrips(context, tt, lang),
                        isSinhala: lang.isSinhala,
                      ),
                    )
                        .animate()
                        .fadeIn(delay: (100 * index).ms, duration: 400.ms)
                        .slideX(begin: 0.05, end: 0);
                  },
                  childCount: _timetables.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showTrips(
      BuildContext context, Timetable timetable, LanguageProvider lang) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TimetableDetailSheet(
        timetable: timetable,
        firebaseService: _firebaseService,
        lang: lang,
      ),
    );
  }
}

class _TimetableCard extends StatelessWidget {
  final Timetable timetable;
  final VoidCallback onTap;
  final bool isSinhala;

  const _TimetableCard({
    required this.timetable,
    required this.onTap,
    required this.isSinhala,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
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
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFF1565C0).withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.schedule_rounded,
                color: Color(0xFF1565C0),
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    timetable.getDisplayTitle(isSinhala),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (timetable.distanceKm > 0)
                        _MiniChip(
                          icon: Icons.straighten,
                          text: '${timetable.distanceKm} km',
                        ),
                      if (timetable.travelTimeMinutes > 0) ...[
                        const SizedBox(width: 8),
                        _MiniChip(
                          icon: Icons.timer,
                          text: timetable.formattedTravelTime,
                        ),
                      ],
                      if (timetable.fareRs > 0) ...[
                        const SizedBox(width: 8),
                        _MiniChip(
                          icon: Icons.payments,
                          text: 'Rs.${timetable.fareRs.toStringAsFixed(0)}',
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MiniChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.grey.shade500),
        const SizedBox(width: 3),
        Text(text, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
      ],
    );
  }
}

// Bottom Sheet for timetable trips
class _TimetableDetailSheet extends StatefulWidget {
  final Timetable timetable;
  final FirebaseService firebaseService;
  final LanguageProvider lang;

  const _TimetableDetailSheet({
    required this.timetable,
    required this.firebaseService,
    required this.lang,
  });

  @override
  State<_TimetableDetailSheet> createState() => _TimetableDetailSheetState();
}

class _TimetableDetailSheetState extends State<_TimetableDetailSheet> {
  List<TimetableTrip> _trips = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    try {
      final trips =
          await widget.firebaseService.getTimetableTrips(widget.timetable.id);
      setState(() {
        _trips = trips;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Title
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.timetable.getDisplayTitle(widget.lang.isSinhala),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (widget.timetable.distanceKm > 0)
                        _DetailTag(
                          icon: Icons.straighten,
                          text: '${widget.timetable.distanceKm} km',
                          color: Colors.blue,
                        ),
                      if (widget.timetable.travelTimeMinutes > 0) ...[
                        const SizedBox(width: 8),
                        _DetailTag(
                          icon: Icons.timer,
                          text: widget.timetable.formattedTravelTime,
                          color: Colors.orange,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // Trips List
            Expanded(
              child: _isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: Color(0xFF1565C0)))
                  : _trips.isEmpty
                      ? Center(
                          child: Text(
                            widget.lang
                                .getText('වේලාවන් නැත', 'No timings found'),
                            style: TextStyle(color: Colors.grey.shade400),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.all(24),
                          itemCount: _trips.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, index) {
                            final trip = _trips[index];
                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: trip.isSLTB
                                    ? Colors.red.shade50
                                    : Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: trip.isSLTB
                                      ? Colors.red.shade100
                                      : Colors.blue.shade100,
                                ),
                              ),
                              child: Row(
                                children: [
                                  // Order number
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: trip.isSLTB
                                          ? AppTheme.primaryRed
                                          : Colors.blue.shade700,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${index + 1}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              trip.departure,
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10),
                                              child: Icon(
                                                Icons.arrow_forward_rounded,
                                                size: 16,
                                                color: Colors.grey.shade400,
                                              ),
                                            ),
                                            Text(
                                              trip.arrival,
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: trip.isSLTB
                                                ? AppTheme.primaryRed
                                                    .withOpacity(0.1)
                                                : Colors.blue.withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            trip.isSLTB ? 'SLTB' : 'PRIVATE',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: trip.isSLTB
                                                  ? AppTheme.primaryRed
                                                  : Colors.blue.shade700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            )
                                .animate()
                                .fadeIn(
                                    delay: (50 * index).ms, duration: 300.ms)
                                .slideX(begin: 0.05, end: 0);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailTag extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _DetailTag({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}
