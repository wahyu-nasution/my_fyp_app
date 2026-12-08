import 'package:flutter/material.dart';
import 'sign_in_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _circleController;
  late Animation<double> _circleScale;

  late AnimationController _textController;
  late Animation<double> _textOpacity;
  late Animation<Offset> _textSlide;

  @override
  void initState() {
    super.initState();

    // 1. Animasi lingkaran pink membesar memenuhi layar
    _circleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _circleScale = Tween<double>(begin: 0.0, end: 2.8).animate(
      CurvedAnimation(
        parent: _circleController,
        curve: Curves.easeInOutCubic,
      ),
    );

    // 2. Animasi teks "Smart ePark" muncul halus
    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOut),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOutCubic),
    );

    _startAnimationSequence();
  }

  Future<void> _startAnimationSequence() async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    await _circleController.forward();
    if (!mounted) return;

    await _textController.forward();
    if (!mounted) return;

    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => const SignInScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _circleController.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFF0F1423);
    const accentColor = Color(0xFFFF00FF);
    final screenSize = MediaQuery.of(context).size;
    final maxDimension = screenSize.height > screenSize.width
        ? screenSize.height
        : screenSize.width;

    return Scaffold(
      backgroundColor: bgColor,
      body: SizedBox.expand(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Lingkaran pink yang membesar dari bawah memenuhi layar
            Positioned(
              bottom: -maxDimension * 0.2,
              child: AnimatedBuilder(
                animation: _circleScale,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _circleScale.value,
                    child: Container(
                      width: maxDimension,
                      height: maxDimension,
                      decoration: const BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  );
                },
              ),
            ),

            // Teks "Smart ePark" di tengah layar
            Center(
              child: FadeTransition(
                opacity: _textOpacity,
                child: SlideTransition(
                  position: _textSlide,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Smart',
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.05,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'e',
                              style: TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.w800,
                                fontStyle: FontStyle.italic,
                                color: Colors.white,
                                height: 1.05,
                              ),
                            ),
                            TextSpan(
                              text: 'Park',
                              style: TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.05,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}