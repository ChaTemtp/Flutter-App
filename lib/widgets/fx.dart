import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// เอฟเฟกต์และ animation ที่ใช้ร่วมกันทั้งแอป


/// ค่อย ๆ เลื่อนขึ้น + จางเข้า โดยหน่วงตาม index (ใช้กับรายการใน list)
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;
  final Offset offset;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = const Offset(0, 0.15),
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  late final Animation<double> _curve = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    final delay = Duration(milliseconds: 60 * math.min(widget.index, 8));
    Future.delayed(delay, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween(begin: widget.offset, end: Offset.zero).animate(_curve),
        child: widget.child,
      ),
    );
  }
}

/// ย่อตัวเล็กน้อยเมื่อกด (เด้งกลับเมื่อปล่อย) + สั่นเบา ๆ ถ้ามี onTap
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.95});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;
  Offset? _downAt;

  void _set(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    Widget child = AnimatedScale(
      scale: _pressed ? widget.scale : 1,
      duration: const Duration(milliseconds: 140),
      curve: _pressed ? Curves.easeOut : Curves.elasticOut,
      child: widget.child,
    );

    if (widget.onTap != null) {
      child = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap!();
        },
        child: child,
      );
    }

    // ใช้ Listener เพื่อไม่แย่ง gesture กับปุ่ม/InkWell ที่อยู่ข้างใน
    return Listener(
      onPointerDown: (e) {
        _downAt = e.position;
        _set(true);
      },
      onPointerMove: (e) {
        if (_downAt != null && (e.position - _downAt!).distance > 8) _set(false);
      },
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: child,
    );
  }
}

/// ตัวเลขที่นับขึ้นแบบ animation
class AnimatedCount extends StatelessWidget {
  final int value;
  final TextStyle? style;
  final String suffix;

  const AnimatedCount({super.key, required this.value, this.style, this.suffix = ''});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => Text('${v.round()}$suffix', style: style),
    );
  }
}

/// ไอคอนลอยขึ้นลงเบา ๆ (ใช้ใน empty state)
class FloatingWidget extends StatefulWidget {
  final Widget child;
  final double distance;

  const FloatingWidget({super.key, required this.child, this.distance = 10});

  @override
  State<FloatingWidget> createState() => _FloatingWidgetState();
}

class _FloatingWidgetState extends State<FloatingWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, -widget.distance * Curves.easeInOut.transform(_ctrl.value)),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// วงกลมโปร่งแสงลอยไปมาเป็นพื้นหลัง (ใช้ใน header gradient)
class FloatingBubbles extends StatefulWidget {
  const FloatingBubbles({super.key});

  @override
  State<FloatingBubbles> createState() => _FloatingBubblesState();
}

class _FloatingBubblesState extends State<FloatingBubbles> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _BubblePainter(_ctrl)),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  final Animation<double> anim;
  _BubblePainter(this.anim) : super(repaint: anim);

  // (x, y, radius, speed, phase) เป็นสัดส่วนของขนาดพื้นที่
  static const _bubbles = [
    [0.85, 0.15, 0.22, 1.0, 0.0],
    [0.10, 0.85, 0.16, 1.3, 1.5],
    [0.55, 0.55, 0.09, 2.0, 3.0],
    [0.30, 0.10, 0.06, 1.6, 4.2],
    [0.95, 0.80, 0.12, 0.8, 2.2],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value * 2 * math.pi;
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.08);
    for (final b in _bubbles) {
      final dx = math.sin(t * b[3] + b[4]) * 14;
      final dy = math.cos(t * b[3] + b[4]) * 10;
      canvas.drawCircle(
        Offset(size.width * b[0] + dx, size.height * b[1] + dy),
        size.width * b[2],
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BubblePainter old) => false;
}

/// ยิงพลุกระดาษ (confetti) จากจุด [origin] บนหน้าจอ
void showConfetti(BuildContext context, {Offset? origin}) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  final size = MediaQuery.of(context).size;
  final start = origin ?? Offset(size.width / 2, size.height / 2);

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _ConfettiBurst(origin: start, onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class _ConfettiBurst extends StatefulWidget {
  final Offset origin;
  final VoidCallback onDone;
  const _ConfettiBurst({required this.origin, required this.onDone});

  @override
  State<_ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<_ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final List<_Particle> _particles;

  static const _colors = [
    Color(0xFF6C5CE7),
    Color(0xFF00CEC9),
    Color(0xFFFF7675),
    Color(0xFFFDCB6E),
    Color(0xFF0984E3),
    Color(0xFFE84393),
    Color(0xFF00B894),
  ];

  @override
  void initState() {
    super.initState();
    final rnd = math.Random();
    _particles = List.generate(36, (_) {
      final angle = -math.pi / 2 + (rnd.nextDouble() - 0.5) * math.pi * 1.4;
      final speed = 260 + rnd.nextDouble() * 320;
      return _Particle(
        velocity: Offset(math.cos(angle), math.sin(angle)) * speed,
        color: _colors[rnd.nextInt(_colors.length)],
        size: 5 + rnd.nextDouble() * 6,
        spin: (rnd.nextDouble() - 0.5) * 14,
        isCircle: rnd.nextBool(),
      );
    });
    _ctrl.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: MediaQuery.of(context).size,
        painter: _ConfettiPainter(_ctrl, _particles, widget.origin),
      ),
    );
  }
}

class _Particle {
  final Offset velocity;
  final Color color;
  final double size;
  final double spin;
  final bool isCircle;
  _Particle({
    required this.velocity,
    required this.color,
    required this.size,
    required this.spin,
    required this.isCircle,
  });
}

class _ConfettiPainter extends CustomPainter {
  final Animation<double> anim;
  final List<_Particle> particles;
  final Offset origin;
  _ConfettiPainter(this.anim, this.particles, this.origin) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value * 1.4; // วินาที
    const gravity = 900.0;
    final opacity = (1 - Curves.easeIn.transform(anim.value)).clamp(0.0, 1.0);
    for (final p in particles) {
      final pos = origin + p.velocity * t + Offset(0, 0.5 * gravity * t * t);
      final paint = Paint()..color = p.color.withValues(alpha: opacity);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.spin * t);
      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.5), paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => false;
}

/// แสดง dialog แบบเด้งขยายเข้ามา (แทน showDialog ปกติ)
Future<T?> showPopDialog<T>({required BuildContext context, required WidgetBuilder builder}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (ctx, _, _) => builder(ctx),
    transitionBuilder: (_, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
      return FadeTransition(
        opacity: anim,
        child: ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(curved), child: child),
      );
    },
  );
}

/// คำทักทายตามช่วงเวลา
String greetingForNow() {
  final h = DateTime.now().hour;
  if (h < 5) return "ดึกแล้วนะ 🌙";
  if (h < 12) return "อรุณสวัสดิ์ ☀️";
  if (h < 17) return "สวัสดีตอนบ่าย 🌤️";
  if (h < 20) return "สวัสดีตอนเย็น 🌇";
  return "ราตรีสวัสดิ์ 🌙";
}

const motivationalQuotes = [
  "ทีละนิด ทีละหน่อย ก็ถึงเส้นชัยได้ 🐢",
  "วันนี้เหนื่อย พรุ่งนี้ภูมิใจ 💪",
  "เริ่มจากงานที่เล็กที่สุดก่อน แล้วจะไหลลื่น ✨",
  "พักบ้างก็ได้ สมองต้องการการชาร์จ 🔋",
  "อย่าเปรียบเทียบตัวเองกับใคร นอกจากตัวเองเมื่อวาน 🌱",
  "การบ้านที่ทำเสร็จ ดีกว่าการบ้านที่สมบูรณ์แบบ 📚",
  "โฟกัส 25 นาที พัก 5 นาที ลองดูสิ 🍅",
];
