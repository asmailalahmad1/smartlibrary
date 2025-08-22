// lib/screens/settings_page.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartlibrary/main.dart';
import 'package:smartlibrary/providers/theme_provider.dart';
import 'package:smartlibrary/screens/auth_screen.dart';
import 'package:smartlibrary/services/local_auth_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _isBiometricEnabled = false;
  bool _canCheckBiometrics = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _checkBiometrics();
  }

  void _checkBiometrics() async {
    final canCheck = await LocalAuthService.canAuthenticate();
    if (mounted) setState(() => _canCheckBiometrics = canCheck);
  }

  void _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _isBiometricEnabled = prefs.getBool('biometric_enabled') ?? false;
      });
    }
  }

  Future<void> _saveBiometricSetting(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('biometric_enabled', value);
    if (mounted) {
      setState(() {
        _isBiometricEnabled = value;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 20.0),
        children: [
          _SettingsGroup(
            title: 'المظهر',
            children: [
              _buildThemeRadioButton(
                context,
                themeProvider,
                'فاتح',
                ThemeMode.light,
                Icons.wb_sunny_outlined,
              ),
              _buildThemeRadioButton(
                context,
                themeProvider,
                'داكن',
                ThemeMode.dark,
                Icons.dark_mode_outlined,
              ),
              _buildThemeRadioButton(
                context,
                themeProvider,
                'افتراضي (حسب النظام)',
                ThemeMode.system,
                Icons.settings_brightness_outlined,
              ),
            ],
          ),

          const SizedBox(height: 24),

          _SettingsGroup(
            title: 'الأمان',
            children: [
              if (_canCheckBiometrics)
                SwitchListTile.adaptive(
                  secondary: Icon(
                    Icons.fingerprint,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: const Text('قفل التطبيق بالبصمة'),
                  value: _isBiometricEnabled,
                  onChanged: _saveBiometricSetting,
                )
              else
                ListTile(
                  leading: const Icon(Icons.fingerprint, color: Colors.grey),
                  title: const Text(
                    'البصمة غير مدعومة',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 24),

          _SettingsGroup(
            title: 'الحساب',
            children: [
              if (supabase.auth.currentUser != null)
                ListTile(
                  leading: Icon(
                    Icons.person_outline,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: const Text('البريد الإلكتروني'),
                  subtitle: Text(supabase.auth.currentUser!.email!),
                ),
              if (supabase.auth.currentUser != null)
                const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: Icon(Icons.logout, color: Colors.red.shade400),
                title: Text(
                  'تسجيل الخروج',
                  style: TextStyle(color: Colors.red.shade400),
                ),
                onTap: () async {
                  await supabase.auth.signOut();
                  if (mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (context) => const AuthScreen(),
                      ),
                      (route) => false,
                    );
                  }
                },
              ),
            ],
          ),

          const SizedBox(height: 24),

          _SettingsGroup(
            title: 'حول التطبيق',
            children: [
              ListTile(
                leading: Icon(
                  Icons.info_outline,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: const Text('مكتبتي الذكية'),
                subtitle: const Text(
                  'تطبيقك لحفظ وتنظيم جميع ملفاتك الهامة وملاحظاتك بشكل آمن، مع مزامنة سحابية للوصول إليها من أي مكان.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              const ListTile(
                leading: Icon(Icons.numbers_outlined),
                title: Text('إصدار التطبيق'),
                subtitle: Text('1.0.0'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ويدجت مساعدة جديدة لتنسيق أزرار الراديو الخاصة بالثيم
  Widget _buildThemeRadioButton(
    BuildContext context,
    ThemeProvider provider,
    String title,
    ThemeMode value,
    IconData icon,
  ) {
    return RadioListTile<ThemeMode>(
      title: Text(title),
      secondary: Icon(icon, color: Theme.of(context).colorScheme.primary),
      value: value,
      groupValue: provider.themeMode,
      onChanged: (newValue) => provider.setTheme(newValue!),
      activeColor: Theme.of(context).colorScheme.secondary,
    );
  }
}

// ويدجت مساعدة لتنسيق مجموعات الإعدادات
class _SettingsGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SettingsGroup({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 16.0, bottom: 8.0, left: 16.0),
          child: Text(
            title.toUpperCase(), // جعل العنوان بأحرف كبيرة لإبرازه
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Theme.of(
                context,
              ).colorScheme.secondary, // استخدام اللون الثانوي
              letterSpacing: 1.2, // زيادة التباعد بين الحروف
            ),
          ),
        ),
        Card(
          // استخدام شكل جديد للبطاقة
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}
