import 'package:flutter/material.dart';

class Reward {
  final String title;
  final int cost;
  final String imagePath;
  final IconData fallbackIcon;
  final Color fallbackColor;

  const Reward({
    required this.title,
    required this.cost,
    required this.imagePath,
    required this.fallbackIcon,
    required this.fallbackColor,
  });
}

class StaffRewardsScreen extends StatelessWidget {
  final int points;
  final VoidCallback onBack;
  final Future<void> Function(Reward reward) onRedeem;

  const StaffRewardsScreen({
    super.key,
    required this.points,
    required this.onBack,
    required this.onRedeem,
  });

  static const Color _bg = Color(0xFF0B1220);
  static const Color _cardColor = Color(0xFF13203A);
  static const Color _orange = Color(0xFFFF8A00);
  static const Color _green = Color(0xFF16A34A);
  static const Color _yellow = Color(0xFFF5C542);

  static const List<Reward> rewards = [
    Reward(
      title: 'RM10 Grab Voucher',
      cost: 350,
      imagePath: 'assets/images/grab.png',
      fallbackIcon: Icons.local_taxi,
      fallbackColor: Color(0xFF00B14F),
    ),
    Reward(
      title: 'RM10 Touch n Go eWallet',
      cost: 350,
      imagePath: 'assets/images/tng.png',
      fallbackIcon: Icons.account_balance_wallet,
      fallbackColor: Color(0xFF0057B8),
    ),
    Reward(
      title: 'RM10 Cafeteria Voucher',
      cost: 10,
      imagePath: 'assets/images/cafeteria.png',
      fallbackIcon: Icons.restaurant,
      fallbackColor: Colors.white,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back,
                      color: Colors.white, size: 30),
                ),
                const SizedBox(width: 4),
                const Text(
                  'Rewards',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _myPointsCard(),
            const SizedBox(height: 28),
            const Text(
              'Available',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            ...rewards.map((r) => _rewardCard(context, r)),
          ],
        ),
      ),
    );
  }

  Widget _myPointsCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 14, 16, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A3A22), Color(0xFF1E1A16)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Redeemable Points',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  '$points',
                  style: const TextStyle(
                    color: _orange,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Confirmed points from completed dates.',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
          Image.asset(
            'assets/images/trophy_star.png',
            width: 80,
            height: 80,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.stars, color: _yellow, size: 70),
          ),
        ],
      ),
    );
  }

  Widget _rewardCard(BuildContext context, Reward r) {
    final canRedeem = points >= r.cost;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF13203A), Color(0xFF0E1A2E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 80,
              height: 80,
              child: Image.asset(
                r.imagePath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: r.fallbackColor,
                  child: Icon(
                    r.fallbackIcon,
                    size: 44,
                    color: r.fallbackColor == Colors.white
                        ? Colors.black
                        : Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: SizedBox(
              height: 86,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.title,
                    maxLines: 2,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${r.cost} points',
                    style: const TextStyle(
                      color: _yellow,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: SizedBox(
                      height: 34,
                      child: ElevatedButton(
                        onPressed: canRedeem
                            ? () => _confirmRedeem(context, r)
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _green,
                          disabledBackgroundColor: Colors.grey.shade700,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: Text(
                          canRedeem ? 'Redeem' : 'Not enough',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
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

  void _confirmRedeem(BuildContext context, Reward r) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Colors.white24),
        ),
        title: const Text(
          'Redeem Reward?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Redeem ${r.cost} points for ${r.title}?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white60),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await onRedeem(r);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Redeem',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}