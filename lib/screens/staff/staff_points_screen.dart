import 'dart:math';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'staff_rewards_screen.dart';
import '../../services/staff_points_service.dart';

typedef _PointMap = Map<String, dynamic>;

class PointHistory {
  final String title;
  final String date;
  final int points;

  const PointHistory({
    required this.title,
    required this.date,
    required this.points,
  });
}

class StaffPointsScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const StaffPointsScreen({super.key, this.onBack});

  @override
  State<StaffPointsScreen> createState() => _StaffPointsScreenState();
}

class _StaffPointsScreenState extends State<StaffPointsScreen> {
  static const Color _bg = Color(0xFF0B1220);
  static const Color _orange = Color(0xFFFF8A00);
  static const Color _green = Color(0xFF16A34A);
  static const Color _cardColor = Color(0xFF13203A);

  static const int _maxPoints = 1000;
  bool _showRewards = false;

  String _generateVoucherCode(String title) {
    final lower = title.toLowerCase();
    String prefix = 'RWD';
    if (lower.contains('grab')) {
      prefix = 'GRB';
    } else if (lower.contains('touch') || lower.contains('tng')) {
      prefix = 'TNG';
    } else if (lower.contains('cafeteria')) {
      prefix = 'CAF';
    }
    final numPart = 1000 + Random().nextInt(9000);
    return 'EPARK-$prefix-$numPart';
  }

  Future<void> _redeem(Reward r) async {
    final ok = await StaffPointsService.redeem(title: r.title, cost: r.cost);
    if (!mounted) return;

    if (ok) {
      final voucherCode = _generateVoucherCode(r.title);
      await _showVoucherSuccessDialog(r, voucherCode);
    } else {
      await _showRedeemFailedDialog(r);
    }
  }

  Future<void> _showVoucherSuccessDialog(Reward r, String voucherCode) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: _green.withOpacity(0.6), width: 1.5),
        ),
        title: const Column(
          children: [
            Icon(Icons.check_circle_rounded, color: _green, size: 54),
            SizedBox(height: 10),
            Text(
              'Reward Redeemed!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              r.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '-${r.cost} points deducted',
              style: const TextStyle(
                color: _orange,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              decoration: BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white24),
              ),
              child: Column(
                children: [
                  const Text(
                    'E-VOUCHER CODE',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    voucherCode,
                    style: const TextStyle(
                      color: Color(0xFFF5C542),
                      fontSize: 19,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _green.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _green.withOpacity(0.4)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.screenshot_outlined, color: _green, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Please take a screenshot of this e-voucher and present the code at the counter / merchant to claim your reward.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: _green,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Done',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showRedeemFailedDialog(Reward r) {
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
              'Redemption Failed',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
          ],
        ),
        content: Text(
          'Not enough confirmed points to redeem ${r.title}.',
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'OK',
              style: TextStyle(color: _orange, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  String _tierName(int p) {
    if (p >= 1000) return 'Gold';
    if (p >= 500) return 'Silver';
    return 'Bronze';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(
          child: Text('Please log in', style: TextStyle(color: Colors.white)),
        ),
      );
    }

    final pointsRef = StaffPointsService.docFor(user.uid);

    return StreamBuilder<DocumentSnapshot<_PointMap>>(
      stream: pointsRef.snapshots(),
      builder: (context, pointSnap) {
        final d = pointSnap.data?.data() ?? {};
        final int totalPoints = (d['totalPoints'] as num?)?.toInt() ?? 0;
        final awardedDates = d['awardedDates'] as List?;
        final int rewardedDays = (awardedDates ?? []).length;
        final int redeemablePoints =
            StaffPointsService.calculateRedeemablePoints(
          totalPoints,
          awardedDates,
        );

        // ===== Rewards Page (uses confirmed/redeemable points only) =====
        if (_showRewards) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop) setState(() => _showRewards = false);
            },
            child: StaffRewardsScreen(
              points: redeemablePoints,
              onBack: () => setState(() => _showRewards = false),
              onRedeem: (r) => _redeem(r),
            ),
          );
        }

        // ===== My Points Page (keeps totalPoints as before) =====
        return Scaffold(
          backgroundColor: _bg,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed:
                          widget.onBack ?? () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back,
                          color: Colors.white, size: 30),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'My Points',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Center(child: _pointsRing(totalPoints)),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    '${_tierName(totalPoints)} Member',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _tierCard(
                        title: 'Bronze',
                        range: '0-499 pts',
                        bgColor: const Color(0xFF3A2A22),
                        textColor: const Color(0xFFD08A4E),
                        active: totalPoints < 500,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _tierCard(
                        title: 'Silver',
                        range: '500-999 pts',
                        bgColor: const Color(0xFF3A4152),
                        textColor: Colors.white,
                        active: totalPoints >= 500 && totalPoints < 1000,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _tierCard(
                        title: 'Gold',
                        range: '1000+ pts',
                        bgColor: const Color(0xFF4A3F22),
                        textColor: const Color(0xFFF5C542),
                        active: totalPoints >= 1000,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _pointsRuleCard(rewardedDays),
                const SizedBox(height: 16),
                SizedBox(
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() => _showRewards = true),
                    icon: const Icon(Icons.card_giftcard, color: Colors.white),
                    label: const Text(
                      'Redeem Rewards',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Points History',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                StreamBuilder<QuerySnapshot<_PointMap>>(
                  stream: pointsRef
                      .collection('history')
                      .orderBy('createdAt', descending: true)
                      .limit(12)
                      .snapshots(),
                  builder: (context, hSnap) {
                    if (hSnap.connectionState == ConnectionState.waiting &&
                        !hSnap.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(
                            child: CircularProgressIndicator(color: _orange)),
                      );
                    }
                    final docs = hSnap.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: _cardColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: const Text(
                          'No points yet. Update parking availability to earn points!',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      );
                    }
                    return Column(
                      children: docs.map((doc) {
                        final h = doc.data();
                        return _historyCard(PointHistory(
                          title: (h['title'] ?? '-').toString(),
                          date: (h['dateLabel'] ?? '-').toString(),
                          points: (h['points'] as num?)?.toInt() ?? 0,
                        ));
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _pointsRuleCard(int rewardedDays) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _orange.withAlpha(120)),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_month, color: _orange, size: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rewarded days: $rewardedDays',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  '+10 points per day updated • -10 points if cancelled',
                  style: TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pointsRing(int totalPoints) {
    return SizedBox(
      width: 230,
      height: 230,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 230,
            height: 230,
            child: CircularProgressIndicator(
              value: (totalPoints / _maxPoints).clamp(0.0, 1.0),
              strokeWidth: 22,
              backgroundColor: const Color(0xFF3A4152),
              valueColor: const AlwaysStoppedAnimation(_orange),
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events_outlined,
                  color: _orange, size: 52),
              const SizedBox(height: 6),
              Text(
                '$totalPoints',
                style: const TextStyle(
                  color: _orange,
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                'Total Points',
                style: TextStyle(color: Colors.white60, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tierCard({
    required String title,
    required String range,
    required Color bgColor,
    required Color textColor,
    required bool active,
  }) {
    return Container(
      height: 74,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active ? textColor : Colors.white12,
          width: active ? 1.8 : 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.workspace_premium_outlined, color: textColor, size: 26),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: textColor,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            range,
            style: TextStyle(color: textColor.withAlpha(217), fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _historyCard(PointHistory h) {
    final isMinus = h.points < 0;
    final isCancelled = h.title.toLowerCase().startsWith('cancelled');

    IconData iconData = Icons.star_border;
    Color iconColor = _orange;
    if (isCancelled) {
      iconData = Icons.cancel_outlined;
      iconColor = Colors.redAccent;
    } else if (isMinus) {
      iconData = Icons.card_giftcard;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: Color(0xFF5A3A1A),
              shape: BoxShape.circle,
            ),
            child: Icon(
              iconData,
              color: iconColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  h.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  h.date,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
          Text(
            isMinus ? '${h.points} points' : '+${h.points} points',
            style: TextStyle(
              color: isMinus ? Colors.redAccent : Colors.white,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}