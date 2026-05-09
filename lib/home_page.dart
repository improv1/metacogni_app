import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models/user_model.dart';
import 'models/mission_model.dart';
import 'models/badge_model.dart';
import 'services/auth_service.dart';
import 'services/user_service.dart';
import 'services/mission_service.dart';
import 'services/streak_service.dart';
import 'services/badge_service.dart';
import 'services/subject_service.dart';
import 'models/subject_model.dart';
import 'subject_detail_page.dart';
import 'theme.dart';
import 'widgets/sci_fi_background.dart';
import 'widgets/streak_counter.dart';
import 'widgets/animated_list_item.dart';
import 'widgets/app_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _streak = 0;
  List<MissionModel> _missions = [];
  Map<String, bool> _missionProgress = {};
  List<BadgeModel> _badges = [];
  List<SubjectModel> _subjects = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() async {
    final uid = AuthService.currentUid;
    if (uid == null) return;

    final streak = await StreakService.updateStreak(uid);
    final missions = await MissionService.getTodaysMissions();
    final badges = await BadgeService.getUserBadgesOnce(uid);

    SubjectService.getSubjects().listen((subjects) {
      if (mounted) setState(() => _subjects = subjects);
    });

    if (missions.isNotEmpty) {
      MissionService.getUserMissionProgress(
        uid,
        missions.map((m) => m.id).toList(),
      ).listen((progress) {
        if (mounted) setState(() => _missionProgress = progress);
      });
    }

    if (mounted) {
      setState(() {
        _streak = streak;
        _missions = missions;
        _badges = badges;
      });
    }
  }

  void _quickPlay() {
    if (_subjects.isEmpty) return;
    final random = _subjects[Random().nextInt(_subjects.length)];
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SubjectDetailPage(subject: random)),
    );
  }

  String _subjectName(String id) {
    for (final s in _subjects) {
      if (s.id == id) return s.name;
    }
    return '';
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
                    final xp = user?.xp ?? 0;
                    final level = user?.level ?? 1;
                    final progress = user?.progress ?? 0.0;
                    final name = user?.displayName.trim().isNotEmpty == true
                        ? user!.displayName
                        : 'Student';

                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedListItem(
                            index: 0,
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    shape: BoxShape.circle,
                                    boxShadow: AppShadows.subtle,
                                  ),
                                  child: Image.asset(
                                    'assets/logo_black.png',
                                    width: 36,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Hi, $name 👋",
                                        style: GoogleFonts.poppins(
                                          color: AppColors.textPrimary,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        "Let's keep learning",
                                        style: GoogleFonts.poppins(
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                StreakCounter(streak: _streak),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          AnimatedListItem(
                            index: 1,
                            child: AppCard(
                              padding: const EdgeInsets.all(18),
                              radius: AppRadii.xl,
                              border: const BorderSide(
                                color: AppColors.xpGoldLight,
                                width: 1.4,
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "Level $level",
                                        style: GoogleFonts.poppins(
                                          color: AppColors.xpGold,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        "$xp XP",
                                        style: GoogleFonts.poppins(
                                          color: AppColors.xpGold,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: LinearProgressIndicator(
                                      value: progress,
                                      minHeight: 8,
                                      color: AppColors.xpGoldLight,
                                      backgroundColor: AppColors.divider,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    "${(progress * 100).toInt()}% to Level ${level + 1}",
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          AnimatedListItem(
                            index: 2,
                            child: GestureDetector(
                              onTap: _quickPlay,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.xl,
                                  ),
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppColors.accent,
                                      AppColors.primary,
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.3,
                                      ),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      "QUICK PLAY",
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          if (_missions.isNotEmpty)
                            AnimatedListItem(
                              index: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _SectionLabel("Daily Missions"),
                                  const SizedBox(height: 10),
                                  ..._missions.map((m) {
                                    final done =
                                        _missionProgress[m.id] ?? false;
                                    final subjColor = AppColors.subjectColor(
                                      m.subjectId,
                                    );
                                    final subjName = _subjectName(m.subjectId);
                                    return Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      child: AppCard(
                                        padding: const EdgeInsets.all(14),
                                        color: done
                                            ? const Color(0xFFE8F5E9)
                                            : AppColors.surface,
                                        border: BorderSide(
                                          color: done
                                              ? AppColors.success.withValues(
                                                  alpha: 0.4,
                                                )
                                              : AppColors.border,
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              done
                                                  ? Icons.check_circle
                                                  : Icons
                                                        .radio_button_unchecked,
                                              color: done
                                                  ? AppColors.success
                                                  : AppColors.textMuted,
                                              size: 22,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    m.title,
                                                    style: TextStyle(
                                                      color: done
                                                          ? const Color(
                                                              0xFF1B5E20,
                                                            )
                                                          : AppColors
                                                                .textPrimary,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  if (subjName.isNotEmpty) ...[
                                                    const SizedBox(height: 6),
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 10,
                                                        vertical: 3,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              10,
                                                            ),
                                                        color: subjColor
                                                            .withValues(
                                                              alpha: 0.15,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        subjName,
                                                        style: TextStyle(
                                                          color: subjColor,
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          letterSpacing: 1,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            Text(
                                              "+${m.xpReward} XP",
                                              style: TextStyle(
                                                color: done
                                                    ? AppColors.success
                                                    : AppColors.xpGold,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          const SizedBox(height: 14),

                          if (_badges.isNotEmpty)
                            AnimatedListItem(
                              index: 4,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _SectionLabel("Badges Earned"),
                                  const SizedBox(height: 10),
                                  AppCard(
                                    radius: 28,
                                    padding: const EdgeInsets.all(14),
                                    child: SizedBox(
                                      height: 64,
                                      child: ListView.builder(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: _badges.length,
                                        itemBuilder: (context, index) {
                                          final badge = _badges[index];
                                          final def = Badges.getDefinition(
                                            badge.id,
                                          );
                                          return Container(
                                            width: 60,
                                            margin: const EdgeInsets.only(
                                              right: 12,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(22),
                                              gradient: LinearGradient(
                                                colors: [
                                                  AppColors.badgeGlow
                                                      .withValues(alpha: 0.35),
                                                  AppColors.badgeGlow
                                                      .withValues(alpha: 0.12),
                                                ],
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                              ),
                                              border: Border.all(
                                                color: AppColors.xpGold
                                                    .withValues(alpha: 0.5),
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: AppColors.badgeGlow
                                                      .withValues(alpha: 0.3),
                                                  blurRadius: 12,
                                                  offset: const Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                            child: Icon(
                                              def?.icon ?? Icons.star,
                                              color: AppColors.xpGold,
                                              size: 28,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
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
        letterSpacing: 0.6,
      ),
    );
  }
}
