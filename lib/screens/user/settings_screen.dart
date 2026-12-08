import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const Color _bgColor = Color(0xFF000E36);
  static const Color _cardColor = Color(0xFF071B47);
  static const Color _greenAccent = Color(0xFF1AC851);
  static const Color _greenBright = Color(0xFF20D100);

  bool _locationPermission = false;
  bool _isCheckingLocation = true;

  @override
  void initState() {
    super.initState();
    _checkLocationPermission();
  }

  Future<void> _showMessageDialog(
    String title,
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return Future.value();
    final accentColor = isError ? Colors.redAccent : _greenBright;
    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: accentColor.withOpacity(0.5)),
        ),
        title: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.info_outline,
              color: accentColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: TextStyle(
            color: Colors.white.withOpacity(.85),
            fontSize: 14,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'OK',
              style: TextStyle(
                color: _greenAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _checkLocationPermission() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      final permission = await Geolocator.checkPermission();
      final isGranted = serviceEnabled &&
          (permission == LocationPermission.always ||
              permission == LocationPermission.whileInUse);

      if (mounted) {
        setState(() {
          _locationPermission = isGranted;
          _isCheckingLocation = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _locationPermission = false;
          _isCheckingLocation = false;
        });
      }
    }
  }

  Future<void> _handleLocationToggle(bool value) async {
    if (value) {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await _showMessageDialog(
          'Location Service Off',
          'Please turn on your device GPS / Location service.',
          isError: true,
        );
        if (!kIsWeb) {
          await Geolocator.openLocationSettings();
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        await _showMessageDialog(
          'Permission Denied',
          'Location permission is permanently denied. Enable it in settings.',
          isError: true,
        );
        if (!kIsWeb) {
          await Geolocator.openAppSettings();
        }
        return;
      }

      final isGranted = permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;

      if (mounted) {
        setState(() => _locationPermission = isGranted);
      }
      if (isGranted) {
        await _showMessageDialog(
          'Location Enabled',
          'Location permission enabled.',
        );
      }
    } else {
      // The OS does not allow apps to revoke permissions directly
      if (!kIsWeb) {
        await _showMessageDialog(
          'Manage Permission',
          'You can disable location permission in device settings.',
        );
        await Geolocator.openAppSettings();
      } else {
        await _showMessageDialog(
          'Manage Permission',
          'You can change location permission from your browser address bar.',
        );
      }
      await _checkLocationPermission();
    }
  }

  Future<void> _handleChangePassword() async {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;

    if (email == null || email.isEmpty) {
      await _showMessageDialog(
        'Error',
        'No signed-in email found.',
        isError: true,
      );
      return;
    }

    final confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withOpacity(.15)),
        ),
        title: const Text(
          'Change Password',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'A password reset link will be sent to:\n$email',
          style: TextStyle(color: Colors.white.withOpacity(.85), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _greenAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send Link'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      await _showMessageDialog(
        'Reset Link Sent',
        'Password reset link sent to $email.',
      );
    } on FirebaseAuthException catch (e) {
      await _showMessageDialog(
        'Reset Failed',
        e.message ?? 'Failed to send reset link.',
        isError: true,
      );
    } catch (_) {
      await _showMessageDialog(
        'Error',
        'Something went wrong. Please try again.',
        isError: true,
      );
    }
  }

  void _showAppInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withOpacity(.15)),
        ),
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: _greenBright),
            SizedBox(width: 10),
            Text(
              'App Info',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Smart ePark',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Version 1.0.0',
              style: TextStyle(
                color: Colors.white.withOpacity(.7),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Smart Employee Parking Availability System\nFinal Year Project — KICT, IIUM',
              style: TextStyle(
                color: Colors.white.withOpacity(.85),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Developed by:',
              style: TextStyle(
                color: _greenBright,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '• Wahyu Abdillah Nasution\n• Muhammad Aidid Danial Bin Kamaruddin',
              style: TextStyle(
                color: Colors.white.withOpacity(.9),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Close',
              style: TextStyle(
                color: _greenAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const SizedBox(height: 10),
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
                    "Settings",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 25),
              _settingSwitchTile(
                icon: Icons.location_on_outlined,
                title: "Location Permission",
                subtitle: _isCheckingLocation
                    ? "Checking location status..."
                    : (_locationPermission
                        ? "Active — detecting your distance."
                        : "Enable to detect company distance."),
                value: _locationPermission,
                onChanged: _handleLocationToggle,
              ),
              const SizedBox(height: 16),
              _settingActionTile(
                icon: Icons.lock_reset,
                title: "Change Password",
                subtitle: "Send password reset link to your email",
                onTap: _handleChangePassword,
              ),
              const SizedBox(height: 16),
              _settingActionTile(
                icon: Icons.info_outline,
                title: "App Info",
                subtitle: "Smart ePark v1.0.0",
                onTap: _showAppInfoDialog,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settingSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required void Function(bool) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withOpacity(.15),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF124F16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: _greenBright,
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
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withOpacity(.8),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          CupertinoSwitch(
            value: value,
            activeColor: _greenAccent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _settingActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: Colors.white.withOpacity(.15),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF124F16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: _greenBright,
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
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(.8),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: Colors.white,
            ),
          ],
        ),
      ),
    );
  }
}