import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:tealense/models/dashboard_models.dart';
import 'package:tealense/models/history_models.dart';
import 'package:tealense/models/scan_models.dart';
import 'package:tealense/services/firestore_cleanup.dart';
import 'package:tealense/services/batch_photo_store.dart';

/// The scan history of the signed-in account, saved in Cloud Firestore:
/// users/{uid}/batches/{batchId}. Leaf photos are kept by [BatchPhotoStore].
///
/// The list updates by itself (also when offline) through a Firestore
/// listener, and every screen reads from here: History, Home, Suppliers.
class HistoryStore extends ChangeNotifier {
  HistoryStore._();

  static final HistoryStore instance = HistoryStore._();

  List<HistoryEntry> _entries = [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  String? _uid;
  final Map<String, Uint8List> _photoCache = {};

  /// False until the first answer from Firestore has arrived.
  bool loaded = false;

  /// Set when Firestore refuses or fails (for example the rules are not
  /// updated yet). Shown on the History screen to help with setup.
  String? syncError;

  /// Newest first.
  List<HistoryEntry> get entries => List.unmodifiable(_entries);

  int get totalScans => _entries.length;

  CollectionReference<Map<String, dynamic>>? get _batches {
    final uid = _uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('batches');
  }

  /// Start listening for this account's batches. Called after sign in.
  void start(String uid) {
    if (_uid == uid && _subscription != null) return;
    stop(notify: false);
    _uid = uid;
    _subscription = _batches!
        .orderBy('savedAtMs', descending: true)
        .snapshots()
        .listen(
      _onSnapshot,
      onError: (Object error) {
        debugPrint('History listener failed: $error');
        syncError = 'Could not load history: $error';
        loaded = true;
        notifyListeners();
      },
    );
  }

  /// Stop listening and clear everything. Called after sign out.
  void stop({bool notify = true}) {
    _subscription?.cancel();
    _subscription = null;
    _uid = null;
    _entries = [];
    _photoCache.clear();
    loaded = false;
    syncError = null;
    if (notify) notifyListeners();
  }

  void _onSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final list = <HistoryEntry>[];
    for (final doc in snapshot.docs) {
      final entry = HistoryEntry.fromMap(doc.id, doc.data());
      if (entry != null) list.add(entry);
    }
    _entries = list;
    loaded = true;
    syncError = null;
    notifyListeners();
  }

  void _reportWriteError(Object error) {
    debugPrint('Saving to Firestore failed: $error');
    syncError = 'Could not save to Firestore: $error';
    notifyListeners();
  }

  /// Saves a batch (and its leaf photo, if there is one). The new entry shows
  /// up straight away; saving continues in the background and works offline.
  HistoryEntry add(HistoryEntry entry, {String? photoPath}) {
    final uid = _uid;
    final ref = _batches?.doc();
    final saved = entry.copyWith(
      id: ref?.id ?? 'local-${DateTime.now().microsecondsSinceEpoch}',
      hasPhoto: photoPath != null && uid != null,
      savedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    _entries = [saved, ..._entries];
    notifyListeners();

    ref?.set(saved.toMap()).catchError(_reportWriteError);
    if (photoPath != null && uid != null) {
      BatchPhotoStore.save(uid, saved.id!, photoPath).catchError(
            (Object e) => _reportWriteError('photo: $e'),
      );
    }
    return saved;
  }

  /// Finds a saved entry from the details shown in a list row.
  HistoryEntry? find({
    required int number,
    required String supplier,
    required String time,
  }) {
    for (final e in _entries) {
      if (e.number == number && e.supplier == supplier && e.time == time) {
        return e;
      }
    }
    return null;
  }

  /// Changes the weight of a saved batch. Returns the updated entry.
  HistoryEntry updateWeight(HistoryEntry entry, int weightKg) {
    final index = _entries.indexWhere((e) => e.id == entry.id);
    if (index == -1) return entry;
    final updated = _entries[index].copyWith(weightKg: weightKg);
    _entries = [..._entries]..[index] = updated;
    notifyListeners();

    if (entry.id != null) {
      _batches?.doc(entry.id).update({'weightKg': weightKg}).catchError(
        _reportWriteError,
      );
    }
    return updated;
  }

  /// Batches whose grade a grader reviewed (confirmed or corrected) and that
  /// still have their photo. These are the trustworthy training examples.
  int get reviewedPhotoCount =>
      _entries.where((e) => e.isReviewed && e.hasPhoto).length;

  int get correctedCount => _entries.where((e) => e.isCorrected).length;

  /// The grader's decision on a saved batch's grade. Choosing the AI's own
  /// grade counts as "confirmed"; choosing another grade is a correction.
  /// Returns the updated entry.
  HistoryEntry setGrade(HistoryEntry entry, Grade grade) {
    final index = _entries.indexWhere((e) => e.id == entry.id);
    if (index == -1) return entry;
    final current = _entries[index];
    final ai = current.aiGrade ?? current.grade; // what the AI said
    final source = grade == ai ? 'confirmed' : 'corrected';
    final now = DateTime.now().millisecondsSinceEpoch;
    final updated = current.copyWith(
      grade: grade,
      aiGrade: ai,
      gradeSource: source,
      correctedAtMs: now,
    );
    _entries = [..._entries]..[index] = updated;
    notifyListeners();

    if (entry.id != null) {
      _batches?.doc(entry.id).update({
        'grade': grade.name,
        'aiGrade': ai.name,
        'gradeSource': source,
        'correctedAtMs': now,
      }).catchError(_reportWriteError);
    }
    return updated;
  }

  /// Deletes every saved batch of the account, with the photos.
  Future<void> clearAll() async {
    final uid = _uid;
    if (uid == null) return;
    await deleteAllBatches(uid);
    _photoCache.clear();
  }

  /// Deletes a saved batch and its photo.
  void remove(HistoryEntry entry) {
    final before = _entries.length;
    _entries = _entries.where((e) => e.id != entry.id).toList();
    if (_entries.length == before) return;
    notifyListeners();

    final id = entry.id;
    final uid = _uid;
    if (id == null || uid == null) return;
    _batches?.doc(id).delete().catchError(_reportWriteError);
    if (entry.hasPhoto) {
      _photoCache.remove(id);
      BatchPhotoStore.delete(uid, id).catchError(
            (Object e) => _reportWriteError('photo: $e'),
      );
    }
  }

  /// The saved leaf photo of a batch (a JPEG), or null.
  Future<Uint8List?> loadPhoto(HistoryEntry entry) async {
    final id = entry.id;
    final uid = _uid;
    if (id == null || uid == null || !entry.hasPhoto) return null;
    final cached = _photoCache[id];
    if (cached != null) return cached;
    try {
      final bytes = await BatchPhotoStore.load(uid, id);
      if (bytes != null) _photoCache[id] = bytes;
      return bytes;
    } catch (e) {
      debugPrint('Could not load the photo: $e');
      return null;
    }
  }

  /// The newest scans, in the form the Home "Recent activity" list uses.
  List<ScanBatch> recentBatches([int count = 5]) {
    return _entries
        .take(count)
        .map(
          (e) => ScanBatch(
        number: e.number,
        supplier: e.supplier,
        time: e.time,
        grade: e.grade,
        confidence: e.confidence,
      ),
    )
        .toList();
  }

  /// Numbers for the top of the Home screen, worked out from today's scans.
  DashboardStats todayStats() {
    final today = ScanDefaults.dateLabel();
    final list = _entries.where((e) => e.date == today).toList();
    if (list.isEmpty) {
      return const DashboardStats(
        scansToday: 0,
        avgConfidence: 0,
        highGradePercent: 0,
        highCount: 0,
        mediumCount: 0,
        lowRejectCount: 0,
      );
    }
    final high = list.where((e) => e.grade == Grade.high).length;
    final medium = list.where((e) => e.grade == Grade.medium).length;
    final confidenceSum = list.fold<int>(0, (sum, e) => sum + e.confidence);
    return DashboardStats(
      scansToday: list.length,
      avgConfidence: (confidenceSum / list.length).round(),
      highGradePercent: (high * 100 / list.length).round(),
      highCount: high,
      mediumCount: medium,
      lowRejectCount: list.length - high - medium,
    );
  }
}