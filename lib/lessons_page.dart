import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models/lesson_model.dart';
import 'services/auth_service.dart';
import 'services/lesson_service.dart';
import 'services/progress_service.dart';
import 'theme.dart';
import 'widgets/sci_fi_background.dart';
import 'widgets/animated_list_item.dart';
import 'lesson_detail_page.dart';

class LessonsPage extends StatefulWidget {
  final String? subjectId;

  const LessonsPage({super.key, this.subjectId});

  @override
  State<LessonsPage> createState() => _LessonsPageState();
}

class _LessonsPageState extends State<LessonsPage> {
  Set<String> completedLessonIds = {};

  @override
  void initState() {
    super.initState();
    _loadCompletedLessons();
  }

  void _loadCompletedLessons() {
    final uid = AuthService.currentUid;
    if (uid == null) return;

    ProgressService.getAllProgress(uid).listen((progressList) {
      if (!mounted) return;
      final ids = <String>{};
      for (final p in progressList) {
        ids.addAll(p.lessonsCompleted);
      }
      setState(() => completedLessonIds = ids);
    });
  }

  void _openLesson(LessonModel lesson) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LessonDetailPage(
          lesson: lesson,
          alreadyCompleted: completedLessonIds.contains(lesson.id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Lessons")),
      body: SciFiBackground(
        child: SafeArea(
          child: StreamBuilder<List<LessonModel>>(
            stream: widget.subjectId != null
                ? LessonService.getLessonsBySubject(widget.subjectId!)
                : LessonService.getAllLessons(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load lessons.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                );
              }

              final lessons = snapshot.data ?? [];

              if (lessons.isEmpty) {
                return const Center(
                  child: Text(
                    "No lessons available",
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: lessons.length,
                itemBuilder: (context, index) {
                  final lesson = lessons[index];
                  final done = completedLessonIds.contains(lesson.id);
                  final color = AppColors.subjectColor(lesson.subjectId);
                  final hasBody = lesson.body.trim().isNotEmpty;

                  return AnimatedListItem(
                    index: index,
                    child: GestureDetector(
                      onTap: () => _openLesson(lesson),
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          border: Border.all(
                            color: done
                                ? AppColors.success.withValues(alpha: 0.5)
                                : AppColors.border,
                          ),
                          boxShadow: AppShadows.subtle,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: (done ? AppColors.success : color)
                                    .withValues(alpha: 0.18),
                              ),
                              child: Icon(
                                done ? Icons.check_rounded : Icons.menu_book,
                                color: done ? AppColors.success : color,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lesson.title,
                                    style: GoogleFonts.poppins(
                                      color: AppColors.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (lesson.description.trim().isNotEmpty)
                                    Text(
                                      lesson.description,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  if (!hasBody)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 2),
                                      child: Text(
                                        'No content yet',
                                        style: TextStyle(
                                          color: AppColors.warning,
                                          fontSize: 11,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (!done)
                              Container(
                                margin: const EdgeInsets.only(left: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  color: AppColors.xpGoldLight.withValues(
                                    alpha: 0.25,
                                  ),
                                ),
                                child: Text(
                                  "+${lesson.xpReward} XP",
                                  style: const TextStyle(
                                    color: AppColors.xpGold,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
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
}
