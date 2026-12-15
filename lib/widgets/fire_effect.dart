import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// ตัวนับเวลาที่เดินไปเรื่อย ๆ สำหรับเอฟเฟกต์ที่วาดเอง (ไม่วนลูป เลยไม่กระตุกตอนขึ้นรอบใหม่)
/// และเคารพการตั้งค่า "ลดการเคลื่อนไหว" ของเครื่อง
mixin EffectClock<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  final time = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker((elapsed) => time.value = elapsed.inMicroseconds / 1e6);

  /// เวลาที่ใช้วาดภาพนิ่งตอนปิด animation
  double get stillTime => 1.5;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      if (_ticker.isActive) _ticker.stop();
      time.value = stillTime;
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    time.dispose();
    super.dispose();
  }
}

/// เอฟเฟกต์ไฟลุกแบบอนุภาค: ก้อนแสงพุ่งขึ้นจากด้านล่าง เปลี่ยนสี เหลือง -> ส้ม -> แดง -> จาง
/// วาดด้วยการ "บวกแสง" ทำให้ตรงที่ซ้อนกันสว่างเป็นแกนไฟ
class FireEffect extends StatefulWidget {
  /// ความสูงของไฟเทียบกับความสูงพื้นที่ (0-1)
  final double flameHeight;

  /// ความหนาแน่นของไฟ (1 = ปกติ)
  final double density;

  const FireEffect({super.key, this.flameHeight = 0.6, this.density = 1});

  @override
  State<FireEffect> createState() => _FireEffectState();
}

class _FireEffectState extends State<FireEffect> with SingleTickerProviderStateMixin, EffectClock {
  @override
  Widget build(BuildContext context) {
    // SizedBox.expand: ต้องขยายเต็มพื้นที่เสมอ (อยู่ใน AnimatedSwitcher ที่ให้ขนาดแบบหลวม ๆ จะกลายเป็น 0x0)
    return IgnorePointer(
      child: RepaintBoundary(
        child: SizedBox.expand(
          child: CustomPaint(painter: _FirePainter(time, widget.flameHeight, widget.density)),
        ),
      ),
    );
  }
}

class _Flame {
  final double x; // ตำแหน่งฐาน (0-1)
  final double life; // อายุ (วินาที)
  final double phase;
  final double size; // รัศมีตอนเกิด (สัดส่วนของความสูงไฟ)
  final double sway;
  final double rise; // ขึ้นสูงแค่ไหน (สัดส่วนของความสูงไฟ)

  const _Flame(this.x, this.life, this.phase, this.size, this.sway, this.rise);
}

class _FirePainter extends CustomPainter {
  final ValueNotifier<double> time;
  final double flameHeight;
  final double density;

  _FirePainter(this.time, this.flameHeight, this.density) : super(repaint: time);

  static final Map<int, List<_Flame>> _cache = {};
  static final List<_Flame> _sparks = List.generate(22, (i) {
    final r = math.Random(1000 + i);
    return _Flame(r.nextDouble(), 1.4 + r.nextDouble() * 1.2, r.nextDouble() * 3, 0, 8 + r.nextDouble() * 18, 1);
  });

  static List<_Flame> _flamesFor(int count) => _cache.putIfAbsent(count, () {
        final r = math.Random(42);
        return List.generate(count, (i) {
          return _Flame(
            (i + r.nextDouble()) / count,
            0.6 + r.nextDouble() * 0.6,
            r.nextDouble() * 2,
            0.16 + r.nextDouble() * 0.14,
            4 + r.nextDouble() * 10,
            0.55 + r.nextDouble() * 0.6,
          );
        });
      });

  // สีของเปลวตามอายุ: เกิดใหม่ = แกนเหลืองอ่อน, แก่ = แดงเข้มแล้วจาง
  static const _stops = [0.0, 0.18, 0.42, 0.7, 1.0];
  static const _colors = [
    Color(0xFFFFF6C2),
    Color(0xFFFFC233),
    Color(0xFFFF6A00),
    Color(0xFFD7261E),
    Color(0xFF5A0A0A),
  ];

  static Color _colorAt(double a) {
    for (var i = 1; i < _stops.length; i++) {
      if (a <= _stops[i]) {
        final f = (a - _stops[i - 1]) / (_stops[i] - _stops[i - 1]);
        return Color.lerp(_colors[i - 1], _colors[i], f)!;
      }
    }
    return _colors.last;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final zone = size.height * flameHeight;
    final w = size.width;

    // แสงเรืองที่ฐานไฟ
    final glowRect = Rect.fromLTRB(0, size.height - zone, w, size.height);
    canvas.drawRect(
      glowRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [const Color(0xFFFF6A00).withValues(alpha: 0.7), const Color(0x00FF6A00)],
        ).createShader(glowRect),
    );

    // เปลวไฟ: วาดแบบบวกแสงในเลเยอร์แยก
    canvas.saveLayer(Offset.zero & size, Paint());
    final count = (w / 5 * density).round().clamp(20, 180);
    final flames = _flamesFor(count);
    for (var i = 0; i < flames.length; i++) {
      final f = flames[i];
      final age = ((t + f.phase) % f.life) / f.life; // 0 -> 1
      // ความสูงแต่ละช่วงขึ้นลงไม่เท่ากัน = ลิ้นไฟที่เลีย ๆ
      final tongue = 0.75 +
          0.25 * math.sin(t * 2.6 + f.x * 11) +
          0.15 * math.sin(t * 4.1 - f.x * 23);
      final x = f.x * w + math.sin(t * 3 + i) * f.sway * age;
      final y = size.height + zone * 0.08 - age * zone * f.rise * tongue;
      final radius = zone * f.size * (1 - age * 0.75);
      if (radius <= 0.5) continue;
      final alpha = (0.8 * math.pow(1 - age, 1.1)).toDouble();
      final color = _colorAt(age);
      final center = Offset(x, y);
      // วงรีตั้ง (สูงกว่ากว้าง) = รูปลิ้นไฟ, ยิ่งลอยสูงยิ่งเรียวยาว
      final oval = Rect.fromCenter(center: center, width: radius * 1.3, height: radius * (2.2 + age));
      canvas.drawOval(
        oval,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(
            colors: [color.withValues(alpha: alpha), color.withValues(alpha: alpha * 0.35), color.withValues(alpha: 0)],
            stops: const [0, 0.5, 1],
          ).createShader(oval),
      );
    }
    canvas.restore();

    // ประกายไฟกระเด็นขึ้นสูงกว่าเปลว
    for (final s in _sparks) {
      final age = ((t + s.phase) % s.life) / s.life;
      final x = s.x * w + math.sin(t * 2.2 + s.phase * 7) * s.sway;
      final y = size.height - age * size.height * 0.95;
      final flicker = 0.55 + 0.45 * math.sin(t * 17 + s.phase * 31);
      final alpha = ((1 - age) * flicker).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(x, y),
        1.3 + (1 - age) * 1.6,
        Paint()..color = Color.lerp(const Color(0xFFFFF3B0), const Color(0xFFFF7A1A), age)!.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FirePainter old) =>
      old.flameHeight != flameHeight || old.density != density;
}

/// ทำให้ลูก (เช่น ป้าย 🔥) เต้นตุบ ๆ เหมือนเร่ง
class Pulse extends StatefulWidget {
  final Widget child;
  final bool active;
  const Pulse({super.key, required this.child, this.active = true});

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _ctrl.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant Pulse old) {
    super.didUpdateWidget(old);
    if (widget.active && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    } else if (!widget.active && _ctrl.isAnimating) {
      _ctrl.stop();
      _ctrl.value = 0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(begin: 1.0, end: 1.06).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut)),
      child: widget.child,
    );
  }
}
