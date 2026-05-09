import 'package:cloud_firestore/cloud_firestore.dart';

class QuestionModel {
  final String id;
  final String subjectId;
  final String question;
  final List<String> answers;
  final int correctIndex;
  final String? explanation;
  final String? createdBy;
  final DateTime? createdAt;

  QuestionModel({
    required this.id,
    required this.subjectId,
    required this.question,
    required this.answers,
    required this.correctIndex,
    this.explanation,
    this.createdBy,
    this.createdAt,
  });

  factory QuestionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return QuestionModel(
      id: doc.id,
      subjectId: data['subjectId'] ?? '',
      question: data['question'] ?? '',
      answers: List<String>.from(data['answers'] ?? []),
      correctIndex: data['correctIndex'] ?? 0,
      explanation: data['explanation'] as String?,
      createdBy: data['createdBy'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'subjectId': subjectId,
      'question': question,
      'answers': answers,
      'correctIndex': correctIndex,
      'explanation': explanation,
      'createdBy': createdBy,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
