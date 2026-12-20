import 'dart:math';
import 'package:flutter/material.dart';
import '../models/retro_theme.dart';

class LcdSpectrumVisualizer extends StatefulWidget {
  final bool isPlaying;
  final RetroTheme theme;
  final int barCount;
  final double height;

  const LcdSpectrumVisualizer({
    super.key,
    required this.isPlaying,
    required this.theme,
    this.barCount = 18,
    this.height = 28,
  });

  @override
  State<LcdSpectrumVisualizer> createState() => _LcdSpectrumVisualizerState();
}

class _LcdSpectrumVisualizerState extends State<LcdSpectrumVisualizer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<double> _peaks;

  @override
  void initState() {
    super.initState();
    _peaks = List<double>.filled(widget.barCount, 0.08);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant LcdSpectrumVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.barCount != widget.barCount) {
      _peaks = List<double>.filled(widget.barCount, 0.08);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) {
          final t = _controller.value * 2 * pi;
          final levels = List<double>.generate(widget.barCount, (i) {
            if (!widget.isPlaying) {
              return 0.06 + 0.03 * sin(i * 0.7);
            }
            final bandBias = 1.0 - (i / max(1, widget.barCount - 1)) * 0.35;
            final waveA = 0.5 + 0.5 * sin(t * 2.0 + i * 0.65);
            final waveB = 0.5 + 0.5 * cos(t * 3.5 - i * 1.15);
            return ((0.18 + 0.78 * waveA * waveB) * bandBias).clamp(0.08, 1.0);
          });

          for (int i = 0; i < widget.barCount; i++) {
            if (levels[i] >= _peaks[i]) {
              _peaks[i] = levels[i];
            } else {
              _peaks[i] = (_peaks[i] - (widget.isPlaying ? 0.025 : 0.015)).clamp(0.06, 1.0);
            }
          }

          return CustomPaint(
            painter: _SpectrumPainter(
              levels: levels,
              peaks: List<double>.from(_peaks),
              lowColor: widget.theme.vizLow,
              highColor: widget.theme.vizHigh,
            ),
          );
        },
      ),
    );
  }
}

class _SpectrumPainter extends CustomPainter {
  final List<double> levels;
  final List<double> peaks;
  final Color lowColor;
  final Color highColor;

  _SpectrumPainter({
    required this.levels,
    required this.peaks,
    required this.lowColor,
    required this.highColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final n = levels.length;
    if (n == 0) return;
    const gap = 3.0;
    const segmentH = 3.0;
    const segmentGap = 1.5;
    final barW = ((size.width - gap * (n - 1)) / n).clamp(2.0, 24.0);
    final maxSegments = max(1, (size.height / (segmentH + segmentGap)).floor());

    final paint = Paint();
    for (int i = 0; i < n; i++) {
      final x = i * (barW + gap);
      final activeSegs = (levels[i] * maxSegments).round().clamp(1, maxSegments);
      for (int s = 0; s < activeSegs; s++) {
        final frac = s / max(1, maxSegments - 1);
        paint.color = Color.lerp(lowColor, highColor, frac) ?? lowColor;
        final y = size.height - (s + 1) * (segmentH + segmentGap);
        canvas.drawRect(Rect.fromLTWH(x, y, barW, segmentH), paint);
      }
      final peakSeg = (peaks[i] * maxSegments).round().clamp(1, maxSegments);
      final peakY = size.height - peakSeg * (segmentH + segmentGap);
      paint.color = highColor;
      canvas.drawRect(Rect.fromLTWH(x, peakY, barW, 1.5), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpectrumPainter oldDelegate) => true;
}
