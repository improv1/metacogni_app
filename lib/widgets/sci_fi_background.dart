import 'package:flutter/material.dart';
import '../theme.dart';

/// Light, student-friendly page background.
/// Name kept as `SciFiBackground` for backwards compatibility with existing
/// imports — it now renders a soft blue gradient with subtle floating bubbles.
class SciFiBackground extends StatefulWidget {
  final Widget child;
  final List<Color>? gradientColors;
  final int particleCount;

  const SciFiBackground({
    super.key,
    required this.child,
    this.gradientColors,
    this.particleCount = 5,
  });

  @override
  State<SciFiBackground> createState() => _SciFiBackgroundState();
}

class _SciFiBackgroundState extends State<SciFiBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static const _sizes = [10.0, 16.0, 8.0, 22.0, 12.0, 6.0];
  static const _lefts = [40.0, 150.0, 250.0, 100.0, 200.0, 300.0];
  static const _delays = [0.0, 0.2, 0.4, 0.6, 0.15, 0.5];

  Widget _particle(int index) {
    final size = _sizes[index % _sizes.length];
    final left = _lefts[index % _lefts.length];
    final delay = _delays[index % _delays.length];

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        double value = (_controller.value + delay) % 1;
        return Positioned(
          top: MediaQuery.of(context).size.height * (1 - value),
          left: left,
          child: Opacity(opacity: 0.18, child: child),
        );
      },
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [Colors.white, Colors.transparent],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.gradientColors ??
        const [AppColors.bgGradientTop, AppColors.bgGradientBottom];

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
        for (int i = 0; i < widget.particleCount; i++) _particle(i),
        widget.child,
      ],
    );
  }
}
