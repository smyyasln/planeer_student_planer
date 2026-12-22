import 'package:flutter/material.dart';
import '../models/assignment.dart';
import '../models/course.dart';

class HomeScreen extends StatelessWidget {
  final List<Course> courses;
  final List<Assignment> assignments;
  final DateTime? referenceDate;

  static const List<String> _turkishMonths = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  const HomeScreen({
    super.key,
    required this.courses,
    required this.assignments,
    this.referenceDate,
  });

  // Saat, dakika ve yaz/kış saati farklarından kaynaklanan hataları önlemek için
  // yalnızca takvim gününü UTC olarak alır.
  DateTime _utcDateOnly(DateTime date) {
    return DateTime.utc(date.year, date.month, date.day);
  }

  String _formatTurkishDate(DateTime date) {
    final String monthName = _turkishMonths[date.month - 1];
    return '${date.day} $monthName ${date.year}';
  }

  int _calculateRemainingDays(DateTime dueDate, DateTime todayUtc) {
    return _utcDateOnly(dueDate).difference(todayUtc).inDays;
  }

  String _formatRemainingDaysLabel(int remainingDays) {
    if (remainingDays > 0) {
      return '($remainingDays gün kaldı)';
    } else if (remainingDays == 0) {
      return '(Bugün teslim)';
    } else {
      return '(${remainingDays.abs()} gün gecikti)';
    }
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

    final DateTime todayUtc = _utcDateOnly(referenceDate ?? DateTime.now());

    // Yalnızca tamamlanmamış ödevleri al ve teslim tarihine göre en yakından uzağa sırala
    final List<Assignment> upcomingAssignments = assignments
        .where((assignment) => !assignment.isCompleted)
        .toList();

    upcomingAssignments.sort((a, b) {
      return _utcDateOnly(a.dueDate).compareTo(_utcDateOnly(b.dueDate));
    });

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        // Hoş geldiniz mesajı kartı
        Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10.0),
                  child: Image.asset(
                    'assets/images/planer_logo.png',
                    width: 42,
                    height: 42,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Planer\'e Hoş Geldiniz',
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

        // İstatistik kartları (2x2 esnek yerleşim)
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

        // Yaklaşan Ödevler başlığı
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

        // Yaklaşan Ödevler listesi veya boş durum bilgilendirmesi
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
            final int remainingDays = _calculateRemainingDays(
              assignment.dueDate,
              todayUtc,
            );
            final bool isOverdue = remainingDays < 0;
            final String courseName = _getCourseName(assignment.courseId);
            final String dateWithRemaining =
                '${_formatTurkishDate(assignment.dueDate)} '
                '${_formatRemainingDaysLabel(remainingDays)}';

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
                            dateWithRemaining,
                            maxLines: 2,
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
