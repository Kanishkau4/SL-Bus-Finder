import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../config/theme.dart';
import '../services/fare_calculator_service.dart';

class FareCalculatorScreen extends StatefulWidget {
  const FareCalculatorScreen({super.key});

  @override
  State<FareCalculatorScreen> createState() => _FareCalculatorScreenState();
}

class _FareCalculatorScreenState extends State<FareCalculatorScreen> {
  double _distance = 10.0;
  String _selectedType = 'normal';
  double? _calculatedFare;

  final Map<String, Map<String, dynamic>> _busTypes = {
    'normal': {'label': '🚌 සාමාන්‍ය / Normal', 'color': Colors.blue},
    'semi_luxury': {
      'label': '🚍 අර්ධ සුපිරි / Semi Luxury',
      'color': Colors.orange
    },
    'luxury': {'label': '🚎 සුපිරි / Luxury', 'color': Colors.purple},
    'expressway': {'label': '🚐 අධිවේගී / Expressway', 'color': Colors.green},
  };

  void _calculate() {
    setState(() {
      _calculatedFare =
          FareCalculatorService.calculateFare(_distance, _selectedType);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 16,
                left: 24,
                right: 24,
                bottom: 24,
              ),
              decoration: const BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ගාස්තු ගණකය 💰',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'NTC මිල ගණන් අනුව',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Bus Type Selection
                  const Text(
                    'බස් වර්ගය තෝරන්න',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _busTypes.entries.map((entry) {
                      bool isSelected = _selectedType == entry.key;
                      Color color = entry.value['color'] as Color;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _selectedType = entry.key);
                          _calculate();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? color.withOpacity(0.15)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected ? color : Colors.grey.shade200,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Text(
                            entry.value['label'] as String,
                            style: TextStyle(
                              color: isSelected ? color : Colors.grey.shade600,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 32),

                  // Distance Slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'දුර (km)',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryRed.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${_distance.toStringAsFixed(1)} km',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: AppTheme.primaryRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppTheme.primaryRed,
                      inactiveTrackColor: AppTheme.primaryRed.withOpacity(0.2),
                      thumbColor: AppTheme.primaryRed,
                      overlayColor: AppTheme.primaryRed.withOpacity(0.1),
                      trackHeight: 6,
                    ),
                    child: Slider(
                      value: _distance,
                      min: 1,
                      max: 300,
                      divisions: 299,
                      onChanged: (value) {
                        setState(() => _distance = value);
                        _calculate();
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('1 km',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade500)),
                      Text('300 km',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade500)),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Calculate Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _calculate,
                      child: const Text(
                        'ගාස්තුව ගණනය කරන්න',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Result
                  if (_calculatedFare != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.green.shade50,
                            Colors.green.shade100,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border:
                            Border.all(color: Colors.green.shade200, width: 1),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.receipt_long_rounded,
                              color: Colors.green.shade600, size: 40),
                          const SizedBox(height: 12),
                          Text(
                            'ඇස්තමේන්තු ගාස්තුව',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.green.shade700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Rs. ${_calculatedFare!.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.green.shade200.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${_distance.toStringAsFixed(1)} km | ${_busTypes[_selectedType]!['label']}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.green.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                        .animate()
                        .fadeIn(duration: 400.ms)
                        .scale(begin: const Offset(0.95, 0.95)),

                  const SizedBox(height: 24),

                  // Fare Table
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '📋 NTC ගාස්තු වගුව',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        const SizedBox(height: 12),
                        _FareTableRow('සාමාන්‍ය', 'Rs.40 + Rs.2.50/km'),
                        _FareTableRow('අර්ධ සුපිරි', 'Rs.60 + Rs.3.80/km'),
                        _FareTableRow('සුපිරි', 'Rs.80 + Rs.5.50/km'),
                        _FareTableRow('අධිවේගී', 'Rs.100 + Rs.7.00/km'),
                      ],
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

class _FareTableRow extends StatelessWidget {
  final String type;
  final String rate;

  const _FareTableRow(this.type, this.rate);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(type, style: const TextStyle(fontSize: 14)),
          Text(rate,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
