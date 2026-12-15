import 'package:flutter/material.dart';
import '../theme.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/course.dart';
import '../models/schedule.dart';
import '../providers/study_provider.dart';
import '../utils/time_utils.dart';
import 'fx.dart';
import 'time_picker_sheet.dart';

/// เพิ่มคาบใหม่ หรือแก้ไขคาบเดิม (ส่ง [existing])
/// [day]/[hour] ใช้ตั้งค่าเริ่มต้นตอนแตะช่องว่างในตาราง
/// ยังไม่มีวิชาก็เปิดได้ — ฟอร์มจะให้สร้างวิชาใหม่ในตัว
void showScheduleForm(BuildContext context, {ScheduleModel? existing, int? day, int? hour}) {
  showPopDialog(
    context: context,
    builder: (_) => _ScheduleFormDialog(
      existing: existing,
      dayIndex: day ?? existing?.dayOfWeek ?? DateTime.now().weekday - 1,
      startHour: hour,
    ),
  );
}

class _ScheduleFormDialog extends StatefulWidget {
  final ScheduleModel? existing;
  final int dayIndex;
  final int? startHour;
  const _ScheduleFormDialog({this.existing, required this.dayIndex, this.startHour});

  @override
  State<_ScheduleFormDialog> createState() => _ScheduleFormDialogState();
}

/// ค่าพิเศษใน dropdown สำหรับ "เพิ่มวิชาใหม่"
const _newCourseValue = '__new_course__';

class _ScheduleFormDialogState extends State<_ScheduleFormDialog> {
  String? selectedCourse;
  final roomCtrl = TextEditingController();

  /// true = กรอกวิชาใหม่ในฟอร์มนี้เลย (แทนการเลือกวิชาที่มีอยู่)
  bool _newCourse = false;
  final newNameCtrl = TextEditingController();
  final newCodeCtrl = TextEditingController();
  final newTeacherCtrl = TextEditingController();
  final newCreditsCtrl = TextEditingController();
  bool _saving = false;
  late int selectedDay;
  TimeOfDay startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay endTime = const TimeOfDay(hour: 12, minute: 0);

  static const days = ["จันทร์", "อังคาร", "พุธ", "พฤหัสบดี", "ศุกร์", "เสาร์", "อาทิตย์"];

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    selectedDay = widget.dayIndex;
    final e = widget.existing;
    if (e != null) {
      selectedCourse = e.courseName;
      roomCtrl.text = e.room == "-" ? "" : e.room;
      startTime = parseTimeOfDay(e.startTime) ?? startTime;
      endTime = parseTimeOfDay(e.endTime) ?? endTime;
    } else if (widget.startHour != null) {
      final h = widget.startHour!;
      startTime = TimeOfDay(hour: h, minute: 0);
      endTime = addMinutes(startTime, 120);
    }
    // ยังไม่มีวิชาเลย -> เปิดมาที่โหมดเพิ่มวิชาใหม่ทันที
    if (!_isEdit && context.read<StudyProvider>().courses.isEmpty) _newCourse = true;
  }

  @override
  void dispose() {
    roomCtrl.dispose();
    newNameCtrl.dispose();
    newCodeCtrl.dispose();
    newTeacherCtrl.dispose();
    newCreditsCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _save(StudyProvider provider) async {
    if (_saving) return;
    final newName = newNameCtrl.text.trim();
    if (_newCourse ? newName.isEmpty : selectedCourse == null) {
      _toast(_newCourse ? "กรุณาใส่ชื่อวิชา 📚" : "กรุณาเลือกวิชา 📚");
      return;
    }
    if (minutesOf(endTime) <= minutesOf(startTime)) {
      _toast("เวลาจบต้องอยู่หลังเวลาเริ่ม ⏰");
      return;
    }
    HapticFeedback.lightImpact();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);

    var courseName = selectedCourse;
    var createdCourse = false;
    if (_newCourse) {
      // ชื่อซ้ำกับวิชาที่มีอยู่ -> ใช้วิชาเดิม ไม่สร้างซ้ำ
      final existing = provider.courseByName(newName);
      courseName = existing?.name ?? newName;
      if (existing == null) {
        await provider.saveCourse(Course(
          name: newName,
          code: newCodeCtrl.text.trim(),
          teacher: newTeacherCtrl.text.trim(),
          credits: int.tryParse(newCreditsCtrl.text.trim()) ?? 0,
        ));
        createdCourse = true;
      }
    }

    await provider.saveSchedule(ScheduleModel(
      id: widget.existing?.id, // แก้ไข = ใช้ id เดิม (บันทึกทับ)
      courseName: courseName!,
      room: roomCtrl.text.trim().isEmpty ? "-" : roomCtrl.text.trim(),
      startTime: formatHHmm(startTime),
      endTime: formatHHmm(endTime),
      dayOfWeek: selectedDay,
    ));
    navigator.pop();
    messenger.showSnackBar(SnackBar(
      content: Text(_isEdit
          ? "แก้ไขคาบเรียนแล้ว ✏️"
          : createdCourse
              ? "เพิ่มวิชา '$courseName' และคาบเรียนแล้ว ✨"
              : "เพิ่มคาบเรียนแล้ว ✨"),
    ));
  }

  InputDecoration _field(String label, {IconData? icon}) => InputDecoration(
        labelText: label,
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        prefixIcon: icon == null ? null : Icon(icon, color: context.accent, size: 20),
      );

  /// ช่องกรอกวิชาใหม่ (แสดงแทน dropdown)
  Widget _buildNewCourseFields(bool isDark, bool hasCourses) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: context.accent.withValues(alpha: isDark ? 0.12 : 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text("📚 วิชาใหม่", style: TextStyle(fontWeight: FontWeight.bold, color: context.accent)),
              ),
              if (hasCourses)
                TextButton(
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: () => setState(() => _newCourse = false),
                  child: const Text("เลือกวิชาที่มีอยู่", style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 4),
          TextField(
            controller: newNameCtrl,
            autofocus: true,
            textInputAction: TextInputAction.next,
            decoration: _field("ชื่อวิชา *", icon: Icons.book_rounded),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: newCodeCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: _field("รหัสวิชา"),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: newCreditsCtrl,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: _field("หน่วยกิต"),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: newTeacherCtrl,
            textInputAction: TextInputAction.next,
            decoration: _field("อาจารย์ผู้สอน", icon: Icons.person_rounded),
          ),
          const SizedBox(height: 4),
          const Text("ไม่บังคับ: รหัสวิชา หน่วยกิต อาจารย์ — แก้ภายหลังได้ที่แท็บรายวิชา",
              style: TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudyProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // วิชาของคาบเดิมอาจถูกลบไปแล้ว -> ใส่ไว้ในรายการด้วย ไม่งั้น dropdown จะ error
    final courseNames = provider.courses.map((c) => c.name).toSet().toList();
    if (selectedCourse != null && !courseNames.contains(selectedCourse)) {
      courseNames.insert(0, selectedCourse!);
    }

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        _isEdit ? "✏️ แก้ไขคาบเรียน" : "✨ เพิ่มคาบเรียน",
        style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF2D3436)),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _newCourse
                  ? _buildNewCourseFields(isDark, provider.courses.isNotEmpty)
                  : DropdownButtonFormField<String>(
                      initialValue: selectedCourse,
                      isExpanded: true,
                      dropdownColor: isDark ? const Color(0xFF2A2A3C) : Colors.white,
                      decoration: InputDecoration(
                        labelText: "เลือกวิชา",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        prefixIcon: Icon(Icons.book_rounded, color: context.accent),
                      ),
                      items: [
                        ...courseNames.map(
                          (n) => DropdownMenuItem(value: n, child: Text(n, overflow: TextOverflow.ellipsis)),
                        ),
                        DropdownMenuItem(
                          value: _newCourseValue,
                          child: Text("➕ เพิ่มวิชาใหม่",
                              style: TextStyle(color: context.accent, fontWeight: FontWeight.bold)),
                        ),
                      ],
                      onChanged: (v) => setState(() {
                        if (v == _newCourseValue) {
                          _newCourse = true;
                        } else {
                          selectedCourse = v;
                        }
                      }),
                    ),
            ),
            const SizedBox(height: 14),
            const Text("วันที่เรียน", style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 6),
            // ปุ่มวันแบบแตะเลือก (แทน dropdown)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < 7; i++)
                  ChoiceChip(
                    label: Text(days[i]),
                    selected: selectedDay == i,
                    showCheckmark: false,
                    selectedColor: context.accent,
                    labelStyle: TextStyle(
                      color: selectedDay == i ? Colors.white : null,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => selectedDay = i);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Text("เวลาเรียน", style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 6),
            TimeRangeField(
              start: startTime,
              end: endTime,
              onChanged: (s, e) => setState(() {
                startTime = s;
                endTime = e;
              }),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: roomCtrl,
              decoration: InputDecoration(
                labelText: "ห้องเรียน",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                prefixIcon: Icon(Icons.meeting_room_rounded, color: context.accent),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("ยกเลิก", style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: context.accent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: _saving ? null : () => _save(provider),
          child: Text(_isEdit ? "บันทึกการแก้ไข" : "บันทึก"),
        ),
      ],
    );
  }
}
