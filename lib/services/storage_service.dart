import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  static final FirebaseStorage _storage = FirebaseStorage.instance;

  static Future<String> uploadLessonImage(
    String lessonId,
    Uint8List bytes,
    String filename,
  ) async {
    final ref = _storage.ref('lessons/$lessonId/$filename');
    await ref.putData(bytes);
    return await ref.getDownloadURL();
  }

  static Future<void> deleteLessonImage(String url) async {
    final ref = _storage.refFromURL(url);
    await ref.delete();
  }
}
