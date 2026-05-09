import 'package:flutter/material.dart';
import '../models/subject_model.dart';
import '../models/lesson_model.dart';
import '../services/auth_service.dart';
import '../services/subject_service.dart';
import '../services/lesson_service.dart';
import '../theme.dart';
import '../widgets/sci_fi_background.dart';
import '../widgets/confirm_snackbar.dart';

class ManageLessonsPage extends StatefulWidget {
  const ManageLessonsPage({super.key});

  @override
  State<ManageLessonsPage> createState() => _ManageLessonsPageState();
}

class _ManageLessonsPageState extends State<ManageLessonsPage> {
  List<SubjectModel> _subjects = [];
  String? _selectedSubjectId;

  @override
  void initState() {
    super.initState();
    SubjectService.getSubjects().listen((subjects) {
      if (mounted) {
        setState(() => _subjects = subjects);
        if (subjects.isNotEmpty && _selectedSubjectId == null) {
          setState(() => _selectedSubjectId = subjects.first.id);
        }
      }
    });
  }

  void _showLessonDialog({LessonModel? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final bodyCtrl = TextEditingController(text: existing?.body ?? '');
    final xpCtrl = TextEditingController(
      text: (existing?.xpReward ?? 20).toString(),
    );
    final orderCtrl = TextEditingController(
      text: (existing?.order ?? 0).toString(),
    );
    final linksCtrl = TextEditingController(
      text: existing?.links.join('\n') ?? '',
    );

    bool isSaving = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text(existing != null ? "Edit Lesson" : "Add Lesson"),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: "Title"),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(
                    labelText: "Short Description",
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: bodyCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: "Lesson Body"),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: xpCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: "XP Reward",
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: orderCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: "Order"),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: linksCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: "Links (one per line)",
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      setDialogState(() => isSaving = true);
                      final links = linksCtrl.text
                          .split('\n')
                          .map((l) => l.trim())
                          .where((l) => l.isNotEmpty)
                          .toList();

                      final lesson = LessonModel(
                        id: existing?.id ?? '',
                        subjectId: _selectedSubjectId!,
                        title: titleCtrl.text.trim(),
                        description: descCtrl.text.trim(),
                        body: bodyCtrl.text.trim(),
                        imageUrls: existing?.imageUrls ?? [],
                        links: links,
                        xpReward: int.tryParse(xpCtrl.text) ?? 20,
                        order: int.tryParse(orderCtrl.text) ?? 0,
                        createdBy: AuthService.currentUid,
                      );

                      await guardedSave(
                        ctx,
                        () async {
                          if (existing != null) {
                            await LessonService.updateLesson(
                              existing.id,
                              lesson,
                            );
                          } else {
                            await LessonService.createLesson(lesson);
                          }
                        },
                        entity: 'Lesson',
                      );

                      if (ctx.mounted) Navigator.pop(ctx);
                    },
              child: Text(
                isSaving
                    ? "Saving…"
                    : (existing != null ? "Update" : "Create"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Manage Lessons")),
      floatingActionButton: _selectedSubjectId != null
          ? FloatingActionButton(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => _showLessonDialog(),
              child: const Icon(Icons.add),
            )
          : null,
      body: SciFiBackground(
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.border),
              ),
              child: DropdownButton<String>(
                value: _selectedSubjectId,
                isExpanded: true,
                underline: const SizedBox(),
                hint: const Text(
                  "Select Subject",
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                items: _subjects
                    .map(
                      (s) => DropdownMenuItem(
                        value: s.id,
                        child: Text(s.name),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedSubjectId = val);
                  }
                },
              ),
            ),
            Expanded(
              child: _selectedSubjectId == null
                  ? const SizedBox()
                  : StreamBuilder<List<LessonModel>>(
                      stream: LessonService.getLessonsBySubject(
                        _selectedSubjectId!,
                      ),
                      builder: (context, snapshot) {
                        final lessons = snapshot.data ?? [];
                        return ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: lessons.length,
                          itemBuilder: (context, index) {
                            final l = lessons[index];
                            return Container(
                              margin: const EdgeInsets.symmetric(vertical: 5),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.md,
                                ),
                                border: Border.all(color: AppColors.border),
                                boxShadow: AppShadows.subtle,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l.title,
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          l.description,
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Text(
                                          "+${l.xpReward} XP",
                                          style: const TextStyle(
                                            color: AppColors.success,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit_rounded,
                                      color: AppColors.primary,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        _showLessonDialog(existing: l),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_rounded,
                                      color: AppColors.danger,
                                      size: 20,
                                    ),
                                    onPressed: () async {
                                      await LessonService.deleteLesson(l.id);
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
