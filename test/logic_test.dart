import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:untitled2/models/task.dart';
import 'package:untitled2/services/backup_service.dart';
import 'package:untitled2/services/notification_service.dart';
import 'package:untitled2/theme.dart';
import 'package:untitled2/utils/thai_date.dart';
import 'package:untitled2/utils/time_utils.dart';

void main() {
  group('parseTimeOfDay', () {
    test('reads old locale formats and new 24h format', () {
      expect(parseTimeOfDay('9:00 AM'), const TimeOfDay(hour: 9, minute: 0));
      expect(parseTimeOfDay('12:30 PM'), const TimeOfDay(hour: 12, minute: 30));
      expect(parseTimeOfDay('12:15 AM'), const TimeOfDay(hour: 0, minute: 15));
      expect(parseTimeOfDay('1:45 PM'), const TimeOfDay(hour: 13, minute: 45));
      expect(parseTimeOfDay('13:05'), const TimeOfDay(hour: 13, minute: 5));
      expect(parseTimeOfDay('08.30'), const TimeOfDay(hour: 8, minute: 30));
      expect(parseTimeOfDay('-'), isNull);
    });

    test('normalizeTime outputs HH:mm', () {
      expect(normalizeTime('9:00 AM'), '09:00');
      expect(normalizeTime('4:30 PM'), '16:30');
      expect(normalizeTime('ไม่รู้'), 'ไม่รู้');
    });
  });

  group('TaskModel auto delete', () {
    test('completing sets completedAt, un-completing clears it', () {
      final t = TaskModel(title: 'a', deadline: DateTime(2026, 1, 1));
      expect(t.completedAt, isNull);

      final done = t.copyWith(isCompleted: true);
      expect(done.completedAt, isNotNull);
      expect(done.autoDeleteAt, done.completedAt!.add(const Duration(days: 7)));

      final undone = done.copyWith(isCompleted: false);
      expect(undone.completedAt, isNull);
    });

    test('completedAt survives a database round trip', () {
      final done = TaskModel(title: 'a', deadline: DateTime(2026, 1, 1)).copyWith(isCompleted: true);
      final back = TaskModel.fromMap(done.toMap());
      expect(back.completedAt, done.completedAt);
    });
  });

  test('theme: more than 5 pending tasks = red, otherwise green', () {
    for (final n in [0, 1, 4, 5]) {
      expect(AccentPalette.forPending(n), AccentPalette.calm, reason: '$n pending');
    }
    for (final n in [6, 7, 20]) {
      expect(AccentPalette.forPending(n), AccentPalette.busyRed, reason: '$n pending');
    }
    expect(AccentPalette.calm.busy, isFalse);
    expect(AccentPalette.busyRed.busy, isTrue);
    // ค่อย ๆ เปลี่ยนสีได้ (ใช้ตอน animate ธีม)
    final mid = AccentPalette.calm.lerp(AccentPalette.busyRed, 0.5);
    expect(mid.primary, Color.lerp(AccentPalette.calm.primary, AccentPalette.busyRed.primary, 0.5));
  });

  test('reminders: each offset has its own id, defaults are 1 day before + at deadline', () async {
    const taskId = 'abc';
    final ids = ReminderOffset.values.map((o) => NotificationService.reminderId(taskId, o)).toSet();
    expect(ids.length, ReminderOffset.values.length);
    expect(ids, isNot(contains(NotificationService.idFor(taskId))));

    SharedPreferences.setMockInitialValues({});
    expect(await ReminderSettings.load(), {ReminderOffset.day1, ReminderOffset.atDeadline});
    await ReminderSettings.save({ReminderOffset.hour1});
    expect(await ReminderSettings.load(), {ReminderOffset.hour1});
  });

  test('Thai dates use Thai month names and Buddhist year', () {
    final d = DateTime(2026, 10, 5, 9, 5); // จันทร์ 5 ต.ค. 2569
    expect(thShortDate(d), '5 ต.ค.');
    expect(thDate(d), '5 ต.ค. 2569');
    expect(thDateLong(d), '5 ตุลาคม 2569');
    expect(thShortDateTime(d), '5 ต.ค. • 09:05 น.');
    expect(thDateTime(d), '5 ต.ค. 2569 เวลา 09:05 น.');
    expect(thFullDateTime(d), 'วันจันทร์ที่ 5 ตุลาคม 2569 เวลา 09:05 น.');
    expect(thDate(DateTime(2027, 1, 1)), '1 ม.ค. 2570');
  });

  group('backup file', () {
    final tables = {
      'courses': [
        {'id': 'c1', 'name': 'คณิตศาสตร์', 'code': 'MA101', 'teacher': 'อ.สมชาย', 'credits': 3},
      ],
      'tasks': [
        {'id': 't1', 'title': 'การบ้าน', 'deadline': '2026-10-06T09:00:00.000', 'isCompleted': 0, 'courseName': 'คณิตศาสตร์', 'completedAt': null},
      ],
      'schedules': [
        {'id': 's1', 'courseName': 'คณิตศาสตร์', 'room': '301', 'startTime': '09:00', 'endTime': '12:00', 'dayOfWeek': 0},
      ],
    };

    test('round trip keeps every table and allowed setting', () {
      final json = BackupService.encode(
        tables: tables,
        prefs: {'name': 'พี่เต็ม', 'motivational_quotes': ['สู้ ๆ'], 'reminder_offsets': ['day1']},
      );
      final back = BackupService.decode(json);
      expect(back.tables, tables);
      expect(back.prefs['name'], 'พี่เต็ม');
      expect(back.prefs['motivational_quotes'], ['สู้ ๆ']);
      expect(back.prefs['reminder_offsets'], ['day1']);
    });

    test('ignores settings that are not part of the backup', () {
      final json = BackupService.encode(tables: tables, prefs: {'name': 'a', 'something_else': 'x'});
      expect(BackupService.decode(json).prefs.keys, ['name']);
    });

    test('rejects files that are not our backups', () {
      expect(() => BackupService.decode('not json'), throwsA(isA<BackupFormatException>()));
      expect(() => BackupService.decode('{"app": "other"}'), throwsA(isA<BackupFormatException>()));
      expect(() => BackupService.decode('{"app": "study-planner", "version": 99, "tables": {}}'),
          throwsA(isA<BackupFormatException>()));
      expect(() => BackupService.decode('{"app": "study-planner", "version": 1}'),
          throwsA(isA<BackupFormatException>()));
    });
  });

  test('text on light course colors is dark, on dark colors is white', () {
    expect(readableOn(const Color(0xFFFFEAA7)), const Color(0xFF2D3436)); // เหลืองอ่อน
    expect(readableOn(const Color(0xFF81ECEC)), const Color(0xFF2D3436)); // ฟ้าอ่อน
    expect(readableOn(const Color(0xFF6C5CE7)), Colors.white); // ม่วงเข้ม
    expect(readableOn(const Color(0xFF0984E3)), Colors.white); // น้ำเงิน
  });

  test('notification id is stable, positive and 32-bit', () {
    const id = '3f2b8c1e-9a7d-4e6f-b5c4-1d2e3f4a5b6c';
    final n = NotificationService.idFor(id);
    expect(n, NotificationService.idFor(id));
    expect(n, greaterThanOrEqualTo(0));
    expect(n, lessThanOrEqualTo(0x7fffffff));
  });
}
