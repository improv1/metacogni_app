import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models/lesson_model.dart';
import 'services/auth_service.dart';
import 'services/leaderboard_service.dart';
import 'services/progress_service.dart';
import 'services/sound_service.dart';
import 'services/user_service.dart';
import 'theme.dart';
import 'widgets/lesson_tts_controls.dart';
import 'widgets/sci_fi_background.dart';
import 'widgets/xp_gain_animation.dart';

class LessonDetailPage extends StatefulWidget {
  final LessonModel lesson;
  final bool alreadyCompleted;

  const LessonDetailPage({
    super.key,
    required this.lesson,
    this.alreadyCompleted = false,
  });

  @override
  State<LessonDetailPage> createState() => _LessonDetailPageState();
}

class _LessonDetailPageState extends State<LessonDetailPage> {
  late bool _completed;
  bool _saving = false;
  final ScrollController _scroll = ScrollController();
  double _readProgress = 0;
  final Set<String> _highlighted = <String>{};

  @override
  void initState() {
    super.initState();
    _completed = widget.alreadyCompleted;
    _scroll.addListener(_updateReadProgress);
  }

  @override
  void dispose() {
    _scroll.removeListener(_updateReadProgress);
    _scroll.dispose();
    super.dispose();
  }

  void _updateReadProgress() {
    if (!_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    if (max <= 0) {
      if (_readProgress != 1.0) setState(() => _readProgress = 1.0);
      return;
    }
    final p = (_scroll.offset / max).clamp(0.0, 1.0);
    if ((p - _readProgress).abs() > 0.01) {
      setState(() => _readProgress = p);
    }
  }

  void _toggleHighlight(String paragraph) {
    setState(() {
      if (_highlighted.contains(paragraph)) {
        _highlighted.remove(paragraph);
      } else {
        _highlighted.add(paragraph);
      }
    });
    HapticFeedback.selectionClick();
  }

  Widget _interactiveParagraph(String text, Color color) {
    final highlighted = _highlighted.contains(text);
    return GestureDetector(
      onLongPress: () => _toggleHighlight(text),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: highlighted
              ? AppColors.xpGoldLight.withValues(alpha: 0.25)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(
            color: highlighted
                ? AppColors.xpGold.withValues(alpha: 0.6)
                : AppColors.border,
          ),
          boxShadow: AppShadows.subtle,
        ),
        child: SelectableText(
          text,
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontSize: 15,
            height: 1.6,
            fontWeight: highlighted ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Future<void> _markComplete() async {
    if (_completed || _saving) return;
    final uid = AuthService.currentUid;
    if (uid == null) return;

    setState(() => _saving = true);
    HapticFeedback.lightImpact();

    final lesson = widget.lesson;
    await ProgressService.markLessonComplete(
      uid,
      lesson.subjectId,
      lesson.id,
      lesson.xpReward,
    );
    await UserService.updateXP(uid, lesson.xpReward);

    if (mounted) {
      SoundService.xpGain();
      showXpGain(context, lesson.xpReward);
    }

    final user = await UserService.getUser(uid);
    if (user != null) {
      await LeaderboardService.updateLeaderboard(
        uid,
        user.displayName.isEmpty ? user.email : user.displayName,
        user.xp,
        user.level,
      );
    }

    if (!mounted) return;
    setState(() {
      _completed = true;
      _saving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${lesson.title} completed!'),
        backgroundColor: Colors.green.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final color = AppColors.subjectColor(lesson.subjectId);
    final hasBody = lesson.body.trim().isNotEmpty;

    final paragraphs = lesson.body
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(lesson.title)),
      body: SciFiBackground(
        child: SafeArea(
          child: Column(
            children: [
              ClipRRect(
                child: LinearProgressIndicator(
                  value: _readProgress,
                  minHeight: 3,
                  color: color,
                  backgroundColor: AppColors.divider,
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lesson.title,
                        style: GoogleFonts.poppins(
                          color: AppColors.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (lesson.description.trim().isNotEmpty)
                        Text(
                          lesson.description,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      const SizedBox(height: 16),
                      if (hasBody) ...[
                        LessonTtsControls(
                          text: lesson.body,
                          accentColor: color,
                        ),
                        ...paragraphs.map(
                          (p) => _interactiveParagraph(p, color),
                        ),
                        if (_highlighted.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              '${_highlighted.length} highlighted — '
                              'long-press a paragraph to toggle',
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                      ] else
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Text(
                            'No content has been added to this lesson yet.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      if (lesson.links.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          'LINKS',
                          style: GoogleFonts.poppins(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...lesson.links.map(
                          (link) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.link,
                                  color: AppColors.primary,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SelectableText(
                                    link,
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: GestureDetector(
                  onTap: _markComplete,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: _completed
                          ? null
                          : LinearGradient(
                              colors: [
                                color,
                                color.withValues(alpha: 0.7),
                              ],
                            ),
                      color: _completed
                          ? AppColors.success.withValues(alpha: 0.15)
                          : null,
                      border: Border.all(
                        color: _completed ? AppColors.success : color,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _completed
                                      ? Icons.check_circle
                                      : Icons.flag_rounded,
                                  color: _completed
                                      ? AppColors.success
                                      : Colors.white,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  _completed
                                      ? 'Completed'
                                      : 'Mark complete  +${lesson.xpReward} XP',
                                  style: GoogleFonts.poppins(
                                    color: _completed
                                        ? AppColors.success
                                        : Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
