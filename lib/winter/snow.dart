import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/app_theme.dart';
import 'winter_controller.dart';

const _snowWhite = Color(0xFFF3F8FA);
const _snowShade = Color(0xFFCFE0E6);
const _ice = Color(0xFFD6F1FF);
const _flakeColor = Color(0xFFF4F1E8);

/// 화면 뒤에 내리는 눈의 세기.
enum SnowLevel {
  /// 내리지 않음.
  none,

  /// 홈 화면: 보통 양 + 아래쪽 눈 언덕.
  full,

  /// 게임 화면: 보통 양의 40%를 아주 옅게.
  game,
}

/// 보통 양: 휴대폰 화면(약 280×610)에 42개쯤.
const _flakesPerPixel = 42 / (280 * 610);

class _Flake {
  _Flake(math.Random rng, Size size, {required bool anywhere}) {
    reset(rng, size, anywhere: anywhere);
  }

  late double x, y, r, vy, sway, phase, opacity;

  void reset(math.Random rng, Size size, {required bool anywhere}) {
    final pick = rng.nextDouble();
    r = pick < 0.6
        ? 1 + rng.nextDouble() * 1.4
        : pick < 0.92
            ? 2.2 + rng.nextDouble() * 1.4
            : 3.6 + rng.nextDouble() * 1.6;
    x = rng.nextDouble() * size.width;
    y = anywhere ? rng.nextDouble() * size.height : -10 - rng.nextDouble() * 40;
    vy = 0.25 + r * 0.16 + rng.nextDouble() * 0.15;
    sway = 0.3 + rng.nextDouble() * 0.7;
    phase = rng.nextDouble() * math.pi * 2;
    opacity = 0.45 + rng.nextDouble() * 0.45;
  }
}

/// 화면 뒤에 내리는 눈. [PhoneFrame]이 내용 뒤에 깐다.
/// 겨울 기간이 아니거나 사용자가 끄면 아무것도 그리지 않는다.
class SnowLayer extends StatefulWidget {
  const SnowLayer({super.key, required this.level});

  final SnowLevel level;

  @override
  State<SnowLayer> createState() => _SnowLayerState();
}

class _SnowLayerState extends State<SnowLayer> with SingleTickerProviderStateMixin {
  final _rng = math.Random();
  final _repaint = ValueNotifier<int>(0);
  late final Ticker _ticker;
  List<_Flake> _flakes = const [];
  Size _size = Size.zero;
  Duration _last = Duration.zero;
  double _seconds = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 16667).clamp(0.0, 3.0);
    _last = elapsed;
    _seconds = elapsed.inMicroseconds / 1e6;
    for (final f in _flakes) {
      f.y += f.vy * dt;
      if (f.y - f.r > _size.height) f.reset(_rng, _size, anywhere: false);
    }
    _repaint.value++;
  }

  void _ensure(Size size, int count) {
    if (size == _size && count == _flakes.length) return;
    _size = size;
    _flakes = [for (var i = 0; i < count; i++) _Flake(_rng, size, anywhere: true)];
  }

  @override
  Widget build(BuildContext context) {
    final winter = WinterScope.maybeOf(context);
    final season = winter?.season ?? false;
    final falling = switch (widget.level) {
      SnowLevel.none => false,
      SnowLevel.full => winter?.homeSnow ?? false,
      SnowLevel.game => winter?.gameSnow ?? false,
    };
    final drift = season && widget.level == SnowLevel.full;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (!falling || still) {
      if (_ticker.isActive) _ticker.stop();
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
    if (!falling && !drift) return const SizedBox.shrink();

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          var count = falling ? (size.width * size.height * _flakesPerPixel).round().clamp(16, 90) : 0;
          if (widget.level == SnowLevel.game) count = (count * 0.4).round();
          _ensure(size, count);
          return CustomPaint(
            size: size,
            painter: _SnowPainter(
              flakes: _flakes,
              seconds: () => _seconds,
              alpha: widget.level == SnowLevel.game ? 0.35 : 1,
              drift: drift,
              repaint: _repaint,
            ),
          );
        },
      ),
    );
  }
}

class _SnowPainter extends CustomPainter {
  _SnowPainter({
    required this.flakes,
    required this.seconds,
    required this.alpha,
    required this.drift,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final List<_Flake> flakes;
  final double Function() seconds;
  final double alpha;
  final bool drift;

  @override
  void paint(Canvas canvas, Size size) {
    if (drift) _paintDrift(canvas, size);
    final t = seconds();
    final paint = Paint();
    for (final f in flakes) {
      paint.color = _flakeColor.withValues(alpha: f.opacity * alpha);
      final x = f.x + math.sin(t / 1.4 + f.phase) * f.sway * 6;
      canvas.drawCircle(Offset(x, f.y), f.r, paint);
    }
  }

  /// 홈 화면 아래쪽에 은은하게 깔린 눈 언덕 (높이 70, 원본 좌표 300×70).
  void _paintDrift(Canvas canvas, Size size) {
    const h = 70.0;
    final sx = size.width / 300;
    final top = size.height - h;
    Offset p(double x, double y) => Offset(x * sx, top + y);
    final back = Path()
      ..moveTo(p(0, 40).dx, p(0, 40).dy)
      ..cubicTo(p(40, 22).dx, p(40, 22).dy, p(70, 30).dx, p(70, 30).dy, p(105, 36).dx, p(105, 36).dy)
      ..cubicTo(p(140, 42).dx, p(140, 42).dy, p(170, 18).dx, p(170, 18).dy, p(210, 24).dx, p(210, 24).dy)
      ..cubicTo(p(245, 29).dx, p(245, 29).dy, p(270, 40).dx, p(270, 40).dy, p(300, 30).dx, p(300, 30).dy)
      ..lineTo(p(300, 70).dx, p(300, 70).dy)
      ..lineTo(p(0, 70).dx, p(0, 70).dy)
      ..close();
    final front = Path()
      ..moveTo(p(0, 54).dx, p(0, 54).dy)
      ..cubicTo(p(50, 40).dx, p(50, 40).dy, p(90, 50).dx, p(90, 50).dy, p(130, 52).dx, p(130, 52).dy)
      ..cubicTo(p(175, 54).dx, p(175, 54).dy, p(210, 38).dx, p(210, 38).dy, p(250, 44).dx, p(250, 44).dy)
      ..cubicTo(p(275, 48).dx, p(275, 48).dy, p(290, 52).dx, p(290, 52).dy, p(300, 48).dx, p(300, 48).dy)
      ..lineTo(p(300, 70).dx, p(300, 70).dy)
      ..lineTo(p(0, 70).dx, p(0, 70).dy)
      ..close();
    canvas.drawPath(back, Paint()..color = const Color(0xFFE4EEF1).withValues(alpha: 0.16));
    canvas.drawPath(front, Paint()..color = _snowWhite.withValues(alpha: 0.22));
  }

  @override
  bool shouldRepaint(_SnowPainter old) =>
      old.flakes != flakes || old.alpha != alpha || old.drift != drift;
}

/// 겨울 동안 전광판 위에 눈이 쌓이고, [icicles]면 아래에 고드름이 달린다.
/// 겨울이 아니면 [child]를 그대로 보여준다.
class SnowCap extends StatelessWidget {
  const SnowCap({super.key, required this.child, this.icicles = false});

  final Widget child;
  final bool icicles;

  @override
  Widget build(BuildContext context) {
    if (!(WinterScope.maybeOf(context)?.season ?? false)) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        const Positioned(
          left: -4,
          right: -4,
          top: -9,
          height: 16,
          child: IgnorePointer(child: CustomPaint(painter: _CapPainter())),
        ),
        if (icicles)
          const Positioned(
            left: 0,
            right: 0,
            bottom: -9,
            height: 10,
            child: IgnorePointer(
              child: FractionallySizedBox(
                widthFactor: 0.8,
                child: CustomPaint(painter: _IciclePainter()),
              ),
            ),
          ),
      ],
    );
  }
}

class _CapPainter extends CustomPainter {
  const _CapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // 원본 좌표 200×16을 늘려 그린다.
    final sx = size.width / 200;
    final sy = size.height / 16;
    Offset p(double x, double y) => Offset(x * sx, y * sy);
    void c(Path path, List<double> v) {
      final a = p(v[0], v[1]), b = p(v[2], v[3]), e = p(v[4], v[5]);
      path.cubicTo(a.dx, a.dy, b.dx, b.dy, e.dx, e.dy);
    }

    final snow = Path()..moveTo(0, p(0, 16).dy);
    snow.lineTo(0, p(0, 9).dy);
    for (final v in const [
      [6.0, 4.0, 14.0, 3.0, 22.0, 6.0],
      [30.0, 9.0, 36.0, 2.0, 48.0, 3.0],
      [60.0, 4.0, 64.0, 9.0, 74.0, 7.0],
      [86.0, 5.0, 92.0, 1.0, 104.0, 2.0],
      [118.0, 3.0, 122.0, 8.0, 134.0, 7.0],
      [146.0, 6.0, 150.0, 2.0, 162.0, 3.0],
      [174.0, 4.0, 180.0, 8.0, 190.0, 6.0],
      [195.0, 5.0, 198.0, 6.0, 200.0, 8.0],
    ]) {
      c(snow, v);
    }
    snow
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(snow, Paint()..color = _snowWhite);

    final shade = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, p(0, 13).dy);
    c(shade, const [40, 11, 80, 14, 120, 12]);
    c(shade, const [160, 10, 180, 13, 200, 12]);
    shade
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(shade, Paint()..color = _snowShade);
  }

  @override
  bool shouldRepaint(_CapPainter oldDelegate) => false;
}

class _IciclePainter extends CustomPainter {
  const _IciclePainter();

  static const _heights = [9.0, 5.0, 12.0, 6.0, 8.0, 4.0, 10.0];

  @override
  void paint(Canvas canvas, Size size) {
    const w = 4.0;
    final step = (size.width - w) / (_heights.length - 1);
    for (var i = 0; i < _heights.length; i++) {
      final rect = Rect.fromLTWH(i * step, 0, w, _heights[i]);
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_ice, _ice.withValues(alpha: 0)],
        ).createShader(rect);
      canvas.drawRRect(
        RRect.fromRectAndCorners(rect, bottomLeft: const Radius.circular(3), bottomRight: const Radius.circular(3)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_IciclePainter oldDelegate) => false;
}

/// 정답 연출에서 [origin]부터 퍼지는 눈송이. [progress]는 0~1 (전체 [WinCelebration.duration]).
class SnowBurst extends StatefulWidget {
  const SnowBurst({super.key, required this.progress, required this.origin});

  final Animation<double> progress;

  /// 이 위젯 안에서의 시작점.
  final Offset origin;

  @override
  State<SnowBurst> createState() => _SnowBurstState();
}

class _Particle {
  _Particle(math.Random rng) {
    final a = rng.nextDouble() * math.pi * 2;
    final speed = 2 + rng.nextDouble() * 6.5;
    vx = math.cos(a) * speed;
    vy = math.sin(a) * speed - 2.2;
    r = 1.4 + rng.nextDouble() * 3;
    rot = rng.nextDouble() * 6;
    star = rng.nextDouble() < 0.35;
  }

  late double vx, vy, r, rot;
  late bool star;
}

class _SnowBurstState extends State<SnowBurst> {
  final _particles = [for (var i = 0; i < 110; i++) _Particle(math.Random(i * 7919))];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _BurstPainter(widget.progress, widget.origin, _particles),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.progress, this.origin, this.particles) : super(repaint: progress);

  final Animation<double> progress;
  final Offset origin;
  final List<_Particle> particles;

  static const _delay = 0.28;
  static const _life = 2.2;
  static const _damp = 0.985;
  static const _gravity = 0.06;

  @override
  void paint(Canvas canvas, Size size) {
    final seconds = progress.value * WinCelebration.duration.inMilliseconds / 1000 - _delay;
    if (seconds <= 0 || seconds >= _life) return;
    // 1/60초마다 속도가 0.985배로 줄고 중력이 더해지는 움직임을 닫힌 식으로 계산한다.
    final f = seconds * 60;
    final decay = math.pow(_damp, f).toDouble();
    final travel = (1 - decay) / (1 - _damp);
    final fall = _gravity / (1 - _damp) * (f - travel);
    final opacity = (1 - seconds / _life).clamp(0.0, 1.0);
    final fill = Paint()..color = _snowWhite.withValues(alpha: opacity);
    for (final p in particles) {
      final pos = origin + Offset(p.vx * travel, p.vy * travel + fall);
      if (p.star) {
        final stroke = Paint()
          ..color = _snowWhite.withValues(alpha: opacity)
          ..strokeWidth = math.max(1.0, p.r * 0.45)
          ..strokeCap = StrokeCap.round;
        final rot = p.rot + 0.05 * f;
        for (var i = 0; i < 3; i++) {
          final a = rot + i * math.pi / 3;
          final d = Offset(math.cos(a), math.sin(a)) * p.r * 2;
          canvas.drawLine(pos - d, pos + d, stroke);
        }
      } else {
        canvas.drawCircle(pos, p.r, fill);
      }
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.origin != origin;
}

/// 겨울 정답 연출의 시간과 단계.
class WinCelebration {
  WinCelebration._();

  /// 연출 전체 길이. 끝나면 결과 화면으로 넘어간다.
  static const duration = Duration(milliseconds: 2100);

  /// [i]번째 칸이 튀어 오르는 크기 (0.08초 간격으로 차례로).
  static double slotScale(double progress, int i) {
    final ms = progress * duration.inMilliseconds - i * 80;
    if (ms <= 0 || ms >= 500) return 1;
    final t = ms / 500;
    return t < 0.4 ? 1 + 0.22 * Curves.easeOut.transform(t / 0.4) : 1 + 0.22 * (1 - Curves.easeInOut.transform((t - 0.4) / 0.6));
  }
}

/// "4S!" 도장. 0.35초 뒤에 크게 찍히고 서서히 사라진다.
class WinStamp extends StatelessWidget {
  const WinStamp({super.key, required this.progress, required this.caption, required this.still});

  final Animation<double> progress;
  final String caption;

  /// 동작 줄이기: 움직이지 않고 그대로 보여준다.
  final bool still;

  @override
  Widget build(BuildContext context) {
    final stamp = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '4S!',
          style: AppFonts.display(
            const TextStyle(
              fontSize: 72,
              height: 1,
              color: AppColors.strike,
              shadows: [
                Shadow(color: Color(0x99F5B83D), blurRadius: 24),
                Shadow(color: Color(0xFF6B4A0A), offset: Offset(0, 4)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xD908201A),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            caption,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _snowWhite, letterSpacing: 2),
          ),
        ),
      ],
    );
    if (still) return IgnorePointer(child: stamp);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, child) {
          final t = (progress.value * WinCelebration.duration.inMilliseconds - 350) / 1750;
          if (t <= 0) return const SizedBox.shrink();
          double opacity, scale, angle;
          if (t < 0.18) {
            final k = t / 0.18;
            opacity = k;
            scale = 2.2 + (0.94 - 2.2) * k;
            angle = -8 + 5 * k;
          } else if (t < 0.26) {
            final k = (t - 0.18) / 0.08;
            opacity = 1;
            scale = 0.94 + 0.1 * k;
            angle = -3;
          } else if (t < 0.8) {
            final k = (t - 0.26) / 0.54;
            opacity = 1;
            scale = 1.04 - 0.04 * k;
            angle = -3;
          } else {
            opacity = (1 - (t - 0.8) / 0.2).clamp(0.0, 1.0);
            scale = 1;
            angle = -3;
          }
          return Opacity(
            opacity: opacity,
            child: Transform.rotate(
              angle: angle * math.pi / 180,
              child: Transform.scale(scale: scale, child: child),
            ),
          );
        },
        child: stamp,
      ),
    );
  }
}
