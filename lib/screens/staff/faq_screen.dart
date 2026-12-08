import 'package:flutter/material.dart';

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  static const Color bgColor = Color(0xFF000B2E);
  static const Color cardColor = Color(0xFF102041);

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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: const Padding(
                      padding: EdgeInsets.only(top: 4),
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
                        height: 1.2, 
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // LIST FAQ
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
                      "Can I use one account for both User and Staff features?",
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

  // Desain kotak FAQ
  Widget _faqItem(String number, String question, String answer) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white24, 
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kotak Angka Ungu
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF4A148C), // Ungu gelap untuk background angka
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              number,
              style: const TextStyle(
                color: Color(0xFFE040FB), // Pink terang untuk teks angka
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          
          // Teks Pertanyaan dan Jawaban
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  answer,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 13,
                    height: 1.4,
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