import 'package:cloud_firestore/cloud_firestore.dart';

class MissionModel {
  final String id;
  final String title;
  final String type; // "quiz" or "lesson"
  final String subjectId;
  final String date; // "YYYY-MM-DD"
  final int xpReward;
  final String? createdBy;

  MissionModel({
    required this.id,
    required this.title,
    required this.type,
    required this.subjectId,
    required this.date,
    this.xpReward = 20,
    this.createdBy,
  });

  factory MissionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MissionModel(
      id: doc.id,
      title: data['title'] ?? '',
      type: data['type'] ?? 'quiz',
      subjectId: data['subjectId'] ?? '',
      date: data['date'] ?? '',
      xpReward: data['xpReward'] ?? 20,
      createdBy: data['createdBy'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'type': type,
      'subjectId': subjectId,
      'date': date,
      'xpReward': xpReward,
      'createdBy': createdBy,
    };
  }
}
