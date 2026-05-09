import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_service.dart';
import 'settings_service.dart';

class DailyAttemptsState {
  final int earned;
  final int used;
  final int gamesPlayed;

  const DailyAttemptsState({
    required this.earned,
    required this.used,
    required this.gamesPlayed,
  });

  int get remaining => (earned - used).clamp(0, 1 << 30);

  static const empty = DailyAttemptsState(earned: 0, used: 0, gamesPlayed: 0);
}

class AttemptsService {
  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  static DocumentReference _todayRef(String uid) =>
      FirestoreService.userDailyStateRef(uid).doc(_todayKey());

  // Reads (and lazily seeds) the user's daily state for today.
  // Lazy-seeding ensures `startingDailyAttempts` is granted exactly once per day.
  static Future<DailyAttemptsState> getToday(String uid) async {
    final ref = _todayRef(uid);
    final snap = await ref.get();

    if (!snap.exists) {
      final settings = await SettingsService.getSettings();
      final seed = settings.startingDailyAttempts;
      await ref.set({
        'earned': seed,
        'used': 0,
        'gamesPlayed': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return DailyAttemptsState(earned: seed, used: 0, gamesPlayed: 0);
    }

    final data = snap.data() as Map<String, dynamic>;
    return DailyAttemptsState(
      earned: (data['earned'] ?? 0) as int,
      used: (data['used'] ?? 0) as int,
      gamesPlayed: (data['gamesPlayed'] ?? 0) as int,
    );
  }

  static Stream<DailyAttemptsState> streamToday(String uid) {
    return _todayRef(uid).snapshots().map((snap) {
      if (!snap.exists) return DailyAttemptsState.empty;
      final data = snap.data() as Map<String, dynamic>;
      return DailyAttemptsState(
        earned: (data['earned'] ?? 0) as int,
        used: (data['used'] ?? 0) as int,
        gamesPlayed: (data['gamesPlayed'] ?? 0) as int,
      );
    });
  }

  // Consume one quiz attempt. Returns true if consumption was allowed.
  static Future<bool> consumeAttempt(String uid) async {
    final state = await getToday(uid);
    if (state.remaining <= 0) return false;
    await _todayRef(uid).update({'used': FieldValue.increment(1)});
    return true;
  }

  // Award attempts for completing a game. Respects maxAttemptsPerDay.
  // Returns the number of attempts actually granted.
  static Future<int> grantForGameCompletion(String uid) async {
    final settings = await SettingsService.getSettings();
    final perGame = settings.attemptsPerGameComplete;
    if (perGame <= 0) {
      await _todayRef(uid).set({
        'gamesPlayed': FieldValue.increment(1),
      }, SetOptions(merge: true));
      return 0;
    }

    final state = await getToday(uid);
    final cap = settings.maxAttemptsPerDay;
    final allowed = cap > 0
        ? (cap - state.earned).clamp(0, perGame)
        : perGame;

    await _todayRef(uid).set({
      'earned': FieldValue.increment(allowed),
      'gamesPlayed': FieldValue.increment(1),
    }, SetOptions(merge: true));

    return allowed;
  }
}
