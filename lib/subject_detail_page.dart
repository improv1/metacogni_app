import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models/subject_model.dart';
import 'models/game_models.dart';
import 'quiz_page.dart';
import 'quiz_sprint_page.dart';
import 'lessons_page.dart';
import 'games/memory_match_page.dart';
import 'games/word_scramble_page.dart';
import 'games/geometry_run_page.dart';
import 'games/self_check_sort_page.dart';
import 'services/auth_service.dart';
import 'services/attempts_service.dart';
import 'services/game_service.dart';
import 'theme.dart';
import 'utils/icon_mapper.dart';
import 'widgets/sci_fi_background.dart';

class SubjectDetailPage extends StatefulWidget {
  final SubjectModel subject;

  const SubjectDetailPage({super.key, required this.subject});

  @override
  State<SubjectDetailPage> createState() => _SubjectDetailPageState();
}

class _SubjectDetailPageState extends State<SubjectDetailPage> {
  DailyAttemptsState _attempts = DailyAttemptsState.empty;
  bool _isLoading = true;
  Map<String, GameConfig> _gameConfigs = {
    for (final t in GameType.all) t: const GameConfig(),
  };
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
    final uid = AuthService.currentUid;
    if (uid != null) {
      AttemptsService.streamToday(uid).listen((state) {
        if (mounted) setState(() => _attempts = state);
      });
    }
  }

  void _loadData() async {
    final uid = AuthService.currentUid;
    if (uid == null) return;

    final state = await AttemptsService.getToday(uid);
    final configs = await GameService.getSubjectConfigs(widget.subject.id);

    if (mounted) {
      setState(() {
        _attempts = state;
        _gameConfigs = configs;
        _isLoading = false;
      });
    }
  }

  int get _remaining => _attempts.remaining;
  bool get _canTakeQuiz => _remaining > 0;

  Color get _color => AppColors.subjectColor(widget.subject.id);

  Widget _actionButton(
    String text,
    IconData icon,
    Color color,
    VoidCallback? onTap, {
    Widget? trailing,
    String? subtitle,
  }) {
    final enabled = onTap != null;

    return GestureDetector(
      onTap: () {
        if (enabled) {
          HapticFeedback.lightImpact();
          onTap();
        }
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(
            color: enabled ? color.withValues(alpha: 0.45) : AppColors.border,
          ),
          color: enabled ? AppColors.surface : AppColors.surfaceMuted,
          boxShadow: enabled ? AppShadows.subtle : null,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: enabled
                    ? color.withValues(alpha: 0.18)
                    : AppColors.divider,
              ),
              child: Icon(
                icon,
                color: enabled ? color : AppColors.textMuted,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text,
                    style: TextStyle(
                      color: enabled
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing,
            if (!enabled && trailing == null)
              const Text(
                "SOON",
                style: TextStyle(color: AppColors.textMuted, fontSize: 11),
              ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _color.withValues(alpha: 0.18),
            ),
            child: Icon(
              IconMapper.fromString(widget.subject.icon),
              color: _color,
              size: 30,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.subject.name,
            style: GoogleFonts.poppins(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            widget.subject.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _attemptsBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: _canTakeQuiz
            ? _color.withValues(alpha: 0.2)
            : AppColors.error.withValues(alpha: 0.2),
        border: Border.all(
          color: _canTakeQuiz
              ? _color.withValues(alpha: 0.5)
              : AppColors.error.withValues(alpha: 0.5),
        ),
      ),
      child: Text(
        "$_remaining left",
        style: TextStyle(
          color: _canTakeQuiz ? _color : AppColors.error,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ---------- Tabs ----------

  Widget _gamesTab() {
    final mmEnabled =
        _gameConfigs[GameType.memoryMatch]?.enabled ?? false;
    final wsEnabled =
        _gameConfigs[GameType.wordScramble]?.enabled ?? false;
    final grEnabled =
        _gameConfigs[GameType.geometryRun]?.enabled ?? false;
    final ssEnabled =
        _gameConfigs[GameType.selfCheckSort]?.enabled ?? false;
    final none = !mmEnabled && !wsEnabled && !grEnabled && !ssEnabled;

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            'Play games to earn quiz attempts',
            style: GoogleFonts.poppins(
              color: AppColors.textSecondary,
              fontSize: 12,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (none)
          _actionButton(
            "GAMES",
            Icons.sports_esports,
            _color,
            null,
            subtitle: 'No games enabled for this subject',
          )
        else ...[
          if (mmEnabled)
            _actionButton(
              "MEMORY MATCH",
              Icons.grid_view,
              _color,
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MemoryMatchPage(
                      subjectId: widget.subject.id,
                      subjectName: widget.subject.name,
                      config: _gameConfigs[GameType.memoryMatch]!,
                    ),
                  ),
                );
              },
              subtitle: 'Match terms with definitions',
            ),
          if (wsEnabled)
            _actionButton(
              "WORD SCRAMBLE",
              Icons.text_fields,
              _color,
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WordScramblePage(
                      subjectId: widget.subject.id,
                      subjectName: widget.subject.name,
                      config: _gameConfigs[GameType.wordScramble]!,
                    ),
                  ),
                );
              },
              subtitle: 'Unscramble subject words from hints',
            ),
          if (grEnabled)
            _actionButton(
              "GEOMETRY RUN",
              Icons.directions_run,
              _color,
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => GeometryRunPage(
                      subjectId: widget.subject.id,
                      subjectName: widget.subject.name,
                    ),
                  ),
                );
              },
              subtitle: 'Tap to jump — survive as long as you can',
            ),
          if (ssEnabled)
            _actionButton(
              "SELF-CHECK SORT",
              Icons.psychology,
              _color,
              () {
                final rounds =
                    _gameConfigs[GameType.selfCheckSort]?.rounds ?? 5;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SelfCheckSortPage(
                      subjectId: widget.subject.id,
                      subjectName: widget.subject.name,
                      rounds: rounds,
                    ),
                  ),
                );
              },
              subtitle: 'Practice rating your own confidence',
            ),
        ],
      ],
    );
  }

  Widget _quizTab() {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        _isLoading
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Center(child: CircularProgressIndicator()),
              )
            : _actionButton(
                "QUIZ",
                Icons.quiz,
                _color,
                _canTakeQuiz
                    ? () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => QuizPage(
                              subjectId: widget.subject.id,
                              subjectName: widget.subject.name,
                            ),
                          ),
                        );
                        _loadData();
                      }
                    : null,
                trailing: _attemptsBadge(),
              ),
        if (!_isLoading && !_canTakeQuiz)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.xpGold.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.xpGold.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.sports_esports,
                  color: AppColors.xpGold,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'No attempts left. Play a game to earn another.',
                    style: TextStyle(
                      color: AppColors.xpGold.withValues(alpha: 0.95),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => setState(() => _tabIndex = 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.xpGold),
                    ),
                    child: const Text(
                      'GAMES',
                      style: TextStyle(
                        color: AppColors.xpGold,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _quizSprintTab() {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        _actionButton(
          "QUIZ SPRINT",
          Icons.speed,
          _color,
          _canTakeQuiz
              ? () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => QuizSprintPage(
                        subjectId: widget.subject.id,
                        subjectName: widget.subject.name,
                      ),
                    ),
                  );
                  _loadData();
                }
              : null,
          subtitle: '60 seconds, rapid fire — score as many as you can',
          trailing: _attemptsBadge(),
        ),
        if (!_isLoading && !_canTakeQuiz)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.xpGold.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.xpGold.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.sports_esports,
                  color: AppColors.xpGold,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Sprints use one attempt. Play a game to earn another.',
                    style: TextStyle(
                      color: AppColors.xpGold.withValues(alpha: 0.95),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _lessonsTab() {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        _actionButton("LESSONS", Icons.menu_book, _color, () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => LessonsPage(subjectId: widget.subject.id),
            ),
          );
        }, subtitle: 'Read, complete, and earn XP'),
      ],
    );
  }

  Widget _activeTab() {
    switch (_tabIndex) {
      case 0:
        return _gamesTab();
      case 1:
        return _quizTab();
      case 2:
        return _quizSprintTab();
      case 3:
        return _lessonsTab();
      default:
        return _gamesTab();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.subject.name)),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.divider, width: 0.5)),
          boxShadow: AppShadows.subtle,
        ),
        child: BottomNavigationBar(
          currentIndex: _tabIndex,
          onTap: (i) => setState(() => _tabIndex = i),
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.surface,
          selectedItemColor: _color,
          unselectedItemColor: AppColors.textMuted,
          selectedFontSize: 11,
          unselectedFontSize: 10,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.sports_esports),
              label: 'Games',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.quiz),
              label: 'Quiz',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.speed),
              label: 'Quiz Sprint',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book),
              label: 'Lessons',
            ),
          ],
        ),
      ),
      body: SciFiBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Column(
              children: [
                _header(),
                const SizedBox(height: 14),
                Expanded(child: _activeTab()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
