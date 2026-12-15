import 'package:flutter/material.dart';
import '../data/database_helper.dart';
import '../models/course.dart';
import '../models/task.dart';
import '../models/schedule.dart';
import '../services/backup_service.dart';
import '../services/notification_service.dart';
import '../utils/time_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StudyProvider extends ChangeNotifier {
  final _db = DatabaseHelper.instance;
  final _notifications = NotificationService();

  List<Course> courses = [];
  List<TaskModel> tasks = [];
  List<ScheduleModel> schedules = [];

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  StudyProvider() {
    _load();
  }

  Future<void> _loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('theme_mode');
    if (saved == 'light') {
      _themeMode = ThemeMode.light;
    } else if (saved == 'dark') {
      _themeMode = ThemeMode.dark;
    } else {
      _themeMode = ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (mode == ThemeMode.light) {
      await prefs.setString('theme_mode', 'light');
    } else if (mode == ThemeMode.dark) {
      await prefs.setString('theme_mode', 'dark');
    } else {
      await prefs.setString('theme_mode', 'system');
    }
  }

  /// กู้คืนจากไฟล์สำรอง: ยกเลิกแจ้งเตือนของงานเดิมก่อน แล้วเขียนทับข้อมูลและโหลดใหม่
  Future<void> restoreBackup(
    ({Map<String, List<Map<String, dynamic>>> tables, Map<String, Object?> prefs}) backup,
  ) async {
    for (final t in tasks) {
      try {
        await _notifications.cancelTaskReminders(t.id);
      } catch (e) {
        debugPrint('Notification error: $e');
      }
    }
    await BackupService.restore(backup);
    await _load(); // โหลดใหม่ + ตั้งแจ้งเตือนของงานจากไฟล์สำรอง
  }

  Future<void> _load() async {
    await purgeOldCompletedTasks(notify: false);

    courses = await _db.getCourses();

    final taskRows = await _db.getTasks();
    tasks = taskRows.map((r) => TaskModel.fromMap(r)).toList();

    final scheduleRows = await _db.getSchedules();
    schedules = scheduleRows.map((r) => ScheduleModel.fromMap(r)).toList();

    notifyListeners();

    // ให้การแจ้งเตือนตรงกับข้อมูลเสมอ (เช่น หลังอัปเดตจากแบบแจ้งครั้งเดียวเป็นแบบแจ้งล่วงหน้า)
    rescheduleAllReminders();
  }

  /// ลบงานที่ทำเสร็จแล้วเกิน 7 วัน (เรียกตอนเปิดแอปและตอนกลับเข้าแอป)
  Future<void> purgeOldCompletedTasks({bool notify = true}) async {
    final removed = await _db.deleteTasksCompletedBefore(
      DateTime.now().subtract(TaskModel.autoDeleteAfter),
    );
    if (removed > 0 && notify) {
      final taskRows = await _db.getTasks();
      tasks = taskRows.map((r) => TaskModel.fromMap(r)).toList();
      notifyListeners();
    }
  }

  /// งานทั้งหมดของวิชาหนึ่ง (ยังไม่เสร็จขึ้นก่อน)
  List<TaskModel> tasksForCourse(String courseName) {
    final list = tasks.where((t) => t.courseName == courseName).toList();
    list.sort((a, b) {
      if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
      return a.deadline.compareTo(b.deadline);
    });
    return list;
  }

  Course? courseByName(String name) {
    for (final c in courses) {
      if (c.name == name) return c;
    }
    return null;
  }

  // Course methods
  Future<void> saveCourse(Course course) async {
    // เปลี่ยนชื่อวิชา -> ตามแก้ชื่อในงานและคาบเรียนด้วย ไม่งั้นจะหลุดจากวิชา
    String? oldName;
    for (final c in courses) {
      if (c.id == course.id) oldName = c.name;
    }
    await _db.upsertCourse(course);
    if (oldName != null && oldName != course.name) {
      await _db.renameCourseRefs(oldName, course.name);
      final taskRows = await _db.getTasks();
      tasks = taskRows.map((r) => TaskModel.fromMap(r)).toList();
      final scheduleRows = await _db.getSchedules();
      schedules = scheduleRows.map((r) => ScheduleModel.fromMap(r)).toList();
    }
    courses = await _db.getCourses();
    notifyListeners();
  }

  /// ลบวิชา + คาบเรียนของวิชานั้น (เดิมคาบค้างอยู่ในตาราง)
  /// [deleteTasks] = ลบงานของวิชาด้วย หรือเก็บไว้เป็นงาน "ทั่วไป"
  Future<void> deleteCourse(String id, {bool deleteTasks = false}) async {
    final name = courses.where((c) => c.id == id).map((c) => c.name).firstOrNull;
    if (name == null) {
      await _db.deleteCourse(id);
    } else {
      final removedTaskIds = await _db.deleteCourseCascade(id, name, deleteTasks: deleteTasks);
      for (final taskId in removedTaskIds) {
        try {
          await _notifications.cancelTaskReminders(taskId);
        } catch (e) {
          debugPrint('Notification error: $e');
        }
      }
    }
    courses = await _db.getCourses();
    final taskRows = await _db.getTasks();
    tasks = taskRows.map((r) => TaskModel.fromMap(r)).toList();
    final scheduleRows = await _db.getSchedules();
    schedules = scheduleRows.map((r) => ScheduleModel.fromMap(r)).toList();
    notifyListeners();
  }

  // Task methods
  Future<void> saveTask(TaskModel task) async {
    await _db.upsertTask(task.toMap());

    // ตั้ง/ยกเลิกการแจ้งเตือน — ถ้าล้มเหลวต้องไม่ทำให้รายการงานไม่อัปเดต
    await _syncReminders(task);

    final taskRows = await _db.getTasks();
    tasks = taskRows.map((r) => TaskModel.fromMap(r)).toList();
    notifyListeners();
  }

  Future<void> _syncReminders(TaskModel task, {Set<ReminderOffset>? offsets}) async {
    try {
      if (task.isCompleted) {
        await _notifications.cancelTaskReminders(task.id);
      } else {
        await _notifications.scheduleTaskReminders(
          taskId: task.id,
          taskTitle: task.title,
          courseName: task.courseName,
          deadline: task.deadline,
          offsets: offsets,
        );
      }
    } catch (e) {
      debugPrint('Notification error: $e');
    }
  }

  /// ตั้งแจ้งเตือนใหม่ให้ทุกงาน (ตอนเปลี่ยนการตั้งค่าแจ้งเตือนล่วงหน้า / ตอนเปิดแอป)
  Future<void> rescheduleAllReminders() async {
    final offsets = await ReminderSettings.load();
    for (final t in tasks) {
      await _syncReminders(t, offsets: offsets);
    }
  }

  Future<void> deleteTask(String id) async {
    await _db.deleteTask(id);
    try {
      await _notifications.cancelTaskReminders(id);
    } catch (e) {
      debugPrint('Notification error: $e');
    }

    final taskRows = await _db.getTasks();
    tasks = taskRows.map((r) => TaskModel.fromMap(r)).toList();
    notifyListeners();
  }

  Future<void> toggleTask(String id) async {
    final index = tasks.indexWhere((t) => t.id == id);
    if (index != -1) {
      final updatedTask = tasks[index].copyWith(isCompleted: !tasks[index].isCompleted);
      await saveTask(updatedTask);
    }
  }

  // Schedule methods
  Future<void> saveSchedule(ScheduleModel schedule) async {
    final map = schedule.toMap()
      ..['startTime'] = normalizeTime(schedule.startTime)
      ..['endTime'] = normalizeTime(schedule.endTime);
    await _db.upsertSchedule(map);
    final scheduleRows = await _db.getSchedules();
    schedules = scheduleRows.map((r) => ScheduleModel.fromMap(r)).toList();
    notifyListeners();
  }

  Future<void> deleteSchedule(String id) async {
    await _db.deleteSchedule(id);
    final scheduleRows = await _db.getSchedules();
    schedules = scheduleRows.map((r) => ScheduleModel.fromMap(r)).toList();
    notifyListeners();
  }
}
