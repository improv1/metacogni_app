import 'dart:async';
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

class MemoryMatchPage extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  final GameConfig config;

  const MemoryMatchPage({
    super.key,
    required this.subjectId,
    required this.subjectName,
    required this.config,
  });

  @override
  State<MemoryMatchPage> createState() => _MemoryMatchPageState();
}

class _Card {
  final String pairId;
  final String text;
  final bool isTerm;
  bool revealed = false;
  bool matched = false;
  _Card({required this.pairId, required this.text, required this.isTerm});
}

class _MemoryMatchPageState extends State<MemoryMatchPage> {
  List<_Card> _cards = [];
  int _firstIndex = -1;
  bool _busy = false;
  int _matched = 0;
  int _attempts = 0;
  int _seconds = 0;
  Timer? _timer;
  bool _loading = true;
  bool _gameOver = false;
  AppSettingsModel _settings = AppSettingsModel();
  int _xpEarned = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    _settings = await SettingsService.getSettings();
    final pairs = await GameService.getRandomItems(
      widget.subjectId,
      GameType.memoryMatch,
      widget.config.rounds,
    );
    if (!mounted) return;

    if (pairs.isEmpty) {
      setState(() => _loading = false);
      return;
    }

    final cards = <_Card>[];
    for (final p in pairs) {
      cards.add(_Card(pairId: p.id, text: p.primary, isTerm: true));
      cards.add(_Card(pairId: p.id, text: p.secondary, isTerm: false));
    }
    cards.shuffle();

    setState(() {
      _cards = cards;
      _seconds = widget.config.timeLimit;
      _loading = false;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _seconds--);
      if (_seconds <= 0) _endGame();
    });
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
    if (_matched <= 0) return;
    final uid = AuthService.currentUid;
    if (uid == null) return;

    final xp = _matched * _settings.xpPerCorrectAnswer;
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

  Future<void> _tap(int i) async {
    if (_busy || _gameOver) return;
    final card = _cards[i];
    if (card.revealed || card.matched) return;

    HapticFeedback.selectionClick();
    setState(() => card.revealed = true);

    if (_firstIndex == -1) {
      _firstIndex = i;
      return;
    }

    _busy = true;
    _attempts++;
    final first = _cards[_firstIndex];
    final isMatch = first.pairId == card.pairId && first.isTerm != card.isTerm;

    if (isMatch) {
      first.matched = true;
      card.matched = true;
      _matched++;
      HapticFeedback.mediumImpact();
      _firstIndex = -1;
      _busy = false;
      setState(() {});
      if (_matched == _cards.length ~/ 2) _endGame();
    } else {
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      first.revealed = false;
      card.revealed = false;
      _firstIndex = -1;
      _busy = false;
      setState(() {});
    }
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
      appBar: AppBar(title: const Text('Memory Match')),
      body: SciFiBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _cards.isEmpty
              ? _emptyState()
              : _gameOver
              ? _summary(color)
              : _board(color),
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
              'No Memory Match content for ${widget.subjectName} yet.',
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

  Widget _board(Color color) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _chip('TIME', '${_seconds}s', color),
                  _chip(
                    'PAIRS',
                    '$_matched / ${_cards.length ~/ 2}',
                    color,
                  ),
                  _chip('TRIES', '$_attempts', color),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: GridView.builder(
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.0,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: _cards.length,
                  itemBuilder: (context, i) => _card(i, color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(int i, Color color) {
    final card = _cards[i];
    final face = card.revealed || card.matched;

    return GestureDetector(
      onTap: () => _tap(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: card.matched
              ? AppColors.success.withValues(alpha: 0.18)
              : face
              ? color.withValues(alpha: 0.15)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(
            color: card.matched
                ? AppColors.success
                : face
                ? color
                : AppColors.border,
          ),
          boxShadow: face ? AppShadows.subtle : AppShadows.subtle,
        ),
        padding: const EdgeInsets.all(8),
        child: Center(
          child: face
              ? Text(
                  card.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: card.matched ? AppColors.success : color,
                    fontSize: card.isTerm ? 15 : 13,
                    fontWeight: card.isTerm
                        ? FontWeight.w700
                        : FontWeight.w500,
                    height: 1.25,
                  ),
                )
              : const Icon(Icons.question_mark, color: AppColors.textMuted),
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
    final total = _cards.length ~/ 2;
    final won = _matched == total;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              won ? Icons.emoji_events : Icons.timer_off,
              color: won ? AppColors.xpGold : AppColors.danger,
              size: 80,
            ),
            const SizedBox(height: 16),
            Text(
              won ? 'All pairs matched!' : "Time's up",
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '$_matched / $total pairs',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
              ),
            ),
            Text(
              '$_attempts attempts',
              style: const TextStyle(color: AppColors.textSecondary),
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
