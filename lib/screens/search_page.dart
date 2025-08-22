// lib/screens/search_page.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:smartlibrary/screens/image_viewer_page.dart';
import 'package:smartlibrary/screens/pdf_viewer_page.dart';
import 'package:smartlibrary/services/database_helper.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // أضف مستمعًا ليتم البحث تلقائيًا عند كل تغيير في النص
    _searchController.addListener(() {
      _performSearch(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _results = [];
      });
      return;
    }
    setState(() {
      _isLoading = true;
    });
    final resultsFromDb = await DatabaseHelper.instance.searchFiles(query);
    setState(() {
      _results = resultsFromDb;
      _isLoading = false;
    });
  }

  // دالة لفتح الملفات (مشابهة لتلك الموجودة في FilesListPage)
  Future<void> _openFile(String localPath) async {
    final file = File(localPath);
    if (!await file.exists()) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('خطأ: الملف غير موجود!'),
            backgroundColor: Colors.red,
          ),
        );
      return;
    }
    final isPdf = localPath.toLowerCase().endsWith('.pdf');
    if (isPdf) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PdfViewerPage(filePath: localPath),
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => ImageViewerPage(path: localPath, isLocal: true),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // شريط البحث المدمج في AppBar
        title: TextField(
          controller: _searchController,
          autofocus: true, // لفتح لوحة المفاتيح تلقائيًا
          decoration: InputDecoration(
            hintText: 'ابحث في الملفات والملاحظات...',
            border: InputBorder.none,
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.8)),
          ),
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              _searchController.clear();
            },
          ),
        ],
      ),
      body: _buildResultsBody(),
    );
  }

  Widget _buildResultsBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // إذا كان البحث فارغًا، أظهر رسالة
    if (_searchController.text.isEmpty) {
      return const Center(
        child: Text(
          'ابدأ بالكتابة للبحث.',
          style: TextStyle(color: Colors.grey, fontSize: 18),
        ),
      );
    }

    // إذا لم تكن هناك نتائج
    if (_results.isEmpty) {
      return const Center(
        child: Text(
          'لا توجد نتائج مطابقة.',
          style: TextStyle(color: Colors.grey, fontSize: 18),
        ),
      );
    }

    // عرض النتائج
    // lib/screens/search_page.dart

    // ... (داخل دالة _buildResultsBody)

    // عرض النتائج
    return ListView.builder(
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final file = _results[index];
        final localPath = file['local_path'] as String;
        final isPdf = localPath.toLowerCase().endsWith('.pdf');

        // جلب اسم التصنيف
        final categoryName = file['category'] as String;

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            leading: Icon(
              isPdf ? Icons.picture_as_pdf : Icons.image_outlined,
              color: isPdf ? Colors.red.shade400 : Colors.green.shade400,
            ),
            title: Text(
              file['file_name'],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            // ======== التعديل هنا لعرض التصنيف ========
            subtitle: Row(
              children: [
                // أيقونة صغيرة للتصنيف
                Icon(
                  Icons.folder_open_outlined,
                  size: 16,
                  color: Theme.of(context).colorScheme.secondary,
                ),
                const SizedBox(width: 4),
                // اسم التصنيف
                Text(
                  categoryName,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                ),
              ],
            ),
            // ============================================
            onTap: () => _openFile(localPath),
          ),
        );
      },
    );
  }
}
