import 'package:cloud_firestore/cloud_firestore.dart';

class QuizHistoryModel {
  final String id;
  final String subjectId;
  final int score;
  final int totalQuestions;
  final List<Map<String, dynamic>> answers;
  final int xpEarned;
  final DateTime? completedAt;

  QuizHistoryModel({
    this.id = '',
    required this.subjectId,
    required this.score,
    required this.totalQuestions,
    required this.answers,
    required this.xpEarned,
    this.completedAt,
  });

  factory QuizHistoryModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return QuizHistoryModel(
      id: doc.id,
      subjectId: data['subjectId'] ?? '',
      score: data['score'] ?? 0,
      totalQuestions: data['totalQuestions'] ?? 0,
      answers: List<Map<String, dynamic>>.from(data['answers'] ?? []),
      xpEarned: data['xpEarned'] ?? 0,
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'subjectId': subjectId,
      'score': score,
      'totalQuestions': totalQuestions,
      'answers': answers,
      'xpEarned': xpEarned,
      'completedAt': completedAt != null
          ? Timestamp.fromDate(completedAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
