import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

typedef _JsonMap = Map<String, dynamic>;

class StaffPointsService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const int pointsPerDay = 10;

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// Format: yyyy-MM-dd
  static String dateKey(DateTime d) =>
      '${d.year}-${_two(d.month)}-${_two(d.day)}';

  static String _dateLabel(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}, ${_two(d.hour)}:${_two(d.minute)}';

  /// Staff points document: staff_points/{uid}
  static DocumentReference<_JsonMap> docFor(String uid) =>
      _db.collection('staff_points').doc(uid);

  /// Calculate confirmed/redeemable points (excludes today & future dates)
  static int calculateRedeemablePoints(
    int totalPoints,
    List<dynamic>? awardedDates,
  ) {
    final today = dateKey(DateTime.now());
    final pendingCount = (awardedDates ?? [])
        .map((e) => e.toString())
        .where((k) => k.compareTo(today) >= 0)
        .length;
    final pendingPoints = pendingCount * pointsPerDay;
    final redeemable = totalPoints - pendingPoints;
    return redeemable < 0 ? 0 : redeemable;
  }

  /// Award +10 points for each newly updated date
  static Future<int> awardForAvailabilityDates(List<String> dateKeys) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Not logged in');

    final uniqueKeys = dateKeys.toSet().toList()..sort();
    if (uniqueKeys.isEmpty) return 0;

    final ref = docFor(user.uid);
    final now = DateTime.now();

    return _db.runTransaction<int>((tx) async {
      final snap = await tx.get(ref);
      final d = snap.data() ?? {};

      final total = (d['totalPoints'] as num?)?.toInt() ?? 0;
      final existingAwarded = ((d['awardedDates'] as List?) ?? [])
          .map((e) => e.toString())
          .toSet();

      final newlyAwarded =
          uniqueKeys.where((k) => !existingAwarded.contains(k)).toList();
      final earned = newlyAwarded.length * pointsPerDay;

      if (earned <= 0) return 0;

      final updatedAwarded = {...existingAwarded, ...newlyAwarded}.toList()
        ..sort();

      tx.set(
        ref,
        {
          'totalPoints': total + earned,
          'awardedDates': updatedAwarded,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      final title = newlyAwarded.length == 1
          ? 'Availability Update (${newlyAwarded.first})'
          : 'Availability Update (${newlyAwarded.length} days)';

      tx.set(ref.collection('history').doc(), {
        'title': title,
        'points': earned,
        'dateLabel': _dateLabel(now),
        'createdAt': FieldValue.serverTimestamp(),
      });

      return earned;
    });
  }

  /// Deduct -10 points for each cancelled date that previously earned points
  static Future<int> revokeForCancelledDates(List<String> dateKeys) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Not logged in');

    final uniqueKeys = dateKeys.toSet().toList()..sort();
    if (uniqueKeys.isEmpty) return 0;

    final ref = docFor(user.uid);
    final now = DateTime.now();

    return _db.runTransaction<int>((tx) async {
      final snap = await tx.get(ref);
      final d = snap.data() ?? {};

      final total = (d['totalPoints'] as num?)?.toInt() ?? 0;
      final existingAwarded = ((d['awardedDates'] as List?) ?? [])
          .map((e) => e.toString())
          .toSet();

      final revokedDates =
          uniqueKeys.where((k) => existingAwarded.contains(k)).toList();
      if (revokedDates.isEmpty) return 0;

      final rawDeduct = revokedDates.length * pointsPerDay;
      final actualDeduct = rawDeduct > total ? total : rawDeduct;
      final remainingAwarded =
          existingAwarded.where((k) => !revokedDates.contains(k)).toList()
            ..sort();

      tx.set(
        ref,
        {
          'totalPoints': total - actualDeduct,
          'awardedDates': remainingAwarded,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      if (actualDeduct > 0) {
        final title = revokedDates.length == 1
            ? 'Cancelled Availability (${revokedDates.first})'
            : 'Cancelled Availability (${revokedDates.length} days)';

        tx.set(ref.collection('history').doc(), {
          'title': title,
          'points': -actualDeduct,
          'dateLabel': _dateLabel(now),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      return actualDeduct;
    });
  }

  /// Redeem using only confirmed/redeemable points (past dates).
  static Future<bool> redeem({
    required String title,
    required int cost,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    final ref = docFor(user.uid);
    final now = DateTime.now();

    return _db.runTransaction<bool>((tx) async {
      final snap = await tx.get(ref);
      final d = snap.data() ?? {};
      final total = (d['totalPoints'] as num?)?.toInt() ?? 0;
      final redeemable = calculateRedeemablePoints(
        total,
        d['awardedDates'] as List?,
      );

      if (redeemable < cost) return false;

      tx.set(
        ref,
        {
          'totalPoints': total - cost,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      tx.set(ref.collection('history').doc(), {
        'title': 'Redeemed: $title',
        'points': -cost,
        'dateLabel': _dateLabel(now),
        'createdAt': FieldValue.serverTimestamp(),
      });

      return true;
    });
  }
}