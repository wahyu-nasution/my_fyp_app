import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/staff_points_service.dart';

class StaffHomeScreen extends StatefulWidget {
  final String staffName;
  final void Function(int)? onNavigate;

  const StaffHomeScreen({super.key, required this.staffName, this.onNavigate});

  @override
  State<StaffHomeScreen> createState() => _StaffHomeScreenState();
}

class _StaffHomeScreenState extends State<StaffHomeScreen> {
  static const Color _bg = Color(0xFF0B1426);
  static const Color _blue = Color(0xFF1565D8);
  static const Color _orange = Color(0xFFFF8A00);
  static const Color _magenta = Color(0xFFFF00F5);

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  String? _spaceId;
  String _block = '';
  int _level = 0;
  int _number = 0;

  String _todayStatus = 'unavailable';
  String _startTime = '-';
  String _endTime = '-';
  bool _isLoadingSpace = true;

  StreamSubscription? _availSub;

  @override
  void initState() {
    super.initState();
    _loadMySpace();
  }

  @override
  void dispose() {
    _availSub?.cancel();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');
  String _dateKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning,';
    if (h < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }

  String _formatTimeStr(String? timeStr) {
    if (timeStr == null || !timeStr.contains(':')) return 'Not Set';
    final parts = timeStr.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    final t = TimeOfDay(hour: h, minute: m);
    final hour12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final ampm = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour12:${_two(t.minute)} $ampm';
  }

  Future<void> _loadMySpace() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        if (mounted) setState(() => _isLoadingSpace = false);
        return;
      }

      final userDoc = await _db.collection('users').doc(user.uid).get();
      final spaceId = userDoc.data()?['spaceId'] as String?;

      if (spaceId != null && spaceId.isNotEmpty) {
        final spaceDoc =
            await _db.collection('parking_spaces').doc(spaceId).get();
        if (spaceDoc.exists) {
          final s = spaceDoc.data()!;
          _block = (s['block'] ?? '').toString();
          _level = (s['level'] as num?)?.toInt() ?? 0;
          _number = (s['number'] as num?)?.toInt() ?? 0;
        }

        _spaceId = spaceId;
        _listenTodayAvailability(spaceId);
      } else {
        if (mounted) setState(() => _isLoadingSpace = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingSpace = false);
    }
  }

  void _listenTodayAvailability(String spaceId) {
    final todayKey = _dateKey(DateTime.now());
    final docId = '${spaceId}_$todayKey';

    _availSub = _db
        .collection('parking_availability')
        .doc(docId)
        .snapshots()
        .listen((doc) {
      if (doc.exists) {
        final d = doc.data();
        if (d != null && mounted) {
          setState(() {
            _todayStatus = (d['status'] ?? 'unavailable').toString();
            _startTime = _formatTimeStr(d['startTime'] as String?);
            _endTime = _formatTimeStr(d['endTime'] as String?);
            _isLoadingSpace = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _todayStatus = 'unavailable';
            _isLoadingSpace = false;
          });
        }
      }
    });
  }

  Widget _staffNameHeader(String? uid) {
    const textStyle = TextStyle(
      color: Colors.white,
      fontSize: 28,
      fontWeight: FontWeight.bold,
    );

    if (uid == null) {
      return Text(widget.staffName, style: textStyle);
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: _db.collection('users').doc(uid).snapshots(),
      builder: (context, snap) {
        String displayName = widget.staffName;
        final docSnap = snap.data;
        if (docSnap != null && docSnap.exists) {
          final data = docSnap.data() as Map?;
          if (data != null) {
            final liveName =
                (data['fullName'] ?? data['name'] ?? '').toString().trim();
            if (liveName.isNotEmpty) {
              displayName = liveName;
            }
          }
        }
        return Text(displayName, style: textStyle);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Text(
              _greeting(),
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 2),
            _staffNameHeader(user?.uid),
            const SizedBox(height: 16),

            _parkingStatusCard(),
            const SizedBox(height: 20),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _pointsCard(user?.uid)),
                const SizedBox(width: 12),
                Expanded(child: _quickActions()),
              ],
            ),
            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Activity',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                GestureDetector(
                  onTap: () => widget.onNavigate?.call(2),
                  child: const Text(
                    'See All',
                    style: TextStyle(
                      color: _magenta,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _recentActivitiesList(user?.uid),
          ],
        ),
      ),
    );
  }

  Widget _parkingStatusCard() {
    final isAvailable = _todayStatus == 'available';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E2A44), Color(0xFF0F1A2E)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Today's Parking Status",
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 96,
                  height: 84,
                  child: Image.asset(
                    'assets/images/parking.jpeg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.local_parking,
                        color: Colors.white70,
                        size: 44,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isLoadingSpace
                          ? 'Loading...'
                          : (isAvailable
                              ? 'Available Today'
                              : 'Unavailable Today'),
                      style: TextStyle(
                        color: isAvailable ? Colors.white : Colors.white70,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isLoadingSpace
                          ? 'Please wait...'
                          : (isAvailable
                              ? 'Your parking space is open for sharing.'
                              : 'Your parking space is closed for sharing.'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: Colors.white54, thickness: 1),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Sharing Hours',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
              Text(
                _spaceId != null
                    ? 'Block $_block, Lvl $_level · No. $_number'
                    : 'No Space Assigned',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isAvailable ? '$_startTime - $_endTime' : 'Not Set',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: () => widget.onNavigate?.call(1),
              style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: const Text(
                'Update Availability',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pointsCard(String? uid) {
    if (uid == null) return _buildPointsDesign(0, 0);

    return StreamBuilder(
      stream: StaffPointsService.docFor(uid).snapshots(),
      builder: (context, snap) {
        int totalPoints = 0;
        int updatesToday = 0;

        final docSnap = snap.data;
        if (docSnap != null && docSnap.exists) {
          final d = docSnap.data() as Map?;
          if (d != null) {
            totalPoints = (d['totalPoints'] as num?)?.toInt() ?? 0;
            final todayKey = StaffPointsService.dateKey(DateTime.now());
            updatesToday = d['lastDateKey'] == todayKey
                ? ((d['updatesToday'] as num?)?.toInt() ?? 0)
                : 0;
          }
        }

        return _buildPointsDesign(totalPoints, updatesToday);
      },
    );
  }

  Widget _buildPointsDesign(int totalPoints, int updatesToday) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _orange.withOpacity(0.6)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4A3418), Color(0xFF2A2116)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Contribution Points',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ),
              Icon(Icons.emoji_events_outlined, color: _orange, size: 20),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '$totalPoints',
            style: const TextStyle(
              color: _orange,
              fontSize: 34,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'Updates today: $updatesToday',
            style: const TextStyle(color: _orange, fontSize: 13),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton(
              onPressed: () => widget.onNavigate?.call(2),
              style: ElevatedButton.styleFrom(
                backgroundColor: _orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text(
                'View Details',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickActions() {
    return Column(
      children: [
        const Text(
          'QUICK ACTIONS',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            letterSpacing: 0.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _actionItem(
              Icons.card_giftcard,
              'Rewards',
              const Color(0xFF1C2E4E),
              const Color(0xFF4A90E2),
              () => widget.onNavigate?.call(2),
            ),
            _actionItem(
              Icons.event_available,
              'Update\nAvailability',
              const Color(0xFF16302A),
              const Color(0xFF22C55E),
              () => widget.onNavigate?.call(1),
            ),
          ],
        ),
      ],
    );
  }

  Widget _actionItem(
    IconData icon,
    String label,
    Color bg,
    Color iconColor,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 72,
        child: Column(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: bg,
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recentActivitiesList(String? uid) {
    if (uid == null) return const SizedBox();

    return StreamBuilder(
      stream: StaffPointsService.docFor(uid)
          .collection('history')
          .orderBy('createdAt', descending: true)
          .limit(5)
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(color: _magenta),
            ),
          );
        }

        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: Text(
                'No activity yet.',
                style: TextStyle(color: Colors.white54, fontSize: 14),
              ),
            ),
          );
        }

        return Column(
          children: docs.map((doc) {
            final h = doc.data() as Map? ?? {};
            final titleDesc = (h['title'] ?? '-').toString();
            final dateLabel = (h['dateLabel'] ?? '-').toString();
            final points = (h['points'] as num?)?.toInt() ?? 0;

            final pointsStr = points >= 0
                ? '+$points points earned'
                : '$points points';

            return _activityCard(pointsStr, titleDesc, dateLabel);
          }).toList(),
        );
      },
    );
  }

  Widget _activityCard(String title, String subtitle, String time) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF16213A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 22,
            backgroundColor: Color(0xFF4A3418),
            child: Icon(Icons.star_border, color: _orange),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      time,
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}