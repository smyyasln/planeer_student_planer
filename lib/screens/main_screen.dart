import 'package:flutter/material.dart';
import '../models/assignment.dart';
import '../models/course.dart';
import 'assignments_screen.dart';
import 'courses_screen.dart';
import 'home_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  // Uygulama çalıştığı sürece bellekte tutulacak ortak veri listeleri
  final List<Course> _courses = [];
  final List<Assignment> _assignments = [];

  void _onTabTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _addCourse(Course course) {
    setState(() {
      _courses.add(course);
    });
  }

  void _deleteCourse(String courseId) {
    setState(() {
      _courses.removeWhere((course) => course.id == courseId);
      // Silinen derse ait ödevleri de ortak listeden temizle
      _assignments.removeWhere((assignment) => assignment.courseId == courseId);
    });
  }

  void _addAssignment(Assignment assignment) {
    setState(() {
      _assignments.add(assignment);
    });
  }

  void _updateAssignment(Assignment updatedAssignment) {
    setState(() {
      final int index = _assignments.indexWhere(
        (assignment) => assignment.id == updatedAssignment.id,
      );
      if (index != -1) {
        _assignments[index] = updatedAssignment;
      }
    });
  }

  void _deleteAssignment(String assignmentId) {
    setState(() {
      _assignments.removeWhere((assignment) => assignment.id == assignmentId);
    });
  }

  void _toggleAssignmentComplete(String assignmentId) {
    setState(() {
      final int index = _assignments.indexWhere(
        (assignment) => assignment.id == assignmentId,
      );
      if (index != -1) {
        _assignments[index].isCompleted = !_assignments[index].isCompleted;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const List<String> titles = [
      'Ana Sayfa',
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
