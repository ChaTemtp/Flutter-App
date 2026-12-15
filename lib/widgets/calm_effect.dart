import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'fire_effect.dart';

/// เอฟเฟกต์สบาย ๆ สำหรับธีมเขียว: ใบไม้ปลิวช้า ๆ + แสงแดดอ่อน ๆ หายใจ + คลื่นน้ำนุ่ม ๆ ที่ขอบล่าง
class CalmEffect extends StatefulWidget {
  final int leafCount;
  final bool showWaves;

  const CalmEffect({super.key, this.leafCount = 9, this.showWaves = true});

  @override
  State<CalmEffect> createState() => _CalmEffectState();
}

class _CalmEffectState extends State<CalmEffect> with SingleTickerProviderStateMixin, EffectClock {
  @override
  double get stillTime => 4;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: SizedBox.expand(
          child: CustomPaint(painter: _CalmPainter(time, widget.leafCount, widget.showWaves)),
        ),
      ),
    );
  }
}

class _Leaf {
  final double x; // ตำแหน่งเริ่ม (0-1)
  final double period; // วินาทีต่อการปลิวผ่าน 1 รอบ
  final double phase;
  final double size;
  final double sway;
  final double spin;

  const _Leaf(this.x, this.period, this.phase, this.size, this.sway, this.spin);
}

class _CalmPainter extends CustomPainter {
  final ValueNotifier<double> time;
  final int leafCount;
  final bool showWaves;

  _CalmPainter(this.time, this.leafCount, this.showWaves) : super(repaint: time);

  static final Map<int, List<_Leaf>> _cache = {};

  static List<_Leaf> _leavesFor(int n) => _cache.putIfAbsent(n, () {
        final r = math.Random(3);
        return List.generate(n, (i) {
          return _Leaf(
            (i + r.nextDouble()) / n,
            9 + r.nextDouble() * 7,
            r.nextDouble() * 16,
            7 + r.nextDouble() * 6,
            18 + r.nextDouble() * 22,
            0.6 + r.nextDouble() * 0.8,
          );
        });
      });

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final w = size.width, h = size.height;

    // แสงแดดอ่อน ๆ มุมขวาบน ค่อย ๆ หายใจเข้าออก
    final sunCenter = Offset(w * 0.86, h * 0.12);
    final sunR = w * 0.38 * (1 + 0.06 * math.sin(t * 0.7));
    canvas.drawCircle(
      sunCenter,
      sunR,
      Paint()
        ..shader = RadialGradient(colors: [
          Colors.white.withValues(alpha: 0.28),
          Colors.white.withValues(alpha: 0.08),
          Colors.white.withValues(alpha: 0),
        ], stops: const [0, 0.45, 1])
            .createShader(Rect.fromCircle(center: sunCenter, radius: sunR)),
    );

    // คลื่นน้ำ 2 ชั้นไหลช้า ๆ
    if (showWaves) {
      for (var k = 0; k < 2; k++) {
        final base = h * (k == 0 ? 0.86 : 0.92);
        final amp = 6.0 - k * 2;
        final path = Path()..moveTo(0, h);
        for (double x = 0; x <= w + 6; x += 6) {
          path.lineTo(x, base + math.sin(x / w * math.pi * 2 * 1.3 + t * (0.5 + k * 0.3) + k * 2) * amp);
        }
        path
          ..lineTo(w, h)
          ..close();
        canvas.drawPath(path, Paint()..color = Colors.white.withValues(alpha: k == 0 ? 0.10 : 0.08));
      }
    }

    // ใบไม้ปลิวลงช้า ๆ พร้อมหมุนตัว
    for (final leaf in _leavesFor(leafCount)) {
      final p = ((t + leaf.phase) % leaf.period) / leaf.period; // 0 = บน, 1 = ล่าง
      final x = leaf.x * w + math.sin(t * 0.8 + leaf.phase) * leaf.sway + p * 30;
      final y = -20 + p * (h + 40);
      // จางเข้าตอนเริ่ม จางออกตอนจบ
      final fade = math.min(1.0, math.min(p, 1 - p) * 6);
      final angle = math.sin(t * leaf.spin + leaf.phase) * 0.9 + p * 2;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      final s = leaf.size;
      final leafPath = Path()
        ..moveTo(0, -s)
        ..quadraticBezierTo(s * 0.75, 0, 0, s)
        ..quadraticBezierTo(-s * 0.75, 0, 0, -s)
        ..close();
      canvas.drawPath(leafPath, Paint()..color = Colors.white.withValues(alpha: 0.32 * fade));
      // เส้นกลางใบ
      canvas.drawLine(
        Offset(0, -s * 0.8),
        Offset(0, s * 0.8),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35 * fade)
          ..strokeWidth = 0.8,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CalmPainter old) => old.leafCount != leafCount || old.showWaves != showWaves;
}
