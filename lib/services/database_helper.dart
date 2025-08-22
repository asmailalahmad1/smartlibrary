// lib/services/database_helper.dart
import 'package:sqflite/sqflite.dart';

import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('smartlibrary.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    // عند تغيير بنية الجدول، يجب زيادة رقم الإصدار (version)
    // ولكن بما أننا سنطلب منك مسح بيانات التطبيق، يمكننا إبقاؤه 1 حاليًا.
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supabase_id TEXT,
        name TEXT NOT NULL UNIQUE,
        icon_name TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE files (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supabase_id TEXT,
        file_name TEXT NOT NULL,
        local_path TEXT NOT NULL,
        file_url TEXT,
        note TEXT,
        category TEXT NOT NULL,
        created_at TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  // ========== عمليات التصنيفات (Categories) ==========
  Future<int> insertCategory(Map<String, dynamic> row) async =>
      (await instance.database).insert('categories', row);

  Future<List<Map<String, dynamic>>> getCategories() async =>
      (await instance.database).query(
        'categories',
        where: 'is_deleted = ?',
        whereArgs: [0],
        orderBy: 'id ASC',
      );

  // lib/services/database_helper.dart
  Future<List<Map<String, dynamic>>> getUnsyncedCategories() async =>
      (await instance.database).query(
        'categories',
        where: 'is_synced = ?',
        whereArgs: [0],
      );
  // lib/services/database_helper.dart

  // ... (داخل كلاس DatabaseHelper)
  // lib/services/database_helper.dart

  // ... (داخل كلاس DatabaseHelper)

  // ============ دالة جديدة لتعديل الملف ============
  Future<int> updateFile(
    int id,
    String newName,
    String newNote,
    String newCategory,
  ) async {
    final db = await instance.database;
    return await db.update(
      'files',
      {
        'file_name': newName,
        'note': newNote,
        'category': newCategory,
        'is_synced': 0, // مهم جدًا: نضع علامة "لم تتم المزامنة" بعد التعديل
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  // ===============================================

  // ...
  // ============ أضف هذه النسخة الكاملة والصحيحة ============
  Future<void> updateCategory(
    int id,
    String newName,
    String newIconName,
  ) async {
    final db = await instance.database;

    // الخطوة 1: احصل على اسم التصنيف القديم قبل تحديثه
    final List<Map<String, dynamic>> oldCategoryList = await db.query(
      'categories',
      columns: ['name'],
      where: 'id = ?',
      whereArgs: [id],
    );

    // تأكد من أن التصنيف موجود قبل المتابعة
    if (oldCategoryList.isEmpty) {
      print("Error: Category with ID $id not found.");
      return;
    }
    final oldName = oldCategoryList.first['name'] as String;

    // الخطوة 2: قم بتحديث الصف في جدول "categories"
    await db.update(
      'categories',
      {
        'name': newName,
        'icon_name': newIconName,
        'is_synced': 0, // مهم: ضع علامة "لم تتم المزامنة"
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    // الخطوة 3 (الأهم): قم بتحديث كل الملفات المرتبطة بالاسم القديم
    // لتشير إلى الاسم الجديد
    if (oldName != newName) {
      await db.update(
        'files',
        {'category': newName},
        where: 'category = ?',
        whereArgs: [oldName],
      );
    }
  }

  // =======================================================
  Future<List<Map<String, dynamic>>> getDeletedCategories() async =>
      (await instance.database).query(
        'categories',
        where: 'is_deleted = ? AND is_synced = ?',
        whereArgs: [1, 0],
      );

  Future<int> updateCategorySyncStatus(int id, String supabaseId) async =>
      (await instance.database).update(
        'categories',
        {'is_synced': 1, 'supabase_id': supabaseId},
        where: 'id = ?',
        whereArgs: [id],
      );

  Future<int> markCategoryAsDeleted(int id) async =>
      (await instance.database).update(
        'categories',
        {'is_deleted': 1, 'is_synced': 0},
        where: 'id = ?',
        whereArgs: [id],
      );

  // تعديل 1: إضافة دالة الحذف النهائي للتصنيف
  Future<int> deleteCategory(int id) async => (await instance.database).delete(
    'categories',
    where: 'id = ?',
    whereArgs: [id],
  );

  // ========== عمليات الملفات (Files) ==========
  Future<int> insertFile(Map<String, dynamic> row) async =>
      (await instance.database).insert('files', row);

  Future<List<Map<String, dynamic>>> getFilesForCategory(
    String categoryName,
  ) async => (await instance.database).query(
    'files',
    where: 'category = ? AND is_deleted = ?',
    whereArgs: [categoryName, 0],
    orderBy: 'id DESC',
  );

  // تعديل 2: إضافة دالة لجلب كل الملفات (تحتاجها خدمة المزامنة)
  Future<List<Map<String, dynamic>>> getAllFiles() async =>
      (await instance.database).query('files');

  // lib/services/database_helper.dart
  Future<List<Map<String, dynamic>>> getUnsyncedFiles() async =>
      (await instance.database).query(
        'files',
        where: 'is_synced = ?',
        whereArgs: [0],
      );
  // lib/services/database_helper.dart

  // ... (داخل كلاس DatabaseHelper)

  // ========== دالة جديدة للبحث في الملفات ==========
  Future<List<Map<String, dynamic>>> searchFiles(String query) async {
    final db = await instance.database;
    if (query.isEmpty) {
      return []; // أرجع قائمة فارغة إذا كان البحث فارغًا
    }

    // استخدم LIKE للبحث عن أي ملف يحتوي على النص في اسمه أو ملاحظاته
    return await db.query(
      'files',
      where: '(file_name LIKE ? OR note LIKE ?) AND is_deleted = ?',
      whereArgs: ['%$query%', '%$query%', 0], // % هي حرف بدل (wildcard)
    );
  }

  // ...
  Future<List<Map<String, dynamic>>> getDeletedFiles() async =>
      (await instance.database).query(
        'files',
        where: 'is_deleted = ? AND is_synced = ?',
        whereArgs: [1, 0],
      );

  Future<int> updateFileSyncStatus(
    int id,
    String supabaseId,
    String fileUrl,
  ) async => (await instance.database).update(
    'files',
    {'is_synced': 1, 'supabase_id': supabaseId, 'file_url': fileUrl},
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<int> markFileAsDeleted(int id) async =>
      (await instance.database).update(
        'files',
        {'is_deleted': 1, 'is_synced': 0},
        where: 'id = ?',
        whereArgs: [id],
      );

  Future<int> deleteFile(int id) async => (await instance.database).delete(
    'files',
    where: 'id = ?',
    whereArgs: [id],
  );

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
