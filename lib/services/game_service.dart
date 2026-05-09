import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/game_models.dart';

class GameService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static CollectionReference get _configsRef => _db.collection('game_configs');
  static CollectionReference get _itemsRef => _db.collection('game_items');

  static Future<Map<String, GameConfig>> getSubjectConfigs(
    String subjectId,
  ) async {
    final doc = await _configsRef.doc(subjectId).get();
    final data = doc.data() as Map<String, dynamic>?;
    return {
      for (final type in GameType.all)
        type: GameConfig.fromMap(data?[type] as Map<String, dynamic>?),
    };
  }

  static Future<void> updateConfig(
    String subjectId,
    String gameType,
    GameConfig config,
  ) async {
    await _configsRef.doc(subjectId).set({
      gameType: config.toMap(),
    }, SetOptions(merge: true));
  }

  static Future<List<GameItem>> getItems(
    String subjectId,
    String gameType,
  ) async {
    final snap = await _itemsRef
        .where('subjectId', isEqualTo: subjectId)
        .where('gameType', isEqualTo: gameType)
        .get();
    return snap.docs.map((d) => GameItem.fromFirestore(d)).toList();
  }

  static Future<List<GameItem>> getRandomItems(
    String subjectId,
    String gameType,
    int count,
  ) async {
    final all = await getItems(subjectId, gameType);
    all.shuffle();
    return all.take(count).toList();
  }

  static Future<void> createItem(GameItem item) async {
    await _itemsRef.add(item.toFirestore());
  }

  static Future<void> updateItem(String id, GameItem item) async {
    await _itemsRef.doc(id).update(item.toFirestore());
  }

  static Future<void> deleteItem(String id) async {
    await _itemsRef.doc(id).delete();
  }
}
