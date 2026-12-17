import 'package:flutter/material.dart';
import '../models/assignment.dart';
import '../models/course.dart';

class HomeScreen extends StatelessWidget {
  final List<Course> courses;
  final List<Assignment> assignments;
  final DateTime? referenceDate;

  const HomeScreen({
    super.key,
    required this.courses,
    required this.assignments,
    this.referenceDate,
  });

  // Saat bilgisinden kaynaklanabilecek siralama ve gecikme hatalarini onler
  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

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

  Widget _buildStatCard({
    required Key cardKey,
    required String label,
    required int count,
    required IconData icon,
    required Color iconColor,
  }) {
    return Card(
      key: cardKey,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int totalCourses = courses.length;
    final int totalAssignments = assignments.length;
    final int completedCount =
        assignments.where((assignment) => assignment.isCompleted).length;
    final int pendingCount =
        assignments.where((assignment) => !assignment.isCompleted).length;

    final DateTime today = _dateOnly(referenceDate ?? DateTime.now());

    // Yalnizca tamamlanmamis odevleri al ve teslim tarihine gore en yakindan uzaga sirala
    final List<Assignment> upcomingAssignments = assignments
        .where((assignment) => !assignment.isCompleted)
        .toList();

    upcomingAssignments.sort((a, b) {
      return _dateOnly(a.dueDate).compareTo(_dateOnly(b.dueDate));
    });

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        // Hos geldiniz mesaji karti
        Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Icon(
                  Icons.school_outlined,
                  size: 36,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DersTakip\'e Hoş Geldiniz',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color:
                              Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        totalCourses == 0
                            ? 'Henüz ders eklemediniz. Derslerim sekmesinden ders ekleyerek başlayabilirsiniz.'
                            : 'Derslerinizin ve ödevlerinizin güncel durumunu buradan takip edebilirsiniz.',
                        style: TextStyle(
                          fontSize: 13,
                          color:
                              Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Istatistik kartlari (2x2 esnek yerlesim)
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                cardKey: const ValueKey('stat_total_courses'),
                label: 'Toplam Ders',
                count: totalCourses,
                icon: Icons.menu_book,
                iconColor: Colors.indigo,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                cardKey: const ValueKey('stat_total_assignments'),
                label: 'Toplam Ödev',
                count: totalAssignments,
                icon: Icons.assignment_outlined,
                iconColor: Colors.deepPurple,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                cardKey: const ValueKey('stat_pending_assignments'),
                label: 'Bekleyen Ödev',
                count: pendingCount,
                icon: Icons.pending_actions,
                iconColor: Colors.amber.shade800,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                cardKey: const ValueKey('stat_completed_assignments'),
                label: 'Tamamlanan Ödev',
                count: completedCount,
                icon: Icons.check_circle_outline,
                iconColor: Colors.green.shade700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Yaklasan Odevler basligi
        const Row(
          children: [
            Icon(Icons.event_note, size: 22),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Yaklaşan Ödevler',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Yaklasan Odevler listesi veya bos durum bilgilendirmesi
        if (upcomingAssignments.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Text(
                totalAssignments == 0
                    ? 'Henüz yaklaşan bir ödev bulunmuyor.'
                    : 'Tüm ödevlerinizi tamamladınız! Bekleyen ödev bulunmuyor.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15),
              ),
            ),
          )
        else
          ...upcomingAssignments.map((Assignment assignment) {
            final DateTime dueDay = _dateOnly(assignment.dueDate);
            final bool isOverdue = dueDay.isBefore(today);
            final String courseName = _getCourseName(assignment.courseId);

            return Card(
              margin: const EdgeInsets.only(bottom: 10.0),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      isOverdue ? Icons.warning_amber_rounded : Icons.schedule,
                      color: isOverdue ? Colors.red.shade700 : Colors.indigo,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            assignment.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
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
                              color: isOverdue
                                  ? Colors.red.shade700
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 4.0,
                      ),
                      decoration: BoxDecoration(
                        color: isOverdue
                            ? Colors.red.shade100
                            : Colors.amber.shade100,
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      child: Text(
                        isOverdue ? 'Gecikmiş' : 'Bekliyor',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isOverdue
                              ? Colors.red.shade800
                              : Colors.amber.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
