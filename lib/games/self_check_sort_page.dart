import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_settings_model.dart';
import '../models/question_model.dart';
import '../services/attempts_service.dart';
import '../services/auth_service.dart';
import '../services/leaderboard_service.dart';
import '../services/question_service.dart';
import '../services/settings_service.dart';
import '../services/sound_service.dart';
import '../services/user_service.dart';
import '../theme.dart';
import '../widgets/sci_fi_background.dart';
import '../widgets/app_button.dart';

enum _Confidence { confident, unsure, guess }

class _Round {
  final QuestionModel question;
  int? selectedIndex;
  _Confidence? confidence;
  _Round(this.question);
}

class SelfCheckSortPage extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  final int rounds;

  const SelfCheckSortPage({
    super.key,
    required this.subjectId,
    required this.subjectName,
    this.rounds = 5,
  });

  @override
  State<SelfCheckSortPage> createState() => _SelfCheckSortPageState();
}

class _SelfCheckSortPageState extends State<SelfCheckSortPage> {
  bool _loading = true;
  bool _done = false;
  int _index = 0;
  bool _revealed = false;
  AppSettingsModel _settings = AppSettingsModel();
  List<_Round> _rounds = [];
  int _xpEarned = 0;
  int _attemptsGranted = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    _settings = await SettingsService.getSettings();
    final qs = await QuestionService.getRandomQuestions(
      widget.subjectId,
      widget.rounds,
    );
    if (!mounted) return;
    setState(() {
      _rounds = qs.map((q) => _Round(q)).toList();
      _loading = false;
    });
  }

  _Round get _current => _rounds[_index];

  void _selectAnswer(int idx) {
    if (_revealed) return;
    HapticFeedback.selectionClick();
    setState(() => _current.selectedIndex = idx);
  }

  void _setConfidence(_Confidence c) {
    if (_revealed) return;
    if (_current.selectedIndex == null) return;
    HapticFeedback.lightImpact();
    setState(() => _current.confidence = c);
  }

  void _reveal() {
    if (_current.selectedIndex == null || _current.confidence == null) return;
    setState(() => _revealed = true);
    final correct = _current.selectedIndex == _current.question.correctIndex;
    final calibrated = _isCalibrated(_current.confidence!, correct);
    if (calibrated) {
      SoundService.correct();
    } else {
      SoundService.wrong();
    }
  }

  bool _isCalibrated(_Confidence c, bool correct) {
    if (c == _Confidence.confident && correct) return true;
    if (c == _Confidence.guess && !correct) return true;
    if (c == _Confidence.unsure) return true;
    return false;
  }

  void _next() {
    if (_index + 1 >= _rounds.length) {
      _finish();
      return;
    }
    setState(() {
      _index++;
      _revealed = false;
    });
  }

  Future<void> _finish() async {
    int calibrated = 0;
    for (final r in _rounds) {
      if (r.confidence == null || r.selectedIndex == null) continue;
      final correct = r.selectedIndex == r.question.correctIndex;
      if (_isCalibrated(r.confidence!, correct)) calibrated++;
    }

    final xp = calibrated * _settings.xpPerCorrectAnswer;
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

    final granted = uid != null
        ? await AttemptsService.grantForGameCompletion(uid)
        : 0;

    if (!mounted) return;
    setState(() {
      _xpEarned = xp;
      _attemptsGranted = granted;
      _done = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Self-Check Sort')),
      body: SciFiBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _rounds.isEmpty
                  ? _emptyState()
                  : _done
                      ? _summary()
                      : _round(),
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
              'Ask an admin to add questions before playing.',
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

  Widget _round() {
    final color = AppColors.subjectColor(widget.subjectId);
    final r = _current;
    final q = r.question;
    final ready = r.selectedIndex != null && r.confidence != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Round ${_index + 1} / ${_rounds.length}',
            style: GoogleFonts.poppins(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pick your answer, then rate how confident you are. Practice '
            'recognizing what you actually know.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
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
          const SizedBox(height: 16),
          for (var i = 0; i < q.answers.length; i++)
            _answerOption(i, q, color),
          const SizedBox(height: 18),
          Text(
            'How confident are you?',
            style: GoogleFonts.poppins(
              color: AppColors.textSecondary,
              fontSize: 12,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _confidenceChip(
                  _Confidence.confident,
                  'CONFIDENT',
                  Icons.check_circle,
                  AppColors.success,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _confidenceChip(
                  _Confidence.unsure,
                  'UNSURE',
                  Icons.help_outline,
                  AppColors.xpGold,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _confidenceChip(
                  _Confidence.guess,
                  'GUESS',
                  Icons.casino,
                  AppColors.streakFire,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_revealed) _feedbackPanel(),
          const SizedBox(height: 8),
          AppButton(
            label: _revealed
                ? (_index + 1 >= _rounds.length ? 'FINISH' : 'NEXT')
                : 'CHECK',
            fullWidth: true,
            onPressed: _revealed ? _next : (ready ? _reveal : null),
          ),
        ],
      ),
    );
  }

  Widget _answerOption(int i, QuestionModel q, Color color) {
    final selected = _current.selectedIndex == i;
    final correct = i == q.correctIndex;

    Color border;
    Color fill;
    if (_revealed) {
      if (correct) {
        border = AppColors.success;
        fill = AppColors.success.withValues(alpha: 0.15);
      } else if (selected) {
        border = AppColors.danger;
        fill = AppColors.danger.withValues(alpha: 0.12);
      } else {
        border = AppColors.border;
        fill = AppColors.surface;
      }
    } else if (selected) {
      border = color;
      fill = color.withValues(alpha: 0.15);
    } else {
      border = AppColors.border;
      fill = AppColors.surface;
    }

    return GestureDetector(
      onTap: () => _selectAnswer(i),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        width: double.infinity,
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(color: border, width: 1.5),
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: Text(
          q.answers[i],
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _confidenceChip(
    _Confidence c,
    String label,
    IconData icon,
    Color color,
  ) {
    final selected = _current.confidence == c;
    return GestureDetector(
      onTap: () => _setConfidence(c),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.md),
          color: selected
              ? color.withValues(alpha: 0.18)
              : AppColors.surface,
          border: Border.all(
            color: selected ? color : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
          boxShadow: AppShadows.subtle,
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 11,
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _feedbackPanel() {
    final correct = _current.selectedIndex == _current.question.correctIndex;
    final c = _current.confidence!;
    final calibrated = _isCalibrated(c, correct);
    String message;
    Color color;
    if (calibrated && correct && c == _Confidence.confident) {
      color = AppColors.success;
      message = 'Confident and correct — well calibrated.';
    } else if (calibrated && !correct && c == _Confidence.guess) {
      color = AppColors.xpGold;
      message = 'You knew you were guessing. That\'s a real metacog win.';
    } else if (!correct && c == _Confidence.confident) {
      color = AppColors.danger;
      message = 'Confident but wrong — watch for overconfidence here.';
    } else if (correct && c == _Confidence.guess) {
      color = AppColors.xpGold;
      message = 'Lucky! Try to figure out *why* this was right.';
    } else {
      color = AppColors.primary;
      message = correct
          ? 'Correct, but you weren\'t sure — review to lock it in.'
          : 'Not quite. The correct answer is highlighted above.';
    }

    return Container(
      width: double.infinity,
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
                correct ? Icons.check_circle : Icons.psychology,
                color: color,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                correct ? 'Correct' : 'Incorrect',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          if (_current.question.explanation != null &&
              _current.question.explanation!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _current.question.explanation!.trim(),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _summary() {
    final color = AppColors.subjectColor(widget.subjectId);
    int correct = 0;
    int calibrated = 0;
    for (final r in _rounds) {
      if (r.selectedIndex == r.question.correctIndex) correct++;
      if (r.confidence != null &&
          r.selectedIndex != null &&
          _isCalibrated(
            r.confidence!,
            r.selectedIndex == r.question.correctIndex,
          )) {
        calibrated++;
      }
    }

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
              child: Icon(Icons.psychology, color: color, size: 60),
            ),
            const SizedBox(height: 16),
            Text(
              'Self-check summary',
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              '$correct / ${_rounds.length} correct',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$calibrated / ${_rounds.length} well calibrated',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
            if (_xpEarned > 0) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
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
            ],
            if (_attemptsGranted > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: AppColors.success.withValues(alpha: 0.15),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  '+$_attemptsGranted Quiz Attempt'
                  '${_attemptsGranted == 1 ? '' : 's'}',
                  style: const TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 30),
            AppButton(
              label: 'DONE',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
