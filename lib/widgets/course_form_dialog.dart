import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/course.dart';
import '../models/schedule.dart';
import '../providers/study_provider.dart';
import '../theme.dart';
import '../utils/time_utils.dart';
import 'fx.dart';
import 'time_picker_sheet.dart';

/// ฟอร์มเพิ่ม/แก้ไขรายวิชา ใช้ร่วมกันทุกหน้า (หน้าแรก, แท็บรายวิชา)
/// ตอนเพิ่มวิชาใหม่ ใส่คาบเรียนแรกลงตารางไปพร้อมกันได้เลย
void showCourseForm(BuildContext context, {Course? course}) {
  showPopDialog(context: context, builder: (_) => _CourseFormDialog(course: course));
}

class _CourseFormDialog extends StatefulWidget {
  final Course? course;
  const _CourseFormDialog({this.course});

  @override
  State<_CourseFormDialog> createState() => _CourseFormDialogState();
}

class _CourseFormDialogState extends State<_CourseFormDialog> {
  final nameCtrl = TextEditingController();
  final codeCtrl = TextEditingController();
  final teacherCtrl = TextEditingController();
  final creditsCtrl = TextEditingController();
  final roomCtrl = TextEditingController();

  int selectedDay = DateTime.now().weekday - 1;
  TimeOfDay startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay endTime = const TimeOfDay(hour: 12, minute: 0);
  bool addSchedule = true;
  bool _saving = false;

  static const days = ["จันทร์", "อังคาร", "พุธ", "พฤหัสบดี", "ศุกร์", "เสาร์", "อาทิตย์"];

  bool get _isEdit => widget.course != null;

  @override
  void initState() {
    super.initState();
    final c = widget.course;
    if (c != null) {
      nameCtrl.text = c.name;
      codeCtrl.text = c.code;
      teacherCtrl.text = c.teacher;
      creditsCtrl.text = c.credits == 0 ? "" : c.credits.toString();
      addSchedule = false;
    }
  }

  @override
  void dispose() {
    for (final c in [nameCtrl, codeCtrl, teacherCtrl, creditsCtrl, roomCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  void _toast(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _save() async {
    if (_saving) return;
    final provider = context.read<StudyProvider>();
    final name = nameCtrl.text.trim();
    if (name.isEmpty) {
      _toast("กรุณาใส่ชื่อวิชา 📚");
      return;
    }
    // ชื่อวิชาใช้เชื่อมกับงานและคาบเรียน จึงห้ามซ้ำกับวิชาอื่น
    final duplicate = provider.courses.any((c) => c.name == name && c.id != widget.course?.id);
    if (duplicate) {
      _toast("มีวิชาชื่อ '$name' อยู่แล้ว");
      return;
    }
    if (addSchedule && minutesOf(endTime) <= minutesOf(startTime)) {
      _toast("เวลาจบต้องอยู่หลังเวลาเริ่ม ⏰");
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    await provider.saveCourse(Course(
      id: widget.course?.id,
      name: name,
      code: codeCtrl.text.trim(),
      teacher: teacherCtrl.text.trim(),
      credits: int.tryParse(creditsCtrl.text.trim()) ?? 0,
    ));
    if (addSchedule) {
      await provider.saveSchedule(ScheduleModel(
        courseName: name,
        room: roomCtrl.text.trim().isEmpty ? "-" : roomCtrl.text.trim(),
        startTime: formatHHmm(startTime),
        endTime: formatHHmm(endTime),
        dayOfWeek: selectedDay,
      ));
    }
    navigator.pop();
    messenger.showSnackBar(SnackBar(
      content: Text(_isEdit
          ? "แก้ไขวิชาแล้ว ✏️"
          : addSchedule
              ? "เพิ่มวิชา '$name' และลงตารางเรียนแล้ว ✨"
              : "เพิ่มวิชา '$name' แล้ว ✨"),
    ));
  }

  InputDecoration _field(String label, {IconData? icon}) => InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        prefixIcon: icon == null ? null : Icon(icon, color: context.accent),
      );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        _isEdit ? "✏️ แก้ไขรายวิชา" : "✨ เพิ่มรายวิชา",
        style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF2D3436)),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: !_isEdit,
              textInputAction: TextInputAction.next,
              decoration: _field("ชื่อวิชา *", icon: Icons.book_rounded),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: codeCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: _field("รหัสวิชา"),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: creditsCtrl,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: _field("หน่วยกิต"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: teacherCtrl,
              textInputAction: TextInputAction.done,
              decoration: _field("อาจารย์ผู้สอน", icon: Icons.person_rounded),
            ),
            if (!_isEdit) ...[
              const SizedBox(height: 8),
              const Divider(),
              SwitchListTile(
                value: addSchedule,
                contentPadding: EdgeInsets.zero,
                activeThumbColor: context.accent,
                title: const Text("เพิ่มลงตารางเรียนด้วย", style: TextStyle(fontWeight: FontWeight.bold)),
                onChanged: (v) => setState(() => addSchedule = v),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: !addSchedule
                    ? const SizedBox(width: double.infinity)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("วันที่เรียน", style: TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 6),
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
                          TextField(controller: roomCtrl, decoration: _field("ห้องเรียน", icon: Icons.meeting_room_rounded)),
                        ],
                      ),
              ),
            ],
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
          onPressed: _saving ? null : _save,
          child: Text(_isEdit ? "บันทึกการแก้ไข" : "บันทึก"),
        ),
      ],
    );
  }
}
