import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/badge_model.dart';
import 'firestore_service.dart';

class BadgeService {
  static CollectionReference _badgesRef(String uid) =>
      FirestoreService.usersRef.doc(uid).collection('badges');

  static Stream<List<BadgeModel>> getUserBadges(String uid) {
    return _badgesRef(uid).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => BadgeModel.fromFirestore(doc)).toList();
    });
  }

  static Future<List<BadgeModel>> getUserBadgesOnce(String uid) async {
    final snapshot = await _badgesRef(uid).get();
    return snapshot.docs.map((doc) => BadgeModel.fromFirestore(doc)).toList();
  }

  static Future<bool> hasBadge(String uid, String badgeId) async {
    final doc = await _badgesRef(uid).doc(badgeId).get();
    return doc.exists;
  }

  static Future<bool> awardBadge(String uid, String badgeId) async {
    if (await hasBadge(uid, badgeId)) return false;

    final def = Badges.getDefinition(badgeId);
    if (def == null) return false;

    await _badgesRef(uid).doc(badgeId).set({
      'name': def.name,
      'description': def.description,
      'earnedAt': FieldValue.serverTimestamp(),
    });

    return true;
  }

  /// Check and award badges based on current state
  static Future<List<String>> checkAndAward(
    String uid, {
    int? totalQuizzes,
    bool? perfectScore,
    int? streak,
    Set<String>? subjectsPlayed,
    Map<String, int>? subjectQuizCounts,
    Map<String, int>? subjectLessonCounts,
    Map<String, int>? totalQuestionsPerSubject,
    Map<String, int>? totalLessonsPerSubject,
  }) async {
    final awarded = <String>[];

    // First Steps — completed first quiz
    if (totalQuizzes != null && totalQuizzes >= 1) {
      if (await awardBadge(uid, 'first_steps')) awarded.add('first_steps');
    }

    // Scholar — 10 quizzes
    if (totalQuizzes != null && totalQuizzes >= 10) {
      if (await awardBadge(uid, 'scholar')) awarded.add('scholar');
    }

    // Perfect Mind — perfect score
    if (perfectScore == true) {
      if (await awardBadge(uid, 'perfect_mind')) awarded.add('perfect_mind');
    }

    // Streak Starter — 3 days
    if (streak != null && streak >= 3) {
      if (await awardBadge(uid, 'streak_starter')) awarded.add('streak_starter');
    }

    // On Fire — 7 days
    if (streak != null && streak >= 7) {
      if (await awardBadge(uid, 'on_fire')) awarded.add('on_fire');
    }

    // Explorer — tried all 4 subjects
    if (subjectsPlayed != null && subjectsPlayed.length >= 4) {
      if (await awardBadge(uid, 'explorer')) awarded.add('explorer');
    }

    return awarded;
  }
}
