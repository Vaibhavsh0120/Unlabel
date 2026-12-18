import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/models/product_report.dart' show formatNumber;

/// Visual equivalent of total sugars (sugar-cubes-4g-v1). A partially filled
/// last cube has the same footprint and a proportional height.
class SugarCubes extends StatelessWidget {
  const SugarCubes({required this.grams, required this.basis, super.key});
  final double grams;
  final String basis;

  static const gramsPerCube = 4;
  double get count => grams / gramsPerCube;
  static String _number(double n) =>
      n > 0 && n < .01 ? '<0.01' : formatNumber(n);

  @override
  Widget build(BuildContext context) {
    if (!grams.isFinite ||
        grams < 0 ||
        basis.toLowerCase().contains('unknown')) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: const Color(0xffc3eee3),
      letterSpacing: 0,
    );
    // Keep the scene bounded even for large bulk quantities.
    final shown = count.clamp(0.0, 50.0);
    final title = switch (count) {
      0 => '0 sugar cubes',
      .5 => 'About half a sugar cube',
      1 => 'About 1 sugar cube',
      _ => 'About ${_number(count)} sugar cubes',
    };
    return DecoratedBox(
      key: const Key('report-sugar-reality'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff126250), Color(0xff083d37)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (shown > 0) ...[
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = math.min(
                    10,
                    math.max(5, (constraints.maxWidth / 27).floor()),
                  );
                  final rows = (shown / columns).ceil();
                  final cell = math.min(
                    43.0,
                    constraints.maxWidth / math.min(shown.ceil(), columns),
                  );
                  return RepaintBoundary(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey((grams, basis)),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 540),
                      curve: Curves.easeOutCubic,
                      tween: Tween(begin: 0, end: 1),
                      builder: (_, progress, _) => CustomPaint(
                        key: const Key('sugar-cube-graphic'),
                        size: Size(double.infinity, cell * rows),
                        painter: SugarCubePainter(
                          shown,
                          columns,
                          cell,
                          progress,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text('1 cube ≈ 4 g', style: muted),
              ],
            ),
            if (count > shown)
              Text(
                '${shown.toInt()} shown · ${_number(count - shown)} more',
                style: muted,
              ),
            const SizedBox(height: 3),
            Text('${_number(grams)} g total sugars · $basis', style: muted),
          ],
        ),
      ),
    );
  }
}

class SugarCubePainter extends CustomPainter {
  const SugarCubePainter(this.count, this.columns, this.cell, this.progress);
  final int columns;
  final double count, cell, progress;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < count.ceil(); i++) {
      final col = i % columns;
      final row = i ~/ columns;
      final n = math.min(columns, count.ceil() - row * columns);
      final appear = (progress * 1.45 - .45 * i / count).clamp(0.0, 1.0);
      final fraction = (count - i).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(
        (size.width - cell * n) / 2 + (col + .5) * cell,
        (row + .5) * cell,
      );
      canvas.scale(cell * .88 * appear);
      if (appear > 0) _cube(canvas, fraction);
      canvas.restore();
    }
  }

  void _cube(Canvas canvas, double fill) {
    const left = Offset(-.48, .26), right = Offset(.48, .26);
    const front = Offset(0, .49), back = Offset(0, .03);
    final up = Offset(0, -.54 * fill);
    final paint = Paint()..isAntiAlias = true;
    canvas.drawOval(
      const Rect.fromLTWH(-.48, .21, 1, .31),
      paint..color = const Color(0x45001f18),
    );
    paint.color = Colors.white;
    void face(List<Offset> points, Color start, Color end) {
      final path = Path()..addPolygon(points, true);
      paint.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [start, end],
      ).createShader(path.getBounds());
      canvas.drawPath(path, paint);
    }

    face(
      [left, front, front + up, left + up],
      const Color(0xfff6f7f1),
      const Color(0xffbfded9),
    );
    face(
      [front, right, right + up, front + up],
      const Color(0xffbad6d4),
      const Color(0xff7dafae),
    );
    face(
      [left + up, back + up, right + up, front + up],
      const Color(0xffffffff),
      const Color(0xffe8f8f4),
    );
    paint.shader = null;
    paint.color = const Color(0x9affffff);
    paint.strokeWidth = .022;
    canvas.drawLine(front, front + up, paint);
    // Subtle facets give the sugar a crystalline surface without image assets.
    for (var j = 1; j < 16; j++) {
      final x = .04 + (j * 17 % 41) / 100;
      final y = .49 - x * .48 - (.05 + (j * 13 % 43) / 100) * fill;
      paint.color = j.isOdd ? const Color(0x80ffffff) : const Color(0x30487c77);
      canvas.drawCircle(Offset(j.isEven ? x : -x, y), .018, paint);
    }
    if (fill < 1) {
      const full = Offset(0, -.54);
      paint
        ..color = const Color(0xaaaff5df)
        ..strokeWidth = .023
        ..style = PaintingStyle.stroke;
      canvas.drawPath(
        Path()..addPolygon([
          left + full,
          back + full,
          right + full,
          front + full,
        ], true),
        paint,
      );
      for (final point in [left, right, front]) {
        canvas.drawLine(point + full, point + up, paint);
      }
    }
  }

  @override
  bool shouldRepaint(SugarCubePainter old) =>
      old.count != count ||
      old.columns != columns ||
      old.cell != cell ||
      old.progress != progress;
}
