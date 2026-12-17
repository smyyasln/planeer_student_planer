import 'package:flutter/material.dart';
import '../models/course.dart';

class CoursesScreen extends StatelessWidget {
  final List<Course> courses;
  final void Function(Course course) onAddCourse;
  final void Function(String courseId) onDeleteCourse;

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
                      decoration: InputDecoration(
                        labelText: 'Ders Adı',
                        hintText: 'Örn: Mobil Programlama',
                        errorText: nameError,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: codeController,
                      decoration: InputDecoration(
                        labelText: 'Ders Kodu',
                        hintText: 'Örn: BLM305',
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
                  onPressed: () {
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

                    final Course newCourse = Course(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      name: name,
                      code: code,
                    );

                    onAddCourse(newCourse);
                    Navigator.pop(dialogContext);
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
                      onPressed: () => onDeleteCourse(course.id),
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
