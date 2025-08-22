// lib/screens/image_viewer_page.dart
import 'dart:io';
import 'package:flutter/material.dart';

class ImageViewerPage extends StatelessWidget {
  final String path;
  final bool isLocal;

  const ImageViewerPage({
    super.key,
    required this.path,
    this.isLocal = false, // القيمة الافتراضية هي false (صورة من النت)
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.black,
      body: Center(
        child: InteractiveViewer(
          panEnabled: false,
          boundaryMargin: const EdgeInsets.all(80),
          minScale: 0.5,
          maxScale: 4,
          // ======== تعديل: اختر الويدجت المناسبة بناءً على نوع الصورة ========
          child: isLocal
              ? Image.file(
                  File(path), // اعرض الصورة من ملف محلي
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Text(
                        'فشل عرض الصورة المحلية',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  },
                )
              : Image.network(
                  path, // اعرض الصورة من رابط إنترنت
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(child: CircularProgressIndicator());
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Text(
                        'فشل تحميل الصورة',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  },
                ),
          // =============================================================
        ),
      ),
    );
  }
}
