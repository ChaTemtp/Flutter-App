import 'dart:io';
import 'package:flutter/material.dart';
import '../theme.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// จัดการรูปโปรไฟล์: เลือกจากคลังภาพ แล้วคัดลอกมาเก็บในโฟลเดอร์ของแอป
/// (ไฟล์ที่ image_picker คืนมาอยู่ใน cache ซึ่งระบบลบทิ้งได้)
class ProfileImageStore {
  static const _key = 'profile_image_path';
  static bool _picking = false;

  static Future<String?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_key);
    if (path == null || !File(path).existsSync()) return null;
    return path;
  }

  /// คืน path ใหม่ หรือ null ถ้าผู้ใช้ยกเลิก
  static Future<String?> pickFromGallery() async {
    if (_picking) return null; // กันกดซ้ำตอนหน้าเลือกรูปยังเปิดอยู่
    _picking = true;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 600, // รูปโปรไฟล์ไม่ต้องใหญ่ ประหยัดพื้นที่
        imageQuality: 85,
      );
      if (picked == null) return null;

      final dir = await getApplicationDocumentsDirectory();
      // ชื่อไฟล์ใหม่ทุกครั้ง ไม่งั้น Flutter จะโชว์รูปเก่าจาก cache
      final dest = p.join(dir.path, 'profile_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}');
      await File(picked.path).copy(dest);

      await _replace(dest);
      return dest;
    } finally {
      _picking = false;
    }
  }

  static Future<void> remove() => _replace(null);

  static Future<void> _replace(String? newPath) async {
    final prefs = await SharedPreferences.getInstance();
    final old = prefs.getString(_key);
    if (newPath == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, newPath);
    }
    if (old != null && old != newPath) {
      try {
        await File(old).delete();
      } catch (e) {
        debugPrint('Delete old profile image failed: $e');
      }
    }
  }
}

/// รูปโปรไฟล์วงกลม: มีรูปก็โชว์รูป ไม่มีก็โชว์ไอคอนคน
class ProfileAvatar extends StatelessWidget {
  final String? imagePath;
  final double radius;
  final Color backgroundColor;

  const ProfileAvatar({
    super.key,
    required this.imagePath,
    required this.radius,
    this.backgroundColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final path = imagePath;
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      backgroundImage: path == null ? null : FileImage(File(path)),
      child: path == null ? Icon(Icons.person_rounded, color: context.accent, size: radius * 1.2) : null,
    );
  }
}
