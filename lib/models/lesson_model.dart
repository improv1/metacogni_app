import 'package:cloud_firestore/cloud_firestore.dart';

class LessonModel {
  final String id;
  final String subjectId;
  final String title;
  final String description;
  final String body;
  final List<String> imageUrls;
  final List<String> links;
  final int xpReward;
  final int order;
  final String? createdBy;
  final DateTime? createdAt;

  LessonModel({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.description,
    this.body = '',
    this.imageUrls = const [],
    this.links = const [],
    this.xpReward = 20,
    this.order = 0,
    this.createdBy,
    this.createdAt,
  });

  factory LessonModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LessonModel(
      id: doc.id,
      subjectId: data['subjectId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      body: data['body'] ?? '',
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      links: List<String>.from(data['links'] ?? []),
      xpReward: data['xpReward'] ?? 20,
      order: data['order'] ?? 0,
      createdBy: data['createdBy'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'subjectId': subjectId,
      'title': title,
      'description': description,
      'body': body,
      'imageUrls': imageUrls,
      'links': links,
      'xpReward': xpReward,
      'order': order,
      'createdBy': createdBy,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
