import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/course.dart';
import '../utils/time_utils.dart';

class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'study_management.db');
    return openDatabase(
      path,
      version: 5,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE courses (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            code TEXT NOT NULL,
            teacher TEXT NOT NULL,
            credits INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE tasks (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            deadline TEXT NOT NULL,
            isCompleted INTEGER NOT NULL,
            courseName TEXT,
            completedAt TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE schedules (
            id TEXT PRIMARY KEY,
            courseName TEXT NOT NULL,
            room TEXT NOT NULL,
            startTime TEXT NOT NULL,
            endTime TEXT NOT NULL,
            dayOfWeek INTEGER NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE tasks (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              deadline TEXT NOT NULL,
              isCompleted INTEGER NOT NULL
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE schedules (
              id TEXT PRIMARY KEY,
              courseName TEXT NOT NULL,
              room TEXT NOT NULL,
              startTime TEXT NOT NULL,
              endTime TEXT NOT NULL,
              dayOfWeek INTEGER NOT NULL
            )
          ''');
        }
        if (oldVersion < 4) {
          await db.execute('ALTER TABLE tasks ADD COLUMN courseName TEXT');
        }
        if (oldVersion < 5) {
          await db.execute('ALTER TABLE tasks ADD COLUMN completedAt TEXT');
          // งานที่เสร็จไปแล้วก่อนอัปเดต: เริ่มนับ 7 วันจากตอนนี้
          await db.update(
            'tasks',
            {'completedAt': DateTime.now().toIso8601String()},
            where: 'isCompleted = 1',
          );
          // แปลงเวลาคาบเรียนเก่า ("9:00 AM") เป็นรูปแบบ "09:00"
          final rows = await db.query('schedules');
          for (final r in rows) {
            await db.update(
              'schedules',
              {
                'startTime': normalizeTime(r['startTime'] as String),
                'endTime': normalizeTime(r['endTime'] as String),
              },
              where: 'id = ?',
              whereArgs: [r['id']],
            );
          }
        }
      },
    );
  }

  // Backup
  static const backupTables = ['courses', 'tasks', 'schedules'];

  /// ข้อมูลทุกตารางแบบดิบ (ใช้ทำไฟล์สำรอง)
  Future<Map<String, List<Map<String, dynamic>>>> exportAll() async {
    final db = await database;
    return {for (final t in backupTables) t: await db.query(t)};
  }

  /// แทนที่ข้อมูลทั้งหมดด้วยข้อมูลจากไฟล์สำรอง (ทำในธุรกรรมเดียว พังกลางทาง = ไม่เปลี่ยนอะไรเลย)
  Future<void> replaceAll(Map<String, List<Map<String, dynamic>>> data) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final table in backupTables) {
        await txn.delete(table);
        for (final row in data[table] ?? const <Map<String, dynamic>>[]) {
          await txn.insert(table, row, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });
  }

  // Course methods
  Future<List<Course>> getCourses() async {
    final db = await database;
    final rows = await db.query('courses', orderBy: 'name ASC');
    return rows.map((r) => Course.fromMap(r)).toList();
  }

  Future<void> upsertCourse(Course course) async {
    final db = await database;
    await db.insert('courses', course.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteCourse(String id) async {
    final db = await database;
    await db.delete('courses', where: 'id = ?', whereArgs: [id]);
  }

  /// ลบวิชาพร้อมคาบเรียนของวิชานั้น
  /// [deleteTasks] = true ลบงานของวิชาด้วย, false เก็บงานไว้แต่เปลี่ยนเป็น "ทั่วไป"
  /// คืน id ของงานที่ถูกลบ (เอาไปยกเลิกการแจ้งเตือน)
  Future<List<String>> deleteCourseCascade(String id, String name, {required bool deleteTasks}) async {
    final db = await database;
    return db.transaction((txn) async {
      await txn.delete('courses', where: 'id = ?', whereArgs: [id]);
      await txn.delete('schedules', where: 'courseName = ?', whereArgs: [name]);
      final taskRows = await txn.query('tasks', columns: ['id'], where: 'courseName = ?', whereArgs: [name]);
      final taskIds = taskRows.map((r) => r['id'] as String).toList();
      if (deleteTasks) {
        await txn.delete('tasks', where: 'courseName = ?', whereArgs: [name]);
        return taskIds;
      }
      await txn.update('tasks', {'courseName': null}, where: 'courseName = ?', whereArgs: [name]);
      return <String>[];
    });
  }

  /// งานและคาบเรียนอ้างอิงวิชาด้วยชื่อ — เปลี่ยนชื่อวิชาแล้วต้องตามแก้ด้วย
  Future<void> renameCourseRefs(String oldName, String newName) async {
    final db = await database;
    await db.update('tasks', {'courseName': newName}, where: 'courseName = ?', whereArgs: [oldName]);
    await db.update('schedules', {'courseName': newName}, where: 'courseName = ?', whereArgs: [oldName]);
  }

  // Task methods
  Future<List<Map<String, dynamic>>> getTasks() async {
    final db = await database;
    return await db.query('tasks', orderBy: 'deadline ASC');
  }

  Future<void> upsertTask(Map<String, dynamic> taskMap) async {
    final db = await database;
    await db.insert('tasks', taskMap, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteTask(String id) async {
    final db = await database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  /// ลบงานที่ทำเสร็จก่อนเวลา [cutoff] และคืนจำนวนที่ลบ
  Future<int> deleteTasksCompletedBefore(DateTime cutoff) async {
    final db = await database;
    return db.delete(
      'tasks',
      where: 'isCompleted = 1 AND completedAt IS NOT NULL AND completedAt < ?',
      whereArgs: [cutoff.toIso8601String()],
    );
  }

  // Schedule methods
  Future<List<Map<String, dynamic>>> getSchedules() async {
    final db = await database;
    return await db.query('schedules', orderBy: 'startTime ASC');
  }

  Future<void> upsertSchedule(Map<String, dynamic> scheduleMap) async {
    final db = await database;
    await db.insert('schedules', scheduleMap, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteSchedule(String id) async {
    final db = await database;
    await db.delete('schedules', where: 'id = ?', whereArgs: [id]);
  }
}
