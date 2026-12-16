import 'dart:math' as math;

import 'package:flutter/material.dart';

enum ArtworkScene { welcome, scan, compare, library, sugar, insight }

/// Local decoration. The label, controls and layout never move with the art.
class DepthArtwork extends StatefulWidget {
  const DepthArtwork({required this.scene, required this.child, super.key});

  final ArtworkScene scene;
  final Widget child;

  @override
  State<DepthArtwork> createState() => _DepthArtworkState();
}

class _DepthArtworkState extends State<DepthArtwork>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds:
          widget.scene == ArtworkScene.scan ||
              widget.scene == ArtworkScene.insight
          ? 2200
          : 4200,
    ),
  );
  ScrollPosition? _position;
  bool _foreground = true;
  bool _allowed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _allowed =
        !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.accessibleNavigationOf(context) &&
        TickerMode.valuesOf(context).enabled;
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _detach();
      _position = position;
      position?.addListener(_sync);
      position?.isScrollingNotifier.addListener(_sync);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  void _detach() {
    _position?.removeListener(_sync);
    _position?.isScrollingNotifier.removeListener(_sync);
  }

  @override
  void didUpdateWidget(DepthArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene != widget.scene) {
      _motion.reset();
      WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  void _sync() {
    if (!mounted) return;
    if (!_allowed || !_foreground) {
      _motion.reset();
      return;
    }
    if (_position?.isScrollingNotifier.value ?? false) {
      _motion.stop();
      return;
    }
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final bounds = box.localToGlobal(Offset.zero) & box.size;
    if (!bounds.overlaps(Offset.zero & MediaQuery.sizeOf(context))) {
      _motion.reset();
    } else if (!_motion.isAnimating && !_motion.isCompleted) {
      _motion.forward();
    }
  }

  void _replay() {
    if (!_motion.isCompleted || !_allowed || !_foreground) return;
    _motion.reset();
    _sync();
  }

  @override
  void dispose() {
    _detach();
    WidgetsBinding.instance.removeObserver(this);
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) return widget.child;
    final fixed = widget.scene == ArtworkScene.scan;
    return MouseRegion(
      opaque: false,
      onEnter: (_) => _replay(),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _replay(),
        child: RepaintBoundary(
          child: ClipRect(
            child: CustomPaint(
              painter: _Orbit(_motion, widget.scene, false),
              foregroundPainter: _Orbit(_motion, widget.scene, true),
              child: AnimatedBuilder(
                animation: _motion,
                child: RepaintBoundary(child: widget.child),
                builder: (_, child) {
                  final t = _motion.value * math.pi;
                  return Transform.translate(
                    offset: Offset(
                      0,
                      fixed
                          ? 0
                          : -math.sin(t) *
                                math.sin(t) *
                                (widget.scene == ArtworkScene.welcome ? 8 : 4),
                    ),
                    child: child,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Perspective projection in artwork-local coordinates. Leaves are folded along
/// a curved midrib and roll separately. The packet occludes the far half of the
/// orbit. No deformation or texture sampling of the original illustration.
class _Orbit extends CustomPainter {
  _Orbit(this.motion, this.scene, this.front) : super(repaint: motion);
  final Animation<double> motion;
  final ArtworkScene scene;
  final bool front;

  @override
  void paint(Canvas canvas, Size size) {
    final progress = motion.value;
    if (size.isEmpty || progress <= 0 || progress >= 1) return;
    final t = progress * 2 * math.pi;
    final fade = math.min(1.0, math.min(progress, 1 - progress) * 6);
    final scan = scene == ArtworkScene.scan;
    final side = scan
        ? math.min(size.height, size.width * .37)
        : size.shortestSide;
    final centre = Offset(
      scan ? size.width - side * .54 : size.width / 2,
      size.height / 2,
    );
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.scale(side);
    final spread = scene == ArtworkScene.compare ? .58 : .405;
    for (var i = 0; i < 6; i++) {
      final a = t + i * math.pi / 3;
      final z = math.sin(a);
      if ((z >= 0) != front) continue;
      final perspective = 3.8 / (3.8 - z * .58);
      final x = math.cos(a) * spread;
      // Two inclined paths leave the centre clear for the packet and barcode.
      final y = (i.isEven ? -.265 : .275) + .105 * z + x * .14;
      canvas.save();
      canvas.translate(x * perspective, y * perspective);
      canvas.scale(perspective);
      final alpha = fade * (.73 + .22 * z);
      if (i == 1 || i == 4) {
        _leaf(canvas, a, alpha);
      } else {
        _bead(canvas, i.isEven ? .017 : .012, alpha);
      }
      canvas.restore();
    }
    if (front && scene == ArtworkScene.welcome) {
      // The printed barcode is slanted on the pouch. Follow its orientation
      // and the artwork's vertical motion without touching the wordmark.
      canvas.translate(-.047, .14 - 8 * math.pow(math.sin(t / 2), 2) / side);
      canvas.rotate(.23);
      final y = -.050 * math.cos(t * 2);
      final band = Rect.fromCenter(
        center: Offset(0, y),
        width: .202,
        height: .060,
      );
      final bloom = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0x0000fc94),
            const Color(0xff00eb97).withValues(alpha: .55 * fade),
            const Color(0x0000fc94),
          ],
        ).createShader(band);
      canvas.drawRect(band, bloom);
      canvas.drawLine(
        Offset(-.101, y),
        Offset(.101, y),
        Paint()
          ..strokeWidth = .005
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xffbdffed).withValues(alpha: fade),
      );
    }
    canvas.restore();
  }

  void _bead(Canvas canvas, double r, double alpha) {
    final area = Rect.fromCircle(center: Offset.zero, radius: r);
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.34, -.48),
          radius: .86,
          colors: [
            for (final color in const [
              Color(0xfff9fff9),
              Color(0xff93efc2),
              Color(0xff099975),
              Color(0xff045445),
            ])
              color.withValues(alpha: alpha),
          ],
          stops: const [0, .27, .75, 1],
        ).createShader(area),
    );
  }

  void _leaf(Canvas canvas, double a, double alpha) {
    final roll = .92 * math.sin(2 * a);
    final yaw = .50 * math.cos(a);
    canvas.rotate(-.63 + .42 * math.cos(2 * a));
    Offset project(double u, double edge) {
      final arc = math.sin(math.pi * u);
      final blade = edge * .024 * arc;
      final depth = (.01 * edge.abs() - .012) * arc;
      final x = (u - .5) * .103;
      final y = blade * math.cos(roll) - depth * math.sin(roll) - .008 * arc;
      final z = blade * math.sin(roll) + depth * math.cos(roll);
      final w = .32 / (.32 - z * math.cos(yaw) + x * math.sin(yaw));
      return Offset((x * math.cos(yaw) + z * math.sin(yaw)) * w, y * w);
    }

    for (final face in const [-1.0, 1.0]) {
      final path = Path()..moveTo(project(0, 0).dx, 0);
      for (var j = 1; j <= 12; j++) {
        final q = project(j / 12, face);
        path.lineTo(q.dx, q.dy);
      }
      for (var j = 11; j >= 0; j--) {
        final q = project(j / 12, 0);
        path.lineTo(q.dx, q.dy);
      }
      final light = .47 + .42 * math.sin(roll + face * .56);
      final shade = Color.lerp(
        const Color(0xff08745b),
        const Color(0xffaaf3ab),
        light,
      )!;
      canvas.drawPath(
        path..close(),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: [
              const Color(0xff09614e).withValues(alpha: alpha),
              shade.withValues(alpha: alpha),
            ],
          ).createShader(path.getBounds()),
      );
    }
  }

  @override
  bool shouldRepaint(_Orbit oldDelegate) =>
      scene != oldDelegate.scene ||
      motion != oldDelegate.motion ||
      front != oldDelegate.front;
}
