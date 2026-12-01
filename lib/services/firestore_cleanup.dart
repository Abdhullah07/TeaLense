import 'package:cloud_firestore/cloud_firestore.dart';

/// Helpers to delete data from Cloud Firestore. (The app can only delete
/// documents one by one, so these delete them in groups.)

/// Deletes every document in a small collection (for example suppliers).
Future<void> deleteCollection(
    CollectionReference<Map<String, dynamic>> collection,
    ) async {
  final db = FirebaseFirestore.instance;
  while (true) {
    final snapshot = await collection.limit(400).get();
    if (snapshot.docs.isEmpty) return;
    final batch = db.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}

/// Deletes every saved batch of an account together with its leaf photo.
/// (A photo has the same id as its batch, so photos are deleted by id without
/// being downloaded.)
Future<void> deleteAllBatches(String uid) async {
  final db = FirebaseFirestore.instance;
  final user = db.collection('users').doc(uid);
  final batches = user.collection('batches');
  final photos = user.collection('batch_photos');

  while (true) {
    final snapshot = await batches.limit(200).get();
    if (snapshot.docs.isEmpty) return;
    final write = db.batch();
    for (final doc in snapshot.docs) {
      write.delete(photos.doc(doc.id));
      write.delete(doc.reference);
    }
    await write.commit();
  }
}