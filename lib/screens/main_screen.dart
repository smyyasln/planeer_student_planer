import 'package:flutter/material.dart';
import '../models/assignment.dart';
import '../models/course.dart';
import '../services/database_helper.dart';
import 'assignments_screen.dart';
import 'courses_screen.dart';
import 'home_screen.dart';

class MainScreen extends StatefulWidget {
  final DatabaseHelper? databaseHelper;

  const MainScreen({
    super.key,
    this.databaseHelper,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  bool _isLoading = true;
  bool _isInitialLoadRunning = false;

  // Veritabanıyla senkronize tutulan bellek içi ortak listeler
  final List<Course> _courses = [];
  final List<Assignment> _assignments = [];

  // Ardışık veritabanı işlemlerinin birbirini ezmesini önleyen sıralı işlem zinciri
  Future<void> _operationChain = Future<void>.value();

  DatabaseHelper get _dbHelper =>
      widget.databaseHelper ?? DatabaseHelper.instance;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _enqueueOperation(Future<void> Function() action) {
    final Future<void> next = _operationChain.then((_) => action());
    _operationChain = next.catchError((_) {});
    return next;
  }

  void _showDatabaseError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  Future<void> _loadInitialData() async {
    if (_isInitialLoadRunning) return;
    _isInitialLoadRunning = true;

    await _enqueueOperation(() async {
      try {
        final List<Course> loadedCourses = await _dbHelper.getCourses();
        final List<Assignment> loadedAssignments =
            await _dbHelper.getAssignments();

        if (!mounted) return;
        setState(() {
          _courses
            ..clear()
            ..addAll(loadedCourses);
          _assignments
            ..clear()
            ..addAll(loadedAssignments);
          _isLoading = false;
        });
      } catch (e) {
        debugPrint('Başlangıç verileri yüklenirken hata oluştu: $e');
        if (!mounted) return;
        setState(() {
          _isLoading = false;
        });
        _showDatabaseError('Veriler yüklenirken bir hata oluştu.');
      } finally {
        _isInitialLoadRunning = false;
      }
    });
  }

  void _onTabTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _addCourse(Course course) {
    return _enqueueOperation(() async {
      try {
        await _dbHelper.insertCourse(course);
        if (!mounted) return;
        setState(() {
          _courses.add(course);
        });
      } catch (e) {
        debugPrint('Ders eklenirken veritabanı hatası: $e');
        _showDatabaseError('Ders kaydedilirken bir hata oluştu.');
      }
    });
  }

  Future<void> _deleteCourse(String courseId) {
    return _enqueueOperation(() async {
      try {
        // ON DELETE CASCADE sayesinde bağlı ödevler SQLite'tan da otomatik silinir
        await _dbHelper.deleteCourse(courseId);
        if (!mounted) return;
        setState(() {
          _courses.removeWhere((course) => course.id == courseId);
          _assignments.removeWhere(
            (assignment) => assignment.courseId == courseId,
          );
        });
      } catch (e) {
        debugPrint('Ders silinirken veritabanı hatası: $e');
        _showDatabaseError('Ders silinirken bir hata oluştu.');
      }
    });
  }

  Future<void> _addAssignment(Assignment assignment) {
    return _enqueueOperation(() async {
      try {
        await _dbHelper.insertAssignment(assignment);
        if (!mounted) return;
        setState(() {
          _assignments.add(assignment);
        });
      } catch (e) {
        debugPrint('Ödev eklenirken veritabanı hatası: $e');
        _showDatabaseError('Ödev kaydedilirken bir hata oluştu.');
      }
    });
  }

  Future<void> _updateAssignment(Assignment updatedAssignment) {
    return _enqueueOperation(() async {
      try {
        await _dbHelper.updateAssignment(updatedAssignment);
        if (!mounted) return;
        setState(() {
          final int index = _assignments.indexWhere(
            (assignment) => assignment.id == updatedAssignment.id,
          );
          if (index != -1) {
            _assignments[index] = updatedAssignment;
          }
        });
      } catch (e) {
        debugPrint('Ödev güncellenirken veritabanı hatası: $e');
        _showDatabaseError('Ödev güncellenirken bir hata oluştu.');
      }
    });
  }

  Future<void> _deleteAssignment(String assignmentId) {
    return _enqueueOperation(() async {
      try {
        await _dbHelper.deleteAssignment(assignmentId);
        if (!mounted) return;
        setState(() {
          _assignments.removeWhere(
            (assignment) => assignment.id == assignmentId,
          );
        });
      } catch (e) {
        debugPrint('Ödev silinirken veritabanı hatası: $e');
        _showDatabaseError('Ödev silinirken bir hata oluştu.');
      }
    });
  }

  Future<void> _toggleAssignmentComplete(String assignmentId) {
    return _enqueueOperation(() async {
      final int index = _assignments.indexWhere(
        (assignment) => assignment.id == assignmentId,
      );
      if (index == -1) return;

      final Assignment current = _assignments[index];
      // Veritabanı işlemi başarılı olmadan RAM'deki nesneyi değiştirmemek için yeni kopya oluşturulur
      final Assignment toggled = Assignment(
        id: current.id,
        title: current.title,
        courseId: current.courseId,
        dueDate: current.dueDate,
        isCompleted: !current.isCompleted,
      );

      try {
        await _dbHelper.updateAssignment(toggled);
        if (!mounted) return;
        setState(() {
          _assignments[index] = toggled;
        });
      } catch (e) {
        debugPrint('Ödev durumu güncellenirken veritabanı hatası: $e');
        _showDatabaseError('Ödev durumu güncellenirken bir hata oluştu.');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Planer'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    const List<String> titles = [
      'Planer',
      'Derslerim',
      'Ödevlerim',
    ];

    final List<Widget> screens = [
      HomeScreen(
        courses: _courses,
        assignments: _assignments,
      ),
      CoursesScreen(
        courses: _courses,
        onAddCourse: _addCourse,
        onDeleteCourse: _deleteCourse,
      ),
      AssignmentsScreen(
        courses: _courses,
        assignments: _assignments,
        onAddAssignment: _addAssignment,
        onUpdateAssignment: _updateAssignment,
        onDeleteAssignment: _deleteAssignment,
        onToggleComplete: _toggleAssignmentComplete,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
      ),
      body: screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onTabTapped,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Ana Sayfa',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book),
            label: 'Derslerim',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment),
            label: 'Ödevlerim',
          ),
        ],
      ),
    );
  }
}
