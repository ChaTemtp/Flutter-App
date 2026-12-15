import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../utils/thai_date.dart';
import '../theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/study_provider.dart';
import '../widgets/calm_effect.dart';
import '../widgets/fire_effect.dart';
import '../widgets/fx.dart';
import '../widgets/course_form_dialog.dart';
import '../widgets/task_form_dialog.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/quote_editor_sheet.dart';
import 'profile_page.dart';

class HomePage extends StatefulWidget {
  /// เรียกเพื่อสลับไปแท็บอื่น (1 = ตารางเรียน, 2 = รายวิชา, 3 = งาน)
  final ValueChanged<int>? onNavigate;

  const HomePage({super.key, this.onNavigate});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _userName = "นักเรียน";
  List<String> _quotes = motivationalQuotes;
  int _quoteIndex = DateTime.now().day;

  @override
  void initState() {
    super.initState();
    _loadName();
    _loadQuotes();
  }

  Future<void> _loadQuotes() async {
    final quotes = await QuoteStore.load();
    if (!mounted) return;
    setState(() => _quotes = quotes);
  }

  Future<void> _editQuotes() async {
    final result = await showQuoteEditor(context, _quotes);
    if (result == null) return;
    await QuoteStore.save(result);
    if (!mounted) return;
    setState(() {
      _quotes = result;
      _quoteIndex = 0; // โชว์คำล่าสุดที่เพิ่งเขียน
    });
  }

  String? _imagePath;

  Future<void> _loadName() async {
    final prefs = await SharedPreferences.getInstance();
    final imagePath = await ProfileImageStore.load();
    if (!mounted) return;
    setState(() {
      _imagePath = imagePath;
      _userName = prefs.getString('name') ?? "วางแผนการเรียนกัน";
    });
  }


  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudyProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF12121A) : const Color(0xFFF8F6FE);
    final cardColor = isDark ? const Color(0xFF1E1E2C) : Colors.white;
    final primaryTextColor = isDark ? Colors.white : const Color(0xFF2D3436);

    final courseCount = provider.courses.length;
    final pendingTasks = provider.tasks.where((t) => !t.isCompleted).toList();
    final taskCount = pendingTasks.length;

    final todayIndex = DateTime.now().weekday - 1;
    final todaySchedules = provider.schedules.where((s) => s.dayOfWeek == todayIndex).toList();

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Banner
              Container(
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? context.palette.headerDark
                        : context.palette.headerLight,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(36),
                    bottomRight: Radius.circular(36),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isDark ? Colors.black : context.accent).withValues(alpha: 0.2),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // ธีมแดง = ไฟลุก 🔥, ธีมเขียว = ใบไม้ปลิว + แดดอ่อน + คลื่นน้ำ 🌿
                    Positioned.fill(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 600),
                        child: context.palette.busy
                            ? const FireEffect(key: ValueKey('fire'))
                            : const CalmEffect(key: ValueKey('calm')),
                      ),
                    ),
                    // ตอนไฟลุก เว้นที่ใต้การ์ดเพิ่ม ให้เห็นเปลวไฟเต็ม ๆ
                    AnimatedPadding(
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.fromLTRB(24, 24, 24, context.palette.busy ? 64 : 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      greetingForNow(),
                                      style: const TextStyle(color: Colors.white70, fontSize: 16),
                                    ),
                                    Text(
                                      _userName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Pressable(
                                onTap: () async {
                                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage()));
                                  _loadName();
                                },
                                child: Hero(
                                  tag: 'profile-avatar',
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.3),
                                      shape: BoxShape.circle,
                                    ),
                                    child: ProfileAvatar(imagePath: _imagePath, radius: 24),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // บอกว่าทำไมสีแอปเป็นแดง/เขียว (แตะเพื่อไปดูงาน)
                          Pressable(
                            onTap: () => widget.onNavigate?.call(3),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 400),
                              child: context.palette.busy
                                  ? Pulse(
                                      key: const ValueKey('busy'),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.25),
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(color: const Color(0xFFFFB300), width: 1.5),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              "🔥 ไฟลุก! งานค้าง $taskCount งาน",
                                              style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800),
                                            ),
                                            // บอกว่าต้องทำอีกกี่งาน ธีมถึงจะกลับเป็นสีเขียว
                                            Text(
                                              "ทำเสร็จอีก ${math.max(1, taskCount - kBusyThreshold)} งาน ไฟจะดับ 🧯",
                                              style: const TextStyle(color: Color(0xFFFFE082), fontSize: 12, fontWeight: FontWeight.w600),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  : Container(
                                      key: const ValueKey('calm'),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.22),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        taskCount == 0 ? "🌿 ไม่มีงานค้าง สบายใจ" : "🌿 งานค้าง $taskCount งาน ยังสบาย ๆ",
                                        style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: FadeSlideIn(
                                  index: 0,
                                  child: _SummaryCard(
                                    icon: Icons.menu_book_rounded,
                                    number: courseCount,
                                    title: "รายวิชา",
                                    onTap: () => widget.onNavigate?.call(2),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FadeSlideIn(
                                  index: 1,
                                  child: _SummaryCard(
                                    icon: Icons.calendar_today_rounded,
                                    number: todaySchedules.length,
                                    title: "คาบวันนี้",
                                    onTap: () => widget.onNavigate?.call(1),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FadeSlideIn(
                                  index: 2,
                                  child: _SummaryCard(
                                    icon: Icons.assignment_turned_in_rounded,
                                    number: taskCount,
                                    title: "งานค้างส่ง",
                                    color: taskCount > 0 ? Colors.amberAccent : null,
                                    onTap: () => widget.onNavigate?.call(3),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Motivational quote (แตะเพื่อสุ่มคำใหม่)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: FadeSlideIn(
                  index: 3,
                  child: Pressable(
                    onTap: _quotes.isEmpty
                        ? _editQuotes
                        : () => setState(() => _quoteIndex++),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isDark
                              ? [const Color(0xFF1E1E2C), const Color(0xFF26263A)]
                              : [const Color(0xFFFFF4E0), const Color(0xFFFFE8EC)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Text("💡", style: TextStyle(fontSize: 26)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 350),
                              transitionBuilder: (child, anim) => FadeTransition(
                                opacity: anim,
                                child: SlideTransition(
                                  position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(anim),
                                  child: child,
                                ),
                              ),
                              child: Text(
                                _quotes.isEmpty
                                    ? "แตะเพื่อเขียนคำให้กำลังใจของคุณเอง ✍️"
                                    : _quotes[_quoteIndex % _quotes.length],
                                key: ValueKey('$_quoteIndex-${_quotes.length}'),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: _quotes.isEmpty ? Colors.grey : primaryTextColor,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ),
                          // ปุ่มแก้ไขคำให้กำลังใจ (แตะตัวการ์ด = สุ่มคำถัดไป)
                          IconButton(
                            tooltip: "แก้ไขคำให้กำลังใจ",
                            visualDensity: VisualDensity.compact,
                            onPressed: _editQuotes,
                            icon: const Icon(Icons.edit_note_rounded, size: 22, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // Today's Schedule Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        "📅 ตารางเรียนวันนี้",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryTextColor),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      thDate(DateTime.now()),
                      style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              if (todaySchedules.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
                    ),
                    child: const Center(
                      child: Text("🎉 วันนี้ไม่มีตารางเรียน พักผ่อนได้เต็มที่!", style: TextStyle(color: Colors.grey, fontSize: 15)),
                    ),
                  ),
                )
              else
                ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: todaySchedules.length,
                  itemBuilder: (context, index) {
                    final s = todaySchedules[index];
                    final itemColor = courseColor(s.courseName, isDark);

                    return FadeSlideIn(
                      index: index,
                      child: Pressable(
                        onTap: () => widget.onNavigate?.call(1),
                        child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: isDark ? Colors.black.withValues(alpha: 0.3) : itemColor.withValues(alpha: 0.08),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: itemColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              s.startTime,
                              style: TextStyle(fontWeight: FontWeight.bold, color: itemColor, fontSize: 13),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.courseName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryTextColor),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_rounded, size: 13, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        "ห้อง ${s.room}  •  ถึง ${s.endTime}",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: itemColor.withValues(alpha: 0.6)),
                        ],
                      ),
                        ),
                      ),
                    );
                  },
                ),

              const SizedBox(height: 25),

              // Pending Tasks Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        "📝 งานที่ต้องส่ง",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryTextColor),
                      ),
                    ),
                    if (pendingTasks.isNotEmpty) const SizedBox(width: 8),
                    if (pendingTasks.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          "${pendingTasks.length} งาน",
                          style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              if (pendingTasks.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
                    ),
                    child: const Center(
                      child: Text("✅ ไม่มีงานค้างในขณะนี้", style: TextStyle(color: Colors.grey, fontSize: 15)),
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 130,
                  child: ListView.builder(
                    padding: const EdgeInsets.only(left: 24),
                    scrollDirection: Axis.horizontal,
                    itemCount: pendingTasks.length,
                    itemBuilder: (context, index) {
                      final t = pendingTasks[index];
                      final taskColor = courseColor(t.courseName, isDark);
                      final bool isOverdue = t.deadline.isBefore(DateTime.now());

                      return FadeSlideIn(
                        index: index,
                        offset: const Offset(0.3, 0),
                        child: Pressable(
                          onTap: () => widget.onNavigate?.call(3),
                          child: Container(
                        width: 190,
                        margin: const EdgeInsets.only(right: 14, bottom: 8),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: taskColor.withValues(alpha: 0.3), width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: isDark ? Colors.black.withValues(alpha: 0.3) : taskColor.withValues(alpha: 0.08),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            )
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: primaryTextColor),
                            ),
                            if (t.courseName != null && t.courseName!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                t.courseName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: taskColor, fontWeight: FontWeight.bold),
                              ),
                            ],
                            const Spacer(),
                            Row(
                              children: [
                                Icon(
                                  Icons.alarm_rounded,
                                  size: 14,
                                  color: isOverdue ? Colors.redAccent : Colors.grey,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    isOverdue ? "เลยกำหนดแล้ว!" : _timeLeft(t.deadline),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isOverdue ? Colors.redAccent : Colors.grey,
                                      fontSize: 12,
                                      fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

              const SizedBox(height: 25),

              // Quick Actions
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  "⚡ ทางลัดจัดการการเรียน",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryTextColor),
                ),
              ),

              const SizedBox(height: 14),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: _QuickActionBtn(
                        icon: Icons.add_circle_outline_rounded,
                        label: "เพิ่มรายวิชา",
                        color: context.accent,
                        onTap: () => showCourseForm(context),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _QuickActionBtn(
                        icon: Icons.post_add_rounded,
                        label: "เพิ่มงานใหม่",
                        color: const Color(0xFF00CEC9),
                        onTap: () => showTaskForm(context),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  /// ข้อความนับถอยหลังแบบอ่านง่าย เช่น "อีก 2 วัน", "อีก 3 ชม."
  String _timeLeft(DateTime deadline) {
    final diff = deadline.difference(DateTime.now());
    if (diff.inDays >= 1) return "อีก ${diff.inDays} วัน • ${thShortDate(deadline)}";
    if (diff.inHours >= 1) return "อีก ${diff.inHours} ชม. ⏳";
    return "อีก ${diff.inMinutes} นาที 🔥";
  }


}



class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final int number;
  final String title;
  final Color? color;
  final VoidCallback? onTap;

  const _SummaryCard({
    required this.icon,
    required this.number,
    required this.title,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color ?? Colors.white, size: 26),
          const SizedBox(height: 6),
          AnimatedCount(
            value: number,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
      ),
    );
  }
}

class _QuickActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionBtn({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
          border: Border.all(color: color.withValues(alpha: 0.2), width: 1.5),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black.withValues(alpha: 0.3) : color.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, color.withValues(alpha: 0.7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: isDark ? Colors.white : const Color(0xFF2D3436),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
