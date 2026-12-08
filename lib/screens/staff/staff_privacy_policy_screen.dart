import 'package:flutter/material.dart';

class StaffPrivacyPolicyScreen extends StatelessWidget {
  const StaffPrivacyPolicyScreen({super.key});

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
                  "Staff Portal • Last updated: November 2026",
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _policyCard(
                icon: Icons.badge_outlined,
                iconBg: const Color(0xFF8A4B00),
                iconColor: Colors.orange,
                title: "1. Staff Information We Collect",
                content:
                    "We collect your staff profile details (name, email, phone number), assigned parking space information, space-sharing logs, contribution point balances, and reward redemption history.",
              ),
              const SizedBox(height: 14),
              _policyCard(
                icon: Icons.settings_outlined,
                iconBg: const Color(0xFF004F87),
                iconColor: const Color(0xFF00B7FF),
                title: "2. How We Use Staff Data",
                content:
                    "Your data is used to list shared parking spaces in real time, verify eligible sharing dates, calculate contribution points, and process staff reward voucher redemptions.",
              ),
              const SizedBox(height: 14),
              _policyCard(
                icon: Icons.lock_outline,
                iconBg: const Color(0xFF0E5F15),
                iconColor: Colors.green,
                title: "3. Data Storage & Security",
                content:
                    "All staff records are securely stored using cloud database services. Your personal and activity data will never be sold or shared with unauthorized third parties.",
              ),
              const SizedBox(height: 14),
              _policyCard(
                icon: Icons.support_agent_outlined,
                iconBg: const Color(0xFF5A1A6E),
                iconColor: Colors.purpleAccent,
                title: "4. Support & Data Requests",
                content:
                    "If you need to update your staff details or have questions regarding your parking and reward records, please contact us through the Help & Support section.",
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