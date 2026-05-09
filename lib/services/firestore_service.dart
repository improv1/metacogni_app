import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static CollectionReference get usersRef => _db.collection('users');
  static CollectionReference get subjectsRef => _db.collection('subjects');
  static CollectionReference get questionsRef => _db.collection('questions');
  static CollectionReference get lessonsRef => _db.collection('lessons');
  static CollectionReference get missionsRef => _db.collection('missions');
  static DocumentReference get settingsRef => _db.doc('settings/global');
  static CollectionReference get leaderboardsRef =>
      _db.collection('leaderboards');

  static CollectionReference userProgressRef(String uid) =>
      _db.collection('users').doc(uid).collection('progress');

  static CollectionReference userQuizHistoryRef(String uid) =>
      _db.collection('users').doc(uid).collection('quizHistory');

  static CollectionReference userMissionProgressRef(String uid) =>
      _db.collection('users').doc(uid).collection('missionProgress');

  static CollectionReference userDailyStateRef(String uid) =>
      _db.collection('users').doc(uid).collection('dailyState');
}
