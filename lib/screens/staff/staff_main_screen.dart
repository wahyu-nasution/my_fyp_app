import 'package:flutter/material.dart';
import 'staff_home_screen.dart';
import 'staff_availability_screen.dart';
import 'staff_points_screen.dart';
import 'staff_profile_screen.dart';

class StaffMainScreen extends StatefulWidget {
  final String staffName;

  const StaffMainScreen({super.key, required this.staffName});

  @override
  State<StaffMainScreen> createState() => _StaffMainScreenState();
}

class _StaffMainScreenState extends State<StaffMainScreen> {
  static const Color _activeColor = Color(0xFF7B2FF7);
  int _currentIndex = 0;

  void _goToTab(int i) => setState(() => _currentIndex = i);

  late final List<Widget> _pages = [
    StaffHomeScreen(staffName: widget.staffName, onNavigate: _goToTab),
    StaffAvailabilityScreen(onBack: () => _goToTab(0)),
    StaffPointsScreen(onBack: () => _goToTab(0)),
    StaffProfileScreen(
      staffName: widget.staffName,
      onBack: () => _goToTab(0),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _goToTab,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: _activeColor,
        unselectedItemColor: Colors.black,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.edit_calendar_outlined),
              activeIcon: Icon(Icons.edit_calendar),
              label: 'Availability'),
          BottomNavigationBarItem(
              icon: Icon(Icons.emoji_events_outlined),
              activeIcon: Icon(Icons.emoji_events),
              label: 'Points'),
          BottomNavigationBarItem(
              icon: Icon(Icons.account_circle_outlined),
              activeIcon: Icon(Icons.account_circle),
              label: 'Profile'),
        ],
      ),
    );
  }
}
