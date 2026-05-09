import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models/question_model.dart';
import 'services/attempts_service.dart';
import 'services/auth_service.dart';
import 'services/leaderboard_service.dart';
import 'services/question_service.dart';
import 'services/settings_service.dart';
import 'services/sound_service.dart';
import 'services/user_service.dart';
import 'theme.dart';
import 'widgets/sci_fi_background.dart';
import 'widgets/xp_gain_animation.dart';
import 'widgets/app_button.dart';

class QuizSprintPage extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  final int durationSeconds;

  const QuizSprintPage({
    super.key,
    required this.subjectId,
    required this.subjectName,
    this.durationSeconds = 60,
  });

  @override
  State<QuizSprintPage> createState() => _QuizSprintPageState();
}

class _QuizSprintPageState extends State<QuizSprintPage> {
  bool _loading = true;
  bool _started = false;
  bool _ended = false;

  List<QuestionModel> _pool = [];
  int _index = 0;
  int? _selected;
  int _correct = 0;
  int _wrong = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _xpPerCorrect = 10;
  int _xpEarned = 0;

  int _remaining = 0;
  Timer? _timer;
  Timer? _advanceTimer;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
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

    final settings = await SettingsService.getSettings();
    final pool = await QuestionService.getQuestionsBySubject(widget.subjectId);
    pool.shuffle();

    if (!mounted) return;
    setState(() {
      _pool = pool;
      _xpPerCorrect = settings.xpPerCorrectAnswer;
      _remaining = widget.durationSeconds;
      _loading = false;
    });
  }

  void _start() {
    if (_pool.isEmpty) return;
    setState(() {
      _started = true;
      _ended = false;
      _index = 0;
      _correct = 0;
      _wrong = 0;
      _combo = 0;
      _bestCombo = 0;
      _selected = null;
      _remaining = widget.durationSeconds;
    });
    SoundService.quizStart();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _remaining--);
      if (_remaining <= 0) _finish();
    });
  }

  void _selectAnswer(int idx) {
    if (_ended || _selected != null) return;
    HapticFeedback.selectionClick();
    final q = _pool[_index];
    final isCorrect = idx == q.correctIndex;

    setState(() {
      _selected = idx;
      if (isCorrect) {
        _correct++;
        _combo++;
        if (_combo > _bestCombo) _bestCombo = _combo;
      } else {
        _wrong++;
        _combo = 0;
      }
    });

    if (isCorrect) {
      if (_combo > 2) {
        SoundService.combo();
      } else {
        SoundService.correct();
      }
      if (mounted) showXpGain(context, _xpPerCorrect);
    } else {
      SoundService.wrong();
    }

    _advanceTimer?.cancel();
    _advanceTimer = Timer(const Duration(milliseconds: 350), _advance);
  }

  void _advance() {
    if (_ended) return;
    setState(() {
      _selected = null;
      _index++;
      if (_index >= _pool.length) {
        _pool.shuffle();
        _index = 0;
      }
    });
  }

  Future<void> _finish() async {
    if (_ended) return;
    _timer?.cancel();
    _advanceTimer?.cancel();
    setState(() => _ended = true);

    final xp = _correct * _xpPerCorrect;
    final uid = AuthService.currentUid;
    if (uid != null && xp > 0) {
      await UserService.updateXP(uid, xp);
      final user = await UserService.getUser(uid);
      if (user != null) {
        await LeaderboardService.updateLeaderboard(
          uid,
          user.displayName.isEmpty ? user.email : user.displayName,
          user.xp,
          user.level,
        );
      }
    }
    if (!mounted) return;
    setState(() => _xpEarned = xp);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _advanceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.subjectName} Sprint')),
      body: SciFiBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _pool.isEmpty
                  ? _emptyState()
                  : _ended
                      ? _summary()
                      : _started
                          ? _sprintBoard()
                          : _intro(),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inbox, color: AppColors.textMuted, size: 60),
            const SizedBox(height: 12),
            Text(
              'No questions for ${widget.subjectName} yet.\n'
              'Ask an admin to add questions before starting a sprint.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            AppButton(
              label: 'BACK',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _intro() {
    final color = AppColors.subjectColor(widget.subjectId);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surface,
                boxShadow: AppShadows.card,
              ),
              child: Icon(Icons.speed, color: color, size: 60),
            ),
            const SizedBox(height: 18),
            Text(
              'Quiz Sprint',
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Answer as many ${widget.subjectName} questions as you can in '
              '${widget.durationSeconds} seconds. No explanations, no breaks '
              '— pure speed and accuracy.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 28),
            AppButton(
              label: 'START SPRINT',
              icon: Icons.play_arrow_rounded,
              onPressed: _start,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sprintBoard() {
    final color = AppColors.subjectColor(widget.subjectId);
    final q = _pool[_index];
    final progress = _remaining / widget.durationSeconds;
    final lowTime = _remaining <= 10;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 8,
              color: lowTime ? AppColors.danger : color,
              backgroundColor: AppColors.divider,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _stat('TIME', '${_remaining}s',
                  lowTime ? AppColors.danger : color),
              _stat('CORRECT', '$_correct', AppColors.success),
              _stat('WRONG', '$_wrong', AppColors.danger),
              _stat('COMBO', 'x$_combo', AppColors.xpGold),
            ],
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
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.builder(
              itemCount: q.answers.length,
              itemBuilder: (context, i) {
                final correct = i == q.correctIndex;
                final picked = _selected == i;

                Color border;
                Color fill;
                if (_selected != null) {
                  if (correct) {
                    border = AppColors.success;
                    fill = AppColors.success.withValues(alpha: 0.18);
                  } else if (picked) {
                    border = AppColors.danger;
                    fill = AppColors.danger.withValues(alpha: 0.15);
                  } else {
                    border = AppColors.border;
                    fill = AppColors.surface;
                  }
                } else {
                  border = AppColors.border;
                  fill = AppColors.surface;
                }

                return GestureDetector(
                  onTap: () => _selectAnswer(i),
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(color: border, width: 1.5),
                    ),
                    child: Text(
                      q.answers[i],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summary() {
    final color = AppColors.subjectColor(widget.subjectId);
    final answered = _correct + _wrong;
    final accuracy = answered > 0
        ? (_correct / answered * 100).toStringAsFixed(0)
        : '—';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surface,
                boxShadow: AppShadows.card,
              ),
              child: Icon(Icons.flag_rounded, color: color, size: 56),
            ),
            const SizedBox(height: 18),
            Text(
              'Sprint complete',
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            _summaryStat('Correct', '$_correct', AppColors.success),
            _summaryStat('Wrong', '$_wrong', AppColors.danger),
            _summaryStat('Accuracy', '$accuracy%', AppColors.primary),
            _summaryStat('Best combo', 'x$_bestCombo', AppColors.xpGold),
            const SizedBox(height: 18),
            if (_xpEarned > 0)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: AppColors.xpGoldLight.withValues(alpha: 0.3),
                ),
                child: Text(
                  '+$_xpEarned XP',
                  style: const TextStyle(
                    color: AppColors.xpGold,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            const SizedBox(height: 28),
            AppButton(
              label: 'DONE',
              fullWidth: false,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryStat(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 90,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
