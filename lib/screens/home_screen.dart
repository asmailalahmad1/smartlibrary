// lib/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:provider/provider.dart';
import 'package:smartlibrary/providers/sync_provider.dart';
import 'package:smartlibrary/screens/add_file_screen.dart';
import 'package:smartlibrary/screens/files_list_page.dart';
import 'package:smartlibrary/screens/search_page.dart';
import 'package:smartlibrary/screens/settings_page.dart';
import 'package:smartlibrary/services/database_helper.dart';
import 'package:smartlibrary/services/sync_service.dart';
import 'package:smartlibrary/widgets/empty_state_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>>? _categories;
  bool _isLoading = true;

  final Map<String, IconData> _iconMap = {
    'school': Icons.school_outlined,
    'work': Icons.work_outline,
    'person': Icons.person_outline,
    'receipt': Icons.receipt_long_outlined,
    'home': Icons.home_outlined,
    'favorite': Icons.favorite_border,
    'book': Icons.book_outlined,
    'wallet': Icons.wallet_outlined,
  };

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    await _fetchCategories();
    if (mounted) {
      final syncProvider = Provider.of<SyncProvider>(context, listen: false);
      await SyncService().syncData(syncProvider);
    }
    await _fetchCategories();
  }

  Future<void> _fetchCategories() async {
    final categoriesFromDb = await DatabaseHelper.instance.getCategories();
    if (mounted) {
      setState(() {
        _categories = List<Map<String, dynamic>>.from(categoriesFromDb);
        _isLoading = false;
      });
    }
  }

  Future<void> _addCategory() async {
    final nameController = TextEditingController();
    String selectedIconName = _iconMap.keys.first;

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('إضافة تصنيف جديد'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'اسم التصنيف',
                      ),
                      autofocus: true,
                    ),
                    const SizedBox(height: 20),
                    const Text('اختر أيقونة:'),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.maxFinite,
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8.0,
                        runSpacing: 4.0,
                        children: _iconMap.entries.map((entry) {
                          return IconButton(
                            icon: Icon(entry.value),
                            iconSize: 30,
                            color: selectedIconName == entry.key
                                ? Theme.of(context).colorScheme.primary
                                : Colors.grey.shade600,
                            onPressed: () => setDialogState(
                              () => selectedIconName = entry.key,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('إلغاء'),
                ),
                TextButton(
                  onPressed: () {
                    if (nameController.text.trim().isNotEmpty) {
                      Navigator.of(context).pop({
                        'name': nameController.text.trim(),
                        'icon_name': selectedIconName,
                      });
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('الرجاء إدخال اسم للتصنيف'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text('إضافة'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      try {
        await DatabaseHelper.instance.insertCategory({
          'name': result['name'],
          'icon_name': result['icon_name'],
          'is_synced': 0,
        });
        await _fetchCategories();
        if (mounted) {
          final syncProvider = Provider.of<SyncProvider>(
            context,
            listen: false,
          );
          await SyncService().syncData(syncProvider);
        }
        await _fetchCategories();
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('فشل إضافة التصنيف: $e'),
              backgroundColor: Colors.red,
            ),
          );
      }
    }
  }

  void _showCategoryOptions(
    BuildContext context,
    Map<String, dynamic> category,
  ) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('تعديل التصنيف'),
              onTap: () {
                Navigator.of(ctx).pop();
                _editCategory(category);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: Colors.red.shade700),
              title: Text(
                'حذف التصنيف',
                style: TextStyle(color: Colors.red.shade700),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _deleteCategory(category);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _editCategory(Map<String, dynamic> categoryToEdit) async {
    final nameController = TextEditingController(text: categoryToEdit['name']);
    String selectedIconName = categoryToEdit['icon_name'];
    final localId = categoryToEdit['id'] as int;

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('تعديل التصنيف'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'اسم التصنيف',
                      ),
                      autofocus: true,
                    ),
                    const SizedBox(height: 20),
                    const Text('اختر أيقونة:'),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.maxFinite,
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8.0,
                        runSpacing: 4.0,
                        children: _iconMap.entries.map((entry) {
                          return IconButton(
                            icon: Icon(entry.value),
                            iconSize: 30,
                            color: selectedIconName == entry.key
                                ? Theme.of(context).colorScheme.primary
                                : Colors.grey.shade600,
                            onPressed: () => setDialogState(
                              () => selectedIconName = entry.key,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('إلغاء'),
                ),
                TextButton(
                  onPressed: () {
                    if (nameController.text.trim().isNotEmpty) {
                      Navigator.of(context).pop({
                        'name': nameController.text.trim(),
                        'icon_name': selectedIconName,
                      });
                    }
                  },
                  child: const Text('حفظ التعديلات'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      try {
        await DatabaseHelper.instance.updateCategory(
          localId,
          result['name']!,
          result['icon_name']!,
        );
        await _fetchCategories();
        if (mounted) {
          final syncProvider = Provider.of<SyncProvider>(
            context,
            listen: false,
          );
          await SyncService().syncData(syncProvider);
        }
        await _fetchCategories();
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('فشل تعديل التصنيف: $e'),
              backgroundColor: Colors.red,
            ),
          );
      }
    }
  }

  Future<void> _deleteCategory(Map<String, dynamic> category) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text(
          'هل أنت متأكد من حذف تصنيف "${category['name']}"؟ سيتم حذف جميع الملفات الموجودة بداخله بشكل دائم.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('حذف'),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final localId = category['id'] as int;
      final categoryName = category['name'] as String;
      final filesInCategory = await DatabaseHelper.instance.getFilesForCategory(
        categoryName,
      );
      for (var file in filesInCategory) {
        await DatabaseHelper.instance.markFileAsDeleted(file['id']);
      }
      await DatabaseHelper.instance.markCategoryAsDeleted(localId);
      setState(() {
        _categories!.removeWhere((cat) => cat['id'] == localId);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف التصنيف وملفاته بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
        final syncProvider = Provider.of<SyncProvider>(context, listen: false);
        await SyncService().syncData(syncProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل حذف التصنيف: $e'),
            backgroundColor: Colors.red,
          ),
        );
        _fetchCategories();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final syncProvider = Provider.of<SyncProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('مكتبتي الذكية'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: _buildSyncIcon(syncProvider.status),
          ),
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'بحث',
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (context) => const SearchPage())),
          ),
          IconButton(
            icon: const Icon(Icons.create_new_folder_outlined),
            tooltip: 'إضافة تصنيف',
            onPressed: _addCategory,
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'الإعدادات',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const SettingsPage()),
            ),
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (context) => const AddFileScreen())),
        backgroundColor: Theme.of(context).colorScheme.secondary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildSyncIcon(SyncStatus status) {
    switch (status) {
      case SyncStatus.syncing:
        return const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
        );
      case SyncStatus.success:
        return const Icon(Icons.cloud_done_outlined, color: Colors.white);
      case SyncStatus.failed:
        return const Icon(Icons.cloud_off_outlined, color: Colors.yellowAccent);
      case SyncStatus.idle:
      default:
        return const Icon(Icons.cloud_queue_outlined);
    }
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_categories == null || _categories!.isEmpty) {
      // استخدم الويدجت الجديدة
      return const EmptyStateWidget(
        icon: Icons.create_new_folder_outlined,
        title: 'مكتبتك فارغة',
        message:
            'ابدأ بتنظيم ملفاتك عن طريق إنشاء أول تصنيف لك باستخدام أيقونة المجلد في الأعلى.',
      );
    }

    return AnimationLimiter(
      child: GridView.builder(
        padding: const EdgeInsets.all(16.0),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.2,
        ),
        itemCount: _categories!.length,
        itemBuilder: (context, index) {
          final category = _categories![index];
          final iconData =
              _iconMap[category['icon_name']] ?? Icons.folder_outlined;
          return AnimationConfiguration.staggeredGrid(
            position: index,
            columnCount: 2,
            duration: const Duration(milliseconds: 375),
            child: ScaleAnimation(
              child: FadeInAnimation(
                child: Card(
                  elevation: 5,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) =>
                            FilesListPage(categoryName: category['name']),
                      ),
                    ),
                    onLongPress: () => _showCategoryOptions(context, category),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Theme.of(
                              context,
                            ).colorScheme.primary.withOpacity(0.85),
                            Theme.of(
                              context,
                            ).colorScheme.secondary.withOpacity(0.95),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(iconData, size: 48, color: Colors.white),
                          const SizedBox(height: 10),
                          Text(
                            category['name'],
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  blurRadius: 2.0,
                                  color: Colors.black38,
                                  offset: Offset(1.0, 1.0),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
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
