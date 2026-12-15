import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';

/// แจ้งเตือนก่อนกำหนดส่งนานแค่ไหน (เลือกได้หลายอัน)
enum ReminderOffset {
  day1(Duration(days: 1), "ก่อน 1 วัน", "พรุ่งนี้ต้องส่งงานแล้วนะ 📅"),
  hours3(Duration(hours: 3), "ก่อน 3 ชม.", "อีก 3 ชั่วโมงต้องส่งงาน ⏳"),
  hour1(Duration(hours: 1), "ก่อน 1 ชม.", "อีก 1 ชั่วโมงต้องส่งงาน! 🔥"),
  atDeadline(Duration.zero, "ตอนถึงกำหนด", "ถึงกำหนดส่งงานแล้ว! 📝");

  final Duration before;
  final String label;
  final String title;
  const ReminderOffset(this.before, this.label, this.title);
}

/// การตั้งค่าแจ้งเตือนล่วงหน้า (ใช้กับทุกงาน) เก็บในเครื่อง
class ReminderSettings {
  static const _key = 'reminder_offsets';
  static const defaults = {ReminderOffset.day1, ReminderOffset.atDeadline};

  static Future<Set<ReminderOffset>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final names = prefs.getStringList(_key);
    if (names == null) return {...defaults};
    return {
      for (final o in ReminderOffset.values)
        if (names.contains(o.name)) o,
    };
  }

  static Future<void> save(Set<ReminderOffset> offsets) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, offsets.map((o) => o.name).toList());
  }
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'task_reminders',
      'งานที่ต้องส่ง',
      channelDescription: 'แจ้งเตือนกำหนดส่งงานตามเวลาที่ตั้งไว้',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  /// id ของการแจ้งเตือนต้องเป็น int 32 บิตที่ไม่ติดลบ และได้ค่าเดิมทุกครั้งสำหรับงานเดิม
  static int idFor(String taskId) {
    var hash = 0;
    for (final c in taskId.codeUnits) {
      hash = (hash * 31 + c) & 0x7fffffff;
    }
    return hash;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    tz.initializeTimeZones();
    try {
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      // อ่านโซนเวลาไม่ได้ -> ใช้เวลาไทยเป็นค่าเริ่มต้น
      debugPrint('Timezone error: $e');
      tz.setLocalLocation(tz.getLocation('Asia/Bangkok'));
    }

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await _notificationsPlugin.initialize(initializationSettings);

    final androidPlugin = _android;
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
    }
  }

  /// Android 12+ อาจไม่อนุญาต exact alarm — ถ้าไม่ได้ให้ใช้แบบ inexact แทน (อาจช้าไปไม่กี่นาที)
  Future<AndroidScheduleMode> _scheduleMode() async {
    final android = _android;
    if (android == null) return AndroidScheduleMode.exactAllowWhileIdle;
    final canExact = await android.canScheduleExactNotifications() ?? true;
    return canExact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> scheduleTaskReminder({
    required int id,
    required String title,
    required String body,
    required DateTime deadline,
  }) async {
    // If deadline has already passed, don't schedule
    if (deadline.isBefore(DateTime.now())) {
      await cancelNotification(id);
      return;
    }

    await _notificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(deadline, tz.local),
      _details,
      androidScheduleMode: await _scheduleMode(),
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }

  /// id ของการแจ้งเตือนแต่ละครั้งของงานหนึ่ง (1 งานมีได้หลายครั้ง เช่น ก่อน 1 วัน + ตอนถึงกำหนด)
  static int reminderId(String taskId, ReminderOffset offset) => idFor('$taskId#${offset.name}');

  /// ตั้งการแจ้งเตือนทุกครั้งที่ผู้ใช้เลือกไว้ (ล้างของเดิมก่อน)
  Future<void> scheduleTaskReminders({
    required String taskId,
    required String taskTitle,
    String? courseName,
    required DateTime deadline,
    Set<ReminderOffset>? offsets,
  }) async {
    await cancelTaskReminders(taskId);
    final chosen = offsets ?? await ReminderSettings.load();
    final subject = (courseName != null && courseName.isNotEmpty) ? "[$courseName] $taskTitle" : taskTitle;
    for (final offset in chosen) {
      final when = deadline.subtract(offset.before);
      if (!when.isAfter(DateTime.now())) continue; // เลยเวลาแจ้งไปแล้ว
      await scheduleTaskReminder(
        id: reminderId(taskId, offset),
        title: offset.title,
        body: subject,
        deadline: when,
      );
    }
  }

  /// ยกเลิกการแจ้งเตือนทุกครั้งของงานนี้ (รวม id แบบเก่าที่มีครั้งเดียว)
  Future<void> cancelTaskReminders(String taskId) async {
    await cancelNotification(idFor(taskId));
    for (final offset in ReminderOffset.values) {
      await cancelNotification(reminderId(taskId, offset));
    }
  }

  /// ปุ่ม "ทดสอบแจ้งเตือน" ในหน้าโปรไฟล์: เด้งทันที 1 อัน และตั้งเวลาอีก 1 อันใน [delay]
  Future<void> sendTest({Duration delay = const Duration(seconds: 10)}) async {
    await _notificationsPlugin.show(
      999001,
      'ทดสอบแจ้งเตือน ✅',
      'ถ้าเห็นข้อความนี้ แสดงว่าแอปส่งแจ้งเตือนได้',
      _details,
    );
    await scheduleTaskReminder(
      id: 999002,
      title: 'ทดสอบแจ้งเตือนตามเวลา ⏰',
      body: 'การแจ้งเตือนกำหนดส่งงานทำงานปกติ',
      deadline: DateTime.now().add(delay),
    );
  }

  /// สถานะสิทธิ์สำหรับแสดงในหน้าโปรไฟล์ (null = ไม่ใช่ Android)
  Future<({bool notifications, bool exactAlarms})?> androidPermissionStatus() async {
    final android = _android;
    if (android == null) return null;
    return (
      notifications: await android.areNotificationsEnabled() ?? false,
      exactAlarms: await android.canScheduleExactNotifications() ?? false,
    );
  }

  /// การแจ้งเตือนที่ตั้งเวลาไว้และยังไม่เด้ง
  Future<int> pendingCount() async =>
      (await _notificationsPlugin.pendingNotificationRequests()).length;
}
