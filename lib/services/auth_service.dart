import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Emails in this list are auto-promoted to super_admin on login,
  // and have their Firestore user doc auto-created if missing. This is
  // the recovery path when the doc is wiped (e.g. after a DB reset).
  static const List<String> _bootstrapSuperAdminEmails = [
    'admin@metacogni.app',
  ];

  static bool _isBootstrapSuperAdmin(String? email) {
    if (email == null) return false;
    final normalized = email.trim().toLowerCase();
    return _bootstrapSuperAdminEmails
        .map((e) => e.toLowerCase())
        .contains(normalized);
  }

  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  static User? get currentUser => _auth.currentUser;

  static String? get currentUid => _auth.currentUser?.uid;

  static Future<UserCredential> signIn(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
  }

  static Future<UserCredential> register(
    String email,
    String password,
    String role, {
    String displayName = '',
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );

    final uid = credential.user!.uid;
    final name = displayName.trim();

    if (name.isNotEmpty) {
      try {
        await credential.user!.updateDisplayName(name);
      } catch (_) {}
    }

    await _db.collection('users').doc(uid).set({
      'email': email.trim(),
      'displayName': name,
      'role': role,
      'xp': 0,
      'level': 1,
      'createdAt': FieldValue.serverTimestamp(),
      'lastLogin': FieldValue.serverTimestamp(),
    });

    return credential;
  }

  static Future<void> signOut() async {
    await _auth.signOut();
  }

  static Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  static Future<String> getCurrentUserRole() async {
    final user = _auth.currentUser;
    if (user == null) return 'student';

    final ref = _db.collection('users').doc(user.uid);
    final doc = await ref.get();
    final isBootstrap = _isBootstrapSuperAdmin(user.email);

    if (!doc.exists) {
      final role = isBootstrap ? 'super_admin' : 'student';
      await ref.set({
        'email': user.email ?? '',
        'displayName': user.displayName ?? '',
        'role': role,
        'xp': 0,
        'level': 1,
        'createdAt': FieldValue.serverTimestamp(),
        'lastLogin': FieldValue.serverTimestamp(),
      });
      return role;
    }

    final currentRole = (doc.data()?['role'] as String?) ?? 'student';
    if (isBootstrap && currentRole != 'super_admin') {
      await ref.set({'role': 'super_admin'}, SetOptions(merge: true));
      return 'super_admin';
    }
    return currentRole;
  }

  static Future<UserModel?> getCurrentUserModel() async {
    final uid = currentUid;
    if (uid == null) return null;

    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;

    return UserModel.fromFirestore(doc);
  }

  static Stream<UserModel?> currentUserStream() {
    final uid = currentUid;
    if (uid == null) return Stream.value(null);

    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }
}
