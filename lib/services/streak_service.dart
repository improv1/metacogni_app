import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_service.dart';

class StreakService {
  static Future<int> getCurrentStreak(String uid) async {
    final doc = await FirestoreService.usersRef.doc(uid).get();
    if (!doc.exists) return 0;

    final data = doc.data() as Map<String, dynamic>;
    return data['currentStreak'] ?? 0;
  }

  static Future<int> getBestStreak(String uid) async {
    final doc = await FirestoreService.usersRef.doc(uid).get();
    if (!doc.exists) return 0;

    final data = doc.data() as Map<String, dynamic>;
    return data['bestStreak'] ?? 0;
  }

  /// Call this on each login. Updates streak based on lastLogin.
  static Future<int> updateStreak(String uid) async {
    final doc = await FirestoreService.usersRef.doc(uid).get();
    if (!doc.exists) return 0;

    final data = doc.data() as Map<String, dynamic>;
    final lastLogin = (data['lastLogin'] as Timestamp?)?.toDate();
    final currentStreak = (data['currentStreak'] ?? 0) as int;
    final bestStreak = (data['bestStreak'] ?? 0) as int;

    if (lastLogin == null) {
      await FirestoreService.usersRef.doc(uid).update({
        'currentStreak': 1,
        'bestStreak': bestStreak > 1 ? bestStreak : 1,
      });
      return 1;
    }

    final now = DateTime.now();
    final lastDate = DateTime(lastLogin.year, lastLogin.month, lastLogin.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(lastDate).inDays;

    int newStreak;
    if (diff == 0) {
      // Same day — no change
      newStreak = currentStreak > 0 ? currentStreak : 1;
    } else if (diff == 1) {
      // Consecutive day — increment
      newStreak = currentStreak + 1;
    } else {
      // Streak broken
      newStreak = 1;
    }

    final newBest = newStreak > bestStreak ? newStreak : bestStreak;

    await FirestoreService.usersRef.doc(uid).update({
      'currentStreak': newStreak,
      'bestStreak': newBest,
    });

    return newStreak;
  }
}
