import 'package:cloud_firestore/cloud_firestore.dart';

class AppSettingsModel {
  final int quizQuestionCount;
  final int xpPerCorrectAnswer;
  final int xpPerMissionComplete;

  // Earn-from-games attempts model:
  //   - Each completed game grants attemptsPerGameComplete extra attempts
  //   - startingDailyAttempts is added at the start of each day
  //   - maxAttemptsPerDay caps the total earned per day (0 = unlimited)
  final int attemptsPerGameComplete;
  final int startingDailyAttempts;
  final int maxAttemptsPerDay;

  AppSettingsModel({
    this.quizQuestionCount = 10,
    this.xpPerCorrectAnswer = 10,
    this.xpPerMissionComplete = 20,
    this.attemptsPerGameComplete = 1,
    this.startingDailyAttempts = 0,
    this.maxAttemptsPerDay = 0,
  });

  factory AppSettingsModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return AppSettingsModel(
      quizQuestionCount: data['quizQuestionCount'] ?? 10,
      xpPerCorrectAnswer: data['xpPerCorrectAnswer'] ?? 10,
      xpPerMissionComplete: data['xpPerMissionComplete'] ?? 20,
      attemptsPerGameComplete: data['attemptsPerGameComplete'] ?? 1,
      startingDailyAttempts: data['startingDailyAttempts'] ?? 0,
      maxAttemptsPerDay: data['maxAttemptsPerDay'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'quizQuestionCount': quizQuestionCount,
      'xpPerCorrectAnswer': xpPerCorrectAnswer,
      'xpPerMissionComplete': xpPerMissionComplete,
      'attemptsPerGameComplete': attemptsPerGameComplete,
      'startingDailyAttempts': startingDailyAttempts,
      'maxAttemptsPerDay': maxAttemptsPerDay,
    };
  }
}
