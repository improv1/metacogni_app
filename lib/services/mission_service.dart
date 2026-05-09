import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/mission_model.dart';
import 'firestore_service.dart';

class MissionService {
  static String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  static Future<List<MissionModel>> getTodaysMissions() async {
    final today = _todayString();
    final snapshot = await FirestoreService.missionsRef
        .where('date', isEqualTo: today)
        .get();
    return snapshot.docs.map((doc) => MissionModel.fromFirestore(doc)).toList();
  }

  static Future<void> completeMission(
    String uid,
    String missionId,
    int xpReward,
  ) async {
    await FirestoreService.userMissionProgressRef(uid).doc(missionId).set({
      'completed': true,
      'completedAt': FieldValue.serverTimestamp(),
      'xpEarned': xpReward,
    });
  }

  static Stream<Map<String, bool>> getUserMissionProgress(
    String uid,
    List<String> missionIds,
  ) {
    if (missionIds.isEmpty) return Stream.value({});

    return FirestoreService.userMissionProgressRef(uid).snapshots().map((
      snapshot,
    ) {
      final map = <String, bool>{};
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        map[doc.id] = data['completed'] ?? false;
      }
      return map;
    });
  }

  static Future<void> createMission(MissionModel mission) async {
    await FirestoreService.missionsRef.add(mission.toFirestore());
  }

  static Future<void> updateMission(String id, MissionModel mission) async {
    await FirestoreService.missionsRef.doc(id).update(mission.toFirestore());
  }

  static Future<void> deleteMission(String id) async {
    await FirestoreService.missionsRef.doc(id).delete();
  }
}
