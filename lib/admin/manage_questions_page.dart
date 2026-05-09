import 'package:flutter/material.dart';
import '../models/subject_model.dart';
import '../models/question_model.dart';
import '../services/auth_service.dart';
import '../services/subject_service.dart';
import '../services/question_service.dart';
import '../theme.dart';
import '../widgets/sci_fi_background.dart';
import '../widgets/confirm_snackbar.dart';

class ManageQuestionsPage extends StatefulWidget {
  const ManageQuestionsPage({super.key});

  @override
  State<ManageQuestionsPage> createState() => _ManageQuestionsPageState();
}

class _ManageQuestionsPageState extends State<ManageQuestionsPage> {
  List<SubjectModel> _subjects = [];
  String? _selectedSubjectId;
  List<QuestionModel> _questions = [];

  @override
  void initState() {
    super.initState();
    SubjectService.getSubjects().listen((subjects) {
      if (mounted) {
        setState(() => _subjects = subjects);
        if (subjects.isNotEmpty && _selectedSubjectId == null) {
          _selectSubject(subjects.first.id);
        }
      }
    });
  }

  void _selectSubject(String subjectId) async {
    setState(() => _selectedSubjectId = subjectId);
    final questions = await QuestionService.getQuestionsBySubject(subjectId);
    if (mounted) setState(() => _questions = questions);
  }

  void _showQuestionDialog({QuestionModel? existing}) {
    final qCtrl = TextEditingController(text: existing?.question ?? '');
    final a0 = TextEditingController(
      text: existing != null && existing.answers.isNotEmpty
          ? existing.answers[0]
          : '',
    );
    final a1 = TextEditingController(
      text: existing != null && existing.answers.length > 1
          ? existing.answers[1]
          : '',
    );
    final a2 = TextEditingController(
      text: existing != null && existing.answers.length > 2
          ? existing.answers[2]
          : '',
    );
    final a3 = TextEditingController(
      text: existing != null && existing.answers.length > 3
          ? existing.answers[3]
          : '',
    );
    final explanationCtrl = TextEditingController(
      text: existing?.explanation ?? '',
    );
    int correctIndex = existing?.correctIndex ?? 0;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text(existing != null ? "Edit Question" : "Add Question"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: qCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: "Question"),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < 4; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Radio<int>(
                        value: i,
                        groupValue: correctIndex,
                        activeColor: AppColors.success,
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => correctIndex = val);
                          }
                        },
                      ),
                      Expanded(
                        child: TextField(
                          controller: [a0, a1, a2, a3][i],
                          decoration: InputDecoration(
                            labelText: "Answer ${i + 1}",
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: explanationCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: "Explanation (optional)",
                  helperText:
                      "Shown to students after they answer to support learning",
                ),
              ),
            ],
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
                      final exp = explanationCtrl.text.trim();
                      final question = QuestionModel(
                        id: existing?.id ?? '',
                        subjectId: _selectedSubjectId!,
                        question: qCtrl.text.trim(),
                        answers: [
                          a0.text.trim(),
                          a1.text.trim(),
                          a2.text.trim(),
                          a3.text.trim(),
                        ],
                        correctIndex: correctIndex,
                        explanation: exp.isEmpty ? null : exp,
                        createdBy: AuthService.currentUid,
                      );

                      await guardedSave(
                        ctx,
                        () async {
                          if (existing != null) {
                            await QuestionService.updateQuestion(
                              existing.id,
                              question,
                            );
                          } else {
                            await QuestionService.createQuestion(question);
                          }
                        },
                        entity: 'Question',
                      );

                      if (ctx.mounted) Navigator.pop(ctx);
                      _selectSubject(_selectedSubjectId!);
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
      appBar: AppBar(title: const Text("Manage Questions")),
      floatingActionButton: _selectedSubjectId != null
          ? FloatingActionButton(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => _showQuestionDialog(),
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
                  if (val != null) _selectSubject(val);
                },
              ),
            ),

            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _questions.length,
                itemBuilder: (context, index) {
                  final q = _questions[index];
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadows.subtle,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                q.question,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Correct: ${q.answers[q.correctIndex]}",
                                style: const TextStyle(
                                  color: AppColors.success,
                                  fontSize: 12,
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
                          onPressed: () => _showQuestionDialog(existing: q),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_rounded,
                            color: AppColors.danger,
                            size: 20,
                          ),
                          onPressed: () async {
                            await QuestionService.deleteQuestion(q.id);
                            _selectSubject(_selectedSubjectId!);
                          },
                        ),
                      ],
                    ),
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
