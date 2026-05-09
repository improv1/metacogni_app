import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme.dart';

class QuizComboIndicator extends StatefulWidget {
  final int combo;

  const QuizComboIndicator({super.key, required this.combo});

  @override
  State<QuizComboIndicator> createState() => _QuizComboIndicatorState();
}

class _QuizComboIndicatorState extends State<QuizComboIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.5), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.5, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void didUpdateWidget(QuizComboIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.combo != oldWidget.combo && widget.combo > 1) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _comboColor() {
    if (widget.combo >= 5) return AppColors.streakFire;
    if (widget.combo >= 3) return AppColors.xpGold;
    return AppColors.cyan;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.combo < 2) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Transform.scale(
          scale: _scale.value,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.lg),
              color: AppColors.surface,
              border: Border.all(color: _comboColor(), width: 1.4),
              boxShadow: AppShadows.subtle,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  widget.combo >= 5 ? Icons.whatshot : Icons.bolt,
                  color: _comboColor(),
                  size: 18,
                ),
                const SizedBox(width: 4),
                Text(
                  "x${widget.combo}",
                  style: GoogleFonts.poppins(
                    color: _comboColor(),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
