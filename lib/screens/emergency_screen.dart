import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../models/emergency_contact.dart';
import '../services/firebase_service.dart';
import '../providers/language_provider.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  final _firebaseService = FirebaseService();
  List<EmergencyContact> _contacts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    final contactMaps = await _firebaseService.getEmergencyContacts();
    _contacts = contactMaps
        .asMap()
        .entries
        .map((entry) => EmergencyContact.fromFirestore(
              entry.value,
              'emergency_${entry.key}',
            ))
        .toList();
    setState(() => _isLoading = false);
  }

  Future<void> _makeCall(String number, LanguageProvider lang) async {
    final Uri phoneUri = Uri(scheme: 'tel', path: number);
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(lang.getText('ඇමතුම ලබා ගත නොහැක', 'Cannot make call')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  IconData _getIcon(String iconType) {
    switch (iconType) {
      case 'police':
        return Icons.local_police_rounded;
      case 'medical':
        return Icons.local_hospital_rounded;
      case 'bus':
        return Icons.directions_bus_rounded;
      case 'fire':
        return Icons.local_fire_department_rounded;
      case 'helpline':
        return Icons.support_agent_rounded;
      default:
        return Icons.phone_rounded;
    }
  }

  Color _getColor(String category) {
    switch (category) {
      case 'police':
        return Colors.blue.shade700;
      case 'medical':
        return Colors.red.shade600;
      case 'transport':
        return Colors.green.shade600;
      case 'fire':
        return Colors.orange.shade700;
      case 'helpline':
        return Colors.purple.shade600;
      default:
        return Colors.grey.shade600;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Emergency Header
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 16,
                left: 24,
                right: 24,
                bottom: 32,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.red.shade900,
                    Colors.red.shade600,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new,
                              color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.emergency_rounded,
                      color: Colors.white,
                      size: 56,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    lang.getText('හදිසි ඇමතුම් 🚨', 'Emergency Calls 🚨'),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    lang.getText('බස් එකේදී කරදරයක් වුණොත් මෙතනින් call කරන්න',
                        'Call here if you face any trouble on the bus'),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.85),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms),
          ),

          // Quick Emergency + Contacts
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Big 119 button
                  GestureDetector(
                    onTap: () => _makeCall('119', lang),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.red.shade700,
                            Colors.red.shade500,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withOpacity(0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.phone_in_talk_rounded,
                              color: Colors.white, size: 40),
                          const SizedBox(height: 8),
                          const Text(
                            '119',
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            lang.getText(
                                'පොලිස් හදිසි ඇමතුම', 'Police Emergency'),
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 200.ms)
                      .scale(begin: const Offset(0.95, 0.95)),

                  const SizedBox(height: 24),

                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      lang.getText('වෙනත් අංක', 'Other Numbers'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (_isLoading)
                    const CircularProgressIndicator()
                  else
                    ...List.generate(_contacts.length, (index) {
                      final contact = _contacts[index];
                      final color = _getColor(contact.category);
                      final icon = _getIcon(contact.icon);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GestureDetector(
                          onTap: () => _makeCall(contact.number, lang),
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
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(icon, color: color, size: 28),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        lang.isSinhala &&
                                                contact.nameSinhala.isNotEmpty
                                            ? contact.nameSinhala
                                            : contact.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                      if (lang.isSinhala &&
                                          contact.nameSinhala.isNotEmpty)
                                        const SizedBox(height: 2),
                                      if (lang.isSinhala &&
                                          contact.nameSinhala.isNotEmpty)
                                        Text(
                                          contact.name,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: color.withOpacity(0.3)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.call, color: color, size: 18),
                                      const SizedBox(width: 6),
                                      Text(
                                        contact.number,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: color,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                          .animate(delay: (100 * index + 300).ms)
                          .fadeIn()
                          .slideX(begin: 0.05, end: 0);
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
