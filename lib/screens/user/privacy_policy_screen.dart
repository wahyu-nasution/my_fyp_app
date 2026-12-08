import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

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
                    "Privacy Policy",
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
              _policyCard(
                icon: Icons.person_outline,
                iconBg: const Color(0xFF8A4B00),
                iconColor: Colors.orange,
                title: "1. Information We Collect",
                content:
                    "We collect basic account information such as your name, email address, role (User or Staff), vehicle details, and parking activity records (bookings, shared spaces, and reward redemptions) to operate Smart ePark.",
              ),
              const SizedBox(height: 14),
              _policyCard(
                icon: Icons.settings_outlined,
                iconBg: const Color(0xFF004F87),
                iconColor: const Color(0xFF00B7FF),
                title: "2. How We Use Your Data",
                content:
                    "Your information is used solely to manage parking reservations, display real-time space availability, track staff contribution points, and process reward voucher redemptions.",
              ),
              const SizedBox(height: 14),
              _policyCard(
                icon: Icons.lock_outline,
                iconBg: const Color(0xFF0E5F15),
                iconColor: Colors.green,
                title: "3. Data Storage & Security",
                content:
                    "All data is securely stored using cloud database services. We do not sell, rent, or share your personal information with unauthorized third parties.",
              ),
              const SizedBox(height: 14),
              _policyCard(
                icon: Icons.support_agent_outlined,
                iconBg: const Color(0xFF5A1A6E),
                iconColor: Colors.purpleAccent,
                title: "4. Contact & Data Requests",
                content:
                    "If you have questions about your data or wish to update or remove your account information, please reach out through the Help & Support section in the app.",
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _policyCard({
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