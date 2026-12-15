import 'package:flutter/material.dart';
import '../theme.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../providers/study_provider.dart';
import '../models/schedule.dart';
import '../widgets/class_detail_sheet.dart';
import '../widgets/fx.dart';
import '../widgets/schedule_form_dialog.dart';
import '../widgets/timetable_grid.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  late int selectedDay;

  final List<String> days = ["จ", "อ", "พ", "พฤ", "ศ", "ส", "อา"];
  final List<String> fullDays = ["วันจันทร์", "วันอังคาร", "วันพุธ", "วันพฤหัสบดี", "วันศุกร์", "วันเสาร์", "วันอาทิตย์"];

  @override
  void initState() {
    super.initState();
    selectedDay = DateTime.now().weekday - 1;
    _loadViewMode();
  }

  int _slideDir = 1;

  void _selectDay(int day) {
    if (day == selectedDay || day < 0 || day > 6) return;
    HapticFeedback.selectionClick();
    setState(() {
      _slideDir = day > selectedDay ? 1 : -1;
      selectedDay = day;
    });
  }

  /// true = ตารางแบบตาราง (ค่าเริ่มต้น), false = รายวัน — จำค่าไว้ในเครื่อง
  bool _gridView = true;

  Future<void> _loadViewMode() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _gridView = prefs.getString('schedule_view') != 'list');
  }

  Future<void> _toggleView() async {
    HapticFeedback.selectionClick();
    setState(() => _gridView = !_gridView);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('schedule_view', _gridView ? 'grid' : 'list');
  }

  void _openClass(ScheduleModel s, bool isDark) {
    showClassDetailSheet(context, s, courseColor(s.courseName, isDark));
  }

  Widget _buildGridView(StudyProvider provider, bool isDark, Color primaryTextColor) {
    final schedules = provider.schedules;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  schedules.isEmpty
                      ? "แตะช่องว่างในตาราง หรือกด + เพื่อเพิ่มคาบแรก ✨"
                      : "แตะที่คาบเพื่อดูรายละเอียดและงานของวิชา 👆",
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ),
              Text(
                "${schedules.length} คาบ/สัปดาห์",
                style: TextStyle(color: context.accent, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TimetableGrid(
            schedules: schedules,
            isDark: isDark,
            colorFor: (name) => courseColor(name, isDark),
            pendingTasksFor: (name) => provider.tasks.where((t) => t.courseName == name && !t.isCompleted).length,
            onTapClass: (s) => _openClass(s, isDark),
            onTapEmpty: (day, hour) {
              HapticFeedback.selectionClick();
              _showAddScheduleDialog(context, day: day, hour: hour);
            },
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final int todayIndex = DateTime.now().weekday - 1;
    final provider = context.watch<StudyProvider>();
    final daySchedules = provider.schedules.where((s) => s.dayOfWeek == selectedDay).toList();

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
          "📅 ตารางเรียน",
          style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.w800, fontSize: 22),
        ),
        actions: [
          IconButton(
            tooltip: _gridView ? "ดูแบบรายวัน" : "ดูแบบตาราง",
            onPressed: _toggleView,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) => RotationTransition(
                turns: Tween(begin: 0.75, end: 1.0).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Icon(
                _gridView ? Icons.view_agenda_rounded : Icons.grid_view_rounded,
                key: ValueKey(_gridView),
                color: context.accent,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _gridView
              ? KeyedSubtree(
                  key: const ValueKey('grid'),
                  child: _buildGridView(provider, isDark, primaryTextColor),
                )
              : Column(
          key: const ValueKey('list'),
          children: [
            // Day Selector Chips Bar
            Container(
              height: 88,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: days.length,
                itemBuilder: (context, index) {
                  final bool isSelected = selectedDay == index;
                  final bool isToday = todayIndex == index;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () => _selectDay(index),
                      child: Column(
                        children: [
                          // เด้งเฉพาะขนาด (AnimatedScale) — ห้ามใช้ easeOutBack กับ decoration
                          // เพราะ curve ที่เกินค่าจะทำให้ blur ของเงาติดลบแล้ว error
                          AnimatedScale(
                            scale: isSelected ? 1.1 : 1.0,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutBack,
                            child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              gradient: isSelected
                                  ? LinearGradient(
                                      colors: [context.accent, context.palette.soft],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    )
                                  : null,
                              color: isSelected
                                  ? null
                                  : (isToday ? context.accent.withValues(alpha: 0.2) : cardColor),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? context.accent
                                    : (isToday ? context.accent : Colors.transparent),
                                width: 2,
                              ),
                              boxShadow: isSelected
                                  ? [BoxShadow(color: context.accent.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))]
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              days[index],
                              style: TextStyle(
                                color: isSelected ? Colors.white : (isToday ? context.accent : primaryTextColor),
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          ),
                          const SizedBox(height: 6),
                          if (isToday)
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(color: context.accent, shape: BoxShape.circle),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            Expanded(
              // ปัดซ้าย/ขวาเพื่อเปลี่ยนวัน
              child: GestureDetector(
                onHorizontalDragEnd: (d) {
                  final v = d.primaryVelocity ?? 0;
                  if (v < -250) _selectDay(selectedDay + 1);
                  if (v > 250) _selectDay(selectedDay - 1);
                },
                child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) {
                  final incoming = child.key == ValueKey(selectedDay);
                  final dx = (incoming ? 0.15 : -0.15) * _slideDir;
                  return FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween(begin: Offset(dx, 0), end: Offset.zero).animate(anim),
                      child: child,
                    ),
                  );
                },
                child: SingleChildScrollView(
                key: ValueKey(selectedDay),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // ชื่อวันยาว ๆ (เช่น วันพฤหัสบดี) จะย่อให้พอดีแทนที่จะล้นจอ
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              fullDays[selectedDay],
                              maxLines: 1,
                              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: primaryTextColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (selectedDay == todayIndex)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: context.accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text("วันนี้", style: TextStyle(color: context.accent, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        const Spacer(),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "${daySchedules.length} คาบ",
                            style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    if (daySchedules.isEmpty)
                      _buildEmptyDayCard(isDark)
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: daySchedules.length,
                        itemBuilder: (context, index) {
                          final s = daySchedules[index];
                          final itemColor = courseColor(s.courseName, isDark);

                          return FadeSlideIn(
                            index: index,
                            child: Pressable(
                              onTap: () => _openClass(s, isDark),
                              child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: itemColor.withValues(alpha: 0.25), width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: isDark ? Colors.black.withValues(alpha: 0.3) : itemColor.withValues(alpha: 0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: itemColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(s.startTime, style: TextStyle(fontWeight: FontWeight.bold, color: itemColor, fontSize: 13)),
                                      Icon(Icons.arrow_downward_rounded, size: 12, color: itemColor),
                                      Text(s.endTime, style: TextStyle(fontWeight: FontWeight.bold, color: itemColor, fontSize: 13)),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.courseName,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: primaryTextColor),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.location_on_rounded, size: 14, color: Colors.grey),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              "ห้อง ${s.room}",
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
                                // เมนู ⋮ (แก้ไข / ลบ) — ใช้ปุ่มเดียวเพื่อไม่ให้การ์ดล้นจอแคบ
                                PopupMenuButton<String>(
                                  tooltip: "ตัวเลือก",
                                  icon: const Icon(Icons.more_vert_rounded, color: Colors.grey),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: ListTile(
                                        leading: Icon(Icons.edit_outlined, color: context.accent),
                                        title: Text("แก้ไขคาบ"),
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: ListTile(
                                        leading: Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                                        title: Text("ลบคาบ"),
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ],
                                  onSelected: (action) {
                                    if (action == 'edit') {
                                      showScheduleForm(context, existing: s);
                                      return;
                                    }
                                    HapticFeedback.mediumImpact();
                                    provider.deleteSchedule(s.id);
                                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text("ลบคาบ '${s.courseName}' แล้ว"),
                                        action: SnackBarAction(label: "เลิกทำ", onPressed: () => provider.saveSchedule(s)),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                              ),
                            ),
                          );
                        },
                      ),

                    const SizedBox(height: 104),
                  ],
                ),
              ),
              ),
              ),
            ),
          ],
        ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddScheduleDialog(context),
        backgroundColor: context.accent,
        elevation: 6,
        icon: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
        label: const Text("เพิ่มคาบเรียน", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
      ),
    );
  }

  Widget _buildEmptyDayCard(bool isDark) {
    return Pressable(
      onTap: () => _showAddScheduleDialog(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: context.accent.withValues(alpha: 0.3), width: 1.5),
          boxShadow: [
            BoxShadow(color: context.accent.withValues(alpha: 0.1), blurRadius: 15, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          children: [
            const FloatingWidget(
              distance: 6,
              child: Text("😴", style: TextStyle(fontSize: 48)),
            ),
            const SizedBox(height: 12),
            Text(
              "ยังไม่มีคาบเรียนใน${fullDays[selectedDay]}",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : const Color(0xFF2D3436)),
            ),
            const SizedBox(height: 4),
            const Text(
              "แตะที่นี่เพื่อเพิ่มคาบเรียน",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddScheduleDialog(BuildContext context, {int? day, int? hour}) {
    showScheduleForm(context, day: day ?? selectedDay, hour: hour);
  }
}