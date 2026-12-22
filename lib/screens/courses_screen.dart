import 'dart:async';
import 'package:flutter/material.dart';
import '../models/course.dart';

class CoursesScreen extends StatelessWidget {
  final List<Course> courses;
  final FutureOr<void> Function(Course course) onAddCourse;
  final FutureOr<void> Function(String courseId) onDeleteCourse;

  const CoursesScreen({
    super.key,
    required this.courses,
    required this.onAddCourse,
    required this.onDeleteCourse,
  });

  void _showAddCourseDialog(BuildContext context) {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController codeController = TextEditingController();
    String? nameError;
    String? codeError;
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Yeni Ders Ekle'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      keyboardType: TextInputType.text,
                      textCapitalization: TextCapitalization.none,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: 'Ders Adı',
                        hintText: 'Örn: İşletim Sistemleri',
                        errorText: nameError,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: codeController,
                      keyboardType: TextInputType.text,
                      textCapitalization: TextCapitalization.none,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: 'Ders Kodu',
                        hintText: 'Örn: İŞL303',
                        errorText: codeError,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('İptal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (isSubmitting) return;

                    final String name = nameController.text.trim();
                    final String code = codeController.text.trim();

                    if (name.isEmpty || code.isEmpty) {
                      setDialogState(() {
                        nameError = name.isEmpty
                            ? 'Ders adı boş bırakılamaz.'
                            : null;
                        codeError = code.isEmpty
                            ? 'Ders kodu boş bırakılamaz.'
                            : null;
                      });
                      return;
                    }

                    isSubmitting = true;
                    final Course newCourse = Course(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      name: name,
                      code: code,
                    );

                    await onAddCourse(newCourse);
                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }
                  },
                  child: const Text('Kaydet'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showDeleteCourseConfirmDialog(BuildContext context, Course course) {
    bool isDeleting = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Dersi Silmek İstiyor Musunuz?'),
              content: const Text(
                'Bu dersi sildiğinizde derse bağlı tüm ödevler de silinecektir. Bu işlem geri alınamaz.',
              ),
              actions: [
                TextButton(
                  onPressed: isDeleting
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Vazgeç'),
                ),
                ElevatedButton(
                  onPressed: isDeleting
                      ? null
                      : () async {
                          setDialogState(() {
                            isDeleting = true;
                          });
                          await onDeleteCourse(course.id);
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                        },
                  child: const Text('Dersi Sil'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: courses.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Text(
                  'Henüz eklenmiş bir ders bulunmuyor.\n'
                  'Sağ alttaki + butonuna basarak ders ekleyebilirsiniz.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12.0),
              itemCount: courses.length,
              itemBuilder: (context, index) {
                final Course course = courses[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10.0),
                  child: ListTile(
                    leading: const Icon(Icons.menu_book),
                    title: Text(
                      course.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      'Ders Kodu: ${course.code}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                      tooltip: 'Dersi Sil',
                      onPressed: () =>
                          _showDeleteCourseConfirmDialog(context, course),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddCourseDialog(context),
        tooltip: 'Yeni Ders Ekle',
        child: const Icon(Icons.add),
      ),
    );
  }
}
