// lib/providers/sync_provider.dart
import 'package:flutter/material.dart';

// تعريف الحالات الممكنة للمزامنة
enum SyncStatus { idle, syncing, success, failed }

class SyncProvider extends ChangeNotifier {
  SyncStatus _status = SyncStatus.idle;
  String _lastSyncMessage = 'لم تتم المزامنة بعد';

  SyncStatus get status => _status;
  String get lastSyncMessage => _lastSyncMessage;

  void startSync() {
    _status = SyncStatus.syncing;
    notifyListeners();
  }

  void endSync({bool success = true}) {
    if (success) {
      _status = SyncStatus.success;
      _lastSyncMessage = 'آخر مزامنة: الآن';
    } else {
      _status = SyncStatus.failed;
      _lastSyncMessage = 'فشلت المزامنة الأخيرة';
    }
    notifyListeners();

    // العودة إلى الحالة العادية بعد فترة قصيرة
    Future.delayed(const Duration(seconds: 4), () {
      if (_status != SyncStatus.syncing) {
        // تأكد من أن مزامنة جديدة لم تبدأ
        _status = SyncStatus.idle;
        notifyListeners();
      }
    });
  }
}
