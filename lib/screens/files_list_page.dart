// lib/screens/files_list_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:provider/provider.dart';
import 'package:smartlibrary/main.dart';
import 'package:smartlibrary/providers/sync_provider.dart';
import 'package:smartlibrary/screens/edit_file_screen.dart';
// Imports معدلة للعمل المحلي
import 'package:smartlibrary/screens/image_viewer_page.dart';
import 'package:smartlibrary/screens/pdf_viewer_page.dart';
import 'package:smartlibrary/services/database_helper.dart';
import 'package:smartlibrary/services/sync_service.dart';
import 'package:smartlibrary/widgets/empty_state_widget.dart';

class FilesListPage extends StatefulWidget {
  final String categoryName;
  const FilesListPage({super.key, required this.categoryName});

  @override
  State<FilesListPage> createState() => _FilesListPageState();
}

class _FilesListPageState extends State<FilesListPage> {
  List<Map<String, dynamic>>? _files;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchFiles();
  }

  // تعديل: جلب البيانات من SQLite المحلية
  Future<void> _fetchFiles() async {
    try {
      final filesFromDb = await DatabaseHelper.instance.getFilesForCategory(
        widget.categoryName,
      );
      if (mounted) {
        setState(() {
          // ============ هذا هو التعديل الوحيد المطلوب ============
          // إنشاء نسخة جديدة قابلة للتعديل من القائمة
          _files = List<Map<String, dynamic>>.from(filesFromDb);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load files: $e';
          _isLoading = false;
        });
      }
    }
  }

  // تعديل: فتح الملفات من المسار المحلي
  Future<void> _openFile(String localPath) async {
    final file = File(localPath);
    if (!await file.exists()) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('خطأ: الملف غير موجود على الجهاز!'),
            backgroundColor: Colors.red,
          ),
        );
      return;
    }

    final isPdf = localPath.toLowerCase().endsWith('.pdf');

    if (isPdf) {
      // بما أن الملف محلي، لا حاجة للتنزيل
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PdfViewerPage(filePath: localPath),
        ),
      );
    } else {
      // الصور أيضًا سيتم فتحها من المسار المحلي
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => ImageViewerPage(
            path: localPath,
            isLocal: true, // علامة لإخبار العارض أنه ملف محلي
          ),
        ),
      );
    }
  }

  // lib/screens/files_list_page.dart

  // ... (داخل كلاس _FilesListPageState)
  // lib/screens/files_list_page.dart

  // ... (داخل كلاس _FilesListPageState)

  // lib/screens/files_list_page.dart

  // ... (داخل كلاس _FilesListPageState)

  Future<void> _deleteFile(Map<String, dynamic> fileToDelete) async {
    final confirmDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('تأكيد الحذف'),
          content: Text(
            'هل أنت متأكد من رغبتك في حذف "${fileToDelete['file_name']}"؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('حذف'),
            ),
          ],
        );
      },
    );

    if (confirmDelete != true) return;

    try {
      final localId = fileToDelete['id'] as int;

      await DatabaseHelper.instance.markFileAsDeleted(localId);
      print('File with local ID $localId marked as deleted.');

      setState(() {
        _files!.removeWhere((file) => file['id'] == localId);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف الملف بنجاح'),
            backgroundColor: Colors.green,
          ),
        );

        // ============ هذا هو التعديل المطلوب ============
        // الوصول إلى SyncProvider وتمريره إلى خدمة المزامنة
        final syncProvider = Provider.of<SyncProvider>(context, listen: false);
        await SyncService().syncData(syncProvider);
        // ===========================================
      }
    } catch (e) {
      print('An error occurred while marking file as deleted: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل حذف الملف: $e'),
            backgroundColor: Colors.red,
          ),
        );
        _fetchFiles();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.categoryName),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(child: Text('حدث خطأ: $_error'));
    }
    if (_files == null || _files!.isEmpty) {
      // استخدم الويدجت الجديدة
      return const EmptyStateWidget(
        icon: Icons.find_in_page_outlined,
        title: 'لا توجد ملفات هنا',
        message:
            'قم بإضافة أول ملف لك في هذا التصنيف باستخدام الزر العائم (+) في الصفحة الرئيسية.',
      );
    }

    return AnimationLimiter(
      child: ListView.builder(
        padding: const EdgeInsets.all(8.0),
        itemCount: _files!.length,
        itemBuilder: (context, index) {
          final file = _files![index];
          final localPath = file['local_path'] as String;
          final isPdf = localPath.toLowerCase().endsWith('.pdf');

          return AnimationConfiguration.staggeredList(
            position: index,
            duration: const Duration(milliseconds: 400),
            child: SlideAnimation(
              verticalOffset: 50.0,
              child: FadeInAnimation(
                child: Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  elevation: 3,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 8.0,
                      horizontal: 16.0,
                    ),
                    leading: Icon(
                      isPdf ? Icons.picture_as_pdf : Icons.image_outlined,
                      color: isPdf
                          ? Colors.red.shade400
                          : Colors.green.shade400,
                      size: 40,
                    ),
                    title: Text(
                      file['file_name'] ?? 'بدون عنوان',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      file['note'] ?? 'لا توجد ملاحظات',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => _openFile(localPath), // تمرير المسار المحلي
                    trailing: Row(
                      mainAxisSize: MainAxisSize
                          .min, // لجعل الـ Row يأخذ أصغر مساحة ممكنة
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.edit_outlined,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          tooltip: 'تعديل',
                          onPressed: () async {
                            // الانتقال إلى شاشة التعديل وانتظار النتيجة
                            final result = await Navigator.of(context)
                                .push<bool>(
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        EditFileScreen(fileData: file),
                                  ),
                                );
                            // إذا عاد بنتيجة 'true'، قم بتحديث القائمة
                            if (result == true && mounted) {
                              _fetchFiles();
                            }
                          },
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            color: Colors.red.shade700,
                          ),
                          tooltip: 'حذف',
                          onPressed: () => _deleteFile(file),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
