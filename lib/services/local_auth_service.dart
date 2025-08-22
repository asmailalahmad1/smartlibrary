// lib/services/local_auth_service.dart
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class LocalAuthService {
  static final _auth = LocalAuthentication();

  static Future<bool> canAuthenticate() async =>
      await _auth.canCheckBiometrics || await _auth.isDeviceSupported();

  static Future<bool> authenticate() async {
    try {
      if (!await canAuthenticate()) return false;

      return await _auth.authenticate(
        localizedReason: 'الرجاء المصادقة للوصول إلى مكتبتك الذكية',
        options: const AuthenticationOptions(
          useErrorDialogs: true,
          stickyAuth:
              true, // يبقى طلب البصمة حتى لو انتقل المستخدم لتطبيق آخر وعاد
        ),
      );
    } on PlatformException catch (e) {
      print('Error during authentication: $e');
      return false;
    }
  }
}
