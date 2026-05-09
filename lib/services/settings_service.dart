import '../models/app_settings_model.dart';
import 'firestore_service.dart';

class SettingsService {
  static Future<AppSettingsModel> getSettings() async {
    final doc = await FirestoreService.settingsRef.get();
    if (!doc.exists) return AppSettingsModel();
    return AppSettingsModel.fromFirestore(doc);
  }

  static Stream<AppSettingsModel> settingsStream() {
    return FirestoreService.settingsRef.snapshots().map((doc) {
      if (!doc.exists) return AppSettingsModel();
      return AppSettingsModel.fromFirestore(doc);
    });
  }

  static Future<void> updateSettings(AppSettingsModel settings) async {
    await FirestoreService.settingsRef.set(settings.toFirestore());
  }
}
