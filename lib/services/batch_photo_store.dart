import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image/image.dart' as img;

/// Saves the leaf photo of each batch, so it can be viewed later.
///
/// The photo is shrunk to a small JPEG (about 100-250 KB) and kept in Cloud
/// Firestore at users/{uid}/batch_photos/{batchId}. This works on Firebase's
/// free plan. (Firebase Cloud Storage now needs a billing account, so it is
/// not used here. Only this file would change if you switch to it later.)
class BatchPhotoStore {
  BatchPhotoStore._();

  static CollectionReference<Map<String, dynamic>> _photos(String uid) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('batch_photos');

  /// Shrinks the photo at [path] and saves it for the batch.
  static Future<void> save(String uid, String batchId, String path) async {
    final bytes = await File(path).readAsBytes();
    final jpg = await Isolate.run(() => _compress(bytes));
    if (jpg == null) {
      throw Exception('The photo could not be prepared for saving.');
    }
    await _photos(uid).doc(batchId).set({
      'jpg': Blob(jpg),
      'sizeBytes': jpg.length,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// The saved photo (a JPEG), or null if there is none.
  static Future<Uint8List?> load(String uid, String batchId) async {
    final doc = await _photos(uid).doc(batchId).get();
    final blob = doc.data()?['jpg'];
    return blob is Blob ? blob.bytes : null;
  }

  static Future<void> delete(String uid, String batchId) =>
      _photos(uid).doc(batchId).delete();
}

/// Runs in a background isolate. A Firestore document can hold at most 1 MB,
/// so the photo is made small enough to fit comfortably.
Uint8List? _compress(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final upright = img.bakeOrientation(decoded);

  Uint8List encode(int longestSide, int quality) {
    final longest = math.max(upright.width, upright.height);
    final resized = longest > longestSide
        ? img.copyResize(
      upright,
      width: upright.width >= upright.height ? longestSide : null,
      height: upright.height > upright.width ? longestSide : null,
      interpolation: img.Interpolation.average,
    )
        : upright;
    return Uint8List.fromList(img.encodeJpg(resized, quality: quality));
  }

  var out = encode(800, 80);
  if (out.length > 800000) out = encode(640, 65);
  if (out.length > 800000) out = encode(480, 55);
  return out.length > 900000 ? null : out;
}