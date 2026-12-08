import 'package:flutter/material.dart';

class TermsOfUseScreen extends StatelessWidget {
  const TermsOfUseScreen({super.key});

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
                  "Last updated: November 2026",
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
                title: "1. Acceptance of Terms",
                content:
                    "By accessing and using Smart ePark, you agree to comply with these Terms of Use and all applicable parking guidelines set by the organization.",
              ),
              const SizedBox(height: 14),
              _termsCard(
                icon: Icons.local_parking_outlined,
                iconBg: const Color(0xFF004F87),
                iconColor: const Color(0xFF00B7FF),
                title: "2. Parking & Space Sharing",
                content:
                    "Users must only park in their reserved spaces and cancel bookings promptly if plans change. Staff members sharing unused parking spaces must ensure the space is genuinely available on the selected dates.",
              ),
              const SizedBox(height: 14),
              _termsCard(
                icon: Icons.card_giftcard_outlined,
                iconBg: const Color(0xFF8A4B00),
                iconColor: Colors.orange,
                title: "3. Points & Rewards",
                content:
                    "Contribution points are awarded to staff for verified parking space sharing. Points have no cash value, are non-transferable, and can only be redeemed for available rewards within the app.",
              ),
              const SizedBox(height: 14),
              _termsCard(
                icon: Icons.gavel_outlined,
                iconBg: const Color(0xFF7A1C1C),
                iconColor: Colors.redAccent,
                title: "4. Fair Use & Account Conduct",
                content:
                    "Any misuse of the system—including false space sharing, unauthorized bookings, or exploiting the points system—may result in point revocation or suspension of account access.",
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