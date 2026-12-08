import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../auth/sign_in_screen.dart';
import '../../widgets/profile_avatar_picker.dart';
import 'help_support_screen.dart';
import 'settings_screen.dart';
import 'about_smart_epark_screen.dart';
import 'personal_information_screen.dart';

class StaffProfileScreen extends StatelessWidget {
  final String staffName;
  final String email;
  final String phone;
  final VoidCallback? onBack;

  const StaffProfileScreen({
    super.key,
    this.staffName = 'Staff Name',
    this.email = 'alextan@gmail.com',
    this.phone = '012-345 6789',
    this.onBack,
  });

  static const Color _backgroundColor = Color(0xFF0B1126);
  static const Color _tileColor = Color(0xFF0E1B33);
  static const Color _logoutColor = Color(0xFFA30000);

  String _getValue(
    Map? data,
    List<String> keys,
    String fallback,
  ) {
    if (data != null) {
      for (final key in keys) {
        final value = data[key];
        if (value != null && value.toString().trim().isNotEmpty) {
          return value.toString().trim();
        }
      }
    }
    return fallback.trim().isEmpty ? '-' : fallback.trim();
  }

  String _getPhotoValue(Map? data, User user) {
    if (data != null) {
      for (final key in ['photo', 'photoUrl', 'photoURL']) {
        if (data.containsKey(key)) {
          final value = data[key];
          return value == null ? '' : value.toString().trim();
        }
      }
    }
    return (user.photoURL ?? '').trim();
  }

  Future<void> _showMessageDialog(
    BuildContext context,
    String title,
    String message, {
    bool isError = true,
  }) {
    if (!context.mounted) return Future.value();
    final accentColor = isError ? Colors.redAccent : const Color(0xFF7C3AED);
    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _tileColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: accentColor.withOpacity(0.6)),
        ),
        title: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.info_outline,
              color: accentColor,
            ),
            const SizedBox(width: 8),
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
          style: const TextStyle(
            color: Colors.white70,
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
                color: Color(0xFF7C3AED),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final bool? shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _tileColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Colors.white24),
          ),
          title: const Text(
            'Log Out',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
          content: const Text(
            'Are you sure you want to log out?',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(
                'Log Out',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true) return;
    if (!context.mounted) return;

    try {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const SignInScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;
      await _showMessageDialog(
        context,
        'Log Out Failed',
        'Failed to log out: $e',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 30),
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () {
                    if (onBack != null) {
                      onBack!();
                    } else {
                      Navigator.maybePop(context);
                    }
                  },
                  child: const Icon(
                    Icons.arrow_back,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 28),
                const Text(
                  'Profile',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 50),

            if (user == null)
              _buildProfileCard(
                name: staffName,
                email: email,
                phone: phone,
              )
            else
              StreamBuilder(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return _buildProfileCard(
                      name: 'Loading...',
                      email: user.email ?? '',
                      phone: '',
                      loading: true,
                    );
                  }

                  final data = snapshot.data?.data() as Map?;
                  final currentPhoto = _getPhotoValue(data, user);

                  return _buildProfileCard(
                    name: _getValue(
                      data,
                      ['fullName', 'name', 'fullname', 'username', 'nama'],
                      user.displayName ?? staffName,
                    ),
                    email: _getValue(
                      data,
                      ['email'],
                      user.email ?? email,
                    ),
                    phone: _getValue(
                      data,
                      ['phoneNumber', 'phone'],
                      phone,
                    ),
                    photo: currentPhoto,
                    onAvatarTap: () => ProfileAvatarHelper.showPicker(
                      context,
                      currentPhoto: currentPhoto,
                      accentColor: const Color(0xFF7C3AED),
                    ),
                  );
                },
              ),

            const SizedBox(height: 36),
            const Text(
              'Account',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),

            _buildMenu(
              context,
              Icons.account_circle,
              const Color(0xFFB13FD6),
              'Personal Information',
            ),
            _buildMenu(
              context,
              Icons.settings_outlined,
              const Color(0xFFFFC107),
              'Settings',
            ),
            _buildMenu(
              context,
              Icons.info_outline,
              const Color(0xFFFF7A1A),
              'Help & Support',
            ),
            _buildMenu(
              context,
              Icons.help_outline,
              const Color(0xFF1E5BFF),
              'About Smart ePark',
            ),

            const SizedBox(height: 40),
            Center(
              child: SizedBox(
                width: 270,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => _confirmLogout(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _logoutColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Log Out',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFallbackAvatar() {
    return Container(
      color: Colors.white12,
      child: const Icon(Icons.person, color: Colors.white70, size: 56),
    );
  }

  Widget _buildProfileCard({
    required String name,
    required String email,
    String phone = '',
    String photo = '',
    bool loading = false,
    VoidCallback? onAvatarTap,
  }) {
    final preset = ProfileAvatarHelper.findPreset(photo);
    Widget avatar;

    if (preset != null) {
      avatar = Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: preset.colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Icon(
          preset.icon,
          color: Colors.white,
          size: 54,
        ),
      );
    } else if (photo.startsWith('http')) {
      avatar = Image.network(
        photo,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildFallbackAvatar(),
      );
    } else if (photo.startsWith('assets/')) {
      avatar = Image.asset(
        photo,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildFallbackAvatar(),
      );
    } else {
      avatar = _buildFallbackAvatar();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF13325A), Color(0xFF0C1E3A)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onAvatarTap,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white54, width: 1.5),
                  ),
                  child: ClipOval(child: avatar),
                ),
                if (onAvatarTap != null)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7C3AED),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF0C1E3A),
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.edit,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 22),
          Expanded(
            child: loading
                ? const Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        email,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                        ),
                      ),
                      if (phone.isNotEmpty && phone != '-') ...[
                        const SizedBox(height: 4),
                        Text(
                          phone,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenu(
    BuildContext context,
    IconData icon,
    Color iconColor,
    String title,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: _tileColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
          side: const BorderSide(color: Colors.white24),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: () {
            if (title == 'Personal Information') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PersonalInformationScreen(),
                ),
              );
              return;
            }

            if (title == 'Settings') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SettingsScreen(),
                ),
              );
              return;
            }

            if (title == 'Help & Support') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const HelpSupportScreen(),
                ),
              );
              return;
            }

            if (title == 'About Smart ePark') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AboutSmartEParkScreen(),
                ),
              );
              return;
            }

            _showMessageDialog(
              context,
              title,
              '$title feature is coming soon.',
              isError: false,
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 22,
              vertical: 14,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: iconColor,
                  size: 28,
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: Colors.white,
                  size: 28,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}