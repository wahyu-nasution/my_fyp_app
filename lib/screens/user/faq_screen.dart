import 'package:flutter/material.dart';

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  // Warna background sama dengan HelpSupportScreen (Navy Blue gelap)
  static const Color bgColor = Color(0xFF000B2E);
  // Warna gradient untuk list item (Mirip dengan gambar referensi)
  static const Color cardColor = Color(0xFF102041);
  static const Color numberBoxColor = Color(0xFF9C27B0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start, // Agar sejajar atas
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Padding(
                      padding: EdgeInsets.only(top: 4), // Penyesuaian agar ikon pas
                      child: Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      "Frequently Asked\nQuestions",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        height: 1.2, // Mengatur jarak antar baris judul
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // Expanded agar List FAQ mengambil sisa layar yang tersedia
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _faqItem(
                      "1",
                      "How do i book a parking space?",
                      "Go to Find Parking, select an available parking space, review the details, and submit your booking.",
                    ),
                    const SizedBox(height: 16),
                    _faqItem(
                      "2",
                      "Can I cancel my booking?",
                      "Open My Bookings, select your reservation, and choose the cancellation option if available.",
                    ),
                    const SizedBox(height: 16),
                    _faqItem(
                      "3",
                      "What should I do if parking availability is incorrect?",
                      "Refresh the parking information. If the issue continues, report the issue in Help & Support.",
                    ),
                    const SizedBox(height: 16),
                    _faqItem(
                      "4",
                      "How do I update my vehicle details?",
                      "Open Profile and select Vehicle Details to manage your information.",
                    ),
                    const SizedBox(height: 16),
                    _faqItem(
                      "5",
                      "Can I use one account for both User abd Staff features?",
                      "No, because User and Staff have different separate roles and features.",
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

  // Widget custom untuk setiap kotak pertanyaan FAQ
  Widget _faqItem(String number, String question, String answer) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor, // Warna dasar kotak
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white24, // Garis tepi tipis
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2), // Efek bayangan
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kotak nomor ungu
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: numberBoxColor.withOpacity(0.2), // Background ungu transparan
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              number,
              style: const TextStyle(
                color: Color(0xFFE040FB), // Ungu terang (mirip Magenta)
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Teks Pertanyaan & Jawaban
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  answer,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 13,
                    height: 1.4, // Jarak antar baris teks jawaban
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