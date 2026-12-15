import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'package:untitled2/main.dart';
import 'package:untitled2/Screen/courses_page.dart';
import 'package:untitled2/Screen/home_page.dart';
import 'package:untitled2/Screen/schedule_page.dart';
import 'package:untitled2/theme.dart';
import 'package:untitled2/widgets/calm_effect.dart';
import 'package:untitled2/widgets/fire_effect.dart';
import 'package:untitled2/providers/study_provider.dart';

/// คำสั่ง INSERT ที่แอปส่งไปฐานข้อมูล (ใช้ตรวจว่าบันทึกถูกต้อง)
final _inserts = <({String sql, List args})>[];

/// คำสั่ง UPDATE/DELETE ที่แอปส่งไปฐานข้อมูล
final _writes = <({String sql, List args})>[];

/// รายวิชาที่ฐานข้อมูลจำลองคืนให้ (แต่ละเทสต์ตั้งเองได้)
var _mockCourses = <String>[];

/// จำนวนงานค้างในฐานข้อมูลจำลอง
var _mockPendingTasks = 1;

/// จำลอง sqflite ให้มีคาบเรียนทุกวัน + งาน 1 ชิ้น เพื่อทดสอบ UI โดยไม่ต้องใช้ฐานข้อมูลจริง
void _mockSqflite() {
  _inserts.clear();
  _writes.clear();
  _mockCourses = [];
  _mockPendingTasks = 1;
  const channel = MethodChannel('com.tekartik.sqflite');
  final deadline = DateTime.now().add(const Duration(days: 2)).toIso8601String();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
    final args = call.arguments is Map ? call.arguments as Map : const {};
    final sql = (args['sql'] ?? '').toString();
    switch (call.method) {
      case 'getDatabasesPath':
        return '/tmp';
      case 'openDatabase':
        return 1;
      case 'insert':
        _inserts.add((sql: sql, args: List.of(args['arguments'] as List? ?? const [])));
        return 1;
      case 'update':
      case 'delete':
        _writes.add((sql: sql, args: List.of(args['arguments'] as List? ?? const [])));
        return 0;
      case 'query':
        if (sql.contains('user_version')) {
          return {'columns': ['user_version'], 'rows': [[5]]};
        }
        if (sql.contains('courses')) {
          return {
            'columns': ['id', 'name', 'code', 'teacher', 'credits'],
            'rows': [
              for (final n in _mockCourses) ['c-$n', n, '', '', 3],
            ],
          };
        }
        if (sql.contains('schedules')) {
          return {
            'columns': ['id', 'courseName', 'room', 'startTime', 'endTime', 'dayOfWeek'],
            'rows': [
              for (var d = 0; d < 7; d++) ...[
                // รูปแบบเก่า ("9:00 AM") และใหม่ ("13:00") ปนกัน + คาบที่เวลาทับกัน
                ['s$d-a', 'การเขียนโปรแกรมเชิงวัตถุขั้นสูง', 'ห้องปฏิบัติการคอมพิวเตอร์ 1', '9:00 AM', '12:00 PM', d],
                ['s$d-b', 'คณิตศาสตร์', '301', '13:00', '16:00', d],
                ['s$d-c', 'ฟิสิกส์', '402', '14:00', '15:30', d],
              ],
            ],
          };
        }
        if (sql.contains('tasks')) {
          return {
            'columns': ['id', 'title', 'deadline', 'isCompleted', 'courseName', 'completedAt'],
            'rows': [
              ['t1', 'แบบฝึกหัดบทที่ 3', deadline, 0, 'คณิตศาสตร์', null],
              for (var i = 2; i <= _mockPendingTasks; i++) ['t$i', 'งานที่ $i', deadline, 0, null, null],
            ],
          };
        }
        return {'columns': <String>[], 'rows': <List>[]};
      default:
        return null;
    }
  });
}

Future<void> _pumpPage(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => StudyProvider(),
      child: const MaterialApp(home: SchedulePage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    databaseFactory = databaseFactorySqflitePlugin;
    _mockSqflite();
  });

  for (final width in [320.0, 360.0, 411.0]) {
    testWidgets('list view: tapping every day does not overflow (width $width)', (tester) async {
      SharedPreferences.setMockInitialValues({'schedule_view': 'list'});
      await _pumpPage(tester, width);

      for (final day in ["จ", "อ", "พ", "พฤ", "ศ", "ส", "อา"]) {
        final finder = find.text(day);
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        // ไล่ดูทุกเฟรมระหว่าง animation ด้วย ไม่ใช่แค่ตอนจบ
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 20));
        }
        await tester.pumpAndSettle();
      }
    });

    testWidgets('grid view: shows classes, tap opens course tasks (width $width)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await _pumpPage(tester, width);

      // ค่าเริ่มต้นเป็นแบบตาราง มีคาบครบ 7 วัน x 3 คาบ
      expect(find.text("21 คาบ/สัปดาห์"), findsOneWidget);
      // คณิตศาสตร์มีงานค้าง 1 งาน -> ป้ายตัวเลขบนบล็อก
      expect(find.text("1"), findsWidgets);

      final mathBlock = find.text("คณิตศาสตร์").first;
      await tester.ensureVisible(mathBlock);
      await tester.pumpAndSettle();
      await tester.tap(mathBlock);
      await tester.pumpAndSettle();

      expect(find.text("📝 งานของวิชานี้"), findsOneWidget);
      expect(find.text("แบบฝึกหัดบทที่ 3"), findsOneWidget);
      expect(find.text("13:00 - 16:00 น."), findsOneWidget);

      // กดเข้าไปดูรายละเอียดงาน
      await tester.tap(find.text("แบบฝึกหัดบทที่ 3"));
      await tester.pumpAndSettle();
      expect(find.text("ทำเสร็จแล้ว"), findsOneWidget);
    });
  }

  testWidgets('edit a class: change day, start time and length, saves over the same id', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _pumpPage(tester, 400);

    // เปิดคาบ "คณิตศาสตร์" วันจันทร์ (id s0-b, 13:00-16:00)
    final mathBlock = find.text("คณิตศาสตร์").first;
    await tester.ensureVisible(mathBlock);
    await tester.pumpAndSettle();
    await tester.tap(mathBlock);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text("แก้ไขคาบนี้"));
    await tester.tap(find.text("แก้ไขคาบนี้"));
    await tester.pumpAndSettle();
    expect(find.text("✏️ แก้ไขคาบเรียน"), findsOneWidget);

    // หาเฉพาะในฟอร์ม (ข้างหลังมีหัวตารางเวลา "13:00" ด้วย)
    Finder inForm(String text) => find.descendant(of: find.byType(AlertDialog), matching: find.text(text));
    expect(inForm("13:00"), findsOneWidget); // ค่าเดิมถูกใส่มาให้
    expect(inForm("16:00"), findsOneWidget);

    // เปลี่ยนเป็นวันพุธ
    await tester.tap(find.widgetWithText(ChoiceChip, "พุธ"));
    await tester.pumpAndSettle();

    // เปลี่ยนเวลาเริ่มด้วยปุ่มลัด 09:00 -> เวลาจบเลื่อนตาม (คงความยาว 3 ชม.)
    await tester.tap(inForm("13:00"));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, "09:00"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("ตกลง"));
    await tester.pumpAndSettle();
    expect(inForm("09:00"), findsOneWidget);
    expect(inForm("12:00"), findsOneWidget);

    // เลือกความยาวคาบ 1.5 ชม. -> จบ 10:30
    await tester.tap(find.widgetWithText(ChoiceChip, "1.5 ชม."));
    await tester.pumpAndSettle();
    expect(inForm("10:30"), findsOneWidget);

    await tester.tap(find.text("บันทึกการแก้ไข"));
    await tester.pumpAndSettle();

    final saved = _inserts.lastWhere((i) => i.sql.contains('schedules'));
    // id เดิม = แก้ไขทับ ไม่ใช่สร้างคาบใหม่
    expect(saved.args, containsAllInOrder(['s0-b', 'คณิตศาสตร์', '301', '09:00', '10:30', 2]));
    expect(find.text("แก้ไขคาบเรียนแล้ว ✏️"), findsOneWidget);
  });

  group('tasks from the timetable', () {
    Future<void> openMathClass(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      _mockCourses = ['คณิตศาสตร์'];
      await _pumpPage(tester, 400);
      final block = find.text("คณิตศาสตร์").first;
      await tester.ensureVisible(block);
      await tester.pumpAndSettle();
      await tester.tap(block);
      await tester.pumpAndSettle();
    }

    testWidgets('add a task for this course (course preselected)', (tester) async {
      await openMathClass(tester);
      await tester.ensureVisible(find.text("เพิ่มงานให้วิชานี้"));
      await tester.tap(find.text("เพิ่มงานให้วิชานี้"));
      await tester.pumpAndSettle();
      expect(find.text("✨ เพิ่มงานใหม่"), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, "ชื่องาน / รายละเอียด"), "รายงานกลุ่ม");
      await tester.tap(find.widgetWithText(ChoiceChip, "สัปดาห์หน้า"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("บันทึก"));
      await tester.pumpAndSettle();

      final saved = _inserts.lastWhere((i) => i.sql.contains('tasks'));
      expect(saved.args, containsAll(['รายงานกลุ่ม', 'คณิตศาสตร์']));
      final now = DateTime.now();
      final due = DateTime.parse(saved.args.firstWhere((a) => a is String && a.contains('T')) as String);
      expect(due.difference(DateTime(now.year, now.month, now.day)).inDays, 7);
    });

    testWidgets('edit a task from the class sheet', (tester) async {
      await openMathClass(tester);
      await tester.tap(find.text("แบบฝึกหัดบทที่ 3"));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text("แก้ไขงาน (ชื่อ / วันส่ง / วิชา)"));
      await tester.tap(find.text("แก้ไขงาน (ชื่อ / วันส่ง / วิชา)"));
      await tester.pumpAndSettle();
      expect(find.text("✏️ แก้ไขงาน"), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, "ชื่องาน / รายละเอียด"), "แบบฝึกหัดบทที่ 4");
      await tester.tap(find.text("บันทึกการแก้ไข"));
      await tester.pumpAndSettle();
      final saved = _inserts.lastWhere((i) => i.sql.contains('tasks'));
      expect(saved.args, containsAll(['t1', 'แบบฝึกหัดบทที่ 4', 'คณิตศาสตร์'])); // id เดิม = แก้ทับ
    });
  });

  group('course form', () {
    Future<void> openCourseForm(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      _mockCourses = ['คณิตศาสตร์'];
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ChangeNotifierProvider(
        create: (_) => StudyProvider(),
        child: const MaterialApp(home: CoursesPage()),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text("เพิ่มรายวิชา"));
      await tester.pumpAndSettle();
    }

    testWidgets('adds a course and its first class on Friday', (tester) async {
      await openCourseForm(tester);
      await tester.enterText(find.widgetWithText(TextField, "ชื่อวิชา *"), "เคมี");
      await tester.tap(find.widgetWithText(ChoiceChip, "ศุกร์"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("บันทึก"));
      await tester.pumpAndSettle();
      expect(_inserts.any((i) => i.sql.contains('courses') && i.args.contains('เคมี')), isTrue);
      final cls = _inserts.lastWhere((i) => i.sql.contains('schedules'));
      expect(cls.args, containsAllInOrder(['เคมี', '-', '09:00', '12:00', 4]));
    });

    testWidgets('rejects a duplicate course name', (tester) async {
      await openCourseForm(tester);
      await tester.enterText(find.widgetWithText(TextField, "ชื่อวิชา *"), "คณิตศาสตร์");
      await tester.tap(find.text("บันทึก"));
      await tester.pumpAndSettle();
      expect(find.text("มีวิชาชื่อ 'คณิตศาสตร์' อยู่แล้ว"), findsOneWidget);
      expect(_inserts.where((i) => i.sql.contains('courses')), isEmpty);
    });
  });

  group('deleting a course', () {
    Future<StudyProvider> loadedProvider(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      _mockCourses = ['คณิตศาสตร์'];
      final provider = StudyProvider();
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
      expect(provider.courses.map((c) => c.name), ['คณิตศาสตร์']);
      return provider;
    }

    bool wrote(String pattern, Object arg) =>
        _writes.any((w) => RegExp(pattern).hasMatch(w.sql) && w.args.contains(arg));

    testWidgets('also removes its classes, keeps tasks as general by default', (tester) async {
      final provider = await loadedProvider(tester);
      await tester.runAsync(() => provider.deleteCourse('c-คณิตศาสตร์'));
      expect(wrote(r'DELETE FROM courses', 'c-คณิตศาสตร์'), isTrue);
      expect(wrote(r'DELETE FROM schedules', 'คณิตศาสตร์'), isTrue);
      expect(wrote(r'UPDATE tasks SET courseName', 'คณิตศาสตร์'), isTrue);
      expect(wrote(r'DELETE FROM tasks', 'คณิตศาสตร์'), isFalse);
    });

    testWidgets('can delete its tasks too', (tester) async {
      final provider = await loadedProvider(tester);
      await tester.runAsync(() => provider.deleteCourse('c-คณิตศาสตร์', deleteTasks: true));
      expect(wrote(r'DELETE FROM schedules', 'คณิตศาสตร์'), isTrue);
      expect(wrote(r'DELETE FROM tasks', 'คณิตศาสตร์'), isTrue);
    });
  });

  group('app theme follows pending tasks', () {
    Future<Color> pumpApp(WidgetTester tester, int pending) async {
      SharedPreferences.setMockInitialValues({});
      _mockPendingTasks = pending;
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MyApp());
      // หน้าแรกมี animation วนไม่รู้จบ (ฟองลอย) จึงใช้ pumpAndSettle ไม่ได้ — รอให้ธีมเปลี่ยนสีเสร็จแทน
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      return Theme.of(tester.element(find.byType(HomePage))).colorScheme.primary;
    }

    testWidgets('1 pending task -> green, no fire', (tester) async {
      expect(await pumpApp(tester, 1), AccentPalette.calm.primary);
      expect(find.text("🌿 งานค้าง 1 งาน ยังสบาย ๆ"), findsOneWidget);
      expect(find.byType(FireEffect), findsNothing);
      expect(find.byType(CalmEffect), findsOneWidget);
    });

    testWidgets('7 pending tasks -> red fire theme, shows how many to finish', (tester) async {
      expect(await pumpApp(tester, 7), AccentPalette.busyRed.primary);
      expect(find.text("🔥 ไฟลุก! งานค้าง 7 งาน"), findsOneWidget);
      expect(find.text("ทำเสร็จอีก 2 งาน ไฟจะดับ 🧯"), findsOneWidget);
      expect(find.byType(FireEffect), findsOneWidget);
      expect(find.byType(CalmEffect), findsNothing);
    });
  });

  group('add a new course right from the add-class form', () {
    Future<void> openAddForm(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await _pumpPage(tester, 400);
      await tester.tap(find.text("เพิ่มคาบเรียน"));
      await tester.pumpAndSettle();
    }

    List<String> insertedCourseNames() =>
        [for (final i in _inserts) if (i.sql.contains('courses')) i.args[1] as String];

    testWidgets('no courses yet -> form opens in new-course mode', (tester) async {
      await openAddForm(tester);
      expect(find.text("📚 วิชาใหม่"), findsOneWidget);
      // ไม่มีวิชาให้เลือก จึงไม่มีปุ่มกลับไปเลือกวิชาเดิม
      expect(find.text("เลือกวิชาที่มีอยู่"), findsNothing);

      await tester.enterText(find.widgetWithText(TextField, "ชื่อวิชา *"), "ชีววิทยา");
      await tester.enterText(find.widgetWithText(TextField, "รหัสวิชา"), "BIO101");
      await tester.tap(find.text("บันทึก"));
      await tester.pumpAndSettle();

      final course = _inserts.firstWhere((i) => i.sql.contains('courses'));
      expect(course.args, containsAllInOrder(['ชีววิทยา', 'BIO101']));
      final schedule = _inserts.lastWhere((i) => i.sql.contains('schedules'));
      expect(schedule.args, contains('ชีววิทยา'));
      expect(find.text("เพิ่มวิชา 'ชีววิทยา' และคาบเรียนแล้ว ✨"), findsOneWidget);
    });

    testWidgets('pick "➕ เพิ่มวิชาใหม่" from the course list', (tester) async {
      _mockCourses = ['คณิตศาสตร์'];
      await openAddForm(tester);

      await tester.tap(find.text("เลือกวิชา"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("➕ เพิ่มวิชาใหม่").last);
      await tester.pumpAndSettle();
      expect(find.text("📚 วิชาใหม่"), findsOneWidget);
      expect(find.text("เลือกวิชาที่มีอยู่"), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, "ชื่อวิชา *"), "ฟิสิกส์");
      await tester.tap(find.text("บันทึก"));
      await tester.pumpAndSettle();
      expect(insertedCourseNames(), ['ฟิสิกส์']);
    });

    testWidgets('typing an existing course name reuses it instead of duplicating', (tester) async {
      _mockCourses = ['คณิตศาสตร์'];
      await openAddForm(tester);
      await tester.tap(find.text("เลือกวิชา"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("➕ เพิ่มวิชาใหม่").last);
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, "ชื่อวิชา *"), "คณิตศาสตร์");
      await tester.tap(find.text("บันทึก"));
      await tester.pumpAndSettle();

      expect(insertedCourseNames(), isEmpty);
      expect(_inserts.lastWhere((i) => i.sql.contains('schedules')).args, contains('คณิตศาสตร์'));
    });

    testWidgets('empty course name is rejected', (tester) async {
      await openAddForm(tester);
      await tester.tap(find.text("บันทึก"));
      await tester.pumpAndSettle();
      expect(find.text("กรุณาใส่ชื่อวิชา 📚"), findsOneWidget);
      expect(_inserts, isEmpty);
    });
  });
}
