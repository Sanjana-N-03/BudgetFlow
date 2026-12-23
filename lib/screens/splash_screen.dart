
import 'dart:async';
import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'setup_screen.dart';
import '../services/budget_storage.dart';



class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _introController;
  late AnimationController _glowController;

  late Animation<double> _scale;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _scale = CurvedAnimation(
      parent: _introController,
      curve: Curves.elasticOut,
    );

    _fade = CurvedAnimation(
      parent: _introController,
      curve: Curves.easeIn,
    );

    _introController.forward();
    _glowController.repeat(reverse: true);

    Timer(const Duration(seconds: 4), _navigateNext);
  }

  Future<void> _navigateNext() async {
    final setupComplete =
        await BudgetStorage.isSetupComplete();

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 900),
        pageBuilder: (_, animation, secondaryAnimation) {
          return setupComplete
              ? const HomeScreen()
              : const SetupScreen();
        },
        transitionsBuilder: (_, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _introController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080C19),
      body: Stack(
        children: [
          Positioned(
            top: -120,
            left: -100,
            child: _backgroundGlow(
              const Color(0xFF6538FF),
              300,
            ),
          ),
          Positioned(
            bottom: -120,
            right: -100,
            child: _backgroundGlow(
              const Color(0xFF00D9E8),
              300,
            ),
          ),
          Center(
            child: FadeTransition(
              opacity: _fade,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _glowController,
                    builder: (context, child) {
                      final glow =
                          12 + (_glowController.value * 18);

                      return ScaleTransition(
                        scale: _scale,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            RotationTransition(
                              turns: _glowController,
                              child: Container(
                                height: 175,
                                width: 175,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFF00D9E8)
                                        .withValues(alpha: 0.8),
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF00D9E8)
                                          .withValues(alpha: 0.35),
                                      blurRadius: glow,
                                      spreadRadius: 3,
                                    ),
                                  ],
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.all(13),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border(
                                        top: BorderSide(
                                          color: Color(0xFFA78BFA),
                                          width: 3,
                                        ),
                                        bottom: BorderSide(
                                          color: Color(0xFF00D9E8),
                                          width: 3,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              height: 112,
                              width: 112,
                              decoration: BoxDecoration(
                                borderRadius:
                                    BorderRadius.circular(32),
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF263B63),
                                    Color(0xFF151D36),
                                  ],
                                ),
                                border: Border.all(
                                  color: const Color(0xFF00D9E8),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF00D9E8)
                                        .withValues(alpha: 0.45),
                                    blurRadius: glow,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.account_balance_wallet_rounded,
                                size: 65,
                                color: Color(0xFF00D9E8),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 42),
                  const Text(
                    'BUDGETFLOW',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'YOUR MONEY. YOUR CONTROL.',
                    style: TextStyle(
                      color: Color(0xFF00D9E8),
                      fontSize: 12,
                      letterSpacing: 2.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 55),
                  SizedBox(
                    width: 145,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: const LinearProgressIndicator(
                        minHeight: 3,
                        backgroundColor: Color(0xFF27334B),
                        valueColor: AlwaysStoppedAnimation(
                          Color(0xFF00D9E8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    'INITIALIZING YOUR FINANCES...',
                    style: TextStyle(
                      color: Color(0xFF8795B3),
                      fontSize: 9,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _backgroundGlow(Color color, double size) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.13),
            blurRadius: 100,
            spreadRadius: 40,
          ),
        ],
      ),
    );
  }
}
