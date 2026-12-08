import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NearbyZone {
  final String spaceId;
  final String name;
  final String block;
  final String startTime;
  final String endTime;
  final int freeSlots;
  final DateTime? updatedAt;

  const NearbyZone({
    required this.spaceId,
    required this.name,
    required this.block,
    required this.startTime,
    required this.endTime,
    required this.freeSlots,
    this.updatedAt,
  });
}

class UserHomeScreen extends StatefulWidget {
  final String userName;
  final String selectedCompany;
  final VoidCallback? onFindParking;
  final VoidCallback? onMyBookings;

  const UserHomeScreen({
    super.key,
    this.userName = 'User',
    required this.selectedCompany,
    this.onFindParking,
    this.onMyBookings,
  });

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  static const Color bg = Color(0xFF0A1023);
  static const Color cardBg = Color(0xFF0F1A33);
  static const Color magenta = Color(0xFFFF1FD1);
  static const Color purple = Color(0xFF4A0080);
  static const Color green = Color(0xFF22FF22);
  static const Color greenCard = Color(0xFF0B2A26);
  static const int _step = 30;

  final _db = FirebaseFirestore.instance;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');
  String _keyOf(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';
  String get _todayKey => _keyOf(DateTime.now());
  int get _nowMin => DateTime.now().hour * 60 + DateTime.now().minute;

  int _toMinutes(String? hhmm) {
    if (hhmm == null || hhmm.trim().isEmpty) return 0;
    final p = hhmm.replaceAll('.', ':').split(':');
    if (p.length < 2) return 0;
    return (int.tryParse(p[0].trim()) ?? 0) * 60 +
        (int.tryParse(p[1].trim()) ?? 0);
  }

  String _pick(Map? d, List<String> keys, [String fb = '']) {
    if (d != null) {
      for (final k in keys) {
        final v = d[k];
        if (v != null && v.toString().trim().isNotEmpty) {
          return v.toString().trim();
        }
      }
    }
    return fb;
  }

  DateTime? _ts(dynamic v) => v is Timestamp ? v.toDate() : null;

  bool _isCancelled(String st) =>
      ['cancelled', 'canceled', 'completed', 'finished', 'done', 'checked_out']
          .contains(st.toLowerCase());

  String _displayDate(String key) {
    final p = key.split('-');
    return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : key;
  }

  Map _bookedMap(List docs) {
    final map = {};
    for (var doc in docs) {
      final d = doc.data() as Map? ?? {};
      if (_isCancelled((d['status'] ?? '').toString())) continue;
      final sid = (d['spaceId'] ?? '').toString();
      final a = d['timeIn']?.toString(), b = d['timeOut']?.toString();
      if (sid.isEmpty || a == null || b == null) continue;
      (map.putIfAbsent(sid, () => []) as List)
          .add([_toMinutes(a), _toMinutes(b)]);
    }
    return map;
  }

  int _freeCount(int start, int end, List booked) {
    int count = 0;
    for (int m = start; m + _step <= end; m += _step) {
      if (m <= _nowMin) continue;
      final free = booked.every((b) {
        final pair = b as List;
        return !(m < (pair[1] as int) && m + _step > (pair[0] as int));
      });
      if (free) count++;
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _greeting(user),
              const SizedBox(height: 4),
              Text(
                'Browsing parking at ${widget.selectedCompany}',
                style: const TextStyle(fontSize: 15, color: Colors.white70),
              ),
              const SizedBox(height: 20),
              _currentBookingStream(user),
              const SizedBox(height: 18),
              _availabilitySection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _greeting(User? user) {
    Text t(String n) => Text(
          'Hello, $n!',
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        );
    if (user == null) return t(widget.userName);
    return StreamBuilder(
      stream: _db.collection('users').doc(user.uid).snapshots(),
      builder: (_, AsyncSnapshot snap) {
        if (!snap.hasData) return t(widget.userName);
        final data = snap.data.data() as Map?;
        final name = _pick(
          data,
          ['fullName', 'name', 'fullname', 'username', 'nama'],
          user.displayName ?? widget.userName,
        );
        return t(name.split(' ').first);
      },
    );
  }

  Widget _currentBookingStream(User? user) {
    if (user == null) return _bookingCard(null);
    return StreamBuilder(
      stream: _db
          .collection('bookings')
          .where('userId', isEqualTo: user.uid)
          .snapshots(),
      builder: (_, AsyncSnapshot snap) {
        if (!snap.hasData) return _bookingCard(null, loading: true);

        final today = _todayKey;
        final docs = snap.data.docs as List;

        final active = docs.map((e) => e.data() as Map).where((d) {
          if (_isCancelled((d['status'] ?? '').toString())) return false;
          final dk = (d['dateKey'] ?? '').toString();
          final out = d['timeOut']?.toString();
          if (dk.isEmpty || out == null) return false;
          final cmp = dk.compareTo(today);
          if (cmp > 0) return true;
          if (cmp == 0) return _toMinutes(out) > _nowMin;
          return false;
        }).toList()
          ..sort((a, b) {
            final c = (a['dateKey']?.toString() ?? '')
                .compareTo(b['dateKey']?.toString() ?? '');
            return c != 0
                ? c
                : _toMinutes(a['timeIn']?.toString())
                    .compareTo(_toMinutes(b['timeIn']?.toString()));
          });

        return _bookingCard(active.isEmpty ? null : active.first);
      },
    );
  }

  Widget _bookingCard(Map? b, {bool loading = false}) {
    final has = b != null;
    String statusText = '';
    Color statusColor = Colors.orangeAccent;

    if (b != null) {
      final isToday = b['dateKey'] == _todayKey;
      final started =
          isToday && _toMinutes(b['timeIn']?.toString()) <= _nowMin;
      statusText = started ? 'ONGOING' : 'UPCOMING';
      statusColor = started ? green : Colors.orangeAccent;
    }

    return GestureDetector(
      onTap: has ? widget.onMyBookings : widget.onFindParking,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border:
              Border.all(color: has ? magenta.withAlpha(150) : Colors.white24),
          gradient: const LinearGradient(
            colors: [Color(0xFF1A2E4D), Color(0xFF0F1A33)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: loading
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 30),
                      child: Center(
                        child: CircularProgressIndicator(color: magenta),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              'CURRENT BOOKING',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white60,
                                letterSpacing: 0.5,
                              ),
                            ),
                            if (b != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: statusColor.withAlpha(40),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  statusText,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: statusColor,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          b != null
                              ? _pick(b, ['parkingSpace', 'spaceId'], '-')
                              : 'No Active\nBooking',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        if (b != null) ...[
                          const SizedBox(height: 8),
                          _infoRow(Icons.calendar_today,
                              _displayDate(b['dateKey']?.toString() ?? '')),
                          _infoRow(Icons.access_time,
                              '${b['timeIn']} - ${b['timeOut']}'),
                          _infoRow(Icons.directions_car,
                              _pick(b, ['plateNumber'], '-')),
                        ],
                        const SizedBox(height: 14),
                        Text(
                          b != null
                              ? 'View my booking  ›'
                              : 'Find parking now  ›',
                          style: const TextStyle(
                            fontSize: 14,
                            color: magenta,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(width: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 104,
                height: 100,
                child: Image.asset(
                  'assets/images/parking.jpeg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.local_parking_rounded,
                      size: 64,
                      color: Colors.white24,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Icon(icon, size: 14, color: Colors.white60),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Colors.white70),
              ),
            ),
          ],
        ),
      );

  Widget _availabilitySection() {
    final today = _todayKey;
    return StreamBuilder(
      stream: _db
          .collection('parking_spaces')
          .where('company', isEqualTo: widget.selectedCompany)
          .snapshots(),
      builder: (_, AsyncSnapshot spaceSnap) {
        return StreamBuilder(
          stream: _db
              .collection('parking_availability')
              .where('company', isEqualTo: widget.selectedCompany)
              .snapshots(),
          builder: (_, AsyncSnapshot availSnap) {
            return StreamBuilder(
              stream: _db
                  .collection('bookings')
                  .where('dateKey', isEqualTo: today)
                  .snapshots(),
              builder: (_, AsyncSnapshot bookSnap) {
                final loading = !availSnap.hasData ||
                    !bookSnap.hasData ||
                    !spaceSnap.hasData;
                final zones = loading
                    ? <NearbyZone>[]
                    : _buildZones(
                        spaceSnap.data.docs as List,
                        availSnap.data.docs as List,
                        bookSnap.data.docs as List,
                        today,
                      );

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                            child: _availableCard(zones.length, loading)),
                        const SizedBox(width: 14),
                        Expanded(child: _quickActions()),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Current Parking Availability',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: widget.onFindParking,
                          child: const Text(
                            'See All',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: magenta,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (loading)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: CircularProgressIndicator(color: magenta),
                        ),
                      )
                    else if (zones.isEmpty)
                      _emptyCard()
                    else
                      ...zones.map(_parkingCard),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  List<NearbyZone> _buildZones(
    List spaces,
    List avails,
    List bookings,
    String today,
  ) {
    final spaceMap = {
      for (final s in spaces) s.id: s.data() as Map? ?? {},
    };
    final booked = _bookedMap(bookings);
    final res = <NearbyZone>[];

    for (final doc in avails) {
      final d = doc.data() as Map? ?? {};
      final dk = _pick(d, ['dateKey']);
      final isToday = dk.isNotEmpty ? dk == today : doc.id.endsWith('_$today');
      if (!isToday) continue;

      if ((d['status'] ?? 'available').toString().toLowerCase() !=
          'available') {
        continue;
      }
      final s = d['startTime']?.toString(), e = d['endTime']?.toString();
      if (s == null || e == null) continue;

      final spaceId = _pick(
        d,
        ['spaceId'],
        doc.id.endsWith('_$today')
            ? doc.id.substring(0, doc.id.length - today.length - 1)
            : doc.id,
      );

      final free = _freeCount(
        _toMinutes(s),
        _toMinutes(e),
        (booked[spaceId] as List?) ?? [],
      );
      if (free == 0) continue;

      final sp = spaceMap[spaceId];
      res.add(NearbyZone(
        spaceId: spaceId,
        name: _pick(
          d,
          ['parkingSpace', 'spaceName', 'name'],
          _pick(sp, ['name', 'parkingSpace', 'zoneName', 'title'], spaceId),
        ),
        block: _pick(
          d,
          ['block', 'blockName'],
          _pick(sp, ['block', 'blockName'], '-'),
        ),
        startTime: s,
        endTime: e,
        freeSlots: free,
        updatedAt: _ts(d['updatedAt']) ?? _ts(d['createdAt']),
      ));
    }

    res.sort((a, b) {
      final x = a.updatedAt, y = b.updatedAt;
      if (x == null && y == null) return a.name.compareTo(b.name);
      if (x == null) return 1;
      if (y == null) return -1;
      return y.compareTo(x);
    });
    return res;
  }

  Widget _availableCard(int total, bool loading) {
    return Container(
      height: 190,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: greenCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'AVAILABLE NOW',
            style: TextStyle(fontSize: 13, color: Colors.white60),
          ),
          loading
              ? const SizedBox(
                  height: 56,
                  child: Center(
                    child: CircularProgressIndicator(color: green),
                  ),
                )
              : Text(
                  '$total',
                  style: const TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.bold,
                    color: green,
                  ),
                ),
          const Text(
            'Spaces available today',
            style: TextStyle(fontSize: 12, color: Colors.white60),
          ),
        ],
      ),
    );
  }

  Widget _quickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'QUICK ACTIONS',
          style: TextStyle(fontSize: 13, color: Colors.white60),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            _quickActionItem(
              icon: Icons.bookmark_border_rounded,
              label: 'My Bookings',
              bgColor: const Color(0xFF0A2A80),
              iconColor: Colors.blueAccent,
              onTap: widget.onMyBookings ?? () {},
            ),
            _quickActionItem(
              icon: Icons.search_rounded,
              label: 'Find Parking',
              bgColor: const Color(0xFF0E3320),
              iconColor: Colors.greenAccent,
              onTap: widget.onFindParking ?? () {},
            ),
          ],
        ),
      ],
    );
  }

  Widget _quickActionItem({
    required IconData icon,
    required String label,
    required Color bgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 72,
        child: Column(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: bgColor,
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white24),
      ),
      child: const Column(
        children: [
          Icon(Icons.local_parking_rounded, size: 48, color: Colors.white24),
          SizedBox(height: 10),
          Text(
            'No parking available today',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Please check again later',
            style: TextStyle(fontSize: 13, color: Colors.white60),
          ),
        ],
      ),
    );
  }

  Widget _parkingCard(NearbyZone zone) {
    return GestureDetector(
      onTap: widget.onFindParking,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 32,
              backgroundColor: purple,
              child: Icon(Icons.location_on, color: magenta, size: 34),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    zone.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    zone.block,
                    style: const TextStyle(fontSize: 14, color: Colors.white60),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.access_time,
                          size: 14, color: Colors.white60),
                      const SizedBox(width: 6),
                      Text(
                        '${zone.startTime} - ${zone.endTime}',
                        style: const TextStyle(
                            fontSize: 13, color: Colors.white70),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 6),
                      decoration: BoxDecoration(
                        color: purple,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Available',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: magenta,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}