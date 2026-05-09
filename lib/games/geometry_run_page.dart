import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_settings_model.dart';
import '../services/attempts_service.dart';
import '../services/auth_service.dart';
import '../services/leaderboard_service.dart';
import '../services/settings_service.dart';
import '../services/sound_service.dart';
import '../services/user_service.dart';
import '../theme.dart';
import '../widgets/sci_fi_background.dart';

class GeometryRunPage extends StatefulWidget {
  final String subjectId;
  final String subjectName;

  const GeometryRunPage({
    super.key,
    required this.subjectId,
    required this.subjectName,
  });

  @override
  State<GeometryRunPage> createState() => _GeometryRunPageState();
}

class _Obstacle {
  double x;
  final double height;
  bool counted = false;

  _Obstacle({required this.x, required this.height});
}

class _GeometryRunPageState extends State<GeometryRunPage>
    with SingleTickerProviderStateMixin {
  late Ticker _ticker;
  Duration _last = Duration.zero;

  static const double _gameWidth = 360;
  static const double _gameHeight = 220;
  static const double _groundY = 180;
  static const double _playerSize = 28;
  static const double _gravity = 1500; // px/s^2
  static const double _jumpVelocity = -560; // px/s
  static const double _scrollSpeedStart = 180; // px/s
  static const double _scrollSpeedMax = 360;

  double _playerY = _groundY - _playerSize;
  double _vy = 0;
  bool _jumping = false;

  final List<_Obstacle> _obstacles = [];
  final _rng = Random();
  double _spawnTimer = 0;
  double _scrollSpeed = _scrollSpeedStart;

  int _score = 0;
  int _lastMilestone = 0;
  int _attemptsGranted = 0;
  bool _gameOver = false;
  bool _resultsSaved = false;
  AppSettingsModel _settings = AppSettingsModel();

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _start();
  }

  Future<void> _start() async {
    _settings = await SettingsService.getSettings();
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0 || _gameOver) return;

    setState(() {
      // Player physics
      _vy += _gravity * dt;
      _playerY += _vy * dt;
      if (_playerY >= _groundY - _playerSize) {
        _playerY = _groundY - _playerSize;
        _vy = 0;
        _jumping = false;
      }

      // Difficulty ramp
      _scrollSpeed = min(
        _scrollSpeedMax,
        _scrollSpeedStart + (_score * 1.5),
      );

      // Move obstacles
      for (final o in _obstacles) {
        o.x -= _scrollSpeed * dt;
      }
      _obstacles.removeWhere((o) => o.x + 24 < 0);

      // Spawn new obstacles
      _spawnTimer -= dt;
      if (_spawnTimer <= 0) {
        final h = 24 + _rng.nextDouble() * 28;
        _obstacles.add(_Obstacle(x: _gameWidth + 8, height: h));
        _spawnTimer = 0.9 + _rng.nextDouble() * 0.9;
      }

      // Score: passed obstacles
      for (final o in _obstacles) {
        if (!o.counted && o.x + 24 < 60) {
          o.counted = true;
          _score++;
          if (_score - _lastMilestone >= 100) {
            _lastMilestone = (_score ~/ 100) * 100;
            HapticFeedback.heavyImpact();
            SoundService.milestone();
          }
        }
      }

      // Collision
      const playerLeft = 60.0;
      final playerRight = playerLeft + _playerSize;
      final playerTop = _playerY;
      final playerBottom = _playerY + _playerSize;
      for (final o in _obstacles) {
        final oLeft = o.x;
        final oRight = o.x + 24;
        final oTop = _groundY - o.height;
        final oBottom = _groundY;
        if (playerRight > oLeft &&
            playerLeft < oRight &&
            playerBottom > oTop &&
            playerTop < oBottom) {
          _onCrash();
          return;
        }
      }
    });
  }

  void _jump() {
    if (_gameOver) return;
    if (_jumping) return;
    HapticFeedback.lightImpact();
    SoundService.jump();
    setState(() {
      _vy = _jumpVelocity;
      _jumping = true;
    });
  }

  Future<void> _onCrash() async {
    if (_gameOver) return;
    _ticker.stop();
    HapticFeedback.heavyImpact();
    SoundService.crash();
    setState(() => _gameOver = true);
    await _saveResults();
  }

  Future<void> _saveResults() async {
    if (_resultsSaved) return;
    _resultsSaved = true;
    final uid = AuthService.currentUid;
    if (uid == null) return;

    final xp = (_score / 5).floor() * _settings.xpPerCorrectAnswer;
    if (xp > 0) {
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

    final granted = await AttemptsService.grantForGameCompletion(uid);
    if (mounted) setState(() => _attemptsGranted = granted);
  }

  void _retry() {
    setState(() {
      _playerY = _groundY - _playerSize;
      _vy = 0;
      _jumping = false;
      _obstacles.clear();
      _spawnTimer = 0;
      _scrollSpeed = _scrollSpeedStart;
      _score = 0;
      _lastMilestone = 0;
      _attemptsGranted = 0;
      _gameOver = false;
      _resultsSaved = false;
      _last = Duration.zero;
    });
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.subjectColor(widget.subjectId);
    return Scaffold(
      appBar: AppBar(title: const Text('Geometry Run')),
      body: SciFiBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _scoreBar(color),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: _gameOver ? null : _jump,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _gameWidth,
                        maxHeight: _gameHeight,
                      ),
                      child: AspectRatio(
                        aspectRatio: _gameWidth / _gameHeight,
                        child: _gameField(color),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (!_gameOver)
                    Text(
                      'Tap the field to jump',
                      style: GoogleFonts.poppins(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (_gameOver) _gameOverPanel(color),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scoreBar(Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _chip('SCORE', '$_score', color),
        _chip('NEXT MILESTONE', '${_lastMilestone + 100}', AppColors.xpGold),
      ],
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

  Widget _gameField(Color color) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A2540), Color(0xFF1A3A60)],
        ),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
        boxShadow: AppShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: _groundY - 1,
              child: Container(
                height: 2,
                color: color.withValues(alpha: 0.7),
              ),
            ),
            Positioned(
              left: 60,
              top: _playerY,
              child: Container(
                width: _playerSize,
                height: _playerSize,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  border: Border.all(color: color, width: 2),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.5),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ),
            for (final o in _obstacles)
              Positioned(
                left: o.x,
                top: _groundY - o.height,
                child: Container(
                  width: 24,
                  height: o.height,
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.3),
                    border: Border.all(color: AppColors.error, width: 2),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _gameOverPanel(Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.5)),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          Text(
            'Game over',
            style: GoogleFonts.poppins(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Score: $_score',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
            ),
          ),
          if (_attemptsGranted > 0) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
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
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _actionButton(
                label: 'RETRY',
                color: AppColors.primary,
                icon: Icons.refresh,
                onTap: _retry,
              ),
              _actionButton(
                label: 'EXIT',
                color: AppColors.textSecondary,
                icon: Icons.close,
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.md),
          color: AppColors.surface,
          border: Border.all(color: color, width: 1.4),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.poppins(
                color: color,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
