import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/question_model.dart';
import 'firestore_service.dart';

class QuestionService {
  static final _rng = Random();

  static Future<List<QuestionModel>> getQuestionsBySubject(
    String subjectId,
  ) async {
    final snapshot = await FirestoreService.questionsRef
        .where('subjectId', isEqualTo: subjectId)
        .get();
    return snapshot.docs
        .map((doc) => QuestionModel.fromFirestore(doc))
        .toList();
  }

  static String _recentKey(String subjectId) => 'recent_q_$subjectId';

  static Future<List<QuestionModel>> getRandomQuestions(
    String subjectId,
    int count,
  ) async {
    final all = await getQuestionsBySubject(subjectId);
    if (all.isEmpty) return [];

    final prefs = await SharedPreferences.getInstance();
    final recent = prefs.getStringList(_recentKey(subjectId)) ?? const [];

    final fresh = all.where((q) => !recent.contains(q.id)).toList()..shuffle(_rng);
    final stale = all.where((q) => recent.contains(q.id)).toList()..shuffle(_rng);

    final picked = [...fresh, ...stale].take(count).toList();

    final newRecent = <String>{
      ...picked.map((q) => q.id),
      ...recent,
    }.take(count * 2).toList();
    await prefs.setStringList(_recentKey(subjectId), newRecent);

    return picked;
  }

  static Future<void> createQuestion(QuestionModel question) async {
    await FirestoreService.questionsRef.add(question.toFirestore());
  }

  static Future<void> updateQuestion(String id, QuestionModel question) async {
    await FirestoreService.questionsRef.doc(id).update(question.toFirestore());
  }

  static Future<void> deleteQuestion(String id) async {
    await FirestoreService.questionsRef.doc(id).delete();
  }
}
