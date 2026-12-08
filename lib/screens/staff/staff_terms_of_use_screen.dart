import 'package:flutter/material.dart';

class StaffTermsOfUseScreen extends StatelessWidget {
  const StaffTermsOfUseScreen({super.key});

  static const Color bgColor = Color(0xFF000E36);
  static const Color cardColor = Color(0xFF071B47);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 10,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const Text(
                    "Terms of Use",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.only(left: 12),
                child: Text(
                  "Staff Portal • Last updated: November 2026",
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _termsCard(
                icon: Icons.check_circle_outline,
                iconBg: const Color(0xFF0E5F15),
                iconColor: Colors.green,
                title: "1. Staff Portal Agreement",
                content:
                    "By using the Smart ePark Staff Portal, you agree to comply with these Terms of Use and all workplace parking management policies.",
              ),
              const SizedBox(height: 14),
              _termsCard(
                icon: Icons.share_location_outlined,
                iconBg: const Color(0xFF004F87),
                iconColor: const Color(0xFF00B7FF),
                title: "2. Accurate Space Sharing",
                content:
                    "Staff must only share their assigned parking space on dates when it is genuinely unused. Sharing a space that you still intend to occupy is strictly prohibited.",
              ),
              const SizedBox(height: 14),
              _termsCard(
                icon: Icons.card_giftcard_outlined,
                iconBg: const Color(0xFF8A4B00),
                iconColor: Colors.orange,
                title: "3. Contribution Points & Rewards",
                content:
                    "Points are awarded for valid, verified parking space sharing. Points have no cash value, are non-transferable, and can only be redeemed for available vouchers within the app.",
              ),
              const SizedBox(height: 14),
              _termsCard(
                icon: Icons.gavel_outlined,
                iconBg: const Color(0xFF7A1C1C),
                iconColor: Colors.redAccent,
                title: "4. Fair Use & Misuse",
                content:
                    "Submitting false availability dates or attempting to exploit the points and rewards system may result in point revocation or suspension of staff reward privileges.",
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _termsCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String content,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white12,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: iconColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  content,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}