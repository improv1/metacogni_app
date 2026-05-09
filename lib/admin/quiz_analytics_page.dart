import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/quiz_history_model.dart';
import '../models/subject_model.dart';
import '../services/quiz_history_service.dart';
import '../services/subject_service.dart';
import '../theme.dart';
import '../widgets/sci_fi_background.dart';

class QuizAnalyticsPage extends StatefulWidget {
  const QuizAnalyticsPage({super.key});

  @override
  State<QuizAnalyticsPage> createState() => _QuizAnalyticsPageState();
}

class _QuizAnalyticsPageState extends State<QuizAnalyticsPage> {
  List<SubjectModel> _subjects = [];
  String? _selectedSubjectId;
  List<QuizHistoryModel> _records = [];
  bool _loading = false;
  bool _accessDenied = false;

  @override
  void initState() {
    super.initState();
    SubjectService.getSubjects().listen((subjects) {
      if (!mounted) return;
      setState(() => _subjects = subjects);
      if (subjects.isNotEmpty && _selectedSubjectId == null) {
        _select(subjects.first.id);
      }
    });
  }

  Future<void> _select(String id) async {
    setState(() {
      _selectedSubjectId = id;
      _loading = true;
      _records = [];
      _accessDenied = false;
    });
    final list = await QuizHistoryService.allBySubject(id);
    if (!mounted) return;
    setState(() {
      _records = list;
      _loading = false;
      _accessDenied = list.isEmpty;
    });
  }

  QuizAnalytics get _stats => QuizAnalytics.from(_records);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quiz Analytics')),
      body: SciFiBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _subjectDropdown(),
                const SizedBox(height: 16),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  )
                else if (_records.isEmpty)
                  _emptyOrDenied()
                else ...[
                  _statsRow(),
                  const SizedBox(height: 12),
                  Expanded(child: _attemptsList()),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _subjectDropdown() {
    return Container(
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
          'Select Subject',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        items: _subjects
            .map(
              (s) => DropdownMenuItem(value: s.id, child: Text(s.name)),
            )
            .toList(),
        onChanged: (val) {
          if (val != null) _select(val);
        },
      ),
    );
  }

  Widget _statsRow() {
    final s = _stats;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _statChip('Attempts', '${s.attempts}'),
        _statChip('Avg score', s.avgScore.toStringAsFixed(1)),
        _statChip('Avg %', '${s.avgPercent.toStringAsFixed(0)}%'),
        _statChip('Best', '${s.bestScore}'),
      ],
    );
  }

  Widget _statChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.subtle,
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.poppins(
              color: AppColors.primaryDark,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _attemptsList() {
    return ListView.builder(
      itemCount: _records.length,
      itemBuilder: (context, i) {
        final r = _records[i];
        final percent = r.totalQuestions > 0
            ? (r.score / r.totalQuestions * 100)
            : 0;
        final color = percent >= 70
            ? AppColors.success
            : percent >= 40
            ? AppColors.xpGold
            : AppColors.danger;
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(12),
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
                      '${r.score} / ${r.totalQuestions}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      r.completedAt != null
                          ? r.completedAt!.toLocal().toString().substring(
                              0,
                              16,
                            )
                          : '—',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: color.withValues(alpha: 0.15),
                  border: Border.all(color: color.withValues(alpha: 0.5)),
                ),
                child: Text(
                  '${percent.toStringAsFixed(0)}%',
                  style: TextStyle(color: color, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '+${r.xpEarned} XP',
                style: const TextStyle(
                  color: AppColors.xpGold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _emptyOrDenied() {
    return Expanded(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _accessDenied ? Icons.lock_outline : Icons.inbox,
                color: AppColors.textMuted,
                size: 56,
              ),
              const SizedBox(height: 12),
              Text(
                _accessDenied
                    ? 'No quiz attempts found.\n\n'
                          'If you expected to see attempts here, your '
                          'Firestore security rules may be blocking the '
                          'collection-group read on quizHistory. Add an '
                          'admin allow-rule for collection-group queries.'
                    : 'No quiz attempts yet for this subject.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
