import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';

/// Staff sign-in and role lookup.
///
/// Each staff member has a Firebase Auth email/password account and a
/// Firestore document `users/{uid}` holding their name and role.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  /// Set to true by main.dart once Firebase has started.
  static bool firebaseReady = false;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  DocumentReference<Map<String, dynamic>> get _setupDoc =>
      _db.doc('config/setup');

  /// The signed-in staff member (null when signed out or no role).
  final ValueNotifier<AppUser?> currentUser = ValueNotifier(null);
  StreamSubscription<void>? _sub;

  void start() {
    if (!firebaseReady) return;
    _sub?.cancel();
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? profileSub;
    _sub = _auth.authStateChanges().listen((user) {
      profileSub?.cancel();
      if (user == null) {
        currentUser.value = null;
        return;
      }
      profileSub = _users.doc(user.uid).snapshots().listen(
            (doc) => currentUser.value = AppUser.fromMap(user.uid, doc.data()),
            onError: (_) => currentUser.value = null,
          );
    });
  }

  /// Whether the very first Super Admin has been created.
  Future<bool> isSetupDone() async => (await _setupDoc.get()).exists;

  Future<AppUser> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final doc = await _users.doc(cred.user!.uid).get();
    final user = AppUser.fromMap(cred.user!.uid, doc.data());
    if (user == null || !user.active) {
      await _auth.signOut();
      throw const AuthFailure('no-role');
    }
    currentUser.value = user;
    return user;
  }

  Future<void> signOut() async {
    await _auth.signOut();
    currentUser.value = null;
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  /// First-time setup: creates the first Super Admin. The security rules
  /// allow this only while `config/setup` does not exist.
  Future<AppUser> createFirstSuperAdmin({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = AppUser(
      uid: cred.user!.uid,
      name: name.trim(),
      email: email.trim(),
      role: UserRole.superAdmin,
    );
    try {
      final batch = _db.batch()
        ..set(_users.doc(user.uid),
            {...user.toMap(), 'createdAt': FieldValue.serverTimestamp()})
        ..set(_setupDoc,
            {'superAdmin': user.uid, 'at': FieldValue.serverTimestamp()});
      await batch.commit();
    } catch (e) {
      // Someone finished setup first: remove the stray login.
      await cred.user!.delete();
      rethrow;
    }
    currentUser.value = user;
    return user;
  }

  /// Super Admin adds a staff account. A second Firebase app instance is
  /// used so the Super Admin stays signed in.
  Future<void> createStaff({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final secondary = await Firebase.initializeApp(
      name: 'staff-${DateTime.now().millisecondsSinceEpoch}',
      options: Firebase.app().options,
    );
    try {
      final cred = await FirebaseAuth.instanceFor(app: secondary)
          .createUserWithEmailAndPassword(
              email: email.trim(), password: password);
      await _users.doc(cred.user!.uid).set({
        ...AppUser(
          uid: cred.user!.uid,
          name: name.trim(),
          email: email.trim(),
          role: role,
        ).toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } finally {
      await secondary.delete();
    }
  }

  Stream<List<AppUser>> watchStaff() => _users.snapshots().map((s) => s.docs
      .map((d) => AppUser.fromMap(d.id, d.data()))
      .whereType<AppUser>()
      .toList()
    ..sort((a, b) => a.role.index.compareTo(b.role.index)));

  Future<void> updateStaff(String uid,
          {UserRole? role, bool? active, String? name}) =>
      _users.doc(uid).update({
        if (role != null) 'role': role.name,
        if (active != null) 'active': active,
        if (name != null) 'name': name.trim(),
      });
}

class AuthFailure implements Exception {
  const AuthFailure(this.code);
  final String code;
}

/// Bangla/English text for common sign-in errors.
String authErrorText(Object e, bool bn) {
  String code = 'unknown';
  if (e is FirebaseAuthException) code = e.code;
  if (e is AuthFailure) code = e.code;
  if (e is FirebaseException && e.code == 'permission-denied') {
    code = 'permission-denied';
  }
  return switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' ||
    'invalid-email' =>
      bn ? 'ইমেইল বা পাসওয়ার্ড ভুল' : 'Wrong email or password',
    'email-already-in-use' => bn
        ? 'এই ইমেইল দিয়ে আগেই অ্যাকাউন্ট আছে'
        : 'This email is already registered',
    'weak-password' =>
      bn ? 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের দিন' : 'Use at least 6 characters',
    'no-role' => bn
        ? 'এই অ্যাকাউন্টের অনুমতি নেই বা বন্ধ করা হয়েছে'
        : 'This account has no access or is disabled',
    'network-request-failed' =>
      bn ? 'ইন্টারনেট সংযোগ নেই' : 'No internet connection',
    'too-many-requests' => bn
        ? 'অনেকবার চেষ্টা হয়েছে, একটু পরে আবার চেষ্টা করুন'
        : 'Too many attempts, try again later',
    'permission-denied' =>
      bn ? 'এই কাজের অনুমতি নেই' : 'You are not allowed to do this',
    _ => bn
        ? 'কিছু একটা সমস্যা হয়েছে, আবার চেষ্টা করুন'
        : 'Something went wrong, please try again',
  };
}
