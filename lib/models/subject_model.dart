import 'package:cloud_firestore/cloud_firestore.dart';

class SubjectModel {
  final String id;
  final String name;
  final String icon;
  final String description;
  final int order;
  final String? createdBy;
  final DateTime? createdAt;

  SubjectModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.description,
    this.order = 0,
    this.createdBy,
    this.createdAt,
  });

  factory SubjectModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SubjectModel(
      id: doc.id,
      name: data['name'] ?? '',
      icon: data['icon'] ?? 'book',
      description: data['description'] ?? '',
      order: data['order'] ?? 0,
      createdBy: data['createdBy'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'icon': icon,
      'description': description,
      'order': order,
      'createdBy': createdBy,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
