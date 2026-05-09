import '../models/subject_model.dart';
import 'firestore_service.dart';

class SubjectService {
  static Stream<List<SubjectModel>> getSubjects() {
    return FirestoreService.subjectsRef.orderBy('order').snapshots().map((
      snapshot,
    ) {
      return snapshot.docs
          .map((doc) => SubjectModel.fromFirestore(doc))
          .toList();
    });
  }

  static Future<SubjectModel?> getSubject(String id) async {
    final doc = await FirestoreService.subjectsRef.doc(id).get();
    if (!doc.exists) return null;
    return SubjectModel.fromFirestore(doc);
  }

  static Future<void> createSubject(SubjectModel subject) async {
    await FirestoreService.subjectsRef.add(subject.toFirestore());
  }

  static Future<void> updateSubject(String id, SubjectModel subject) async {
    await FirestoreService.subjectsRef.doc(id).update(subject.toFirestore());
  }

  static Future<void> deleteSubject(String id) async {
    await FirestoreService.subjectsRef.doc(id).delete();
  }
}
