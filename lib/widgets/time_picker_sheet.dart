import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme.dart';
import 'package:flutter/services.dart';
import '../utils/time_utils.dart';
import 'fx.dart';

/// เวลาที่มักใช้บ่อย แตะทีเดียวได้เลย ไม่ต้องหมุน
const _quickTimes = [
  TimeOfDay(hour: 8, minute: 0),
  TimeOfDay(hour: 9, minute: 0),
  TimeOfDay(hour: 10, minute: 0),
  TimeOfDay(hour: 11, minute: 0),
  TimeOfDay(hour: 13, minute: 0),
  TimeOfDay(hour: 14, minute: 0),
  TimeOfDay(hour: 15, minute: 0),
  TimeOfDay(hour: 16, minute: 0),
];

TimeOfDay _roundTo5(TimeOfDay t) => TimeOfDay(hour: t.hour, minute: t.minute - t.minute % 5);

TimeOfDay addMinutes(TimeOfDay t, int minutes) {
  final total = (minutesOf(t) + minutes).clamp(0, 23 * 60 + 55);
  return TimeOfDay(hour: total ~/ 60, minute: total % 60);
}

/// เลือกเวลาแบบวงล้อหมุน (24 ชม., ทีละ 5 นาที) + ปุ่มเวลายอดนิยม
/// ใช้แทน showTimePicker แบบหน้าปัดนาฬิกาที่เลือกยาก
Future<TimeOfDay?> pickTime(BuildContext context, TimeOfDay initial, {String title = "เลือกเวลา"}) {
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _TimePickerSheet(initial: _roundTo5(initial), title: title),
  );
}

class _TimePickerSheet extends StatefulWidget {
  final TimeOfDay initial;
  final String title;
  const _TimePickerSheet({required this.initial, required this.title});

  @override
  State<_TimePickerSheet> createState() => _TimePickerSheetState();
}

class _TimePickerSheetState extends State<_TimePickerSheet> {
  late TimeOfDay _value = widget.initial;
  // เปลี่ยน key เพื่อให้วงล้อหมุนไปที่เวลาใหม่เมื่อแตะปุ่มลัด
  int _wheelKey = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF2D3436);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(10)),
              ),
              const SizedBox(height: 14),
              Text(widget.title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
              const SizedBox(height: 4),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                child: Text(
                  "${formatHHmm(_value)} น.",
                  key: ValueKey(_value),
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: context.accent),
                ),
              ),
              const SizedBox(height: 12),
              // ปุ่มเวลายอดนิยม
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final t in _quickTimes)
                    ChoiceChip(
                      label: Text(formatHHmm(t)),
                      selected: t == _value,
                      showCheckmark: false,
                      selectedColor: context.accent,
                      labelStyle: TextStyle(
                        color: t == _value ? Colors.white : textColor,
                        fontWeight: FontWeight.bold,
                      ),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _value = t;
                          _wheelKey++;
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              const Text("หรือหมุนเลือกเอง", style: TextStyle(color: Colors.grey, fontSize: 12)),
              SizedBox(
                height: 170,
                child: CupertinoTheme(
                  data: CupertinoThemeData(
                    brightness: isDark ? Brightness.dark : Brightness.light,
                    textTheme: CupertinoTextThemeData(
                      dateTimePickerTextStyle: TextStyle(fontSize: 24, color: textColor),
                    ),
                  ),
                  child: CupertinoDatePicker(
                    key: ValueKey(_wheelKey),
                    mode: CupertinoDatePickerMode.time,
                    use24hFormat: true,
                    minuteInterval: 5,
                    initialDateTime: DateTime(2000, 1, 1, _value.hour, _value.minute),
                    onDateTimeChanged: (d) => setState(() => _value = TimeOfDay(hour: d.hour, minute: d.minute)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => Navigator.pop(context, _value),
                  child: const Text("ตกลง", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ช่องเลือกเวลาเริ่ม-จบของคาบเรียน + ปุ่มความยาวคาบ (คำนวณเวลาจบให้เอง)
class TimeRangeField extends StatelessWidget {
  final TimeOfDay start;
  final TimeOfDay end;
  final void Function(TimeOfDay start, TimeOfDay end) onChanged;

  const TimeRangeField({super.key, required this.start, required this.end, required this.onChanged});

  static const _durations = [60, 90, 120, 180];

  String _durationLabel(int m) => m % 60 == 0 ? "${m ~/ 60} ชม." : "${m / 60} ชม.";

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final duration = minutesOf(end) - minutesOf(start);
    final invalid = duration <= 0;

    Widget box(String label, TimeOfDay t, VoidCallback onTap, {bool error = false}) {
      return Expanded(
        child: Pressable(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: context.accent.withValues(alpha: isDark ? 0.18 : 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: error ? Colors.redAccent : context.accent.withValues(alpha: 0.3), width: 1.5),
            ),
            child: Column(
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                Text(
                  formatHHmm(t),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: error ? Colors.redAccent : context.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            box("เริ่ม", start, () async {
              final t = await pickTime(context, start, title: "เวลาเริ่มเรียน");
              if (t == null) return;
              // เลื่อนเวลาเริ่ม -> เลื่อนเวลาจบตาม โดยคงความยาวคาบเดิม
              onChanged(t, addMinutes(t, invalid ? 60 : duration));
            }),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.arrow_forward_rounded, color: Colors.grey),
            ),
            box("จบ", end, () async {
              final t = await pickTime(context, end, title: "เวลาเลิกเรียน");
              if (t != null) onChanged(start, t);
            }, error: invalid),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final m in _durations)
              ChoiceChip(
                label: Text(_durationLabel(m)),
                selected: duration == m,
                showCheckmark: false,
                selectedColor: context.accent,
                labelStyle: TextStyle(
                  color: duration == m ? Colors.white : null,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  onChanged(start, addMinutes(start, m));
                },
              ),
          ],
        ),
        if (invalid)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text("เวลาจบต้องอยู่หลังเวลาเริ่ม", style: TextStyle(color: Colors.redAccent, fontSize: 12)),
          ),
      ],
    );
  }
}
