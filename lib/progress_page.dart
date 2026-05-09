import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models/user_model.dart';
import 'models/mission_model.dart';
import 'models/progress_model.dart';
import 'models/quiz_history_model.dart';
import 'models/subject_model.dart';
import 'services/analytics_service.dart';
import 'services/auth_service.dart';
import 'services/mission_service.dart';
import 'services/progress_service.dart';
import 'services/quiz_history_service.dart';
import 'services/streak_service.dart';
import 'services/subject_service.dart';
import 'services/user_service.dart';
import 'theme.dart';
import 'widgets/sci_fi_background.dart';
import 'widgets/app_card.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  List<MissionModel> _missions = [];
  Map<String, bool> _missionProgress = {};
  List<QuizHistoryModel> _recent = [];
  List<SubjectModel> _subjects = [];
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() async {
    final uid = AuthService.currentUid;
    if (uid == null) return;
    final missions = await MissionService.getTodaysMissions();
    if (uid.isNotEmpty && missions.isNotEmpty) {
      MissionService.getUserMissionProgress(
        uid,
        missions.map((m) => m.id).toList(),
      ).listen((progress) {
        if (mounted) setState(() => _missionProgress = progress);
      });
    }
    final recent = await QuizHistoryService.userAll(uid);
    final streak = await StreakService.getCurrentStreak(uid);
    SubjectService.getSubjects().listen((s) {
      if (mounted) setState(() => _subjects = s);
    });
    if (mounted) {
      setState(() {
        _missions = missions;
        _recent = recent;
        _streak = streak;
      });
    }
  }

  Widget _statCard(String label, String value) {
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.poppins(
                color: AppColors.primary,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _subjectName(String id) {
    for (final s in _subjects) {
      if (s.id == id) return s.name;
    }
    return id.replaceAll('_', ' ');
  }

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.currentUid;

    return Scaffold(
      body: SciFiBackground(
        child: SafeArea(
          child: uid == null
              ? const Center(
                  child: Text(
                    "Not logged in",
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : StreamBuilder<UserModel?>(
                  stream: UserService.userStream(uid),
                  builder: (context, userSnapshot) {
                    final user = userSnapshot.data;
                    final xp = user?.xp ?? 0;
                    final level = user?.level ?? 1;
                    final progress = user?.progress ?? 0.0;

                    return StreamBuilder<List<ProgressModel>>(
                      stream: ProgressService.getAllProgress(uid),
                      builder: (context, progressSnapshot) {
                        final subjectProgress = progressSnapshot.data ?? [];
                        final completedMissions = _missionProgress.values
                            .where((v) => v)
                            .length;

                        return SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Your Progress",
                                style: GoogleFonts.poppins(
                                  color: AppColors.textPrimary,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                "Track your XP, missions, and subject scores",
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 16),
                              _levelCard(level, xp, progress),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  _statCard(
                                    "Missions",
                                    "$completedMissions / ${_missions.length}",
                                  ),
                                  const SizedBox(width: 12),
                                  _statCard("Total XP", "$xp"),
                                ],
                              ),
                              const SizedBox(height: 16),
                              _subjectChart(),
                              const SizedBox(height: 16),
                              _prescriptiveBlock(subjectProgress),
                              const SizedBox(height: 16),
                              _missionsAndStats(subjectProgress),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _levelCard(int level, int xp, double progress) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      radius: AppRadii.xl,
      child: Column(
        children: [
          Text(
            "Level $level",
            style: GoogleFonts.poppins(
              color: AppColors.primaryDark,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              color: AppColors.primary,
              backgroundColor: AppColors.divider,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "$xp XP  •  ${(progress * 100).toInt()}% to next level",
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _subjectChart() {
    final averages = AnalyticsService.averagePerSubject(_recent);
    if (averages.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: const [
            Icon(Icons.bar_chart, color: AppColors.textMuted, size: 40),
            SizedBox(height: 8),
            Text(
              'Take a quiz to see subject performance here',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Average score by subject",
            style: GoogleFonts.poppins(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                maxY: 100,
                minY: 0,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: AppColors.divider,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 25,
                      getTitlesWidget: (value, meta) => Text(
                        '${value.toInt()}',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= averages.length) {
                          return const SizedBox.shrink();
                        }
                        final name = _subjectName(averages[i].key);
                        final short = name.length > 6
                            ? '${name.substring(0, 6)}…'
                            : name;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            short,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < averages.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: averages[i].value,
                          color: AppColors.subjectColor(averages[i].key),
                          width: 18,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _prescriptiveBlock(List<ProgressModel> progress) {
    final recs = AnalyticsService.recommend(
      progress: progress,
      recent: _recent,
      subjects: _subjects,
      streak: _streak,
    );
    if (recs.isEmpty) return const SizedBox.shrink();

    return AppCard(
      padding: const EdgeInsets.all(16),
      border: BorderSide(color: AppColors.xpGold.withValues(alpha: 0.5)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: AppColors.xpGold, size: 18),
              const SizedBox(width: 8),
              Text(
                "Recommendations",
                style: GoogleFonts.poppins(
                  color: AppColors.xpGold,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final r in recs) _recCard(r),
        ],
      ),
    );
  }

  Widget _recCard(Recommendation r) {
    Color color;
    IconData icon;
    switch (r.accent) {
      case 'streak':
        color = AppColors.streakFire;
        icon = Icons.local_fire_department;
        break;
      case 'review':
        color = AppColors.danger;
        icon = Icons.replay;
        break;
      case 'celebrate':
        color = AppColors.success;
        icon = Icons.celebration;
        break;
      default:
        color = AppColors.primary;
        icon = Icons.center_focus_strong;
    }
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md),
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.title,
                  style: TextStyle(color: color, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  r.detail,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _missionsAndStats(List<ProgressModel> subjectProgress) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Daily Missions",
            style: GoogleFonts.poppins(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ..._missions.map((m) {
            final done = _missionProgress[m.id] ?? false;
            return Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.md),
                color: done
                    ? const Color(0xFFE8F5E9)
                    : AppColors.surfaceMuted,
                border: Border.all(
                  color: done
                      ? AppColors.success.withValues(alpha: 0.4)
                      : AppColors.divider,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    done
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: done ? AppColors.success : AppColors.textMuted,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      m.title,
                      style: TextStyle(
                        color: done
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                  if (done)
                    Text(
                      "+${m.xpReward} XP",
                      style: const TextStyle(color: AppColors.success),
                    ),
                ],
              ),
            );
          }),
          if (subjectProgress.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              "Subject Stats",
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ...subjectProgress.map((p) {
              return Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  color: AppColors.surfaceMuted,
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _subjectName(p.subjectId),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      "${p.xp} XP • ${p.quizzesTaken} quizzes",
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
