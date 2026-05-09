import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_settings_model.dart';
import '../models/game_models.dart';
import '../services/attempts_service.dart';
import '../services/auth_service.dart';
import '../services/game_service.dart';
import '../services/leaderboard_service.dart';
import '../services/settings_service.dart';
import '../services/sound_service.dart';
import '../services/user_service.dart';
import '../theme.dart';
import '../widgets/level_up_overlay.dart';
import '../widgets/sci_fi_background.dart';
import '../widgets/xp_gain_animation.dart';

class WordScramblePage extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  final GameConfig config;

  const WordScramblePage({
    super.key,
    required this.subjectId,
    required this.subjectName,
    required this.config,
  });

  @override
  State<WordScramblePage> createState() => _WordScramblePageState();
}

class _Letter {
  final int id;
  final String char;
  _Letter({required this.id, required this.char});
}

class _WordScramblePageState extends State<WordScramblePage> {
  List<GameItem> _items = [];
  int _index = 0;
  int _correct = 0;
  int _seconds = 0;
  Timer? _timer;
  bool _loading = true;
  bool _gameOver = false;
  AppSettingsModel _settings = AppSettingsModel();
  int _xpEarned = 0;

  List<_Letter> _pool = [];
  List<_Letter> _answer = [];
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    _settings = await SettingsService.getSettings();
    final items = await GameService.getRandomItems(
      widget.subjectId,
      GameType.wordScramble,
      widget.config.rounds,
    );
    if (!mounted) return;
    if (items.isEmpty) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _items = items;
      _seconds = widget.config.timeLimit;
      _loading = false;
    });
    _loadCurrent();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _seconds--);
      if (_seconds <= 0) _endGame();
    });
  }

  String _targetWord() =>
      _items[_index].primary.toUpperCase().replaceAll(' ', '');

  void _loadCurrent() {
    final word = _targetWord();
    final letters = word
        .split('')
        .asMap()
        .entries
        .map((e) => _Letter(id: e.key, char: e.value))
        .toList();
    final rng = Random();
    if (word.length > 1) {
      do {
        letters.shuffle(rng);
      } while (letters.map((e) => e.char).join() == word);
    }

    setState(() {
      _pool = letters;
      _answer = [];
      _feedback = null;
    });
  }

  void _pickLetter(int poolIndex) {
    if (_feedback != null) return;
    HapticFeedback.selectionClick();
    final letter = _pool[poolIndex];
    setState(() {
      _pool.removeAt(poolIndex);
      _answer.add(letter);
    });
    _checkAnswer();
  }

  void _removeLetter(int ansIndex) {
    if (_feedback != null) return;
    HapticFeedback.selectionClick();
    final letter = _answer[ansIndex];
    setState(() {
      _answer.removeAt(ansIndex);
      _pool.add(letter);
    });
  }

  void _checkAnswer() {
    final target = _targetWord();
    if (_answer.length != target.length) return;
    final attempt = _answer.map((e) => e.char).join();

    if (attempt == target) {
      HapticFeedback.mediumImpact();
      _correct++;
      setState(() => _feedback = 'correct');
      Future.delayed(const Duration(milliseconds: 900), () {
        if (!mounted) return;
        _next();
      });
    } else {
      HapticFeedback.heavyImpact();
      setState(() => _feedback = 'wrong');
      Future.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        setState(() {
          _pool.addAll(_answer);
          _answer.clear();
          _feedback = null;
        });
      });
    }
  }

  void _next() {
    if (_index + 1 >= _items.length) {
      _endGame();
    } else {
      setState(() => _index++);
      _loadCurrent();
    }
  }

  void _skip() {
    if (_feedback != null) return;
    HapticFeedback.lightImpact();
    _next();
  }

  int _attemptsGranted = 0;

  Future<void> _endGame() async {
    _timer?.cancel();
    if (!mounted) return;

    await _awardXp();

    final uid = AuthService.currentUid;
    if (uid != null) {
      _attemptsGranted = await AttemptsService.grantForGameCompletion(uid);
    }

    if (!mounted) return;
    setState(() => _gameOver = true);
  }

  Future<void> _awardXp() async {
    if (_correct <= 0) return;
    final uid = AuthService.currentUid;
    if (uid == null) return;

    final xp = _correct * _settings.xpPerCorrectAnswer;
    final oldUser = await UserService.getUser(uid);
    final oldLevel = oldUser?.level ?? 1;

    await UserService.updateXP(uid, xp);
    _xpEarned = xp;

    if (mounted) {
      SoundService.xpGain();
      showXpGain(context, xp);
    }

    final newUser = await UserService.getUser(uid);
    if (newUser == null) return;

    if (newUser.level > oldLevel && mounted) {
      SoundService.levelUp();
      showLevelUp(context, newUser.level);
    }

    await LeaderboardService.updateLeaderboard(
      uid,
      newUser.displayName.isEmpty ? newUser.email : newUser.displayName,
      newUser.xp,
      newUser.level,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.subjectColor(widget.subjectId);

    return Scaffold(
      appBar: AppBar(title: const Text('Word Scramble')),
      body: SciFiBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _items.isEmpty
              ? _emptyState()
              : _gameOver
              ? _summary(color)
              : _game(color),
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
              'No Word Scramble content for ${widget.subjectName} yet.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('BACK'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _game(Color color) {
    final item = _items[_index];
    final target = _targetWord();
    final borderColor = _feedback == 'correct'
        ? AppColors.success
        : _feedback == 'wrong'
        ? AppColors.error
        : color;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _chip('TIME', '${_seconds}s', color),
                  _chip('WORD', '${_index + 1} / ${_items.length}', color),
                  _chip('SCORE', '$_correct', color),
                ],
              ),
              const SizedBox(height: 22),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  boxShadow: AppShadows.card,
                ),
                child: Column(
                  children: [
                    Text(
                      'HINT',
                      style: GoogleFonts.poppins(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.secondary,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Answer slots — large, readable
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _answer.length; i++)
                    GestureDetector(
                      onTap: () => _removeLetter(i),
                      child: _tile(_answer[i].char, borderColor, filled: true),
                    ),
                  for (var i = _answer.length; i < target.length; i++)
                    _tile('_', AppColors.textMuted, filled: false),
                ],
              ),

              const SizedBox(height: 28),

              // Letter pool
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _pool.length; i++)
                    GestureDetector(
                      onTap: () => _pickLetter(i),
                      child: _tile(_pool[i].char, color, filled: true),
                    ),
                ],
              ),

              const Spacer(),

              // Prominent SKIP button
              GestureDetector(
                onTap: _skip,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    color: AppColors.surface,
                    border: Border.all(
                      color: AppColors.streakFire,
                      width: 1.5,
                    ),
                    boxShadow: AppShadows.subtle,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.skip_next_rounded,
                        color: AppColors.streakFire,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'SKIP',
                        style: GoogleFonts.poppins(
                          color: AppColors.streakFire,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(String char, Color color, {required bool filled}) {
    return Container(
      width: 52,
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? color.withValues(alpha: 0.18) : AppColors.surfaceMuted,
        border: Border.all(
          color: filled ? color : AppColors.border,
          width: 1.6,
        ),
        borderRadius: BorderRadius.circular(AppRadii.md),
        boxShadow: filled ? AppShadows.subtle : null,
      ),
      child: Text(
        char,
        style: TextStyle(
          color: filled ? color : AppColors.textMuted,
          fontWeight: FontWeight.w800,
          fontSize: 26,
        ),
      ),
    );
  }

  Widget _chip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: color.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summary(Color color) {
    final total = _items.length;
    final perfect = _correct >= total;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              perfect ? Icons.emoji_events : Icons.check_circle_outline,
              color: perfect ? AppColors.xpGold : color,
              size: 80,
            ),
            const SizedBox(height: 16),
            Text(
              'Game over',
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '$_correct / $total correct',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
              ),
            ),
            if (_xpEarned > 0) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: AppColors.xpGold.withValues(alpha: 0.15),
                  border: Border.all(
                    color: AppColors.xpGold.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  '+$_xpEarned XP',
                  style: const TextStyle(
                    color: AppColors.xpGold,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
            if (_attemptsGranted > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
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
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('DONE'),
            ),
          ],
        ),
      ),
    );
  }
}
