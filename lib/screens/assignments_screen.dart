import 'dart:async';
import 'package:flutter/material.dart';
import '../models/assignment.dart';
import '../models/course.dart';

class AssignmentsScreen extends StatelessWidget {
  final List<Course> courses;
  final List<Assignment> assignments;
  final FutureOr<void> Function(Assignment assignment) onAddAssignment;
  final FutureOr<void> Function(Assignment updatedAssignment)
  onUpdateAssignment;
  final FutureOr<void> Function(String assignmentId) onDeleteAssignment;
  final FutureOr<void> Function(String assignmentId) onToggleComplete;

  const AssignmentsScreen({
    super.key,
    required this.courses,
    required this.assignments,
    required this.onAddAssignment,
    required this.onUpdateAssignment,
    required this.onDeleteAssignment,
    required this.onToggleComplete,
  });

  String _formatDate(DateTime date) {
    final String day = date.day.toString().padLeft(2, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String year = date.year.toString();
    return '$day.$month.$year';
  }

  String _getCourseName(String courseId) {
    for (final Course course in courses) {
      if (course.id == courseId) {
        return course.name;
      }
    }
    return 'Bilinmeyen Ders';
  }

  void _showNoCourseDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Ders Bulunamadı'),
          content: const Text(
            'Ödev ekleyebilmek için önce Derslerim sekmesinden en az bir ders eklemelisiniz.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tamam'),
            ),
          ],
        );
      },
    );
  }

  void _showAssignmentFormDialog(
    BuildContext context, {
    Assignment? existingAssignment,
  }) {
    if (courses.isEmpty) {
      _showNoCourseDialog(context);
      return;
    }

    final bool isEditing = existingAssignment != null;
    final TextEditingController titleController = TextEditingController(
      text: existingAssignment?.title ?? '',
    );

    String? selectedCourseId;
    if (isEditing &&
        courses.any((course) => course.id == existingAssignment.courseId)) {
      selectedCourseId = existingAssignment.courseId;
    }

    final DateTime now = DateTime.now();
    DateTime selectedDate =
        existingAssignment?.dueDate ?? DateTime(now.year, now.month, now.day);

    String? titleError;
    String? courseError;
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Ödevi Düzenle' : 'Yeni Ödev Ekle'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: titleController,
                      keyboardType: TextInputType.text,
                      textCapitalization: TextCapitalization.none,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: 'Ödev Başlığı',
                        hintText: 'Örn: Öğrenci İşleri Otomasyonu',
                        errorText: titleError,
                      ),
                    ),
                    const SizedBox(height: 16),
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Ders Seçimi',
                        errorText: courseError,
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedCourseId,
                          isExpanded: true,
                          hint: const Text('Ders seçiniz'),
                          items: courses.map((Course course) {
                            return DropdownMenuItem<String>(
                              value: course.id,
                              child: Text(
                                '${course.name} (${course.code})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            setDialogState(() {
                              selectedCourseId = newValue;
                              courseError = null;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Teslim: ${_formatDate(selectedDate)}',
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final int minYear = selectedDate.year < now.year - 1
                                ? selectedDate.year
                                : now.year - 1;
                            final DateTime? pickedDate = await showDatePicker(
                              context: dialogContext,
                              initialDate: selectedDate,
                              firstDate: DateTime(minYear, 1, 1),
                              lastDate: DateTime(now.year + 5, 12, 31),
                            );
                            if (pickedDate != null) {
                              setDialogState(() {
                                selectedDate = pickedDate;
                              });
                            }
                          },
                          icon: const Icon(Icons.calendar_today, size: 18),
                          label: const Text('Tarih Seç'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('İptal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (isSubmitting) return;

                    final String title = titleController.text.trim();

                    if (title.isEmpty || selectedCourseId == null) {
                      setDialogState(() {
                        titleError = title.isEmpty
                            ? 'Ödev başlığı boş bırakılamaz.'
                            : null;
                        courseError = selectedCourseId == null
                            ? 'Lütfen bir ders seçin.'
                            : null;
                      });
                      return;
                    }

                    isSubmitting = true;
                    if (isEditing) {
                      final Assignment updatedAssignment = Assignment(
                        id: existingAssignment.id,
                        title: title,
                        courseId: selectedCourseId!,
                        dueDate: selectedDate,
                        isCompleted: existingAssignment.isCompleted,
                      );
                      await onUpdateAssignment(updatedAssignment);
                    } else {
                      final Assignment newAssignment = Assignment(
                        id: DateTime.now().microsecondsSinceEpoch.toString(),
                        title: title,
                        courseId: selectedCourseId!,
                        dueDate: selectedDate,
                      );
                      await onAddAssignment(newAssignment);
                    }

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

  void _showDeleteConfirmDialog(BuildContext context, Assignment assignment) {
    bool isDeleting = false;
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Ödevi Sil'),
          content: Text(
            '"${assignment.title}" başlıklı ödevi silmek istediğinize emin misiniz?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (isDeleting) return;
                isDeleting = true;
                await onDeleteAssignment(assignment.id);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              },
              child: const Text('Sil'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: assignments.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  courses.isEmpty
                      ? 'Henüz eklenmiş bir ödev bulunmuyor.\n'
                            'Ödev eklemek için önce Derslerim sekmesinden bir ders ekleyin.'
                      : 'Henüz eklenmiş bir ödev bulunmuyor.\n'
                            'Yeni Ödev Ekle butonuna basarak ödev ekleyebilirsiniz.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 80.0),
              itemCount: assignments.length,
              itemBuilder: (context, index) {
                final Assignment assignment = assignments[index];
                final String courseName = _getCourseName(assignment.courseId);
                final bool completed = assignment.isCompleted;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10.0),
                  color: completed
                      ? Theme.of(context).colorScheme.surfaceContainerHighest
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 10.0,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: completed,
                          onChanged: (_) => onToggleComplete(assignment.id),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                assignment.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  decoration: completed
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                  color: completed
                                      ? Colors.grey.shade600
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Ders: $courseName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Teslim Tarihi: ${_formatDate(assignment.dueDate)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8.0,
                                  vertical: 3.0,
                                ),
                                decoration: BoxDecoration(
                                  color: completed
                                      ? Colors.green.shade100
                                      : Colors.amber.shade100,
                                  borderRadius: BorderRadius.circular(12.0),
                                ),
                                child: Text(
                                  completed ? 'Tamamlandı' : 'Bekliyor',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: completed
                                        ? Colors.green.shade800
                                        : Colors.amber.shade900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: 'Ödevi Düzenle',
                          onPressed: () => _showAssignmentFormDialog(
                            context,
                            existingAssignment: assignment,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          tooltip: 'Ödevi Sil',
                          onPressed: () =>
                              _showDeleteConfirmDialog(context, assignment),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAssignmentFormDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Yeni Ödev Ekle'),
      ),
    );
  }
}
