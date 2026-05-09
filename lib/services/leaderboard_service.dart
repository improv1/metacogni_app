import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_service.dart';

class LeaderboardService {
  static Stream<List<Map<String, dynamic>>> getGlobalLeaderboard() {
    return FirestoreService.leaderboardsRef.doc('global').snapshots().map((
      doc,
    ) {
      if (!doc.exists) return <Map<String, dynamic>>[];
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final rankings = List<Map<String, dynamic>>.from(data['rankings'] ?? []);
      rankings.sort((a, b) => (b['xp'] as int).compareTo(a['xp'] as int));
      return rankings;
    });
  }

  static Stream<List<Map<String, dynamic>>> getSubjectLeaderboard(
    String subjectId,
  ) {
    return FirestoreService.leaderboardsRef
        .doc('per_subject_$subjectId')
        .snapshots()
        .map((doc) {
          if (!doc.exists) return <Map<String, dynamic>>[];
          final data = doc.data() as Map<String, dynamic>? ?? {};
          final rankings = List<Map<String, dynamic>>.from(
            data['rankings'] ?? [],
          );
          rankings.sort((a, b) => (b['xp'] as int).compareTo(a['xp'] as int));
          return rankings;
        });
  }

  static Future<void> updateLeaderboard(
    String uid,
    String displayName,
    int totalXp,
    int level,
  ) async {
    final ref = FirestoreService.leaderboardsRef.doc('global');

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final doc = await transaction.get(ref);
      List<Map<String, dynamic>> rankings = [];

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        rankings = List<Map<String, dynamic>>.from(data['rankings'] ?? []);
      }

      // Remove existing entry for this user
      rankings.removeWhere((r) => r['uid'] == uid);

      // Add updated entry
      rankings.add({
        'uid': uid,
        'displayName': displayName,
        'xp': totalXp,
        'level': level,
      });

      if (doc.exists) {
        transaction.update(ref, {'rankings': rankings});
      } else {
        transaction.set(ref, {'rankings': rankings});
      }
    });
  }

  static Future<void> updateSubjectLeaderboard(
    String uid,
    String displayName,
    String subjectId,
    int subjectXp,
  ) async {
    final ref = FirestoreService.leaderboardsRef.doc('per_subject_$subjectId');

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final doc = await transaction.get(ref);
      List<Map<String, dynamic>> rankings = [];

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        rankings = List<Map<String, dynamic>>.from(data['rankings'] ?? []);
      }

      rankings.removeWhere((r) => r['uid'] == uid);

      rankings.add({'uid': uid, 'displayName': displayName, 'xp': subjectXp});

      if (doc.exists) {
        transaction.update(ref, {'rankings': rankings});
      } else {
        transaction.set(ref, {'rankings': rankings});
      }
    });
  }
}
