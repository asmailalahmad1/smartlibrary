// lib/main.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smartlibrary/providers/sync_provider.dart';
import 'package:smartlibrary/providers/theme_provider.dart';
import 'package:smartlibrary/screens/splash_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: "https://gwobkxapvfmyimcajrym.supabase.co",
    anonKey:
        "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imd3b2JreGFwdmZteWltY2FqcnltIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTUzMzUwODMsImV4cCI6MjA3MDkxMTA4M30.hvFD12uMeJ7DLb5rpRzTsCy-LhRRXcDjLGHWe0fizOI",
  );

  runApp(
    // استخدام MultiProvider لتوفير أكثر من Provider
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => ThemeProvider()),
        ChangeNotifierProvider(
          create: (context) => SyncProvider(),
        ), // <-- الـ Provider الجديد
      ],
      child: const MyApp(),
    ),
  );
}

final supabase = Supabase.instance.client;

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // الاستماع للتغييرات في ThemeProvider
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      title: 'مكتبتي الذكية',
      debugShowCheckedModeBanner: false,
      themeMode: themeProvider.themeMode, // تحديد الثيم الحالي من الـ Provider
      // ============ الثيم الفاتح (Light Theme) ============
      theme: ThemeData(
        brightness: Brightness.light,
        fontFamily: 'Cairo',
        useMaterial3: true,
        primaryColor: const Color(0xFF3B82F6),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF3B82F6),
          secondary: Color(0xFF10B981),
          background: Color(0xFFFFFFFF),
          surface: Color(0xFFF9FAFB), // لون البطاقات
          onBackground: Color(0xFF111827), // لون النص الأساسي
          error: Color(0xFFF59E0B),
        ),
      ),

      // ============ الثيم الداكن (Dark Theme) ============
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Cairo',
        useMaterial3: true,
        primaryColor: const Color(0xFF3B82F6),
        colorScheme: const ColorScheme.dark(
          primary: Color(
            0xFF3B82F6,
          ), // يمكن تعديله ليكون أفتح قليلاً في الوضع الداكن
          secondary: Color(0xFF10B981),
          background: Color(0xFF1F2937),
          surface: Color(0xFF374151), // لون البطاقات
          onBackground: Color(0xFFF9FAFB), // لون النص الأساسي
          error: Color(0xFFF59E0B),
        ),
      ),

      home: const SplashScreen(),
    );
  }
}
