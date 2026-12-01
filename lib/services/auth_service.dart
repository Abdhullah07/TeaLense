import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:tealense/services/firestore_cleanup.dart';
import 'package:tealense/state/history_store.dart';
import 'package:tealense/state/supplier_store.dart';

/// An error with a message that is safe to show to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Sign in, sign up and sign out with Firebase Authentication.
///
/// TeaLense uses usernames, but Firebase Authentication needs an email.
/// - By default the username is turned into a hidden email like
///   `ruwan@tealense.app`. The user never sees it.
/// - If the user adds a real RECOVERY EMAIL, that email is used instead, so
///   Firebase can send a "reset your password" message to it.
///
/// A public lookup document `usernames/{username}` holds the user's id (and
/// the recovery email, if there is one). It makes usernames unique and lets
/// "Forgot password" find where to send the reset link.
///
/// The username and factory name are also saved in Cloud Firestore
/// (collection `users`, document = the user's id) so they can be shown on the
/// Home screen after signing in again.
class AuthService extends ChangeNotifier {
  AuthService._();

  static final AuthService instance = AuthService._();

  static const _emailDomain = 'tealense.app';

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  String? _username;
  String? _factoryName;

  bool get isSignedIn => _auth.currentUser != null;

  /// The name shown in the greeting on the Home screen.
  String get username => _username ?? 'there';

  String get factoryName => _factoryName ?? 'Your Factory';

  String _email(String username) =>
      '${username.trim().toLowerCase()}@$_emailDomain';

  /// The real recovery email of the signed-in account, or null if there is
  /// none (the account uses the hidden email).
  String? get recoveryEmail {
    final email = _auth.currentUser?.email;
    if (email == null || email.endsWith('@$_emailDomain')) return null;
    return email;
  }

  /// "kamal@gmail.com" -> "k***@gmail.com"
  static String maskEmail(String email) {
    final at = email.indexOf('@');
    if (at <= 0) return email;
    return '${email[0]}***${email.substring(at)}';
  }

  /// The emails to try when signing in with a username: the recovery email
  /// (if the account has one) first, then the hidden email.
  Future<List<String>> _emailCandidates(String username) async {
    final lower = username.trim().toLowerCase();
    final hidden = _email(lower);
    try {
      final doc = await _db
          .collection('usernames')
          .doc(lower)
          .get()
          .timeout(const Duration(seconds: 8));
      final email = doc.data()?['email'] as String?;
      if (email != null && email.isNotEmpty && email != hidden) {
        return [email, hidden];
      }
    } catch (e) {
      debugPrint('Username lookup failed: $e');
    }
    return [hidden];
  }

  /// Call once when the app starts. If someone is already signed in
  /// (Firebase remembers them), this loads their username and factory name.
  Future<void> restore() async {
    final user = _auth.currentUser;
    if (user != null) await _loadProfile(user);
  }

  Future<void> signUp({
    required String factoryName,
    required String username,
    required String password,
    String? recoveryEmail,
  }) async {
    final name = username.trim();
    final lower = name.toLowerCase();
    final factory = factoryName.trim();
    final realEmail = (recoveryEmail ?? '').trim();
    final loginEmail = realEmail.isEmpty ? _email(lower) : realEmail;

    // 1. Is the username free?
    try {
      final taken = await _db
          .collection('usernames')
          .doc(lower)
          .get()
          .timeout(const Duration(seconds: 8));
      if (taken.exists) {
        throw const AuthFailure('That username is already taken. Try another one.');
      }
    } on AuthFailure {
      rethrow;
    } catch (e) {
      debugPrint('Username check failed: $e'); // carry on
    }

    try {
      // 2. Create the account.
      final credential = await _auth.createUserWithEmailAndPassword(
        email: loginEmail,
        password: password,
      );
      final user = credential.user!;
      await user.updateDisplayName(name);

      // 3. Claim the username (and publish the recovery email, if any, so
      //    "Forgot password" can find it).
      try {
        await _db.collection('usernames').doc(lower).set({
          'uid': user.uid,
          if (realEmail.isNotEmpty) 'email': realEmail,
        });
      } on FirebaseException catch (e) {
        // Refused: either someone else just took the username, or the
        // Firestore rules are not updated yet.
        debugPrint('Could not claim the username: $e');
        try {
          final existing = await _db.collection('usernames').doc(lower).get();
          if (existing.exists && existing.data()?['uid'] != user.uid) {
            await user.delete();
            throw const AuthFailure('That username is already taken. Try another one.');
          }
        } on AuthFailure {
          rethrow;
        } catch (_) {}
      }

      _username = name;
      _factoryName = factory;
      SupplierStore.instance.start(user.uid);
      HistoryStore.instance.start(user.uid);

      try {
        await _db.collection('users').doc(user.uid).set({
          'username': name,
          'factoryName': factory,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        // The account exists, so carry on. Most likely Firestore is not set
        // up yet (database not created, or the rules block writing).
        debugPrint('Could not save the user profile to Firestore: $e');
      }
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use' && realEmail.isNotEmpty) {
        throw const AuthFailure('That email is already used by another account.');
      }
      throw AuthFailure(_messageFor(e));
    } on AuthFailure {
      rethrow;
    } catch (e) {
      debugPrint('signUp failed: $e');
      throw const AuthFailure('Could not reach Firebase. Please try again.');
    }
  }

  Future<void> signIn({
    required String username,
    required String password,
  }) async {
    final candidates = await _emailCandidates(username);
    const wrongCodes = {'invalid-credential', 'user-not-found', 'wrong-password'};
    FirebaseAuthException? lastWrong;
    try {
      for (final email in candidates) {
        try {
          final credential = await _auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
          await _loadProfile(credential.user!);
          return;
        } on FirebaseAuthException catch (e) {
          if (!wrongCodes.contains(e.code)) throw AuthFailure(_messageFor(e));
          lastWrong = e; // try the next possible email
        }
      }
      throw AuthFailure(_messageFor(lastWrong!));
    } on AuthFailure {
      rethrow;
    } catch (e) {
      debugPrint('signIn failed: $e');
      throw const AuthFailure('Could not reach Firebase. Please try again.');
    }
  }

  /// "Forgot password": sends a reset link to the account's recovery email.
  /// Returns the masked email (for example k***@gmail.com), or null if the
  /// account has no recovery email.
  Future<String?> sendPasswordReset(String username) async {
    final lower = username.trim().toLowerCase();
    String? email;
    try {
      final doc = await _db
          .collection('usernames')
          .doc(lower)
          .get()
          .timeout(const Duration(seconds: 8));
      email = doc.data()?['email'] as String?;
    } catch (e) {
      debugPrint('Username lookup failed: $e');
      throw const AuthFailure(
        'Could not reach the server. Check your connection and try again.',
      );
    }
    if (email == null || email.isEmpty) return null;

    try {
      await _auth.sendPasswordResetEmail(email: email);
      return maskEmail(email);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_messageFor(e));
    } catch (e) {
      debugPrint('sendPasswordReset failed: $e');
      throw const AuthFailure('Could not send the email. Please try again.');
    }
  }

  /// Adds (or changes) the recovery email of the signed-in account. Firebase
  /// sends a confirmation link to the new address. Once it is opened, the
  /// account uses that email, and "Forgot password" works.
  Future<void> addRecoveryEmail({
    required String email,
    required String password,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw const AuthFailure('You are not signed in.');
    }
    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
      await user.verifyBeforeUpdateEmail(email.trim());

      // Publish the new email now. Opening the confirmation link can end the
      // current session, and after that this lookup is how sign in finds the
      // account (it tries this email first, then the hidden one).
      final name = (user.displayName ?? _username ?? '').trim().toLowerCase();
      if (name.isNotEmpty) {
        try {
          await _db
              .collection('usernames')
              .doc(name)
              .set({'uid': user.uid, 'email': email.trim()});
        } catch (e) {
          debugPrint('Could not publish the recovery email: $e');
        }
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw const AuthFailure('That email is already used by another account.');
      }
      if (e.code == 'invalid-email') {
        throw const AuthFailure('That email address is not valid.');
      }
      throw AuthFailure(_messageFor(e, duringPasswordCheck: true));
    } catch (e) {
      debugPrint('addRecoveryEmail failed: $e');
      throw const AuthFailure('Could not send the confirmation email. Try again.');
    }
  }

  /// Reloads the signed-in user from Firebase, for example after the recovery
  /// email was confirmed, so the new email shows up and the lookup document
  /// is updated.
  Future<void> refresh() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      await user.reload();
      final fresh = _auth.currentUser;
      if (fresh != null) await _syncUsernameDoc(fresh);
      notifyListeners();
    } catch (e) {
      debugPrint('Could not refresh the account: $e');
    }
  }

  /// Keeps the public lookup document in step with the account (also adds it
  /// for accounts created before it existed).
  Future<void> _syncUsernameDoc(User user) async {
    final name = (user.displayName ?? '').trim().toLowerCase();
    if (name.isEmpty) return;
    final email = user.email;
    final real = (email != null && email != _email(name)) ? email : null;
    try {
      final ref = _db.collection('usernames').doc(name);
      final snap = await ref.get();
      final data = snap.data();
      final wanted = {'uid': user.uid, if (real != null) 'email': real};
      if (data == null) {
        await ref.set(wanted);
      } else if (data['uid'] == user.uid && real != null && data['email'] != real) {
        // The recovery email was confirmed: record the real one.
        await ref.set(wanted);
      }
    } catch (e) {
      debugPrint('Could not sync the username lookup: $e');
    }
  }

  /// Changes the password. The current password is checked first, because
  /// Firebase asks for a recent sign in before changing something this
  /// important.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw const AuthFailure('You are not signed in.');
    }
    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_messageFor(e, duringPasswordCheck: true));
    } catch (e) {
      debugPrint('changePassword failed: $e');
      throw const AuthFailure('Could not change the password. Please try again.');
    }
  }

  /// Changes the factory name shown on every screen.
  Future<void> updateFactoryName(String name) async {
    final user = _auth.currentUser;
    final clean = name.trim();
    if (user == null || clean.isEmpty) return;
    try {
      await _db
          .collection('users')
          .doc(user.uid)
          .set({'factoryName': clean}, SetOptions(merge: true));
      _factoryName = clean;
      notifyListeners();
    } catch (e) {
      debugPrint('updateFactoryName failed: $e');
      throw const AuthFailure('Could not save the factory name. Try again.');
    }
  }

  /// Deletes the account for good: the password is checked, then all the
  /// account's data (suppliers, batches, photos, profile) and the sign in.
  Future<void> deleteAccount({required String password}) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw const AuthFailure('You are not signed in.');
    }
    final uid = user.uid;

    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_messageFor(e, duringPasswordCheck: true));
    }

    // Stop the live lists so they don't fight with the deletion.
    SupplierStore.instance.stop();
    HistoryStore.instance.stop();
    try {
      await deleteAllBatches(uid);
      await deleteCollection(
        _db.collection('users').doc(uid).collection('suppliers'),
      );
      await _db.collection('users').doc(uid).delete();
      final lower = (user.displayName ?? _username ?? '').trim().toLowerCase();
      if (lower.isNotEmpty) {
        await _db.collection('usernames').doc(lower).delete();
      }
      await user.delete();
    } on FirebaseAuthException catch (e) {
      SupplierStore.instance.start(uid);
      HistoryStore.instance.start(uid);
      throw AuthFailure(_messageFor(e));
    } catch (e) {
      debugPrint('deleteAccount failed: $e');
      SupplierStore.instance.start(uid);
      HistoryStore.instance.start(uid);
      throw const AuthFailure('Could not delete the account. Please try again.');
    }

    _username = null;
    _factoryName = null;
    notifyListeners();
  }

  Future<void> signOut() async {
    SupplierStore.instance.stop();
    HistoryStore.instance.stop();
    await _auth.signOut();
    _username = null;
    _factoryName = null;
    notifyListeners();
  }

  Future<void> _loadProfile(User user) async {
    // Start loading this account's suppliers and batch history.
    SupplierStore.instance.start(user.uid);
    HistoryStore.instance.start(user.uid);

    unawaited(_syncUsernameDoc(user));

    // The username is also stored on the Firebase user itself.
    _username = user.displayName ?? user.email?.split('@').first;
    try {
      final doc = await _db
          .collection('users')
          .doc(user.uid)
          .get()
          .timeout(const Duration(seconds: 8));
      final data = doc.data();
      if (data != null) {
        _username = (data['username'] as String?) ?? _username;
        _factoryName = data['factoryName'] as String?;
      }
    } catch (e) {
      debugPrint('Could not load the user profile from Firestore: $e');
    }
    notifyListeners();
  }

  String _messageFor(FirebaseAuthException e, {bool duringPasswordCheck = false}) {
    switch (e.code) {
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
        return duringPasswordCheck
            ? 'That password is not correct.'
            : 'Incorrect username or password.';
      case 'requires-recent-login':
        return 'For security, please sign out, sign in again, and retry.';
      case 'email-already-in-use':
        return 'That username is already taken. Try another one.';
      case 'weak-password':
        return 'Password is too weak. Use at least 8 characters.';
      case 'invalid-email':
        return 'That username has characters that are not allowed.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not turned on in the Firebase '
            'console (Authentication → Sign-in method).';
      default:
        return 'Something went wrong (${e.code}). Please try again.';
    }
  }
}