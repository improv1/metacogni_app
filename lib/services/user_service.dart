import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import 'firestore_service.dart';

class UserService {
  static Future<UserModel?> getUser(String uid) async {
    final doc = await FirestoreService.usersRef.doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  static Stream<UserModel?> userStream(String uid) {
    return FirestoreService.usersRef.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  static Future<void> updateXP(String uid, int xpToAdd) async {
    final doc = await FirestoreService.usersRef.doc(uid).get();
    if (!doc.exists) return;

    final data = doc.data() as Map<String, dynamic>;
    final currentXp = (data['xp'] ?? 0) as int;
    final newXp = currentXp + xpToAdd;
    final newLevel = (newXp ~/ 100) + 1;

    await FirestoreService.usersRef.doc(uid).update({
      'xp': newXp,
      'level': newLevel,
    });
  }

  static Future<void> updateLastLogin(String uid) async {
    await FirestoreService.usersRef.doc(uid).set(
      {'lastLogin': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }

  static Future<List<UserModel>> getAllUsers() async {
    final snapshot = await FirestoreService.usersRef.get();
    return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
  }

  static Future<void> updateUserRole(String uid, String newRole) async {
    await FirestoreService.usersRef.doc(uid).update({'role': newRole});
  }

  // Doc-only delete: marks the user disabled and removes the user document
  // and known subcollections. Does NOT delete the Firebase Auth account
  // (that requires a Cloud Function with the Admin SDK).
  static Future<void> deleteUser(String uid) async {
    final userRef = FirestoreService.usersRef.doc(uid);

    // Remove subcollection docs first.
    for (final sub in [
      'progress',
      'quizHistory',
      'badges',
      'missions',
      'dailyState',
    ]) {
      final snap = await userRef.collection(sub).get();
      for (final d in snap.docs) {
        await d.reference.delete();
      }
    }

    // Mark disabled in case the doc still exists (e.g. recreated by login).
    // Then delete the user doc itself.
    try {
      await userRef.set({'disabled': true}, SetOptions(merge: true));
    } catch (_) {}
    await userRef.delete();
  }
}
