import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/quiz_history_model.dart';

class QuizHistoryService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Aggregate quiz history across all users for one subject. Requires
  // Firestore rules to allow `collectionGroup('quizHistory')` reads
  // for admin/super_admin. If denied, returns an empty list.
  static Future<List<QuizHistoryModel>> allBySubject(String subjectId) async {
    try {
      final snap = await _db
          .collectionGroup('quizHistory')
          .where('subjectId', isEqualTo: subjectId)
          .orderBy('completedAt', descending: true)
          .limit(200)
          .get();
      return snap.docs
          .map((d) => QuizHistoryModel.fromFirestore(d))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<QuizHistoryModel>> userBySubject(
    String uid,
    String subjectId,
  ) async {
    try {
      final snap = await _db
          .collection('users')
          .doc(uid)
          .collection('quizHistory')
          .where('subjectId', isEqualTo: subjectId)
          .get();
      final list = snap.docs
          .map((d) => QuizHistoryModel.fromFirestore(d))
          .toList()
        ..sort((a, b) {
          final ad = a.completedAt;
          final bd = b.completedAt;
          if (ad == null && bd == null) return 0;
          if (ad == null) return 1;
          if (bd == null) return -1;
          return bd.compareTo(ad);
        });
      return list;
    } catch (_) {
      return [];
    }
  }

  static Future<List<QuizHistoryModel>> userAll(String uid) async {
    try {
      final snap = await _db
          .collection('users')
          .doc(uid)
          .collection('quizHistory')
          .get();
      return snap.docs
          .map((d) => QuizHistoryModel.fromFirestore(d))
          .toList()
        ..sort((a, b) {
          final ad = a.completedAt;
          final bd = b.completedAt;
          if (ad == null && bd == null) return 0;
          if (ad == null) return 1;
          if (bd == null) return -1;
          return bd.compareTo(ad);
        });
    } catch (_) {
      return [];
    }
  }
}

class QuizAnalytics {
  final int attempts;
  final double avgScore;
  final double avgPercent;
  final int bestScore;
  final int totalQuestions;
  final int uniqueUsers;

  const QuizAnalytics({
    required this.attempts,
    required this.avgScore,
    required this.avgPercent,
    required this.bestScore,
    required this.totalQuestions,
    required this.uniqueUsers,
  });

  static QuizAnalytics from(List<QuizHistoryModel> records) {
    if (records.isEmpty) {
      return const QuizAnalytics(
        attempts: 0,
        avgScore: 0,
        avgPercent: 0,
        bestScore: 0,
        totalQuestions: 0,
        uniqueUsers: 0,
      );
    }
    var sumScore = 0;
    var sumQs = 0;
    var best = 0;
    final users = <String>{};
    for (final r in records) {
      sumScore += r.score;
      sumQs += r.totalQuestions;
      if (r.score > best) best = r.score;
      // The doc parent is the user uid; we cannot infer it from the model
      // here, so unique-users comes from the analytics page that has refs.
    }
    final avgScore = sumScore / records.length;
    final avgPercent =
        sumQs > 0 ? (sumScore / sumQs) * 100 : 0;
    return QuizAnalytics(
      attempts: records.length,
      avgScore: avgScore,
      avgPercent: avgPercent.toDouble(),
      bestScore: best,
      totalQuestions: sumQs,
      uniqueUsers: users.length,
    );
  }
}
