import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/assignment.dart';
import '../models/course.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static const String databaseName = 'ders_takip.db';
  static const int databaseVersion = 1;

  static const String tableCourses = 'courses';
  static const String tableAssignments = 'assignments';

  static Database? _database;
  static String? _customDatabasePath;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final String dbPath;
    if (_customDatabasePath != null) {
      dbPath = _customDatabasePath!;
    } else {
      final String databasesDir = await getDatabasesPath();
      dbPath = join(databasesDir, databaseName);
    }

    return openDatabase(
      dbPath,
      version: databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      singleInstance: _customDatabasePath != inMemoryDatabasePath,
    );
  }

  Future<void> _onConfigure(Database db) async {
    // SQLite varsayılan olarak kapalı tuttuğu yabancı anahtar kısıtlarını etkinleştirir
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableCourses (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        code TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableAssignments (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        course_id TEXT NOT NULL,
        due_date TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (course_id) REFERENCES $tableCourses (id) ON DELETE CASCADE
      )
    ''');
  }

  // -------------------- DERS (COURSE) CRUD METOTLARI --------------------

  Future<int> insertCourse(Course course) async {
    try {
      final Database db = await database;
      return await db.insert(
        tableCourses,
        course.toMap(),
        // ConflictAlgorithm.replace kullanılmaz; çünkü replace eski satırı silip
        // ON DELETE CASCADE ile derse bağlı ödevlerin silinmesine yol açar.
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    } on DatabaseException catch (e) {
      debugPrint('Ders ekleme veritabanı hatası: $e');
      rethrow;
    }
  }

  Future<List<Course>> getCourses() async {
    try {
      final Database db = await database;
      final List<Map<String, dynamic>> rows = await db.query(tableCourses);
      return rows.map((row) => Course.fromMap(row)).toList();
    } on DatabaseException catch (e) {
      debugPrint('Dersleri listeleme veritabanı hatası: $e');
      rethrow;
    }
  }

  Future<int> updateCourse(Course course) async {
    try {
      final Database db = await database;
      return await db.update(
        tableCourses,
        course.toMap(),
        where: 'id = ?',
        whereArgs: [course.id],
      );
    } on DatabaseException catch (e) {
      debugPrint('Ders güncelleme veritabanı hatası: $e');
      rethrow;
    }
  }

  Future<int> deleteCourse(String id) async {
    try {
      final Database db = await database;
      return await db.delete(
        tableCourses,
        where: 'id = ?',
        whereArgs: [id],
      );
    } on DatabaseException catch (e) {
      debugPrint('Ders silme veritabanı hatası: $e');
      rethrow;
    }
  }

  // -------------------- ODEV (ASSIGNMENT) CRUD METOTLARI --------------------

  Future<int> insertAssignment(Assignment assignment) async {
    try {
      final Database db = await database;
      return await db.insert(
        tableAssignments,
        assignment.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    } on DatabaseException catch (e) {
      debugPrint('Ödev ekleme veritabanı hatası: $e');
      rethrow;
    }
  }

  Future<List<Assignment>> getAssignments() async {
    try {
      final Database db = await database;
      final List<Map<String, dynamic>> rows = await db.query(tableAssignments);
      return rows.map((row) => Assignment.fromMap(row)).toList();
    } on DatabaseException catch (e) {
      debugPrint('Ödevleri listeleme veritabanı hatası: $e');
      rethrow;
    }
  }

  Future<int> updateAssignment(Assignment assignment) async {
    try {
      final Database db = await database;
      return await db.update(
        tableAssignments,
        assignment.toMap(),
        where: 'id = ?',
        whereArgs: [assignment.id],
      );
    } on DatabaseException catch (e) {
      debugPrint('Ödev güncelleme veritabanı hatası: $e');
      rethrow;
    }
  }

  Future<int> deleteAssignment(String id) async {
    try {
      final Database db = await database;
      return await db.delete(
        tableAssignments,
        where: 'id = ?',
        whereArgs: [id],
      );
    } on DatabaseException catch (e) {
      debugPrint('Ödev silme veritabanı hatası: $e');
      rethrow;
    }
  }

  // Test ortamında bellek içi (in-memory) veritabanı kullanabilmek veya sıfırlamak için yardımcı metot
  Future<void> setCustomDatabasePath(String? path) async {
    await close();
    _customDatabasePath = path;
  }

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
