import 'package:flutter/material.dart';
import '../theme.dart';
import 'package:provider/provider.dart';
import '../models/course.dart';
import '../providers/study_provider.dart';
import '../widgets/fx.dart';
import '../widgets/course_form_dialog.dart';

class CoursesPage extends StatelessWidget {
  const CoursesPage({super.key});


  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudyProvider>();
    final courses = provider.courses;

    final isDark = Theme.of(context).brightness == Brightness.dark;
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
          "📚 รายวิชาทั้งหมด",
          style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.w800, fontSize: 22),
        ),
      ),
      body: SafeArea(
        child: courses.isEmpty
            ? _buildCuteEmptyState(context, isDark)
            : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                itemCount: courses.length,
                itemBuilder: (context, i) {
                  final c = courses[i];
                  final cColor = courseColor(c.name, isDark);

                  return FadeSlideIn(
                    index: i,
                    child: Pressable(
                      onTap: () => showCourseForm(context, course: c),
                      child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: cColor.withValues(alpha: 0.25), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: isDark ? Colors.black.withValues(alpha: 0.3) : cColor.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [cColor, cColor.withValues(alpha: 0.65)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [BoxShadow(color: cColor.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
                            ),
                            // ตัวอักษรแรกของชื่อวิชาเป็น "โลโก้" ประจำวิชา
                            child: Text(
                              c.name.characters.first.toUpperCase(),
                              style: TextStyle(color: readableOn(cColor), fontSize: 24, fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: primaryTextColor),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    if (c.code.isNotEmpty)
                                      Flexible(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: cColor.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            c.code,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: cColor),
                                          ),
                                        ),
                                      ),
                                    const SizedBox(width: 8),
                                    Text(
                                      "${c.credits} หน่วยกิต",
                                      style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                                if (c.teacher.isNotEmpty && c.teacher != "-") ...[
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.person_outline_rounded, size: 14, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          c.teacher,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 13, color: Colors.grey),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, color: Colors.blueAccent, size: 22),
                                onPressed: () => showCourseForm(context, course: c),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 22),
                                onPressed: () => _confirmDelete(context, provider, c),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                      ),
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showCourseForm(context),
        backgroundColor: context.accent,
        elevation: 6,
        icon: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
        label: const Text("เพิ่มรายวิชา", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
      ),
    );
  }

  Widget _buildCuteEmptyState(BuildContext context, bool isDark) {
    return Center(
      child: Padding(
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
                  Icons.menu_book_rounded,
                  size: 80,
                  color: context.accent,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "ยังไม่มีรายวิชา 📚",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF2D3436),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "กดปุ่มด้านล่างเพื่อเพิ่มรายวิชาแรกของคุณ\nและเริ่มวางแผนตารางเรียนได้ทันที!",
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

  void _confirmDelete(BuildContext context, StudyProvider provider, Course course) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final classCount = provider.schedules.where((s) => s.courseName == course.name).length;
    final taskCount = provider.tasks.where((t) => t.courseName == course.name).length;
    var deleteTasks = false;

    showPopDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text("ลบรายวิชา?"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("ลบวิชา '${course.name}'"),
              if (classCount > 0) ...[
                const SizedBox(height: 8),
                Text("• คาบเรียน $classCount คาบจะถูกลบออกจากตารางด้วย",
                    style: const TextStyle(color: Colors.grey, fontSize: 13)),
              ],
              if (taskCount > 0) ...[
                const SizedBox(height: 4),
                CheckboxListTile(
                  value: deleteTasks,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: Colors.redAccent,
                  title: Text("ลบงานของวิชานี้ด้วย ($taskCount งาน)"),
                  subtitle: Text(deleteTasks ? "งานจะถูกลบถาวร" : "ไม่ติ๊ก = เก็บงานไว้เป็นงาน \"ทั่วไป\""),
                  onChanged: (v) => setDialogState(() => deleteTasks = v ?? false),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("ยกเลิก", style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                provider.deleteCourse(course.id, deleteTasks: deleteTasks);
                Navigator.pop(ctx);
              },
              child: const Text("ยืนยันลบ"),
            ),
          ],
        ),
      ),
    );
  }

}


