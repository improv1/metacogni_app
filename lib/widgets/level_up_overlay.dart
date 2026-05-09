import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme.dart';

class LevelUpOverlay extends StatefulWidget {
  final int newLevel;
  final VoidCallback? onComplete;

  const LevelUpOverlay({super.key, required this.newLevel, this.onComplete});

  @override
  State<LevelUpOverlay> createState() => _LevelUpOverlayState();
}

class _LevelUpOverlayState extends State<LevelUpOverlay>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late AnimationController _glowController;
  late Animation<double> _scale;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);

    _scale =
        TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.4), weight: 60),
          TweenSequenceItem(tween: Tween(begin: 1.4, end: 1.0), weight: 40),
        ]).animate(
          CurvedAnimation(parent: _scaleController, curve: Curves.easeOutBack),
        );

    _opacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _scaleController, curve: Curves.easeIn));

    _scaleController.forward();

    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) {
        _scaleController.reverse().then((_) {
          widget.onComplete?.call();
        });
      }
    });
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleController,
      builder: (context, _) {
        return Container(
          color: AppColors.primaryDark.withValues(alpha: _opacity.value * 0.35),
          child: Center(
            child: Transform.scale(
              scale: _scale.value,
              child: Container(
                padding: const EdgeInsets.all(28),
                margin: const EdgeInsets.symmetric(horizontal: 32),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.xl),
                  boxShadow: AppShadows.card,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _glowController,
                      builder: (context, child) {
                        return Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.xpGoldLight.withValues(alpha: 0.3),
                            border: Border.all(
                              color: AppColors.xpGold,
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.xpGoldLight.withValues(
                                  alpha: 0.3 + _glowController.value * 0.4,
                                ),
                                blurRadius: 24 + _glowController.value * 16,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              "${widget.newLevel}",
                              style: GoogleFonts.poppins(
                                fontSize: 48,
                                fontWeight: FontWeight.w800,
                                color: AppColors.xpGold,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    Text(
                      "Level up!",
                      style: GoogleFonts.poppins(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Helper to show level-up as an overlay
void showLevelUp(BuildContext context, int newLevel) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;

  entry = OverlayEntry(
    builder: (context) => Positioned.fill(
      child: LevelUpOverlay(
        newLevel: newLevel,
        onComplete: () => entry.remove(),
      ),
    ),
  );

  overlay.insert(entry);
}
