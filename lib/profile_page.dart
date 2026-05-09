import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models/user_model.dart';
import 'models/badge_model.dart';
import 'services/auth_service.dart';
import 'services/user_service.dart';
import 'services/streak_service.dart';
import 'services/badge_service.dart';
import 'theme.dart';
import 'widgets/sci_fi_background.dart';
import 'widgets/streak_counter.dart';
import 'widgets/animated_list_item.dart';
import 'widgets/app_card.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  int _streak = 0;
  List<BadgeModel> _badges = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() async {
    final uid = AuthService.currentUid;
    if (uid == null) return;

    final streak = await StreakService.getCurrentStreak(uid);
    final badges = await BadgeService.getUserBadgesOnce(uid);

    if (mounted) {
      setState(() {
        _streak = streak;
        _badges = badges;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.currentUid;

    return Scaffold(
      body: SciFiBackground(
        child: SafeArea(
          child: uid == null
              ? const SizedBox()
              : StreamBuilder<UserModel?>(
                  stream: UserService.userStream(uid),
                  builder: (context, snapshot) {
                    final user = snapshot.data;
                    if (user == null) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          AnimatedListItem(
                            index: 0,
                            child: Column(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.surface,
                                    boxShadow: AppShadows.card,
                                  ),
                                  padding: const EdgeInsets.all(6),
                                  child: const CircleAvatar(
                                    radius: 42,
                                    backgroundColor: AppColors.surfaceMuted,
                                    child: Icon(
                                      Icons.person,
                                      size: 44,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  user.displayName.isNotEmpty
                                      ? user.displayName
                                      : "Student",
                                  style: GoogleFonts.poppins(
                                    color: AppColors.textPrimary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  user.email,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          AnimatedListItem(
                            index: 1,
                            child: Row(
                              children: [
                                _statCard(
                                  "LEVEL",
                                  "${user.level}",
                                  AppColors.xpGold,
                                ),
                                const SizedBox(width: 10),
                                _statCard(
                                  "XP",
                                  "${user.xp}",
                                  AppColors.primary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: StreakCounter(streak: _streak),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          AnimatedListItem(
                            index: 2,
                            child: AppCard(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        "XP progress",
                                        style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        "${(user.progress * 100).toInt()}% to Level ${user.level + 1}",
                                        style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: LinearProgressIndicator(
                                      value: user.progress,
                                      minHeight: 8,
                                      color: AppColors.xpGoldLight,
                                      backgroundColor: AppColors.divider,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          AnimatedListItem(
                            index: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _SectionLabel("Badges"),
                                const SizedBox(height: 10),
                                _badges.isEmpty
                                    ? AppCard(
                                        padding: const EdgeInsets.all(20),
                                        child: const Center(
                                          child: Text(
                                            "Complete quizzes and lessons to earn badges!",
                                            style: TextStyle(
                                              color: AppColors.textSecondary,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      )
                                    : Wrap(
                                        spacing: 10,
                                        runSpacing: 10,
                                        children: _badges.map((badge) {
                                          final def = Badges.getDefinition(
                                            badge.id,
                                          );
                                          return Tooltip(
                                            message: badge.name,
                                            child: Container(
                                              width: 60,
                                              height: 60,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: AppColors.badgeGlow
                                                    .withValues(alpha: 0.25),
                                                border: Border.all(
                                                  color: AppColors.xpGold
                                                      .withValues(alpha: 0.5),
                                                ),
                                                boxShadow: AppShadows.subtle,
                                              ),
                                              child: Icon(
                                                def?.icon ?? Icons.star,
                                                color: AppColors.xpGold,
                                                size: 28,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 20),
                          AnimatedListItem(
                            index: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _SectionLabel("All achievements"),
                                const SizedBox(height: 10),
                                ...Badges.all.map((def) {
                                  final earned = _badges.any(
                                    (b) => b.id == def.id,
                                  );
                                  return Container(
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.md,
                                      ),
                                      color: AppColors.surface,
                                      border: Border.all(
                                        color: earned
                                            ? AppColors.xpGold.withValues(
                                                alpha: 0.5,
                                              )
                                            : AppColors.border,
                                      ),
                                      boxShadow: AppShadows.subtle,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          def.icon,
                                          color: earned
                                              ? AppColors.xpGold
                                              : AppColors.textMuted,
                                          size: 24,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                def.name,
                                                style: TextStyle(
                                                  color: earned
                                                      ? AppColors.textPrimary
                                                      : AppColors.textMuted,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              Text(
                                                def.description,
                                                style: const TextStyle(
                                                  color: AppColors.textSecondary,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (earned)
                                          const Icon(
                                            Icons.check_circle,
                                            color: AppColors.success,
                                            size: 20,
                                          ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: color.withValues(alpha: 0.4)),
          boxShadow: AppShadows.subtle,
        ),
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.poppins(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.poppins(
        color: AppColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
      ),
    );
  }
}
