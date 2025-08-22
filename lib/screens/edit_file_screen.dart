// lib/screens/edit_file_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smartlibrary/providers/sync_provider.dart';
import 'package:smartlibrary/services/database_helper.dart';
import 'package:smartlibrary/services/sync_service.dart';
import 'package:path/path.dart' as p;

class EditFileScreen extends StatefulWidget {
  final Map<String, dynamic> fileData;

  const EditFileScreen({super.key, required this.fileData});

  @override
  State<EditFileScreen> createState() => _EditFileScreenState();
}

class _EditFileScreenState extends State<EditFileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _notesController;
  String? _selectedCategory;

  bool _isLoading = false;
  List<Map<String, dynamic>>? _categories;
  bool _isCategoriesLoading = true;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.fileData['file_name'],
    );
    _notesController = TextEditingController(text: widget.fileData['note']);
    _selectedCategory = widget.fileData['category'];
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
            content: Text('فشل جلب التصنيفات: $e'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isCategoriesLoading = false);
      }
    }
  }

  // lib/screens/edit_file_screen.dart

  // ... (داخل كلاس _EditFileScreenState)

  Future<void> _updateFile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final localId = widget.fileData['id'] as int;

      await DatabaseHelper.instance.updateFile(
        localId,
        _titleController.text.trim(),
        _notesController.text.trim(),
        _selectedCategory!,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حفظ التعديلات بنجاح!'),
            backgroundColor: Colors.green,
          ),
        );

        // ============ هذا هو التعديل المطلوب ============
        // الوصول إلى SyncProvider وتمريره إلى خدمة المزامنة
        final syncProvider = Provider.of<SyncProvider>(context, listen: false);
        SyncService().syncData(syncProvider);
        // ===========================================

        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل حفظ التعديلات: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تعديل الملف')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            Card(
              elevation: 2,
              child: ListTile(
                leading: Icon(
                  Icons.description_outlined,
                  color: Theme.of(context).colorScheme.secondary,
                ),
                title: const Text(
                  'اسم الملف',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  p.basename(widget.fileData['local_path']),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ============ هنا تمت إضافة الحقول الناقصة ============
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
                    // حقل العنوان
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
                    // قائمة التصنيفات
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      decoration: InputDecoration(
                        labelText: 'اختر تصنيف',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.category_outlined),
                      ),
                      items: (_categories ?? []).map((category) {
                        final categoryName = category['name'] as String;
                        return DropdownMenuItem(
                          value: categoryName,
                          child: Text(categoryName),
                        );
                      }).toList(),
                      onChanged: (value) =>
                          setState(() => _selectedCategory = value),
                      validator: (value) =>
                          value == null ? 'التصنيف مطلوب' : null,
                    ),
                    const SizedBox(height: 16),
                    // حقل الملاحظات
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

            // ========================================================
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
                  : const Icon(Icons.save),
              label: Text(_isLoading ? 'جاري الحفظ...' : 'حفظ التعديلات'),
              onPressed: _isLoading ? null : _updateFile,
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
