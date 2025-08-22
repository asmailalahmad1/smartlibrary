// lib/screens/add_file_screen.dart

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smartlibrary/providers/sync_provider.dart';
import 'package:smartlibrary/services/database_helper.dart';
import 'package:smartlibrary/services/sync_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class AddFileScreen extends StatefulWidget {
  const AddFileScreen({super.key});

  @override
  State<AddFileScreen> createState() => _AddFileScreenState();
}

class _AddFileScreenState extends State<AddFileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  String? _selectedCategory;
  File? _selectedFile;
  bool _isLoading = false;

  List<Map<String, dynamic>>? _categories;
  bool _isCategoriesLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchLocalCategories();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _fetchLocalCategories() async {
    try {
      final localCategories = await DatabaseHelper.instance.getCategories();
      if (mounted) {
        setState(() {
          _categories = localCategories;
          _isCategoriesLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل جلب التصنيفات المحلية: $e'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isCategoriesLoading = false);
      }
    }
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'png', 'jpeg'],
    );
    if (result != null && result.files.single.path != null) {
      setState(() {
        _selectedFile = File(result.files.single.path!);
      });
    }
  }

  // ============== الدالة الكاملة والمُصححة هنا ==============
  Future<void> _saveFileLocally() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_selectedFile == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('الرجاء اختيار ملف أولاً'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final appDir = await getApplicationDocumentsDirectory();
      final fileExtension = p.extension(_selectedFile!.path);
      final safeFileName =
          '${DateTime.now().millisecondsSinceEpoch}$fileExtension';
      final savedFile = await _selectedFile!.copy(
        '${appDir.path}/$safeFileName',
      );

      await DatabaseHelper.instance.insertFile({
        'file_name': _titleController.text.trim(),
        'local_path': savedFile.path,
        'note': _notesController.text.trim(),
        'category': _selectedCategory,
        'created_at': DateTime.now().toIso8601String(),
        'is_synced': 0,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم حفظ الملف بنجاح على الجهاز!'),
          backgroundColor: Colors.green,
        ),
      );

      // نعود إلى الشاشة السابقة أولاً
      Navigator.of(context).pop();

      // ثم نبدأ المزامنة في الخلفية
      final syncProvider = Provider.of<SyncProvider>(context, listen: false);
      SyncService().syncData(syncProvider);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('فشل حفظ الملف محليًا: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إضافة ملف جديد')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            Card(
              elevation: 2,
              child: InkWell(
                onTap: _pickFile,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: ListTile(
                    leading: Icon(
                      Icons.attach_file,
                      color: Theme.of(context).colorScheme.primary,
                      size: 30,
                    ),
                    title: Text(
                      _selectedFile == null ? 'اختر ملفًا' : 'تم اختيار الملف',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      _selectedFile == null
                          ? 'PDF, JPG, PNG'
                          : p.basename(_selectedFile!.path),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تفاصيل الملف',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'عنوان الملف',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.title),
                      ),
                      validator: (value) =>
                          value!.trim().isEmpty ? 'العنوان مطلوب' : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      decoration: InputDecoration(
                        labelText: 'اختر تصنيف',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.category_outlined),
                        hintText: _isCategoriesLoading
                            ? 'جاري تحميل التصنيفات...'
                            : (_categories == null || _categories!.isEmpty)
                            ? 'الرجاء إضافة تصنيف أولاً'
                            : null,
                      ),
                      items: (_categories ?? []).map((category) {
                        final categoryName = category['name'] as String;
                        return DropdownMenuItem(
                          value: categoryName,
                          child: Text(categoryName),
                        );
                      }).toList(),
                      onChanged: (_categories == null || _categories!.isEmpty)
                          ? null
                          : (value) =>
                                setState(() => _selectedCategory = value),
                      validator: (value) =>
                          value == null ? 'التصنيف مطلوب' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _notesController,
                      decoration: const InputDecoration(
                        labelText: 'ملاحظات (اختياري)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.notes_outlined),
                      ),
                      maxLines: 4,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              icon: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save_alt_outlined),
              label: Text(_isLoading ? 'جاري الحفظ...' : 'حفظ الملف'),
              onPressed: _isLoading ? null : _saveFileLocally,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Cairo',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
