// lib/services/sync_service.dart
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:smartlibrary/main.dart';
import 'package:smartlibrary/providers/sync_provider.dart';

import 'package:smartlibrary/services/database_helper.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class SyncService {
  final dbHelper = DatabaseHelper.instance;

  Future<void> syncData(SyncProvider syncProvider) async {
    final connectivityResult = await (Connectivity().checkConnectivity());
    if (connectivityResult == ConnectivityResult.none) {
      print("[SyncService] No internet connection, skipping sync.");
      syncProvider.endSync(success: false); // أبلغ الواجهة بالفشل
      return;
    }
    if (supabase.auth.currentUser == null) {
      print("[SyncService] User not logged in, skipping sync.");
      return;
    }

    print("[SyncService] Internet connection found, starting sync...");
    syncProvider.startSync(); // أبلغ الواجهة ببدء المزامنة

    try {
      await _syncUp();
      await _syncDownData();

      print("[SyncService] Sync completed.");
      syncProvider.endSync(success: true); // أبلغ الواجهة بنجاح المزامنة
    } catch (e) {
      print("[SyncService] A critical error occurred during sync: $e");
      syncProvider.endSync(success: false); // أبلغ الواجهة بفشل المزامنة
    }
  }

  // ===== دالة موحدة للرفع: تعالج الإضافات، التعديلات، والحذف =====
  Future<void> _syncUp() async {
    final user = supabase.auth.currentUser!;

    // --- 1. مزامنة التصنيفات (إضافة، تعديل، حذف) ---
    final unsyncedCategories = await dbHelper.getUnsyncedCategories();
    for (var cat in unsyncedCategories) {
      try {
        final localId = cat['id'] as int;
        final supabaseId = cat['supabase_id'] as String?;
        final isDeleted = cat['is_deleted'] == 1;

        if (isDeleted) {
          // حالة الحذف
          if (supabaseId != null) {
            await supabase.from('categories').delete().eq('id', supabaseId);
          }
          await dbHelper.deleteCategory(localId);
        } else if (supabaseId == null) {
          // حالة إضافة جديدة
          final response = await supabase
              .from('categories')
              .insert({
                'name': cat['name'],
                'icon_name': cat['icon_name'],
                'user_id': user.id,
              })
              .select()
              .single();
          await dbHelper.updateCategorySyncStatus(localId, response['id']);
        } else {
          // حالة تعديل
          await supabase
              .from('categories')
              .update({'name': cat['name'], 'icon_name': cat['icon_name']})
              .eq('id', supabaseId);
          await dbHelper.updateCategorySyncStatus(localId, supabaseId);
        }
      } catch (e) {
        print("[SyncService] Failed to sync up category ${cat['name']}: $e");
      }
    }

    // --- 2. مزامنة الملفات (إضافة، تعديل، حذف) ---
    final unsyncedFiles = await dbHelper.getUnsyncedFiles();
    for (var file in unsyncedFiles) {
      try {
        final localId = file['id'] as int;
        final supabaseId = file['supabase_id'] as String?;
        final isDeleted = file['is_deleted'] == 1;

        if (isDeleted) {
          // حالة الحذف
          if (supabaseId != null) {
            if (file['file_url'] != null) {
              final filePath = (file['file_url'] as String)
                  .split('/user_files/')
                  .last;
              await supabase.storage.from('user_files').remove([filePath]);
            }
            await supabase.from('files').delete().eq('id', supabaseId);
          }
          await dbHelper.deleteFile(localId);
        } else if (supabaseId == null) {
          // حالة إضافة جديدة
          final localFile = File(file['local_path']);
          if (!await localFile.exists()) continue;
          final filePath = '${user.id}/${p.basename(localFile.path)}';
          await supabase.storage.from('user_files').upload(filePath, localFile);
          final fileUrl = supabase.storage
              .from('user_files')
              .getPublicUrl(filePath);
          final response = await supabase
              .from('files')
              .insert({
                'user_id': user.id,
                'file_name': file['file_name'],
                'file_url': fileUrl,
                'note': file['note'],
                'category': file['category'],
                'created_at': file['created_at'],
              })
              .select()
              .single();
          await dbHelper.updateFileSyncStatus(localId, response['id'], fileUrl);
        } else {
          // حالة تعديل
          await supabase
              .from('files')
              .update({
                'file_name': file['file_name'],
                'note': file['note'],
                'category': file['category'],
              })
              .eq('id', supabaseId);
          await dbHelper.updateFileSyncStatus(
            localId,
            supabaseId,
            file['file_url'],
          );
        }
      } catch (e) {
        print("[SyncService] Failed to sync up file ${file['file_name']}: $e");
      }
    }
  }

  // ===== دالة التنزيل (كما كانت، فهي صحيحة) =====
  Future<void> _syncDownData() async {
    try {
      final userId = supabase.auth.currentUser!.id;
      // تنزيل التصنيفات
      final remoteCategories = await supabase
          .from('categories')
          .select()
          .eq('user_id', userId);
      final localCategories = await dbHelper.getCategories();
      final localCategoriesMap = {
        for (var cat in localCategories) cat['supabase_id']: cat,
      };
      for (var remoteCat in remoteCategories) {
        if (!localCategoriesMap.containsKey(remoteCat['id'])) {
          await dbHelper.insertCategory({
            'supabase_id': remoteCat['id'],
            'name': remoteCat['name'],
            'icon_name': remoteCat['icon_name'],
            'is_synced': 1,
            'is_deleted': 0,
          });
        }
      }

      // تنزيل الملفات
      final remoteFiles = await supabase
          .from('files')
          .select()
          .eq('user_id', userId);
      final localFiles = await dbHelper.getAllFiles();
      final localFilesMap = {
        for (var file in localFiles) file['supabase_id']: file,
      };
      final appDir = await getApplicationDocumentsDirectory();
      for (var remoteFile in remoteFiles) {
        if (!localFilesMap.containsKey(remoteFile['id'])) {
          final response = await http.get(Uri.parse(remoteFile['file_url']));
          if (response.statusCode != 200) continue;
          final fileName = p.basename(remoteFile['file_url']);
          final newLocalFile = await File(
            '${appDir.path}/$fileName',
          ).writeAsBytes(response.bodyBytes);
          await dbHelper.insertFile({
            'supabase_id': remoteFile['id'],
            'file_name': remoteFile['file_name'],
            'local_path': newLocalFile.path,
            'file_url': remoteFile['file_url'],
            'note': remoteFile['note'],
            'category': remoteFile['category'],
            'created_at': remoteFile['created_at'],
            'is_synced': 1,
            'is_deleted': 0,
          });
        }
      }
    } catch (e) {
      print("[SyncService] Failed to sync down data: $e");
    }
  }
}
