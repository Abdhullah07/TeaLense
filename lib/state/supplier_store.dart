import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:tealense/models/supplier_models.dart';

/// The factory's supplier list, saved in Cloud Firestore under the signed-in
/// account: users/{uid}/suppliers/{supplierId}.
///
/// The list updates by itself (also when offline) through a Firestore
/// listener, so the Suppliers screen and the supplier picker always agree.
class SupplierStore extends ChangeNotifier {
  SupplierStore._();

  static final SupplierStore instance = SupplierStore._();

  List<Supplier> _suppliers = [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  String? _uid;

  /// Set when Firestore refuses or fails (for example the rules are not
  /// updated yet). Shown on the Suppliers screen to help with setup.
  String? syncError;

  List<Supplier> get suppliers => List.unmodifiable(_suppliers);

  CollectionReference<Map<String, dynamic>>? get _collection {
    final uid = _uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('suppliers');
  }

  /// Start listening for this account's suppliers. Called after sign in.
  void start(String uid) {
    if (_uid == uid && _subscription != null) return;
    stop(notify: false);
    _uid = uid;
    _subscription = _collection!.snapshots().listen(
      _onSnapshot,
      onError: (Object error) {
        debugPrint('Suppliers listener failed: $error');
        syncError = 'Could not load suppliers: $error';
        notifyListeners();
      },
    );
  }

  /// Stop listening and clear the list. Called after sign out.
  void stop({bool notify = true}) {
    _subscription?.cancel();
    _subscription = null;
    _uid = null;
    _suppliers = [];
    syncError = null;
    if (notify) notifyListeners();
  }

  void _onSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final list = <Supplier>[];
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final name = (data['name'] as String?)?.trim() ?? '';
      if (name.isEmpty) continue;
      list.add(Supplier(
        id: doc.id,
        name: name,
        phone: (data['phone'] as String?) ?? '',
        location: (data['location'] as String?) ?? '',
      ));
    }
    _suppliers = _sorted(list);
    syncError = null;
    notifyListeners();
  }

  List<Supplier> _sorted(List<Supplier> list) =>
      list..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  bool nameExists(String name) {
    final key = name.trim().toLowerCase();
    return _suppliers.any((s) => s.name.trim().toLowerCase() == key);
  }

  void _reportWriteError(Object error) {
    debugPrint('Saving the supplier failed: $error');
    syncError = 'Could not save to Firestore: $error';
    notifyListeners();
  }

  /// Adds a supplier and returns it straight away (the save continues in the
  /// background, and works offline too).
  Supplier add({
    required String name,
    required String phone,
    required String location,
  }) {
    final ref = _collection?.doc();
    final supplier = Supplier(
      id: ref?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      phone: phone.trim(),
      location: location.trim(),
    );
    _suppliers = _sorted([..._suppliers, supplier]);
    notifyListeners();

    ref?.set({
      'name': supplier.name,
      'phone': supplier.phone,
      'location': supplier.location,
      'createdAt': FieldValue.serverTimestamp(),
    }).catchError(_reportWriteError);
    return supplier;
  }

  /// Changes the phone number and location. The name stays the same, because
  /// saved batches are linked to the supplier by name.
  Supplier update(Supplier supplier, {String? phone, String? location}) {
    final updated = supplier.copyWith(
      phone: phone?.trim(),
      location: location?.trim(),
    );
    _suppliers = _sorted([
      for (final s in _suppliers) s.id == supplier.id ? updated : s,
    ]);
    notifyListeners();

    _collection?.doc(supplier.id).update({
      'phone': updated.phone,
      'location': updated.location,
    }).catchError(_reportWriteError);
    return updated;
  }

  void remove(Supplier supplier) {
    _suppliers = _suppliers.where((s) => s.id != supplier.id).toList();
    notifyListeners();
    _collection?.doc(supplier.id).delete().catchError(_reportWriteError);
  }
}