import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/database_helper.dart';

/// ไฟล์สำรองข้อมูลไม่ถูกต้อง (ไม่ใช่ไฟล์ของแอปนี้ / เสียหาย)
class BackupFormatException implements Exception {
  final String message;
  BackupFormatException(this.message);
  @override
  String toString() => message;
}

/// สำรอง/กู้คืนข้อมูลทั้งหมดของแอป เป็นไฟล์ JSON ไฟล์เดียว
/// (รายวิชา งาน คาบเรียน ข้อมูลโปรไฟล์ คำให้กำลังใจ การตั้งค่าแจ้งเตือน)
class BackupService {
  static const _appId = 'study-planner';
  static const _version = 1;

  /// การตั้งค่าใน SharedPreferences ที่เก็บลงไฟล์สำรองด้วย
  /// (ไม่รวมรูปโปรไฟล์ เพราะเป็นไฟล์รูปในเครื่อง)
  static const prefKeys = [
    'name', 'studentId', 'university', 'faculty',
    'motivational_quotes', 'reminder_offsets', 'schedule_view',
  ];

  /// รวมข้อมูลเป็นข้อความ JSON
  static String encode({
    required Map<String, List<Map<String, dynamic>>> tables,
    required Map<String, Object?> prefs,
    DateTime? now,
  }) {
    return const JsonEncoder.withIndent('  ').convert({
      'app': _appId,
      'version': _version,
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      'tables': tables,
      'prefs': prefs,
    });
  }

  /// อ่านไฟล์สำรอง ตรวจว่าเป็นไฟล์ของแอปนี้จริง
  static ({Map<String, List<Map<String, dynamic>>> tables, Map<String, Object?> prefs}) decode(String json) {
    final Object? root;
    try {
      root = jsonDecode(json);
    } on FormatException {
      throw BackupFormatException("ไฟล์นี้ไม่ใช่ไฟล์สำรองข้อมูล (อ่านไม่ออก)");
    }
    if (root is! Map || root['app'] != _appId) {
      throw BackupFormatException("ไฟล์นี้ไม่ใช่ไฟล์สำรองของแอป Study Planner");
    }
    if ((root['version'] as num? ?? 0) > _version) {
      throw BackupFormatException("ไฟล์สำรองมาจากแอปเวอร์ชันใหม่กว่า กรุณาอัปเดตแอปก่อน");
    }
    final rawTables = root['tables'];
    if (rawTables is! Map) throw BackupFormatException("ไฟล์สำรองเสียหาย (ไม่มีข้อมูล)");
    final tables = <String, List<Map<String, dynamic>>>{
      for (final t in DatabaseHelper.backupTables)
        t: [
          for (final row in (rawTables[t] as List? ?? const []))
            if (row is Map) Map<String, dynamic>.from(row),
        ],
    };
    final rawPrefs = root['prefs'];
    final prefs = <String, Object?>{
      if (rawPrefs is Map)
        for (final k in prefKeys)
          if (rawPrefs.containsKey(k)) k: rawPrefs[k],
    };
    return (tables: tables, prefs: prefs);
  }

  /// สร้างไฟล์สำรองแล้วเปิดหน้าแชร์ (ส่งเข้า Drive / LINE / อีเมล ฯลฯ)
  static Future<void> exportAndShare() async {
    final prefs = await SharedPreferences.getInstance();
    final json = encode(
      tables: await DatabaseHelper.instance.exportAll(),
      prefs: {for (final k in prefKeys) if (prefs.containsKey(k)) k: prefs.get(k)},
    );
    final now = DateTime.now();
    final stamp = "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}";
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'study_planner_backup_$stamp.json'));
    await file.writeAsString(json);
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path, mimeType: 'application/json')],
      subject: 'สำรองข้อมูล Study Planner',
    ));
  }

  /// เลือกไฟล์สำรอง แล้วอ่านข้อมูล (ยังไม่เขียนทับ) — null = ผู้ใช้ยกเลิก
  static Future<({Map<String, List<Map<String, dynamic>>> tables, Map<String, Object?> prefs})?> pickBackup() async {
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
    if (file == null) return null;
    return decode(utf8.decode(await file.readAsBytes()));
  }

  /// เขียนทับข้อมูลทั้งหมดด้วยข้อมูลจากไฟล์สำรอง
  static Future<void> restore(({Map<String, List<Map<String, dynamic>>> tables, Map<String, Object?> prefs}) backup) async {
    await DatabaseHelper.instance.replaceAll(backup.tables);
    final prefs = await SharedPreferences.getInstance();
    for (final e in backup.prefs.entries) {
      final v = e.value;
      if (v is String) {
        await prefs.setString(e.key, v);
      } else if (v is List) {
        await prefs.setStringList(e.key, v.map((x) => x.toString()).toList());
      } else if (v is bool) {
        await prefs.setBool(e.key, v);
      } else if (v is int) {
        await prefs.setInt(e.key, v);
      }
    }
  }
}
