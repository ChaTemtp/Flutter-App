import 'package:flutter/material.dart';
import '../utils/thai_date.dart';
import '../theme.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../providers/study_provider.dart';
import '../widgets/calm_effect.dart';
import '../widgets/fire_effect.dart';
import '../widgets/fx.dart';
import '../widgets/task_form_dialog.dart';

class TaskPage extends StatefulWidget {
  const TaskPage({super.key});

  @override
  State<TaskPage> createState() => _TaskPageState();
}

class _TaskPageState extends State<TaskPage> {

  IconData _getCategoryIcon(String? category) {
    if (category == null || category.trim().isEmpty) return Icons.assignment_rounded;
    final lower = category.toLowerCase();
    if (lower.contains('คณิต') || lower.contains('math')) return Icons.calculate_rounded;
    if (lower.contains('วิทย์') || lower.contains('sci') || lower.contains('เคมี') || lower.contains('ชีวะ')) return Icons.science_rounded;
    if (lower.contains('คอม') || lower.contains('code') || lower.contains('โปรแกรม') || lower.contains('dev')) return Icons.code_rounded;
    if (lower.contains('ภาษา') || lower.contains('ไทย') || lower.contains('eng')) return Icons.translate_rounded;
    if (lower.contains('ศิลป์') || lower.contains('art')) return Icons.palette_rounded;
    if (lower.contains('ดนตรี') || lower.contains('music')) return Icons.music_note_rounded;
    return Icons.menu_book_rounded;
  }

  /// "ลบอัตโนมัติในอีก X วัน" สำหรับงานที่ทำเสร็จแล้ว
  String _autoDeleteLabel(TaskModel task) {
    final at = task.autoDeleteAt;
    if (at == null) return "เสร็จแล้ว";
    final days = at.difference(DateTime.now()).inHours / 24;
    if (days <= 1) return "จะหายไปภายในวันนี้";
    return "จะหายไปในอีก ${days.ceil()} วัน";
  }

  /// สลับสถานะงาน ถ้าเพิ่งทำเสร็จจะยิงพลุ + สั่น
  void _toggle(StudyProvider provider, TaskModel task, {Offset? origin}) {
    if (!task.isCompleted) {
      HapticFeedback.mediumImpact();
      showConfetti(context, origin: origin);
    } else {
      HapticFeedback.selectionClick();
    }
    provider.toggleTask(task.id);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudyProvider>();
    final tasks = provider.tasks;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final completedCount = tasks.where((t) => t.isCompleted).length;
    final totalCount = tasks.length;
    final double progress = totalCount > 0 ? completedCount / totalCount : 0.0;

    final bgColor = isDark ? const Color(0xFF12121A) : const Color(0xFFF8F6FE);
    final cardColor = isDark ? const Color(0xFF1E1E2C) : Colors.white;
    final primaryTextColor = isDark ? Colors.white : const Color(0xFF2D3436);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "📝 งานที่ได้รับมอบหมาย",
          style: TextStyle(
            color: primaryTextColor,
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Daily Progress Banner
            if (tasks.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? context.palette.headerDark
                          : context.palette.headerLight,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: (isDark ? Colors.black : context.accent).withValues(alpha: 0.25),
                        blurRadius: 15,
                        offset: const Offset(0, 6),
                      )
                    ],
                  ),
                  child: Stack(
                    children: [
                      // ธีมแดง: ไฟลุกในแบนเนอร์, ธีมเขียว: ใบไม้ปลิวสบาย ๆ
                      Positioned.fill(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 600),
                          child: context.palette.busy
                              ? const FireEffect(key: ValueKey('fire'), flameHeight: 0.75, density: 0.8)
                              : const CalmEffect(key: ValueKey('calm'), leafCount: 5, showWaves: false),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Row(
                              children: [
                                const Icon(Icons.local_fire_department_rounded, color: Colors.amberAccent, size: 22),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    context.palette.busy ? "ไฟลุกแล้ว! รีบเคลียร์งาน" : "ความคืบหน้างานทั้งหมด",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: AnimatedCount(
                              value: (progress * 100).round(),
                              suffix: "%",
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: progress),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, _) => LinearProgressIndicator(
                            value: v,
                            minHeight: 10,
                            backgroundColor: Colors.white.withValues(alpha: 0.25),
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.amberAccent),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          progress >= 1
                              ? "สุดยอด! ทำครบทุกงานแล้ว 🏆"
                              : context.palette.busy
                                  ? "ทำเสร็จอีก ${totalCount - completedCount - kBusyThreshold} งาน ไฟจะดับ 🧯"
                                  : "ทำเสร็จแล้ว $completedCount จากทั้งหมด $totalCount งาน",
                          key: ValueKey('${progress >= 1}-${context.palette.busy}'),
                          style: TextStyle(
                            color: progress >= 1 || context.palette.busy ? Colors.amberAccent : Colors.white70,
                            fontSize: 13,
                            fontWeight: progress >= 1 || context.palette.busy ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Task List
            Expanded(
              child: tasks.isEmpty
                  ? _buildCuteEmptyState(context, isDark)
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      itemCount: tasks.length,
                      itemBuilder: (context, index) {
                        final task = tasks[index];
                        final categoryColor = courseColor(task.courseName, isDark);
                        final categoryIcon = _getCategoryIcon(task.courseName);
                        final bool isOverdue = task.deadline.isBefore(DateTime.now()) && !task.isCompleted;

                        return FadeSlideIn(
                          index: index,
                          child: Dismissible(
                          key: Key(task.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              color: Colors.redAccent.shade200,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text("ลบงานนี้", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                SizedBox(width: 8),
                                Icon(Icons.delete_outline_rounded, color: Colors.white, size: 26),
                              ],
                            ),
                          ),
                          onDismissed: (_) {
                            HapticFeedback.mediumImpact();
                            provider.deleteTask(task.id);
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("ลบงาน '${task.title}' เรียบร้อยแล้ว"),
                                action: SnackBarAction(
                                  label: "เลิกทำ",
                                  onPressed: () => provider.saveTask(task),
                                ),
                              ),
                            );
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: task.isCompleted
                                    ? Colors.transparent
                                    : categoryColor.withValues(alpha: isDark ? 0.3 : 0.2),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isDark ? Colors.black.withValues(alpha: 0.3) : categoryColor.withValues(alpha: 0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(22),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(22),
                                onTap: () => _showTaskDetailsBottomSheet(context, task, categoryColor, categoryIcon),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    children: [
                                      // Custom Checkbox with Animation
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTapUp: (d) => _toggle(provider, task, origin: d.globalPosition),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 250),
                                          curve: Curves.easeOutCubic,
                                          width: task.isCompleted ? 30 : 28,
                                          height: task.isCompleted ? 30 : 28,
                                          decoration: BoxDecoration(
                                            color: task.isCompleted
                                                ? categoryColor
                                                : Colors.transparent,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: task.isCompleted
                                                  ? categoryColor
                                                  : (isDark ? Colors.grey.shade600 : Colors.grey.shade400),
                                              width: 2,
                                            ),
                                          ),
                                          child: AnimatedSwitcher(
                                            duration: const Duration(milliseconds: 250),
                                            transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                                            child: task.isCompleted
                                                ? const Icon(Icons.check_rounded, key: ValueKey(true), color: Colors.white, size: 18)
                                                : const SizedBox.shrink(key: ValueKey(false)),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),

                                      // Category Icon Badge
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: categoryColor.withValues(alpha: isDark ? 0.2 : 0.12),
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        child: Icon(categoryIcon, color: categoryColor, size: 22),
                                      ),
                                      const SizedBox(width: 14),

                                      // Title & Course/Date Details
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              task.title,
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                color: task.isCompleted
                                                    ? (isDark ? Colors.grey.shade600 : Colors.grey.shade500)
                                                    : primaryTextColor,
                                                decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                if (task.courseName != null && task.courseName!.isNotEmpty) ...[
                                                  Flexible(
                                                    child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                    margin: const EdgeInsets.only(right: 8),
                                                    decoration: BoxDecoration(
                                                      color: categoryColor.withValues(alpha: 0.12),
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                    child: Text(
                                                      task.courseName!,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.bold,
                                                        color: categoryColor,
                                                      ),
                                                    ),
                                                    ),
                                                  ),
                                                ],
                                                Icon(
                                                  task.isCompleted ? Icons.auto_delete_outlined : Icons.alarm_rounded,
                                                  size: 13,
                                                  color: isOverdue ? Colors.redAccent : Colors.grey,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  task.isCompleted
                                                      ? _autoDeleteLabel(task)
                                                      : thShortDateTime(task.deadline),
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: isOverdue ? Colors.redAccent : Colors.grey,
                                                    fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),

                                      // More Options Action
                                      IconButton(
                                        icon: const Icon(Icons.more_vert_rounded, color: Colors.grey, size: 20),
                                        onPressed: () => _showTaskDetailsBottomSheet(context, task, categoryColor, categoryIcon),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showTaskForm(context),
        backgroundColor: context.accent,
        foregroundColor: Colors.white,
        elevation: 6,
        icon: const Icon(Icons.add_rounded, size: 24),
        label: const Text("เพิ่มงานใหม่", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      ),
    );
  }

  // Cute Empty State Container
  Widget _buildCuteEmptyState(BuildContext context, bool isDark) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FloatingWidget(
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2A2A3C) : Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: context.accent.withValues(alpha: 0.15),
                      blurRadius: 30,
                      spreadRadius: 10,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.task_alt_rounded,
                  size: 80,
                  color: context.accent,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "ว่างเปล่า! ไม่มีงานค้าง 🎉",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF2D3436),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "เยี่ยมมาก! คุณสะสางงานทั้งหมดเรียบร้อยแล้ว\nกดปุ่มด้านล่างหากต้องการเพิ่มงานใหม่",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Task Details Modal Bottom Sheet
  void _showTaskDetailsBottomSheet(
    BuildContext context,
    TaskModel task,
    Color categoryColor,
    IconData categoryIcon,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provider = context.read<StudyProvider>();
    final bool isOverdue = task.deadline.isBefore(DateTime.now()) && !task.isCompleted;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Category & Status Tags
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(categoryIcon, size: 16, color: categoryColor),
                      const SizedBox(width: 6),
                      Text(
                        task.courseName ?? "ทั่วไป",
                        style: TextStyle(color: categoryColor, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: task.isCompleted
                        ? Colors.green.withValues(alpha: 0.15)
                        : (isOverdue ? Colors.red.withValues(alpha: 0.15) : Colors.orange.withValues(alpha: 0.15)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    task.isCompleted
                        ? "เสร็จสิ้นแล้ว ✅"
                        : (isOverdue ? "เลยกำหนดส่ง ⚠️" : "กำลังดำเนินการ ⏳"),
                    style: TextStyle(
                      color: task.isCompleted ? Colors.green : (isOverdue ? Colors.red : Colors.orange),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Task Title
            Text(
              task.title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF2D3436),
              ),
            ),

            const SizedBox(height: 16),

            // Deadline Date & Time Detail
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2A2A3C) : const Color(0xFFF4F1FD),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Icons.alarm_rounded, color: context.accent, size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("กำหนดส่ง & เวลาแจ้งเตือน", style: TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 2),
                      Text(
                        thFullDateTime(task.deadline),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF2D3436),
                        ),
                      ),
                    ],
                  ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      side: BorderSide(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      showTaskForm(context, task: task);
                    },
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    label: const Text("แก้ไข"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: task.isCompleted ? Colors.orange : context.accent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _toggle(provider, task);
                    },
                    icon: Icon(
                      task.isCompleted ? Icons.settings_backup_restore_rounded : Icons.check_circle_outline_rounded,
                      size: 20,
                    ),
                    label: Text(task.isCompleted ? "ยกเลิกการส่ง" : "ทำเสร็จแล้ว"),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 26),
                  onPressed: () {
                    provider.deleteTask(task.id);
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

}
