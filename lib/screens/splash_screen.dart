// lib/screens/splash_screen.dart

import 'dart:io';

import 'package:flutter/material.dart';

import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartlibrary/main.dart';
import 'package:smartlibrary/providers/sync_provider.dart';
import 'package:smartlibrary/screens/auth_screen.dart';
import 'package:smartlibrary/screens/home_screen.dart';
import 'package:smartlibrary/services/local_auth_service.dart';
import 'package:smartlibrary/services/sync_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_animationController);
    _animationController.forward();

    _startApp();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _startApp() async {
    // انتظر 3 ثوانٍ لعرض الشاشة بشكل جميل
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    final session = supabase.auth.currentSession;
    if (session != null) {
      // --- بداية منطق قفل البصمة (يجب أن يكون قبل المزامنة) ---
      final prefs = await SharedPreferences.getInstance();
      final useBiometrics = prefs.getBool('biometric_enabled') ?? false;

      if (useBiometrics) {
        final isAuthenticated = await LocalAuthService.authenticate();
        if (!isAuthenticated && mounted) {
          // إذا فشلت المصادقة أو ألغاها المستخدم، أغلق التطبيق
          exit(0);
        }
      }
      // --- نهاية منطق قفل البصمة ---

      // إذا نجحت المصادقة (أو كانت غير مفعلة)، ابدأ المزامنة ثم انتقل
      print(
        "[SplashScreen] User is authenticated. Starting background sync...",
      );

      final syncProvider = Provider.of<SyncProvider>(context, listen: false);
      await SyncService().syncData(syncProvider);

      print("[SplashScreen] Sync finished. Navigating to HomeScreen.");

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    } else {
      // إذا لم يكن المستخدم مسجل دخوله، انتقل إلى شاشة المصادقة
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const AuthScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Theme.of(context).colorScheme.primary,
              Theme.of(context).colorScheme.secondary,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/images/logo.png', width: 150),
                const SizedBox(height: 20),
                const Text(
                  'مكتبتي الذكية',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    shadows: [Shadow(blurRadius: 4, color: Colors.black26)],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
