import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AvatarPreset {
  final String id;
  final IconData icon;
  final List<Color> colors;

  const AvatarPreset({
    required this.id,
    required this.icon,
    required this.colors,
  });
}

class ProfileAvatarHelper {
  static const Color bgDark = Color(0xFF0A1029);
  static const Color cardDark = Color(0xFF141C3A);
  static const Color magenta = Color(0xFFFF00E5);
  static const Color purple = Color(0xFF7C3AED);

  static const List<AvatarPreset> presets = [
    AvatarPreset(
      id: 'male',
      icon: Icons.man_rounded,
      colors: [Color(0xFF2563EB), Color(0xFF06B6D4)],
    ),
    AvatarPreset(
      id: 'female',
      icon: Icons.woman_rounded,
      colors: [Color(0xFFEC4899), Color(0xFFFF00E5)],
    ),
    AvatarPreset(
      id: 'car',
      icon: Icons.directions_car_rounded,
      colors: [Color(0xFF7C3AED), Color(0xFFFF00E5)],
    ),
    AvatarPreset(
      id: 'helmet',
      icon: Icons.sports_motorsports_rounded,
      colors: [Color(0xFFEA580C), Color(0xFFF59E0B)],
    ),
    AvatarPreset(
      id: 'bolt',
      icon: Icons.bolt_rounded,
      colors: [Color(0xFF059669), Color(0xFF10B981)],
    ),
    AvatarPreset(
      id: 'rocket',
      icon: Icons.rocket_launch_rounded,
      colors: [Color(0xFF4F46E5), Color(0xFF9333EA)],
    ),
  ];

  static AvatarPreset? findPreset(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    for (final p in presets) {
      if (p.id == value.trim()) return p;
    }
    return null;
  }

  /// Shows the avatar picker bottom sheet and saves the selection to Firestore
  static Future<void> showPicker(
    BuildContext context, {
    String? currentPhoto,
    Color accentColor = magenta,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        bool saving = false;

        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> selectAvatar(String? presetId) async {
              if (saving) return;
              setSheetState(() => saving = true);
              try {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .set({
                  'photo': presetId,
                  'photoUrl': null,
                  'updatedAt': FieldValue.serverTimestamp(),
                }, SetOptions(merge: true));

                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        presetId == null
                            ? 'Profile avatar removed'
                            : 'Profile avatar updated',
                      ),
                    ),
                  );
                }
              } catch (e) {
                setSheetState(() => saving = false);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to update avatar: $e')),
                  );
                }
              }
            }

            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Choose Profile Avatar',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Select an avatar icon or use the default profile',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white60, fontSize: 13),
                        ),
                        const SizedBox(height: 20),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: presets.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 1.15,
                          ),
                          itemBuilder: (_, i) {
                            final item = presets[i];
                            final isSelected = currentPhoto == item.id;

                            return InkWell(
                              onTap: saving
                                  ? null
                                  : () => selectAvatar(item.id),
                              borderRadius: BorderRadius.circular(16),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? accentColor.withAlpha(35)
                                      : bgDark,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isSelected
                                        ? accentColor
                                        : Colors.white12,
                                    width: isSelected ? 2 : 1,
                                  ),
                                ),
                                child: Center(
                                  child: Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: item.colors,
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                    ),
                                    child: Icon(
                                      item.icon,
                                      color: Colors.white,
                                      size: 32,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: OutlinedButton.icon(
                            onPressed: saving ||
                                    (currentPhoto == null ||
                                        currentPhoto.isEmpty)
                                ? null
                                : () => selectAvatar(null),
                            icon:
                                const Icon(Icons.person_off_outlined, size: 18),
                            label: const Text('Remove Avatar (Use Default)'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white70,
                              disabledForegroundColor: Colors.white24,
                              side: const BorderSide(color: Colors.white24),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Circular profile avatar widget supporting preset icons, network URLs, or default fallback
class ProfileAvatarWidget extends StatelessWidget {
  final String? photoValue;
  final String? fallbackName;
  final double radius;
  final Color accentColor;
  final VoidCallback? onTap;

  const ProfileAvatarWidget({
    super.key,
    this.photoValue,
    this.fallbackName,
    this.radius = 44,
    this.accentColor = const Color(0xFFFF00E5),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final preset = ProfileAvatarHelper.findPreset(photoValue);
    final isUrl = photoValue != null && photoValue!.startsWith('http');
    final initial = (fallbackName ?? '').trim().isNotEmpty
        ? fallbackName!.trim()[0].toUpperCase()
        : '';

    Widget avatarContent;
    if (preset != null) {
      avatarContent = Container(
        width: radius * 2,
        height: radius * 2,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: preset.colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Icon(
          preset.icon,
          color: Colors.white,
          size: radius * 1.15,
        ),
      );
    } else if (isUrl) {
      avatarContent = ClipOval(
        child: Image.network(
          photoValue!,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _defaultCircle(initial),
        ),
      );
    } else {
      avatarContent = _defaultCircle(initial);
    }

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: accentColor, width: 2),
            ),
            child: avatarContent,
          ),
          if (onTap != null)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accentColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ProfileAvatarHelper.bgDark,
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
    );
  }

  Widget _defaultCircle(String initial) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF1E293B),
      ),
      alignment: Alignment.center,
      child: initial.isNotEmpty
          ? Text(
              initial,
              style: TextStyle(
                color: Colors.white,
                fontSize: radius * 0.85,
                fontWeight: FontWeight.w700,
              ),
            )
          : Icon(
              Icons.person_rounded,
              color: Colors.white70,
              size: radius * 1.1,
            ),
    );
  }
}