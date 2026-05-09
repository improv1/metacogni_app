import 'package:flutter/material.dart';
import '../theme.dart';

enum AppButtonStyle { primary, secondary, ghost, danger }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonStyle style;
  final bool fullWidth;
  final bool loading;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.style = AppButtonStyle.primary,
    this.fullWidth = false,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = loading || onPressed == null;

    final (bg, fg, border) = switch (style) {
      AppButtonStyle.primary => (AppColors.primary, AppColors.textInverse, null),
      AppButtonStyle.secondary => (
          AppColors.surface,
          AppColors.primary,
          const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      AppButtonStyle.ghost => (Colors.transparent, AppColors.primary, null),
      AppButtonStyle.danger => (AppColors.danger, AppColors.textInverse, null),
    };

    final child = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          );

    final btn = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 22),
      decoration: BoxDecoration(
        color: disabled ? bg.withValues(alpha: 0.5) : bg,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: border == null ? null : Border.fromBorderSide(border),
      ),
      child: Center(child: child),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.md),
        onTap: disabled ? null : onPressed,
        child: btn,
      ),
    );
  }
}
