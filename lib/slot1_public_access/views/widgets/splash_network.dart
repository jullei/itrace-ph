import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';

/// The faint network and trace lines behind the Splash logo (Figma 1.1.1
/// "Network & Trace Line").
///
/// The two clusters stay pinned to the top-right and bottom-left corners on
/// any screen, and grow a little on wider screens. Points are given as in
/// the 390 × 844 Figma frame.
class SplashNetworkPainter extends CustomPainter {
  const SplashNetworkPainter({this.progress = 1});

  /// 0 to 1: how much of the trace line is drawn, for the entrance.
  final double progress;

  static const Size _frame = Size(390, 844);

  // Top-right cluster, measured from the frame's top-right corner.
  static const List<(Offset, Offset)> _topLinks = [
    (Offset(232, 96), Offset(300, 70)),
    (Offset(300, 70), Offset(362, 120)),
    (Offset(300, 70), Offset(322, 168)),
    (Offset(232, 96), Offset(268, 200)),
    (Offset(268, 200), Offset(322, 168)),
    (Offset(322, 168), Offset(376, 236)),
    (Offset(362, 120), Offset(376, 236)),
    (Offset(268, 200), Offset(350, 282)),
  ];
  static const List<Offset> _topNodes = [
    Offset(232, 96),
    Offset(300, 70),
    Offset(362, 120),
    Offset(322, 168),
    Offset(268, 200),
    Offset(376, 236),
    Offset(350, 282),
  ];

  // Bottom-left cluster, measured from the frame's bottom-left corner.
  static const List<(Offset, Offset)> _bottomLinks = [
    (Offset(20, 590), Offset(78, 560)),
    (Offset(78, 560), Offset(140, 612)),
    (Offset(20, 590), Offset(46, 700)),
    (Offset(46, 700), Offset(140, 612)),
    (Offset(46, 700), Offset(118, 760)),
    (Offset(140, 612), Offset(176, 720)),
    (Offset(118, 760), Offset(176, 720)),
  ];
  static const List<Offset> _bottomNodes = [
    Offset(20, 590),
    Offset(78, 560),
    Offset(140, 612),
    Offset(118, 760),
    Offset(176, 720),
  ];

  static const Color _blush = AppColors.paleBlush;

  @override
  void paint(Canvas canvas, Size size) {
    final double scale = (size.width / _frame.width).clamp(0.85, 1.5);

    // Top-right corner.
    canvas.save();
    canvas.translate(size.width - _frame.width * scale, 0);
    canvas.scale(scale);
    _cluster(canvas, _topLinks, _topNodes);
    _trace(
      canvas,
      const [Offset(232, 96), Offset(322, 168), Offset(256, 274)],
    );
    _dot(canvas, const Offset(232, 96), 4);
    _dot(canvas, const Offset(322, 168), 4);
    if (progress >= 1) _dot(canvas, const Offset(256, 274), 3);
    canvas.restore();

    // Bottom-left corner.
    canvas.save();
    canvas.translate(0, size.height - _frame.height * scale);
    canvas.scale(scale);
    _cluster(canvas, _bottomLinks, _bottomNodes);
    _dashedLine(
      canvas,
      const Offset(118, 760),
      Offset.lerp(const Offset(118, 760), const Offset(140, 612), progress)!,
    );
    _dot(canvas, const Offset(140, 612), 3.5);
    canvas.restore();
  }

  void _cluster(
    Canvas canvas,
    List<(Offset, Offset)> links,
    List<Offset> nodes,
  ) {
    final Paint link = Paint()
      ..color = const Color(0x24FFFFFF)
      ..strokeWidth = 1;
    for (final (from, to) in links) {
      canvas.drawLine(from, to, link);
    }
    final Paint node = Paint()..color = const Color(0x61FFFFFF);
    for (final point in nodes) {
      canvas.drawCircle(point, 2.5, node);
    }
  }

  /// The traced path from report to report, drawn up to [progress].
  void _trace(Canvas canvas, List<Offset> points) {
    final Path path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    final Paint paint = Paint()
      ..color = _blush
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (progress >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  void _dot(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(center, radius, Paint()..color = _blush);
  }

  /// Dashes of 3.91 with gaps of 4.89, starting with a half dash, as in the
  /// exported Figma path.
  static void _dashedLine(Canvas canvas, Offset from, Offset to) {
    const double dash = 3.91;
    const double gap = 4.89;
    final Paint paint = Paint()
      ..color = _blush.withAlpha(179)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final Offset delta = to - from;
    final double length = delta.distance;
    if (length == 0) return;
    final Offset unit = delta / length;

    double start = 0;
    double end = dash / 2;
    while (start < length) {
      canvas.drawLine(
        from + unit * start,
        from + unit * math.min(end, length),
        paint,
      );
      start = end + gap;
      end = start + dash;
    }
  }

  @override
  bool shouldRepaint(SplashNetworkPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
