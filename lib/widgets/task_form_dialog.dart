import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../providers/study_provider.dart';
import '../theme.dart';
import '../utils/thai_date.dart';
import '../utils/time_utils.dart';
import 'fx.dart';
import 'time_picker_sheet.dart';

/// ฟอร์มเพิ่ม/แก้ไขงาน ใช้ร่วมกันทุกหน้า (แท็บงาน, หน้าแรก, หน้ารายละเอียดคาบ)
/// [courseName] = เลือกวิชาไว้ให้ก่อน (เช่น เพิ่มงานจากคาบของวิชานั้น)
void showTaskForm(BuildContext context, {TaskModel? task, String? courseName}) {
  showPopDialog(
    context: context,
    builder: (_) => _TaskFormDialog(task: task, initialCourse: courseName ?? task?.courseName),
  );
}

class _TaskFormDialog extends StatefulWidget {
  final TaskModel? task;
  final String? initialCourse;
  const _TaskFormDialog({this.task, this.initialCourse});

  @override
  State<_TaskFormDialog> createState() => _TaskFormDialogState();
}

class _TaskFormDialogState extends State<_TaskFormDialog> {
  late final titleCtrl = TextEditingController(text: widget.task?.title);
  late DateTime date;
  late TimeOfDay time;
  String? course;

  bool get _isEdit => widget.task != null;

  @override
  void initState() {
    super.initState();
    final d = widget.task?.deadline ?? DateTime.now().add(const Duration(days: 1));
    date = DateTime(d.year, d.month, d.day);
    time = widget.task == null ? const TimeOfDay(hour: 9, minute: 0) : TimeOfDay.fromDateTime(d);
    course = widget.initialCourse;
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    super.dispose();
  }

  DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  void _save() {
    final title = titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("กรุณาใส่ชื่องาน 📝")));
      return;
    }
    final deadline = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    final t = widget.task;
    HapticFeedback.lightImpact();
    final messenger = ScaffoldMessenger.of(context);
    context.read<StudyProvider>().saveTask(TaskModel(
      id: t?.id,
      title: title,
      deadline: deadline,
      isCompleted: t?.isCompleted ?? false,
      completedAt: t?.completedAt,
      courseName: course,
    ));
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(
      content: Text("${_isEdit ? '✏️ แก้ไขงานแล้ว' : '🔔 เพิ่มงานแล้ว'} • ส่ง ${thDateTime(deadline)}"),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF2D3436);
    final courseNames = context.watch<StudyProvider>().courses.map((c) => c.name).toSet().toList();
    // วิชาของงานเดิมอาจถูกลบไปแล้ว -> ใส่ไว้ในรายการ ไม่งั้น dropdown error
    if (course != null && !courseNames.contains(course)) courseNames.insert(0, course!);

    final today = _today();
    final quickDates = <String, DateTime>{
      "วันนี้": today,
      "พรุ่งนี้": today.add(const Duration(days: 1)),
      "อีก 3 วัน": today.add(const Duration(days: 3)),
      "สัปดาห์หน้า": today.add(const Duration(days: 7)),
    };

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        _isEdit ? "✏️ แก้ไขงาน" : "✨ เพิ่มงานใหม่",
        style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: titleCtrl,
              autofocus: !_isEdit,
              style: TextStyle(color: textColor),
              decoration: InputDecoration(
                labelText: "ชื่องาน / รายละเอียด",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String?>(
              initialValue: course,
              isExpanded: true,
              dropdownColor: isDark ? const Color(0xFF2A2A3C) : Colors.white,
              decoration: InputDecoration(
                labelText: "รายวิชา",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                prefixIcon: Icon(Icons.book_rounded, color: context.accent),
              ),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text("ไม่ระบุวิชา (ทั่วไป)")),
                ...courseNames.map(
                  (n) => DropdownMenuItem<String?>(value: n, child: Text(n, overflow: TextOverflow.ellipsis)),
                ),
              ],
              onChanged: (v) => setState(() => course = v),
            ),
            const SizedBox(height: 14),
            const Text("วันที่ส่ง", style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 6),
            // ปุ่มวันลัด ไม่ต้องเปิดปฏิทินบ่อย ๆ
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final e in quickDates.entries)
                  ChoiceChip(
                    label: Text(e.key),
                    selected: date == e.value,
                    showCheckmark: false,
                    selectedColor: context.accent,
                    labelStyle: TextStyle(
                      color: date == e.value ? Colors.white : null,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => date = e.value);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _PickerBox(
                    label: "วันที่",
                    value: thDate(date),
                    icon: Icons.calendar_today_rounded,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: date,
                        firstDate: today.subtract(const Duration(days: 365)),
                        lastDate: today.add(const Duration(days: 3650)),
                      );
                      if (picked != null) setState(() => date = picked);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PickerBox(
                    label: "เวลาส่ง ⏰",
                    value: "${formatHHmm(time)} น.",
                    icon: Icons.alarm_rounded,
                    onTap: () async {
                      final picked = await pickTime(context, time, title: "เวลาส่งงาน ⏰");
                      if (picked != null) setState(() => time = picked);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text("แจ้งเตือนตามที่ตั้งไว้ในหน้าโปรไฟล์ (เช่น ก่อน 1 วัน)",
                style: TextStyle(fontSize: 11, color: Colors.grey)),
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
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          onPressed: _save,
          child: Text(_isEdit ? "บันทึกการแก้ไข" : "บันทึก", style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

class _PickerBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  const _PickerBox({required this.label, required this.value, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: context.accent.withValues(alpha: isDark ? 0.18 : 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.accent.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: context.accent),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 10.5, color: Colors.grey)),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.bold, color: context.accent, fontSize: 13.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
