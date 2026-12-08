import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BookingsScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const BookingsScreen({super.key, this.onBack});

  static const Color _bgColor = Color(0xFF0B1426);
  static const Color _cardColor = Color(0xFF111C33);
  static const Color _borderColor = Color(0xFF2A3A5C);
  static const Color _magenta = Color(0xFFFF00E5);
  static const Color _green = Color(0xFF16A34A);

  static const String _parkingImage = 'assets/images/park.jpeg';

  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static int _toMinutes(String hhmm) {
    final p = hhmm.replaceAll('.', ':').split(':');
    if (p.length < 2) return 0;
    return (int.tryParse(p[0].trim()) ?? 0) * 60 +
        (int.tryParse(p[1].trim()) ?? 0);
  }

  static DateTime _baseDate(Map d) {
    final key = (d['dateKey'] ?? '').toString().split('-');
    if (key.length == 3) {
      return DateTime(
        int.tryParse(key[0]) ?? 2000,
        int.tryParse(key[1]) ?? 1,
        int.tryParse(key[2]) ?? 1,
      );
    }
    final ts = d['date'];
    if (ts is Timestamp) {
      final t = ts.toDate();
      return DateTime(t.year, t.month, t.day);
    }
    return DateTime(2000);
  }

  static DateTime _at(DateTime base, String? hhmm) =>
      base.add(Duration(minutes: _toMinutes(hhmm ?? '00:00')));

  static String _fmtDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  static String _fmt12(String? hhmm) {
    final m = _toMinutes(hhmm ?? '00:00');
    final h = m ~/ 60, min = m % 60;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${min.toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
  }

  static List<String> _splitLocation(String loc) {
    final i = loc.indexOf(',');
    if (i == -1) return [loc, ''];
    return [loc.substring(0, i).trim(), loc.substring(i + 1).trim()];
  }

  Future<void> _showSuccessBriefDialog(BuildContext context) async {
    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: _green.withOpacity(0.6), width: 1.5),
        ),
        content: const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_rounded, color: _green, size: 54),
              SizedBox(height: 12),
              Text(
                'Booking Cancelled!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Your parking reservation has been cancelled.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13.5),
              ),
            ],
          ),
        ),
      ),
    );

    await Future.delayed(const Duration(milliseconds: 1300));
    if (context.mounted && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _showErrorDialog(BuildContext context, String message) {
    if (!context.mounted) return Future.value();
    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.redAccent.withOpacity(0.6)),
        ),
        title: const Row(
          children: [
            Icon(Icons.error_outline, color: Colors.redAccent),
            SizedBox(width: 8),
            Text(
              'Error',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'OK',
              style: TextStyle(
                color: _magenta,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: user == null
            ? _centerText('Please log in first.')
            : StreamBuilder(
                stream: FirebaseFirestore.instance
                    .collection('bookings')
                    .where('userId', isEqualTo: user.uid)
                    .snapshots(),
                builder: (context, AsyncSnapshot snap) {
                  if (snap.hasError) {
                    return _centerText('Failed to load bookings: ${snap.error}');
                  }
                  if (!snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: _magenta),
                    );
                  }

                  final now = DateTime.now();
                  final List<_Item> upcoming = [];
                  final List<_Item> history = [];
                  final docs = snap.data.docs as List;

                  for (final doc in docs) {
                    final d = doc.data() as Map? ?? {};
                    final base = _baseDate(d);
                    final start = _at(base, d['timeIn']?.toString());
                    final end = _at(base, d['timeOut']?.toString());
                    final st = (d['status'] ?? '').toString().toLowerCase();
                    final cancelled = st == 'cancelled' || st == 'canceled';

                    String label;
                    if (cancelled) {
                      label = 'Cancelled';
                    } else if (st == 'completed' || end.isBefore(now)) {
                      label = 'Completed';
                    } else if (!start.isAfter(now)) {
                      label = 'Ongoing';
                    } else {
                      label = 'Upcoming';
                    }

                    final item = _Item(doc.id, d, base, start, label);
                    (label == 'Upcoming' || label == 'Ongoing')
                        ? upcoming.add(item)
                        : history.add(item);
                  }

                  upcoming.sort((a, b) => a.start.compareTo(b.start));
                  history.sort((a, b) => b.start.compareTo(a.start));
                  final limitedHistory = history.take(12).toList();

                  return ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                    children: [
                      _header(context),
                      const SizedBox(height: 28),
                      _sectionTitle('Upcoming Booking'),
                      if (upcoming.isEmpty)
                        _empty('No active bookings yet.')
                      else
                        ...upcoming.map(
                          (it) => _bookingCard(
                            it,
                            onTap: () => _confirmCancel(context, it),
                          ),
                        ),
                      const SizedBox(height: 22),
                      _sectionTitle('Booking History'),
                      if (limitedHistory.isEmpty)
                        _empty('No booking history yet.')
                      else
                        ...limitedHistory.map((it) => _bookingCard(it)),
                    ],
                  );
                },
              ),
      ),
    );
  }

  Widget _header(BuildContext context) => Row(
        children: [
          GestureDetector(
            onTap: onBack ?? () => Navigator.maybePop(context),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 18),
          const Text(
            'My Bookings',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      );

  Widget _centerText(String t) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            t,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ),
      );

  Widget _empty(String t) => Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _borderColor),
        ),
        child: Text(
          t,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white54, fontSize: 15),
        ),
      );

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  Color _labelColor(String l) {
    switch (l) {
      case 'Ongoing':
        return Colors.greenAccent;
      case 'Upcoming':
        return _magenta;
      case 'Cancelled':
        return Colors.redAccent;
      default:
        return Colors.white60;
    }
  }

  Widget _bookingCard(_Item it, {VoidCallback? onTap}) {
    final d = it.data;
    final loc = (d['parkingSpace'] ?? '').toString().isNotEmpty
        ? d['parkingSpace'].toString()
        : (d['spaceId'] ?? '-').toString().replaceAll('_', '-');
    final parts = _splitLocation(loc);
    final time =
        '${_fmt12(d['timeIn']?.toString())} - ${_fmt12(d['timeOut']?.toString())}';
    final plate = (d['plateNumber'] ?? '').toString();
    final c = _labelColor(it.label);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(90),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Image.asset(
                _parkingImage,
                width: 120,
                height: 110,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 120,
                  height: 110,
                  color: Colors.grey.shade400,
                  child: const Icon(
                    Icons.local_parking,
                    size: 48,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: c.withAlpha(38),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      it.label,
                      style: TextStyle(
                        color: c,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    parts[0],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  if (parts[1].isNotEmpty)
                    Text(
                      parts[1],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  const SizedBox(height: 8),
                  _infoRow(Icons.edit_calendar_outlined, _fmtDate(it.base)),
                  const SizedBox(height: 6),
                  _infoRow(Icons.access_time, time),
                  if (plate.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _infoRow(Icons.directions_car_outlined, plate),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) => Row(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      );

  void _confirmCancel(BuildContext context, _Item it) {
    final loc = (it.data['parkingSpace'] ?? it.data['spaceId'] ?? '').toString();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Colors.white24),
        ),
        title: const Text(
          'Cancel Booking?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Cancel booking at $loc?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('No', style: TextStyle(color: Colors.white)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                await FirebaseFirestore.instance
                    .collection('bookings')
                    .doc(it.id)
                    .update({
                  'status': 'cancelled',
                  'cancelledAt': FieldValue.serverTimestamp(),
                });
                if (context.mounted) {
                  await _showSuccessBriefDialog(context);
                }
              } catch (e) {
                if (context.mounted) {
                  await _showErrorDialog(context, 'Failed to cancel: $e');
                }
              }
            },
            child: const Text(
              'Yes',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Item {
  final String id;
  final Map data;
  final DateTime base;
  final DateTime start;
  final String label;
  _Item(this.id, this.data, this.base, this.start, this.label);
}