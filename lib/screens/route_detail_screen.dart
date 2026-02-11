import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/bus_route.dart';
import '../models/bus_stop.dart';
import '../services/fare_calculator_service.dart';
import '../services/offline_service.dart';

class RouteDetailScreen extends StatelessWidget {
  final BusRoute route;
  final String startStop;
  final String endStop;

  const RouteDetailScreen({
    super.key,
    required this.route,
    required this.startStop,
    required this.endStop,
  });

  @override
  Widget build(BuildContext context) {
    double distance = route.getDistanceBetweenStops(startStop, endStop);
    double fare = FareCalculatorService.calculateFare(distance, route.type);
    bool isSaved = OfflineService.isRouteSaved(route.routeNumber);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Header
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: AppTheme.primaryRed,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              // Offline Save Button
              StatefulBuilder(
                builder: (context, setState) {
                  return IconButton(
                    icon: Icon(
                      isSaved ? Icons.bookmark : Icons.bookmark_border,
                      color: Colors.white,
                    ),
                    onPressed: () async {
                      if (isSaved) {
                        await OfflineService.removeRoute(route.routeNumber);
                      } else {
                        await OfflineService.saveRoute(route.toMap());
                      }
                      setState(() => isSaved = !isSaved);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isSaved
                              ? 'මාර්ගය Save කරන ලදී ✓'
                              : 'මාර්ගය ඉවත් කරන ලදී'),
                          backgroundColor:
                              isSaved ? Colors.green : Colors.orange,
                        ),
                      );
                    },
                  );
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      const Icon(Icons.directions_bus_rounded,
                          color: Colors.white, size: 48),
                      const SizedBox(height: 8),
                      Text(
                        'Route ${route.routeNumber}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        route.routeName,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Fare & Distance Info
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Info Cards Row
                  Row(
                    children: [
                      Expanded(
                        child: _InfoCard(
                          icon: Icons.straighten,
                          label: 'දුර',
                          value: '${distance.toStringAsFixed(1)} km',
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _InfoCard(
                          icon: Icons.payments,
                          label: 'ගාස්තුව',
                          value: 'Rs. ${fare.toStringAsFixed(0)}',
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _InfoCard(
                          icon: Icons.category,
                          label: 'වර්ගය',
                          value: route.type == 'normal'
                              ? 'සාමාන්‍ය'
                              : route.type == 'expressway'
                                  ? 'අධිවේගී'
                                  : route.type,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Stops Timeline
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'නැවතුම් ස්ථාන 🚏',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Timeline of stops
                  ...List.generate(route.stops.length, (index) {
                    final stop = route.stops[index];
                    bool isStart = stop.name
                        .toLowerCase()
                        .contains(startStop.toLowerCase());
                    bool isEnd =
                        stop.name.toLowerCase().contains(endStop.toLowerCase());
                    bool isInRange =
                        _isStopInRange(stop, route.stops, startStop, endStop);

                    return _StopTimelineItem(
                      stop: stop,
                      isFirst: index == 0,
                      isLast: index == route.stops.length - 1,
                      isStart: isStart,
                      isEnd: isEnd,
                      isInRange: isInRange,
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isStopInRange(
      BusStop stop, List<BusStop> allStops, String start, String end) {
    int startIdx = allStops
        .indexWhere((s) => s.name.toLowerCase().contains(start.toLowerCase()));
    int endIdx = allStops
        .indexWhere((s) => s.name.toLowerCase().contains(end.toLowerCase()));
    int currentIdx = allStops.indexOf(stop);
    return currentIdx >= startIdx && currentIdx <= endIdx;
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _InfoCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(label,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 14, color: color),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _StopTimelineItem extends StatelessWidget {
  final BusStop stop;
  final bool isFirst;
  final bool isLast;
  final bool isStart;
  final bool isEnd;
  final bool isInRange;

  const _StopTimelineItem({
    required this.stop,
    required this.isFirst,
    required this.isLast,
    required this.isStart,
    required this.isEnd,
    required this.isInRange,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        children: [
          // Timeline Line & Dot
          SizedBox(
            width: 40,
            child: Column(
              children: [
                if (!isFirst)
                  Expanded(
                    child: Container(
                      width: 3,
                      color: isInRange
                          ? AppTheme.primaryRed
                          : Colors.grey.shade300,
                    ),
                  ),
                Container(
                  width: isStart || isEnd ? 20 : 12,
                  height: isStart || isEnd ? 20 : 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isStart
                        ? Colors.green
                        : isEnd
                            ? Colors.red
                            : isInRange
                                ? AppTheme.primaryRed
                                : Colors.grey.shade300,
                    border: (isStart || isEnd)
                        ? Border.all(color: Colors.white, width: 3)
                        : null,
                    boxShadow: (isStart || isEnd)
                        ? [
                            BoxShadow(
                              color: (isStart ? Colors.green : Colors.red)
                                  .withOpacity(0.3),
                              blurRadius: 8,
                            )
                          ]
                        : null,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 3,
                      color: isInRange
                          ? AppTheme.primaryRed
                          : Colors.grey.shade300,
                    ),
                  ),
              ],
            ),
          ),

          // Stop Info
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (isStart || isEnd)
                    ? (isStart ? Colors.green : Colors.red).withOpacity(0.08)
                    : isInRange
                        ? Colors.red.withOpacity(0.03)
                        : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: (isStart || isEnd)
                    ? Border.all(
                        color: (isStart ? Colors.green : Colors.red)
                            .withOpacity(0.3))
                    : null,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stop.name,
                          style: TextStyle(
                            fontWeight: (isStart || isEnd)
                                ? FontWeight.bold
                                : FontWeight.w500,
                            fontSize: (isStart || isEnd) ? 15 : 14,
                          ),
                        ),
                        Text(
                          stop.sinhala,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${stop.distanceFromStart.toStringAsFixed(0)} km',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
