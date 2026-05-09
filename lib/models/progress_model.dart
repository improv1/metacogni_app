import 'package:cloud_firestore/cloud_firestore.dart';

class ProgressModel {
  final String subjectId;
  final int xp;
  final int quizzesTaken;
  final int bestScore;
  final List<String> lessonsCompleted;

  ProgressModel({
    required this.subjectId,
    this.xp = 0,
    this.quizzesTaken = 0,
    this.bestScore = 0,
    this.lessonsCompleted = const [],
  });

  factory ProgressModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ProgressModel(
      subjectId: doc.id,
      xp: data['xp'] ?? 0,
      quizzesTaken: data['quizzesTaken'] ?? 0,
      bestScore: data['bestScore'] ?? 0,
      lessonsCompleted: List<String>.from(data['lessonsCompleted'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'xp': xp,
      'quizzesTaken': quizzesTaken,
      'bestScore': bestScore,
      'lessonsCompleted': lessonsCompleted,
    };
  }
}
