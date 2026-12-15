import 'package:flutter/material.dart';

/// เวลาของคาบเรียนเก็บในฐานข้อมูลเป็น "HH:mm" (24 ชม.) เสมอ
/// เพื่อให้เรียงลำดับและวางลงตารางได้ถูกต้องไม่ว่าเครื่องจะตั้งค่า 12/24 ชม.
String formatHHmm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// อ่านเวลาได้ทั้งรูปแบบใหม่ ("09:00") และข้อมูลเก่าที่บันทึกตามภาษาเครื่อง
/// เช่น "9:00 AM", "1:30 PM", "13.30" — คืน null ถ้าอ่านไม่ออก
TimeOfDay? parseTimeOfDay(String text) {
  final m = RegExp(r'(\d{1,2})\s*[:.]\s*(\d{2})\s*([AaPp][Mm])?').firstMatch(text);
  if (m == null) return null;
  var hour = int.parse(m.group(1)!);
  final minute = int.parse(m.group(2)!);
  final ampm = m.group(3)?.toUpperCase();
  if (ampm == 'PM' && hour < 12) hour += 12;
  if (ampm == 'AM' && hour == 12) hour = 0;
  if (hour > 23 || minute > 59) return null;
  return TimeOfDay(hour: hour, minute: minute);
}

/// แปลงข้อความเวลาเป็นรูปแบบมาตรฐาน "HH:mm" (ถ้าอ่านไม่ออกคืนค่าเดิม)
String normalizeTime(String text) {
  final t = parseTimeOfDay(text);
  return t == null ? text : formatHHmm(t);
}

/// นาทีนับจากเที่ยงคืน
int minutesOf(TimeOfDay t) => t.hour * 60 + t.minute;
