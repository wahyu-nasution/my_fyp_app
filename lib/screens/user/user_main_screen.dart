import 'package:flutter/material.dart';
import 'user_home_screen.dart';
import 'find_parking_screen.dart';
import 'bookings_screen.dart';
import 'profile_screen.dart';

class UserMainScreen extends StatefulWidget {
  final String userName;
  final String selectedCompany; // 👈 Tambahan variabel untuk menyimpan company pilihan

  const UserMainScreen({
    super.key, 
    required this.userName,
    required this.selectedCompany, // 👈 Wajib diisi saat dipanggil dari SelectCompanyScreen
  });

  @override
  State<UserMainScreen> createState() => _UserMainScreenState();
}

class _UserMainScreenState extends State<UserMainScreen> {
  static const Color _activeColor = Color(0xFF7B2FF7);
  static const Color _inactiveColor = Colors.black;

  int _currentIndex = 0;

  void _goToTab(int index) => setState(() => _currentIndex = index);

  // Menggunakan getter agar selalu mendapat nilai widget.selectedCompany terbaru
  List<Widget> get _pages => [
        UserHomeScreen(
          userName: widget.userName,
          selectedCompany: widget.selectedCompany, // 👈 Passing data company ke Home
          onFindParking: () => _goToTab(1),
          onMyBookings: () => _goToTab(2),
        ),
        FindParkingScreen(
          selectedCompany: widget.selectedCompany, // 👈 Passing data company ke Maps/Find Parking
          onBack: () => _goToTab(0),
        ),
        BookingsScreen(onBack: () => _goToTab(0)),
        ProfileScreen(onBack: () => _goToTab(0)),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _goToTab,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: _activeColor,
        unselectedItemColor: _inactiveColor,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.directions_car_outlined),
            activeIcon: Icon(Icons.directions_car),
            label: 'Find Parking',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark_border),
            activeIcon: Icon(Icons.bookmark),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_circle_outlined),
            activeIcon: Icon(Icons.account_circle),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}