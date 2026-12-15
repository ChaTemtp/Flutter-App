import 'package:flutter/material.dart';
import '../utils/thai_date.dart';
import '../theme.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/schedule.dart';
import '../models/task.dart';
import '../providers/study_provider.dart';
import 'fx.dart';
import 'schedule_form_dialog.dart';
import 'task_form_dialog.dart';

const _fullDays = ["วันจันทร์", "วันอังคาร", "วันพุธ", "วันพฤหัสบดี", "วันศุกร์", "วันเสาร์", "วันอาทิตย์"];

/// แตะคาบในตารางเรียน -> รายละเอียดคาบ + งานทั้งหมดของวิชานั้น
void showClassDetailSheet(BuildContext context, ScheduleModel schedule, Color color) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ClassDetailSheet(scheduleId: schedule.id, fallback: schedule, color: color),
  );
}

/// รายละเอียดงานชิ้นเดียว (เปิดซ้อนจากหน้ารายละเอียดคาบ)
void showTaskQuickSheet(BuildContext context, TaskModel task, Color color) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TaskQuickSheet(taskId: task.id, color: color),
  );
}

Widget _sheetFrame(BuildContext context, {required List<Widget> children}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return Container(
    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
    decoration: BoxDecoration(
      color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
    ),
    child: SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 18),
            ...children,
          ],
        ),
      ),
    ),
  );
}

Widget _infoRow(IconData icon, String label, String value, Color color, Color textColor) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
              Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor)),
            ],
          ),
        ),
      ],
    ),
  );
}

void _toggleWithFx(BuildContext context, StudyProvider provider, TaskModel task, {Offset? origin}) {
  if (!task.isCompleted) {
    HapticFeedback.mediumImpact();
    showConfetti(context, origin: origin);
  } else {
    HapticFeedback.selectionClick();
  }
  provider.toggleTask(task.id);
}

class _ClassDetailSheet extends StatelessWidget {
  final String scheduleId;
  final ScheduleModel fallback;
  final Color color;
  const _ClassDetailSheet({required this.scheduleId, required this.fallback, required this.color});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudyProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF2D3436);

    final s = provider.schedules.firstWhere((x) => x.id == scheduleId, orElse: () => fallback);
    final course = provider.courseByName(s.courseName);
    final tasks = provider.tasksForCourse(s.courseName);
    final pending = tasks.where((t) => !t.isCompleted).length;

    return _sheetFrame(context, children: [
      // หัวการ์ดสีประจำวิชา
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: 0.7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.courseName,
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
            ),
            if (course != null && (course.code.isNotEmpty || course.credits > 0)) ...[
              const SizedBox(height: 6),
              Text(
                [
                  if (course.code.isNotEmpty) course.code,
                  if (course.credits > 0) "${course.credits} หน่วยกิต",
                ].join("  •  "),
                style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
      _infoRow(Icons.schedule_rounded, _fullDays[s.dayOfWeek], "${s.startTime} - ${s.endTime} น.", color, textColor),
      _infoRow(Icons.meeting_room_rounded, "ห้องเรียน", s.room, color, textColor),
      if (course != null && course.teacher.isNotEmpty && course.teacher != "-")
        _infoRow(Icons.person_rounded, "อาจารย์ผู้สอน", course.teacher, color, textColor),

      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: Text("📝 งานของวิชานี้", style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: textColor)),
          ),
          if (pending > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text("ค้าง $pending งาน",
                  style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
        ],
      ),
      const SizedBox(height: 10),
      if (tasks.isEmpty)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2A2A3C) : const Color(0xFFF4F1FD),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Text(
            "ยังไม่มีงานในวิชานี้ 🎉",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, height: 1.5),
          ),
        )
      else
        for (var i = 0; i < tasks.length; i++)
          FadeSlideIn(index: i, child: _TaskRow(task: tasks[i], color: color)),
      // เพิ่มงานให้วิชานี้ได้เลย (เลือกวิชาไว้ให้แล้ว)
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          icon: Icon(Icons.add_rounded, color: color),
          label: Text("เพิ่มงานให้วิชานี้", style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          onPressed: () {
            final navContext = Navigator.of(context).context;
            Navigator.pop(context);
            showTaskForm(navContext, courseName: s.courseName);
          },
        ),
      ),

      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.accent,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.edit_outlined),
              label: const Text("แก้ไขคาบนี้"),
              onPressed: () {
                // ปิดหน้ารายละเอียดก่อน แล้วเปิดฟอร์มจากหน้าตารางเรียน
                final navContext = Navigator.of(context).context;
                Navigator.pop(context);
                showScheduleForm(navContext, existing: s);
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.redAccent,
            side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.5)),
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text("ลบคาบนี้"),
          onPressed: () {
            final messenger = ScaffoldMessenger.of(context);
            HapticFeedback.mediumImpact();
            Navigator.pop(context);
            provider.deleteSchedule(s.id);
            messenger.hideCurrentSnackBar();
            messenger.showSnackBar(SnackBar(
              content: Text("ลบคาบ '${s.courseName}' แล้ว"),
              action: SnackBarAction(label: "เลิกทำ", onPressed: () => provider.saveSchedule(s)),
            ));
          },
        ),
          ),
        ],
      ),
    ]);
  }
}

class _TaskRow extends StatelessWidget {
  final TaskModel task;
  final Color color;
  const _TaskRow({required this.task, required this.color});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<StudyProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overdue = !task.isCompleted && task.deadline.isBefore(DateTime.now());
    final sub = task.isCompleted
        ? "เสร็จแล้ว ✅"
        : (overdue ? "เลยกำหนดแล้ว!" : "ส่ง ${thShortDateTime(task.deadline)}");

    return Pressable(
      onTap: () => showTaskQuickSheet(context, task, color),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2A2A3C) : const Color(0xFFF8F6FE),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: overdue ? Colors.redAccent.withValues(alpha: 0.5) : Colors.transparent),
        ),
        child: Row(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => _toggleWithFx(context, provider, task, origin: d.globalPosition),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: task.isCompleted ? color : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: task.isCompleted ? color : Colors.grey, width: 2),
                ),
                child: task.isCompleted ? const Icon(Icons.check_rounded, color: Colors.white, size: 16) : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                      color: task.isCompleted ? Colors.grey : (isDark ? Colors.white : const Color(0xFF2D3436)),
                    ),
                  ),
                  Text(
                    sub,
                    style: TextStyle(fontSize: 12, color: overdue ? Colors.redAccent : Colors.grey),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

class _TaskQuickSheet extends StatelessWidget {
  final String taskId;
  final Color color;
  const _TaskQuickSheet({required this.taskId, required this.color});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudyProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF2D3436);

    TaskModel? task;
    for (final t in provider.tasks) {
      if (t.id == taskId) task = t;
    }
    if (task == null) return const SizedBox.shrink(); // ถูกลบไปแล้ว
    final t = task;

    final overdue = !t.isCompleted && t.deadline.isBefore(DateTime.now());
    final left = t.deadline.difference(DateTime.now());
    final String status;
    final Color statusColor;
    if (t.isCompleted) {
      status = "เสร็จสิ้นแล้ว ✅";
      statusColor = Colors.green;
    } else if (overdue) {
      status = "เลยกำหนดส่ง ⚠️";
      statusColor = Colors.red;
    } else {
      status = left.inDays >= 1 ? "เหลืออีก ${left.inDays} วัน ⏳" : "เหลืออีก ${left.inHours} ชม. 🔥";
      statusColor = Colors.orange;
    }

    return _sheetFrame(context, children: [
      Row(
        children: [
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
              child: Text(
                t.courseName ?? "ทั่วไป",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(status, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Text(t.title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor)),
      const SizedBox(height: 16),
      _infoRow(
        Icons.alarm_rounded,
        "กำหนดส่ง & เวลาแจ้งเตือน",
        thDateTime(t.deadline),
        color,
        textColor,
      ),
      if (t.isCompleted && t.autoDeleteAt != null)
        _infoRow(
          Icons.auto_delete_outlined,
          "งานนี้จะถูกลบอัตโนมัติ",
          thDate(t.autoDeleteAt!),
          Colors.grey,
          textColor,
        ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: t.isCompleted ? Colors.orange : context.accent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () => _toggleWithFx(context, provider, t),
              icon: Icon(t.isCompleted ? Icons.settings_backup_restore_rounded : Icons.check_circle_outline_rounded),
              label: Text(t.isCompleted ? "ยกเลิกการส่ง" : "ทำเสร็จแล้ว"),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: "ลบงาน",
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 26),
            onPressed: () {
              final messenger = ScaffoldMessenger.of(context);
              Navigator.pop(context);
              provider.deleteTask(t.id);
              messenger.hideCurrentSnackBar();
              messenger.showSnackBar(SnackBar(
                content: Text("ลบงาน '${t.title}' แล้ว"),
                action: SnackBarAction(label: "เลิกทำ", onPressed: () => provider.saveTask(t)),
              ));
            },
          ),
        ],
      ),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          icon: const Icon(Icons.edit_outlined),
          label: const Text("แก้ไขงาน (ชื่อ / วันส่ง / วิชา)"),
          onPressed: () {
            final navContext = Navigator.of(context).context;
            Navigator.pop(context);
            showTaskForm(navContext, task: t);
          },
        ),
      ),
    ]);
  }
}
