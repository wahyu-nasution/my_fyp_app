import 'package:flutter/material.dart';
import 'faq_screen.dart'; 
import 'contact_support_screen.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  static const Color bgColor = Color(0xFF000B2E);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    "Help & Support",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 35), // Jeda diperbesar sedikit
              const Text(
                "Need help? We're here for you.",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Find answers to common questions or get in touch with our support team.",
                style: TextStyle(
                  color: Colors.white.withOpacity(.75),
                  fontSize: 14,
                  height: 1.4, // Jarak baris teks agar lebih rapi
                ),
              ),
              const SizedBox(height: 40), // Jeda diperbesar sebelum bagian menu
              const Text(
                "Quick Help",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24), // Jeda sebelum kartu pertama
              
              // ==== TOMBOL FAQs ====
              _helpCard(
                context,
                Icons.help_outline,
                const Color(0xFF9C27B0),
                "FAQs",
                "Find answers to common questions about Smart ePark.",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const FaqScreen(), 
                    ),
                  );
                },
              ),
              
              const SizedBox(height: 20), // Jeda antar kartu

              // ==== TOMBOL CONTACT SUPPORT ====
              _helpCard(
                context,
                Icons.headset_mic,
                const Color(0xFF00A8FF),
                "Contact Support",
                "Get in touch with our support team for further assistance.",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ContactSupportScreen(), 
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _helpCard(
    BuildContext context,
    IconData icon,
    Color iconColor,
    String title,
    String subtitle, {
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20), // Padding vertikal diperbesar agar tidak terlalu kurus
        decoration: BoxDecoration(
          color: const Color(0xFF102041),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white24,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2), // Tambahan shadow tipis agar lebih mewah
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 58, // Icon box sedikit diperbesar
              height: 58,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(.20),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: 32,
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18, // Font title sedikit dibesarkan
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(.7),
                      fontSize: 13.5,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: Colors.white54,
              size: 28, // Icon panah diperbesar
            ),
          ],
        ),
      ),
    );
  }
}