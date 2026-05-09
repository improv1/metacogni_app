import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme.dart';

class StreakCounter extends StatelessWidget {
  final int streak;

  const StreakCounter({super.key, required this.streak});

  @override
  Widget build(BuildContext context) {
    final active = streak > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md),
        color: AppColors.surface,
        border: Border.all(
          color: active ? AppColors.streakFire : AppColors.border,
        ),
        boxShadow: AppShadows.subtle,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            active ? Icons.local_fire_department : Icons.remove,
            color: active ? AppColors.streakFire : AppColors.textMuted,
            size: 20,
          ),
          const SizedBox(width: 6),
          Text(
            "$streak",
            style: GoogleFonts.poppins(
              color: active ? AppColors.streakFire : AppColors.textMuted,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            streak == 1 ? "day" : "days",
            style: TextStyle(
              color: active ? AppColors.streakFire : AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
