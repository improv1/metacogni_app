import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/progress_model.dart';
import '../models/quiz_history_model.dart';
import 'firestore_service.dart';

class ProgressService {
  static Future<ProgressModel?> getSubjectProgress(
    String uid,
    String subjectId,
  ) async {
    final doc = await FirestoreService.userProgressRef(
      uid,
    ).doc(subjectId).get();
    if (!doc.exists) return null;
    return ProgressModel.fromFirestore(doc);
  }

  static Stream<List<ProgressModel>> getAllProgress(String uid) {
    return FirestoreService.userProgressRef(uid).snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => ProgressModel.fromFirestore(doc))
          .toList();
    });
  }

  static Future<int> getTodayQuizAttempts(String uid, String subjectId) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final snapshot = await FirestoreService.userQuizHistoryRef(uid)
        .where('subjectId', isEqualTo: subjectId)
        .where(
          'completedAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay),
        )
        .get();
    return snapshot.docs.length;
  }

  static Future<void> recordQuizAttempt(
    String uid,
    String subjectId,
    QuizHistoryModel attempt,
  ) async {
    // Write quiz history
    await FirestoreService.userQuizHistoryRef(uid).add(attempt.toFirestore());

    // Update progress subcollection
    final progressRef = FirestoreService.userProgressRef(uid).doc(subjectId);
    final progressDoc = await progressRef.get();

    if (progressDoc.exists) {
      final data = progressDoc.data() as Map<String, dynamic>;
      final currentBest = (data['bestScore'] ?? 0) as int;
      final currentQuizzes = (data['quizzesTaken'] ?? 0) as int;
      final currentXp = (data['xp'] ?? 0) as int;

      await progressRef.update({
        'quizzesTaken': currentQuizzes + 1,
        'bestScore': attempt.score > currentBest ? attempt.score : currentBest,
        'xp': currentXp + attempt.xpEarned,
      });
    } else {
      await progressRef.set({
        'xp': attempt.xpEarned,
        'quizzesTaken': 1,
        'bestScore': attempt.score,
        'lessonsCompleted': [],
      });
    }
  }

  static Future<void> markLessonComplete(
    String uid,
    String subjectId,
    String lessonId,
    int xpReward,
  ) async {
    final progressRef = FirestoreService.userProgressRef(uid).doc(subjectId);
    final progressDoc = await progressRef.get();

    if (progressDoc.exists) {
      final data = progressDoc.data() as Map<String, dynamic>;
      final completed = List<String>.from(data['lessonsCompleted'] ?? []);

      if (!completed.contains(lessonId)) {
        completed.add(lessonId);
        final currentXp = (data['xp'] ?? 0) as int;
        await progressRef.update({
          'lessonsCompleted': completed,
          'xp': currentXp + xpReward,
        });
      }
    } else {
      await progressRef.set({
        'xp': xpReward,
        'quizzesTaken': 0,
        'bestScore': 0,
        'lessonsCompleted': [lessonId],
      });
    }
  }
}
