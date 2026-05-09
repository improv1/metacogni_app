import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models/question_model.dart';
import 'models/app_settings_model.dart';
import 'models/quiz_history_model.dart';
import 'services/auth_service.dart';
import 'services/attempts_service.dart';
import 'services/question_service.dart';
import 'services/settings_service.dart';
import 'services/user_service.dart';
import 'services/progress_service.dart';
import 'services/leaderboard_service.dart';
import 'services/mission_service.dart';
import 'services/badge_service.dart';
import 'services/sound_service.dart';
import 'theme.dart';
import 'widgets/sci_fi_background.dart';
import 'widgets/quiz_combo_indicator.dart';
import 'widgets/xp_gain_animation.dart';
import 'widgets/confetti_overlay.dart';
import 'widgets/level_up_overlay.dart';
import 'widgets/badge_earned_popup.dart';
import 'widgets/app_button.dart';

class QuizPage extends StatefulWidget {
  final String subjectId;
  final String subjectName;

  const QuizPage({
    super.key,
    required this.subjectId,
    required this.subjectName,
  });

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  int currentIndex = 0;
  int score = 0;
  int? selectedAnswer;
  bool answered = false;
  bool isLoading = true;
  int combo = 0;

  List<QuestionModel> questions = [];
  AppSettingsModel settings = AppSettingsModel();
  List<Map<String, dynamic>> answerLog = [];

  @override
  void initState() {
    super.initState();
    _loadQuiz();
  }

  void _loadQuiz() async {
    final uid = AuthService.currentUid;
    if (uid != null) {
      final allowed = await AttemptsService.consumeAttempt(uid);
      if (!allowed) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.warning,
              content: Text(
                'No attempts left — play a game to earn one.',
              ),
            ),
          );
          Navigator.of(context).pop();
        }
        return;
      }
    }

    final s = await SettingsService.getSettings();
    final q = await QuestionService.getRandomQuestions(
      widget.subjectId,
      s.quizQuestionCount,
    );
    if (mounted) {
      setState(() {
        settings = s;
        questions = q;
        isLoading = false;
      });
      SoundService.quizStart();
    }
  }

  void answer(int index) {
    if (answered) return;

    final isCorrect = index == questions[currentIndex].correctIndex;

    setState(() {
      selectedAnswer = index;
      answered = true;
      if (isCorrect) {
        combo++;
      } else {
        combo = 0;
      }
    });

    HapticFeedback.lightImpact();

    if (isCorrect) {
      if (combo > 2) {
        SoundService.combo();
      } else {
        SoundService.correct();
      }
    } else {
      SoundService.wrong();
    }

    answerLog.add({
      'questionId': questions[currentIndex].id,
      'selectedIndex': index,
      'correct': isCorrect,
    });

    if (isCorrect) {
      score++;
      SoundService.xpGain();
      if (mounted) showXpGain(context, settings.xpPerCorrectAnswer);
    }
  }

  void _next() {
    if (!answered) return;
    if (currentIndex < questions.length - 1) {
      setState(() {
        currentIndex++;
        selectedAnswer = null;
        answered = false;
      });
    } else {
      _showCompletionDialog();
      _saveResults();
    }
  }

  Future<void> _saveResults() async {
    final uid = AuthService.currentUid;
    if (uid == null) return;

    final xpEarned = score * settings.xpPerCorrectAnswer;
    final oldUser = await UserService.getUser(uid);
    final oldLevel = oldUser?.level ?? 1;

    final attempt = QuizHistoryModel(
      subjectId: widget.subjectId,
      score: score,
      totalQuestions: questions.length,
      answers: answerLog,
      xpEarned: xpEarned,
    );

    await ProgressService.recordQuizAttempt(uid, widget.subjectId, attempt);
    await UserService.updateXP(uid, xpEarned);

    final newUser = await UserService.getUser(uid);
    if (newUser != null && newUser.level > oldLevel && mounted) {
      SoundService.levelUp();
      showLevelUp(context, newUser.level);
    }

    if (newUser != null) {
      await LeaderboardService.updateLeaderboard(
        uid,
        newUser.displayName.isEmpty ? newUser.email : newUser.displayName,
        newUser.xp,
        newUser.level,
      );
      final progress = await ProgressService.getSubjectProgress(
        uid,
        widget.subjectId,
      );
      if (progress != null) {
        await LeaderboardService.updateSubjectLeaderboard(
          uid,
          newUser.displayName.isEmpty ? newUser.email : newUser.displayName,
          widget.subjectId,
          progress.xp,
        );
      }
    }

    final todayMissions = await MissionService.getTodaysMissions();
    for (final mission in todayMissions) {
      if (mission.type == 'quiz' && mission.subjectId == widget.subjectId) {
        await MissionService.completeMission(uid, mission.id, mission.xpReward);
        await UserService.updateXP(uid, mission.xpReward);
        SoundService.missionComplete();
      }
    }

    final isPerfect = score == questions.length;
    final allProgress = await ProgressService.getSubjectProgress(
      uid,
      widget.subjectId,
    );
    final totalQuizzes = allProgress?.quizzesTaken ?? 1;

    final awarded = await BadgeService.checkAndAward(
      uid,
      totalQuizzes: totalQuizzes,
      perfectScore: isPerfect,
    );

    if (mounted) {
      for (final badgeId in awarded) {
        SoundService.badge();
        showBadgeEarned(context, badgeId);
      }
    }
  }

  void _showCompletionDialog() {
    final isPerfect = score == questions.length;
    if (isPerfect && mounted) {
      SoundService.perfect();
      showConfetti(context);
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(
              color: isPerfect ? AppColors.xpGold : AppColors.primary,
              width: 1.4,
            ),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isPerfect)
                const Icon(Icons.star_rounded, color: AppColors.xpGold, size: 44),
              const SizedBox(height: 8),
              Text(
                isPerfect ? "Perfect!" : "Quiz complete",
                style: GoogleFonts.poppins(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                "$score / ${questions.length}",
                style: GoogleFonts.poppins(
                  color: AppColors.primaryDark,
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: AppColors.xpGoldLight.withValues(alpha: 0.3),
                ),
                child: Text(
                  "+${score * settings.xpPerCorrectAnswer} XP",
                  style: const TextStyle(
                    color: AppColors.xpGold,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: "DONE",
                  fullWidth: true,
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _optionFill(int index, int correctIndex) {
    if (!answered) return AppColors.surface;
    if (index == correctIndex) return AppColors.success.withValues(alpha: 0.15);
    if (index == selectedAnswer) return AppColors.danger.withValues(alpha: 0.12);
    return AppColors.surface;
  }

  Color _optionBorder(int index, int correctIndex) {
    if (!answered) return AppColors.border;
    if (index == correctIndex) return AppColors.success;
    if (index == selectedAnswer) return AppColors.danger;
    return AppColors.border;
  }

  Widget _explanationPanel(QuestionModel q) {
    final isCorrect = selectedAnswer == q.correctIndex;
    final color = isCorrect ? AppColors.success : AppColors.danger;
    final correctAnswer = q.answers[q.correctIndex];
    final hasExplanation =
        q.explanation != null && q.explanation!.trim().isNotEmpty;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Container(
        key: ValueKey(currentIndex),
        width: double.infinity,
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isCorrect ? Icons.check_circle : Icons.cancel,
                  color: color,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  isCorrect ? "Correct" : "Incorrect",
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (!isCorrect)
              Text(
                "Correct answer: $correctAnswer",
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (hasExplanation) ...[
              const SizedBox(height: 8),
              Text(
                q.explanation!.trim(),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.4,
                  fontSize: 14,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subjectColor = AppColors.subjectColor(widget.subjectId);

    if (isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text("${widget.subjectName} Quiz")),
        body: const SciFiBackground(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text("${widget.subjectName} Quiz")),
        body: const SciFiBackground(
          child: Center(
            child: Text(
              "No questions available",
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      );
    }

    var q = questions[currentIndex];

    return Scaffold(
      appBar: AppBar(
        title: Text("${widget.subjectName} Quiz"),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: QuizComboIndicator(combo: combo),
          ),
        ],
      ),
      body: SciFiBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(questions.length, (i) {
                    return Container(
                      width: 30,
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: i <= currentIndex
                            ? subjectColor
                            : AppColors.divider,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 10),
                Text(
                  "Question ${currentIndex + 1} of ${questions.length}",
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 24),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppShadows.card,
                  ),
                  child: Text(
                    q.question,
                    style: GoogleFonts.poppins(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 22),

                ...List.generate(q.answers.length, (i) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    child: GestureDetector(
                      onTap: () => answer(i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 16,
                        ),
                        decoration: BoxDecoration(
                          color: _optionFill(i, q.correctIndex),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                          border: Border.all(
                            color: _optionBorder(i, q.correctIndex),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: subjectColor.withValues(alpha: 0.15),
                              ),
                              child: Text(
                                String.fromCharCode(65 + i),
                                style: TextStyle(
                                  color: subjectColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                q.answers[i],
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                if (answered) _explanationPanel(q),
                if (answered)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: AppButton(
                      label: currentIndex >= questions.length - 1
                          ? "FINISH"
                          : "NEXT",
                      icon: Icons.arrow_forward_rounded,
                      fullWidth: true,
                      onPressed: _next,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
