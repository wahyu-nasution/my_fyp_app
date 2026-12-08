import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'find_parking_screen.dart';
import 'parking_form_screen.dart';

class ParkingDetailsScreen extends StatelessWidget {
  final ParkingZone zone;

  const ParkingDetailsScreen({super.key, required this.zone});

  static const Color _bg = Color(0xFF0B1120);
  static const Color _cardBg = Color(0xFF13203A);
  static const Color _green = Color(0xFF16A34A);
  static const Color _textDark = Color(0xFF111827);
  static const String _imagePath = 'assets/images/parking detailss.jpeg';
  static const int _step = 30;

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String _dateKey(DateTime d) =>
      '${d.year}-${_two(d.month)}-${_two(d.day)}';

  static int _toMinutes(String hhmm) {
    final p = hhmm.replaceAll('.', ':').split(':');
    if (p.length < 2) return 0;
    return (int.tryParse(p[0].trim()) ?? 0) * 60 +
        (int.tryParse(p[1].trim()) ?? 0);
  }

  List<int>? get _hours {
    final m = RegExp(r'(\d{1,2})[:.](\d{2})')
        .allMatches(zone.operatingHours)
        .toList();
    if (m.length < 2) return null;
    final s = int.parse(m[0].group(1)!) * 60 + int.parse(m[0].group(2)!);
    final e = int.parse(m[1].group(1)!) * 60 + int.parse(m[1].group(2)!);
    return e > s ? [s, e] : null;
  }

  Stream _bookedRangesStream() {
    return FirebaseFirestore.instance
        .collection('bookings')
        .where('spaceId', isEqualTo: zone.spaceId)
        .where('dateKey', isEqualTo: _dateKey(DateTime.now()))
        .snapshots()
        .map((snap) {
      final list = [];
      for (final doc in snap.docs) {
        final d = doc.data();
        final st = (d['status'] ?? '').toString().toLowerCase();
        if (st == 'cancelled' || st == 'canceled') continue;
        final a = d['timeIn']?.toString(), b = d['timeOut']?.toString();
        if (a == null || b == null) continue;
        list.add([_toMinutes(a), _toMinutes(b)]);
      }
      return list;
    });
  }

  Stream _activeBookingStream() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(null);
    return FirebaseFirestore.instance
        .collection('bookings')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .map((snap) {
      final now = DateTime.now();
      for (final doc in snap.docs) {
        final d = doc.data();
        final st = (d['status'] ?? '').toString().toLowerCase();
        if (st != 'booked' && st != 'active') continue;
        final p = (d['dateKey'] ?? '').toString().split('-');
        if (p.length != 3) return d;
        final mins = _toMinutes((d['timeOut'] ?? '').toString());
        final end = DateTime(
          int.tryParse(p[0]) ?? 0,
          int.tryParse(p[1]) ?? 0,
          int.tryParse(p[2]) ?? 0,
          mins ~/ 60,
          mins % 60,
        );
        if (end.isAfter(now)) return d;
      }
      return null;
    });
  }

  bool _hasFreeSlot(List booked) {
    final h = _hours;
    if (h == null) return false;
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    for (int m = h[0]; m + _step <= h[1]; m += _step) {
      if (m <= nowMin) continue;
      final free = booked.every((b) {
        final pair = b as List;
        return !(m < (pair[1] as int) && m + _step > (pair[0] as int));
      });
      if (free) return true;
    }
    return false;
  }

  List<String?> _status(List booked, Map? active) {
    if (zone.status == 'closed') {
      return [
        'Closed',
        'This parking slot is outside its operating hours (${zone.operatingHours}).',
      ];
    }
    if (zone.status == 'unavailable') {
      return [
        'Unavailable',
        'This parking slot has not been opened by staff for today.',
      ];
    }
    if (active != null) {
      return [
        'You Already Have a Booking',
        'You still have an active booking at ${active['parkingSpace'] ?? '-'} '
            '(${active['timeIn'] ?? '-'} - ${active['timeOut'] ?? '-'}).',
      ];
    }
    if (zone.isFull || !_hasFreeSlot(booked)) {
      return ['Parking Full', 'Sorry, this parking slot is currently full.'];
    }
    return ['Park Here', null];
  }

  Future<void> _showBlockedDialog(
    BuildContext context,
    String title,
    String message,
  ) {
    if (!context.mounted) return Future.value();
    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.redAccent.withOpacity(0.6)),
        ),
        title: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'OK',
              style: TextStyle(
                color: _green,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _goToForm(BuildContext context, String title, String? blockedMsg) {
    if (blockedMsg != null) {
      _showBlockedDialog(context, title, blockedMsg);
      return;
    }
    debugPrint('DETAILS -> FORM: spaceId="${zone.spaceId}" '
        'hours="${zone.operatingHours}"');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ParkingFormScreen(
          spaceId: zone.spaceId,
          parkingSpace: '${zone.block} - ${zone.name}',
          date: DateTime.now(),
          operatingHours: zone.operatingHours,
        ),
      ),
    );
  }

  Widget _image() => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 300,
          width: double.infinity,
          child: Image.asset(
            _imagePath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: const Color(0xFF424242),
              alignment: Alignment.center,
              child: const Text(
                'P',
                style: TextStyle(
                  fontSize: 100,
                  fontWeight: FontWeight.w900,
                  color: Colors.grey,
                ),
              ),
            ),
          ),
        ),
      );

  Widget _button(BuildContext context) {
    return StreamBuilder(
      stream: _activeBookingStream(),
      builder: (context, AsyncSnapshot activeSnap) {
        return StreamBuilder(
          stream: _bookedRangesStream(),
          builder: (context, AsyncSnapshot bookedSnap) {
            final loading =
                activeSnap.connectionState == ConnectionState.waiting ||
                    bookedSnap.connectionState == ConnectionState.waiting;

            final bookedList = (bookedSnap.data as List?) ?? [];
            final activeMap = activeSnap.data as Map?;

            final s = _status(bookedList, activeMap);
            final blocked = s[1] != null;

            return SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed:
                    loading ? null : () => _goToForm(context, s[0]!, s[1]),
                style: ElevatedButton.styleFrom(
                  backgroundColor: blocked ? Colors.grey : _green,
                  disabledBackgroundColor: Colors.grey,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Text(
                        s[0]!,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _card(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${zone.name}\n${zone.block}',
              style: const TextStyle(
                fontSize: 30,
                height: 1.3,
                fontWeight: FontWeight.w800,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 16),
            const Divider(color: Colors.black, thickness: 1),
            const SizedBox(height: 8),
            _infoRow('Available Spaces', '${zone.availableSpaces}'),
            _infoRow('Operating Hours', zone.operatingHours),
            _infoRow('Parking Type', zone.parkingType),
            _infoRow('Rate', zone.rate),
            if (zone.note.isNotEmpty) _infoRow('Note', zone.note),
            const SizedBox(height: 28),
            _button(context),
          ],
        ),
      );

  Widget _infoRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  color: _textDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 16,
                  color: _textDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 30,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Parking Details',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _image(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 260, 12, 0),
                    child: _card(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}