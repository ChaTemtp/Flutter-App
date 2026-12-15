import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';
import '../models/schedule.dart';
import '../utils/time_utils.dart';
import 'fx.dart';

/// ตารางเรียนแบบตาราง: แถว = วัน, คอลัมน์ = ชั่วโมง (เลื่อนซ้าย-ขวาได้)
/// คาบเรียนแต่ละคาบเป็นบล็อกสียาวตามเวลาเริ่ม-จบ
class TimetableGrid extends StatefulWidget {
  final List<ScheduleModel> schedules;
  final bool isDark;
  final Color Function(String courseName) colorFor;
  final int Function(String courseName) pendingTasksFor;
  final void Function(ScheduleModel schedule) onTapClass;
  final void Function(int dayIndex, int hour) onTapEmpty;

  const TimetableGrid({
    super.key,
    required this.schedules,
    required this.isDark,
    required this.colorFor,
    required this.pendingTasksFor,
    required this.onTapClass,
    required this.onTapEmpty,
  });

  static const hourWidth = 76.0;
  static const rowHeight = 72.0;
  static const dayLabelWidth = 46.0;
  static const headerHeight = 28.0;

  static const dayShort = ["จ.", "อ.", "พ.", "พฤ.", "ศ.", "ส.", "อา."];

  @override
  State<TimetableGrid> createState() => _TimetableGridState();
}

class _Placed {
  final ScheduleModel schedule;
  final int start; // นาทีนับจากเที่ยงคืน
  final int end;
  int lane = 0;
  int laneCount = 1;
  _Placed(this.schedule, this.start, this.end);
}

class _TimetableGridState extends State<TimetableGrid> {
  late final ScrollController _hScroll;

  @override
  void initState() {
    super.initState();
    // เปิดมาแล้วเลื่อนไปใกล้ ๆ เวลาปัจจุบัน ถ้าตอนนี้อยู่นอกช่วงเรียน (เช่น กลางคืน)
    // ให้เลื่อนไปที่คาบแรกสุดแทน จะได้ไม่เห็นแต่ช่องว่าง
    final (first, last) = _hourRange();
    final now = DateTime.now().hour;
    int target;
    if (now >= first && now < last) {
      target = now - 1;
    } else {
      final starts = widget.schedules.map((s) => parseTimeOfDay(s.startTime)?.hour).whereType<int>();
      target = starts.isEmpty ? first : starts.reduce(math.min);
    }
    final offset = math.max(0, target - first) * TimetableGrid.hourWidth;
    _hScroll = ScrollController(initialScrollOffset: offset.toDouble());
  }

  @override
  void dispose() {
    _hScroll.dispose();
    super.dispose();
  }

  /// ช่วงชั่วโมงที่แสดง: อย่างน้อย 08:00-17:00 และขยายให้ครอบทุกคาบ
  (int, int) _hourRange() {
    var first = 8, last = 17;
    for (final s in widget.schedules) {
      final st = parseTimeOfDay(s.startTime);
      final en = parseTimeOfDay(s.endTime);
      if (st != null) first = math.min(first, st.hour);
      if (en != null) last = math.max(last, en.minute > 0 ? en.hour + 1 : en.hour);
    }
    return (first, math.min(last, 24));
  }

  /// จัดคาบที่เวลาทับกันให้อยู่คนละเลน (แบ่งความสูงแถวกัน)
  List<_Placed> _layoutDay(List<ScheduleModel> list) {
    final items = <_Placed>[];
    for (final s in list) {
      final st = parseTimeOfDay(s.startTime);
      if (st == null) continue;
      final en = parseTimeOfDay(s.endTime);
      var end = en == null ? minutesOf(st) + 60 : minutesOf(en);
      if (end <= minutesOf(st)) end = minutesOf(st) + 60;
      items.add(_Placed(s, minutesOf(st), end));
    }
    items.sort((a, b) => a.start.compareTo(b.start));

    final result = <_Placed>[];
    var cluster = <_Placed>[];
    var laneEnds = <int>[];
    var clusterEnd = -1;
    void flush() {
      for (final p in cluster) {
        p.laneCount = laneEnds.length;
      }
      result.addAll(cluster);
      cluster = [];
      laneEnds = [];
    }

    for (final p in items) {
      if (cluster.isNotEmpty && p.start >= clusterEnd) flush();
      var lane = laneEnds.indexWhere((e) => e <= p.start);
      if (lane == -1) {
        lane = laneEnds.length;
        laneEnds.add(p.end);
      } else {
        laneEnds[lane] = p.end;
      }
      p.lane = lane;
      cluster.add(p);
      clusterEnd = math.max(clusterEnd, p.end);
    }
    flush();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final (firstHour, lastHour) = _hourRange();
    final hours = lastHour - firstHour;
    final todayIndex = DateTime.now().weekday - 1;

    // จ.-ศ. แสดงเสมอ, ส.-อา. แสดงเมื่อมีคาบ (หรือวันนี้เป็นวันหยุด)
    final days = [
      for (var d = 0; d < 7; d++)
        if (d < 5 || d == todayIndex || widget.schedules.any((s) => s.dayOfWeek == d)) d,
    ];

    final lineColor = isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.06);
    final labelColor = isDark ? Colors.white60 : Colors.black54;
    final cardColor = isDark ? const Color(0xFF1E1E2C) : Colors.white;

    var blockIndex = 0;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withValues(alpha: 0.3) : context.accent.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // คอลัมน์ชื่อวัน (ไม่เลื่อนตาม)
          SizedBox(
            width: TimetableGrid.dayLabelWidth,
            child: Column(
              children: [
                const SizedBox(height: TimetableGrid.headerHeight),
                for (final d in days)
                  Container(
                    height: TimetableGrid.rowHeight,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(border: Border(top: BorderSide(color: lineColor))),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      decoration: d == todayIndex
                          ? BoxDecoration(color: context.accent, borderRadius: BorderRadius.circular(10))
                          : null,
                      child: Text(
                        TimetableGrid.dayShort[d],
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: d == todayIndex ? Colors.white : labelColor,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // ส่วนตาราง (เลื่อนซ้าย-ขวา)
          Expanded(
            child: SingleChildScrollView(
              controller: _hScroll,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: hours * TimetableGrid.hourWidth,
                child: Column(
                  children: [
                    // หัวตาราง: เวลา
                    SizedBox(
                      height: TimetableGrid.headerHeight,
                      child: Row(
                        children: [
                          for (var h = firstHour; h < lastHour; h++)
                            SizedBox(
                              width: TimetableGrid.hourWidth,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 4, top: 8),
                                child: Text(
                                  '${h.toString().padLeft(2, '0')}:00',
                                  style: TextStyle(fontSize: 11, color: labelColor, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    for (final d in days)
                      SizedBox(
                        height: TimetableGrid.rowHeight,
                        child: Stack(
                          children: [
                            // ช่องว่างแต่ละชั่วโมง: แตะเพื่อเพิ่มคาบ
                            Row(
                              children: [
                                for (var h = firstHour; h < lastHour; h++)
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => widget.onTapEmpty(d, h),
                                    child: Container(
                                      width: TimetableGrid.hourWidth,
                                      decoration: BoxDecoration(
                                        color: d == todayIndex ? context.accent.withValues(alpha: isDark ? 0.08 : 0.04) : null,
                                        border: Border(
                                          top: BorderSide(color: lineColor),
                                          left: BorderSide(color: lineColor),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            // บล็อกคาบเรียน
                            for (final p in _layoutDay(widget.schedules.where((s) => s.dayOfWeek == d).toList()))
                              _buildBlock(p, firstHour, blockIndex++),
                            // เส้นเวลาปัจจุบัน
                            if (d == todayIndex) ..._nowLine(firstHour, lastHour),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _nowLine(int firstHour, int lastHour) {
    final now = DateTime.now();
    final m = now.hour * 60 + now.minute;
    if (m < firstHour * 60 || m >= lastHour * 60) return const [];
    final x = (m - firstHour * 60) / 60 * TimetableGrid.hourWidth;
    return [
      Positioned(
        left: x - 1,
        top: 0,
        bottom: 0,
        child: IgnorePointer(child: Container(width: 2, color: Colors.redAccent)),
      ),
      Positioned(
        left: x - 4,
        top: 0,
        child: IgnorePointer(
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
          ),
        ),
      ),
    ];
  }

  Widget _buildBlock(_Placed p, int firstHour, int index) {
    final s = p.schedule;
    final color = widget.colorFor(s.courseName);
    final pending = widget.pendingTasksFor(s.courseName);
    final laneHeight = TimetableGrid.rowHeight / p.laneCount;
    final left = (p.start - firstHour * 60) / 60 * TimetableGrid.hourWidth;
    final width = (p.end - p.start) / 60 * TimetableGrid.hourWidth;
    final compact = laneHeight < 50;

    return Positioned(
      left: left + 2,
      width: math.max(width - 4, 20),
      top: p.lane * laneHeight + 3,
      height: laneHeight - 6,
      child: FadeSlideIn(
        index: index,
        offset: const Offset(0, 0.3),
        child: Pressable(
          onTap: () => widget.onTapClass(s),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: compact ? 3 : 6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color, color.withValues(alpha: 0.75)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 6, offset: const Offset(0, 2)),
                    ],
                  ),
                  // เนื้อหาเกินกล่องจะถูกตัด ไม่ขึ้นแถบเหลือง-ดำ
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.courseName,
                          maxLines: compact ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: readableOn(color),
                            fontWeight: FontWeight.bold,
                            fontSize: compact ? 11 : 12.5,
                            height: 1.2,
                          ),
                        ),
                        if (!compact)
                          Text(
                            s.room == "-" ? "${s.startTime}-${s.endTime}" : "${s.startTime} • ${s.room}",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: readableOn(color).withValues(alpha: 0.85), fontSize: 10.5),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (pending > 0)
                Positioned(
                  top: -3,
                  right: -3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    constraints: const BoxConstraints(minWidth: 18),
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text(
                      '$pending',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
