import 'package:cloud_firestore/cloud_firestore.dart';

class GameType {
  static const memoryMatch = 'memory_match';
  static const wordScramble = 'word_scramble';
  static const geometryRun = 'geometry_run';
  static const selfCheckSort = 'self_check_sort';

  static const all = [
    memoryMatch,
    wordScramble,
    geometryRun,
    selfCheckSort,
  ];

  // Games that pull from the admin-managed game_items collection.
  static const itemBased = [memoryMatch, wordScramble];

  static String label(String type) {
    switch (type) {
      case memoryMatch:
        return 'Memory Match';
      case wordScramble:
        return 'Word Scramble';
      case geometryRun:
        return 'Geometry Run';
      case selfCheckSort:
        return 'Self-Check Sort';
      default:
        return type;
    }
  }
}

class GameConfig {
  final bool enabled;
  final int timeLimit;
  final int rounds;

  const GameConfig({
    this.enabled = false,
    this.timeLimit = 60,
    this.rounds = 6,
  });

  factory GameConfig.fromMap(Map<String, dynamic>? data) {
    if (data == null) return const GameConfig();
    return GameConfig(
      enabled: data['enabled'] == true,
      timeLimit: (data['timeLimit'] as num?)?.toInt() ?? 60,
      rounds: (data['rounds'] as num?)?.toInt() ?? 6,
    );
  }

  Map<String, dynamic> toMap() {
    return {'enabled': enabled, 'timeLimit': timeLimit, 'rounds': rounds};
  }

  GameConfig copyWith({bool? enabled, int? timeLimit, int? rounds}) {
    return GameConfig(
      enabled: enabled ?? this.enabled,
      timeLimit: timeLimit ?? this.timeLimit,
      rounds: rounds ?? this.rounds,
    );
  }
}

class GameItem {
  final String id;
  final String subjectId;
  final String gameType;
  // memory_match: primary=term, secondary=definition
  // word_scramble: primary=word, secondary=hint
  final String primary;
  final String secondary;
  final String? createdBy;
  final DateTime? createdAt;

  GameItem({
    required this.id,
    required this.subjectId,
    required this.gameType,
    required this.primary,
    required this.secondary,
    this.createdBy,
    this.createdAt,
  });

  factory GameItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return GameItem(
      id: doc.id,
      subjectId: data['subjectId'] ?? '',
      gameType: data['gameType'] ?? '',
      primary: data['primary'] ?? '',
      secondary: data['secondary'] ?? '',
      createdBy: data['createdBy'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'subjectId': subjectId,
      'gameType': gameType,
      'primary': primary,
      'secondary': secondary,
      'createdBy': createdBy,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
