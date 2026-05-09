import '../models/progress_model.dart';
import '../models/quiz_history_model.dart';
import '../models/subject_model.dart';

class Recommendation {
  final String title;
  final String detail;
  final String accent; // 'focus' | 'review' | 'streak' | 'celebrate'
  const Recommendation({
    required this.title,
    required this.detail,
    required this.accent,
  });
}

class AnalyticsService {
  // Build prescriptive recommendations from a user's progress + recent
  // quiz history. Pure function — no I/O.
  static List<Recommendation> recommend({
    required List<ProgressModel> progress,
    required List<QuizHistoryModel> recent,
    required List<SubjectModel> subjects,
    required int streak,
  }) {
    final recs = <Recommendation>[];

    // Streak nudge
    if (streak == 0) {
      recs.add(const Recommendation(
        title: 'Start a streak today',
        detail: 'Complete one quiz or lesson to begin a daily streak.',
        accent: 'streak',
      ));
    } else if (streak >= 5) {
      recs.add(Recommendation(
        title: '$streak-day streak!',
        detail: 'Keep showing up — consistency drives long-term retention.',
        accent: 'celebrate',
      ));
    }

    // Lowest-scoring subject
    if (recent.isNotEmpty) {
      final bySubject = <String, List<QuizHistoryModel>>{};
      for (final r in recent) {
        bySubject.putIfAbsent(r.subjectId, () => []).add(r);
      }
      final ratios = <String, double>{};
      bySubject.forEach((sid, list) {
        var s = 0;
        var q = 0;
        for (final r in list) {
          s += r.score;
          q += r.totalQuestions;
        }
        if (q > 0) ratios[sid] = s / q;
      });

      if (ratios.isNotEmpty) {
        final worst = ratios.entries.reduce(
          (a, b) => a.value < b.value ? a : b,
        );
        if (worst.value < 0.7) {
          final name = subjects
              .firstWhere(
                (s) => s.id == worst.key,
                orElse: () => SubjectModel(
                  id: worst.key,
                  name: worst.key,
                  description: '',
                  icon: 'book',
                  order: 0,
                ),
              )
              .name;
          recs.add(Recommendation(
            title: 'Focus on $name',
            detail:
                'Your recent average is ${(worst.value * 100).round()}%. '
                'Try a few lessons before retaking the quiz.',
            accent: 'focus',
          ));
        }
      }
    }

    // Repeated-wrong question detection
    final wrongCounts = <String, int>{};
    for (final r in recent) {
      for (final ans in r.answers) {
        final correct = ans['correct'] == true;
        final qid = ans['questionId'] as String?;
        if (!correct && qid != null) {
          wrongCounts[qid] = (wrongCounts[qid] ?? 0) + 1;
        }
      }
    }
    final repeats = wrongCounts.entries.where((e) => e.value >= 2).toList();
    if (repeats.isNotEmpty) {
      recs.add(Recommendation(
        title: 'Review tricky questions',
        detail:
            'You\'ve missed ${repeats.length} question(s) more than once. '
            'Open the related lessons to clear the gap.',
        accent: 'review',
      ));
    }

    // No quizzes recently
    if (recent.isEmpty && progress.isNotEmpty) {
      recs.add(const Recommendation(
        title: 'Try a quiz',
        detail: 'Take a short quiz to see where you stand right now.',
        accent: 'focus',
      ));
    }

    return recs;
  }

  // Returns a list of (subjectId, avgPercent) for charting.
  static List<MapEntry<String, double>> averagePerSubject(
    List<QuizHistoryModel> recent,
  ) {
    final bySubject = <String, List<QuizHistoryModel>>{};
    for (final r in recent) {
      bySubject.putIfAbsent(r.subjectId, () => []).add(r);
    }
    final out = <MapEntry<String, double>>[];
    bySubject.forEach((sid, list) {
      var s = 0;
      var q = 0;
      for (final r in list) {
        s += r.score;
        q += r.totalQuestions;
      }
      out.add(MapEntry(sid, q > 0 ? (s / q) * 100 : 0));
    });
    return out;
  }
}
