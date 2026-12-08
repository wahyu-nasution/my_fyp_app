import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactSupportScreen extends StatelessWidget {
  const ContactSupportScreen({super.key});

  static const Color bgColor = Color(0xFF000B2E);
  static const Color cardColor = Color(0xFF102041);

  // Fungsi untuk membuka Email
  Future<void> _launchEmail() async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'wahyuabdillahnasution@gmail.com',
      queryParameters: {
        'subject': 'Support Request - Smart ePark',
      },
    );
    if (!await launchUrl(emailLaunchUri)) {
      debugPrint('Could not launch email');
    }
  }

  // Fungsi untuk membuka WhatsApp
  Future<void> _launchWhatsApp() async {
    // Format nomor WA harus menyertakan kode negara tanpa '+'
    final Uri waLaunchUri = Uri.parse('https://wa.me/60166189560');
    if (!await launchUrl(waLaunchUri, mode: LaunchMode.externalApplication)) {
      debugPrint('Could not launch WhatsApp');
    }
  }

  // Fungsi untuk melakukan panggilan telepon
  Future<void> _launchPhone() async {
    final Uri phoneLaunchUri = Uri(
      scheme: 'tel',
      path: '+60166188594',
    );
    if (!await launchUrl(phoneLaunchUri)) {
      debugPrint('Could not launch phone');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HEADER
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
                    "Contact Support",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 25),

              // SUBTITLE
              const Text(
                "Get in touch with our support team.\nWe're ready to help you.",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 35),

              // CONTACT CARD
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min, // Agar tinggi kotak menyesuaikan isi
                  children: [
                    _contactItem(
                      icon: Icons.email,
                      iconColor: const Color(0xFF9C27B0), // Ungu
                      title: "Email",
                      value: "wahyuabdillahnasution@gmail.com",
                      onTap: _launchEmail,
                    ),
                    const Divider(color: Colors.white12, height: 1),
                    _contactItem(
                      icon: Icons.chat,
                      iconColor: const Color(0xFF25D366), // Hijau WhatsApp
                      title: "WhatsApp",
                      value: "+60 16-618 9560",
                      onTap: _launchWhatsApp,
                    ),
                    const Divider(color: Colors.white12, height: 1),
                    _contactItem(
                      icon: Icons.phone,
                      iconColor: const Color(0xFF00A8FF), // Biru Telepon
                      title: "Phone Call",
                      value: "+60 16-618 8594",
                      onTap: _launchPhone,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget custom untuk setiap baris kontak
  Widget _contactItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20), // Biar efek kliknya melengkung
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Row(
            children: [
              // Ikon dalam lingkaran transparan
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              // Teks Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              // Panah ke kanan sebagai penanda bisa diklik
              const Icon(
                Icons.chevron_right,
                color: Colors.white54,
              ),
            ],
          ),
        ),
      ),
    );
  }
}