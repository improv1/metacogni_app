import '../models/lesson_model.dart';
import 'firestore_service.dart';

class LessonService {
  static Stream<List<LessonModel>> getLessonsBySubject(String subjectId) {
    // Avoid composite-index requirement by sorting client-side. The
    // (subjectId == X) + orderBy(order) Firestore query needs a composite
    // index that isn't always provisioned, which silently returned empty
    // results before — making admin-added lessons appear missing.
    return FirestoreService.lessonsRef
        .where('subjectId', isEqualTo: subjectId)
        .snapshots()
        .map((snapshot) {
          final lessons = snapshot.docs
              .map((doc) => LessonModel.fromFirestore(doc))
              .toList()
            ..sort((a, b) => a.order.compareTo(b.order));
          return lessons;
        });
  }

  static Stream<List<LessonModel>> getAllLessons() {
    return FirestoreService.lessonsRef.orderBy('order').snapshots().map((
      snapshot,
    ) {
      return snapshot.docs
          .map((doc) => LessonModel.fromFirestore(doc))
          .toList();
    });
  }

  static Future<void> createLesson(LessonModel lesson) async {
    await FirestoreService.lessonsRef.add(lesson.toFirestore());
  }

  static Future<void> updateLesson(String id, LessonModel lesson) async {
    await FirestoreService.lessonsRef.doc(id).update(lesson.toFirestore());
  }

  static Future<void> deleteLesson(String id) async {
    await FirestoreService.lessonsRef.doc(id).delete();
  }
}
