import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class BadgeDefinition {
  final String id;
  final String name;
  final IconData icon;
  final String description;

  const BadgeDefinition({
    required this.id,
    required this.name,
    required this.icon,
    required this.description,
  });
}

class BadgeModel {
  final String id;
  final String name;
  final String description;
  final DateTime? earnedAt;

  BadgeModel({
    required this.id,
    required this.name,
    required this.description,
    this.earnedAt,
  });

  factory BadgeModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BadgeModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      earnedAt: (data['earnedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'earnedAt': earnedAt != null
          ? Timestamp.fromDate(earnedAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}

class Badges {
  static const List<BadgeDefinition> all = [
    BadgeDefinition(
      id: 'first_steps',
      name: 'First Steps',
      icon: Icons.rocket_launch,
      description: 'Complete your first quiz',
    ),
    BadgeDefinition(
      id: 'scholar',
      name: 'Scholar',
      icon: Icons.school,
      description: 'Complete 10 quizzes',
    ),
    BadgeDefinition(
      id: 'perfect_mind',
      name: 'Perfect Mind',
      icon: Icons.psychology,
      description: 'Get a perfect score',
    ),
    BadgeDefinition(
      id: 'streak_starter',
      name: 'Streak Starter',
      icon: Icons.local_fire_department,
      description: '3-day streak',
    ),
    BadgeDefinition(
      id: 'on_fire',
      name: 'On Fire',
      icon: Icons.whatshot,
      description: '7-day streak',
    ),
    BadgeDefinition(
      id: 'subject_master',
      name: 'Subject Master',
      icon: Icons.star,
      description: 'Complete all quizzes for one subject',
    ),
    BadgeDefinition(
      id: 'bookworm',
      name: 'Bookworm',
      icon: Icons.auto_stories,
      description: 'Complete all lessons for one subject',
    ),
    BadgeDefinition(
      id: 'explorer',
      name: 'Explorer',
      icon: Icons.explore,
      description: 'Try all 4 subjects',
    ),
  ];

  static BadgeDefinition? getDefinition(String id) {
    try {
      return all.firstWhere((b) => b.id == id);
    } catch (_) {
      return null;
    }
  }
}
