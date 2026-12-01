import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:tealense/models/dashboard_models.dart';
import 'package:tealense/state/history_store.dart';

/// Exports the photos a grader has reviewed, sorted into one folder per grade,
/// as a ZIP file. The folders use the same class names as the original
/// training dataset (High = "Healthy"), so the photos can be added to it for
/// retraining. A labels.csv lists what the AI said and what the grader decided.
class TrainingExport {
  TrainingExport._();

  /// The class folder name used in the training dataset.
  static String folderFor(Grade grade) => switch (grade) {
    Grade.high => 'Healthy',
    Grade.medium => 'Medium',
    Grade.low => 'Low',
    Grade.reject => 'Reject',
  };

  /// Wraps a value in quotes for the CSV file (quotes inside are doubled).
  static String _csv(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  /// Returns how many photos were exported, 0 if there was nothing to export,
  /// or null if the user cancelled the "Save as" window.
  static Future<int?> exportZip() async {
    final entries = HistoryStore.instance.entries
        .where((e) => e.id != null && e.hasPhoto && e.isReviewed)
        .toList();
    if (entries.isEmpty) return 0;

    final zip = _ZipWriter();
    final csv = StringBuffer(
      'file,final_label,ai_label,ai_confidence_percent,reviewed_as,supplier,date\n',
    );
    var count = 0;
    for (final e in entries) {
      final bytes = await HistoryStore.instance.loadPhoto(e);
      if (bytes == null) continue;
      final label = folderFor(e.grade);
      final path = 'images/$label/${e.id}.jpg';
      zip.add(path, bytes);
      csv.writeln(
        '$path,$label,${folderFor(e.predictedGrade)},${e.confidence},'
            '${e.gradeSource},${_csv(e.supplier)},${_csv(e.date)}',
      );
      count++;
    }
    if (count == 0) return 0;
    zip.add('labels.csv', Uint8List.fromList(utf8.encode(csv.toString())));

    final now = DateTime.now();
    final stamp =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final savedTo = await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(
        data: zip.build(),
        fileName: 'TeaLense-labelled-photos-$stamp.zip',
        mimeTypesFilter: const ['application/zip'],
      ),
    );
    return savedTo == null ? null : count;
  }
}

// ---------------------------------------------------------------------------
// A minimal ZIP writer (files are stored without compression, which is fine
// for JPEG photos that are already compressed).
// ---------------------------------------------------------------------------

class _ZipFile {
  _ZipFile(this.name, this.data);

  final String name;
  final Uint8List data;
}

final List<int> _crcTable = () {
  final table = List<int>.filled(256, 0);
  for (var n = 0; n < 256; n++) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1);
    }
    table[n] = c;
  }
  return table;
}();

int _crc32(Uint8List data) {
  var crc = 0xFFFFFFFF;
  for (final b in data) {
    crc = _crcTable[(crc ^ b) & 0xFF] ^ (crc >> 8);
  }
  return crc ^ 0xFFFFFFFF;
}

class _ZipWriter {
  final List<_ZipFile> _files = [];

  void add(String name, Uint8List data) => _files.add(_ZipFile(name, data));

  Uint8List build() {
    // 1 Jan 2026, 00:00 in the DOS date/time format ZIP uses.
    const dosDate = ((2026 - 1980) << 9) | (1 << 5) | 1;
    const dosTime = 0;

    final body = BytesBuilder();
    final directory = BytesBuilder();
    var offset = 0;

    for (final file in _files) {
      final name = utf8.encode(file.name);
      final size = file.data.length;
      final crc = _crc32(file.data);

      final local = ByteData(30)
        ..setUint32(0, 0x04034b50, Endian.little)
        ..setUint16(4, 20, Endian.little) // version needed
        ..setUint16(6, 0x0800, Endian.little) // UTF-8 file names
        ..setUint16(8, 0, Endian.little) // stored, no compression
        ..setUint16(10, dosTime, Endian.little)
        ..setUint16(12, dosDate, Endian.little)
        ..setUint32(14, crc, Endian.little)
        ..setUint32(18, size, Endian.little)
        ..setUint32(22, size, Endian.little)
        ..setUint16(26, name.length, Endian.little)
        ..setUint16(28, 0, Endian.little);
      body
        ..add(local.buffer.asUint8List())
        ..add(name)
        ..add(file.data);

      final entry = ByteData(46)
        ..setUint32(0, 0x02014b50, Endian.little)
        ..setUint16(4, 20, Endian.little) // version made by
        ..setUint16(6, 20, Endian.little) // version needed
        ..setUint16(8, 0x0800, Endian.little)
        ..setUint16(10, 0, Endian.little)
        ..setUint16(12, dosTime, Endian.little)
        ..setUint16(14, dosDate, Endian.little)
        ..setUint32(16, crc, Endian.little)
        ..setUint32(20, size, Endian.little)
        ..setUint32(24, size, Endian.little)
        ..setUint16(28, name.length, Endian.little)
        ..setUint16(30, 0, Endian.little) // extra field length
        ..setUint16(32, 0, Endian.little) // comment length
        ..setUint16(34, 0, Endian.little) // disk number
        ..setUint16(36, 0, Endian.little) // internal attributes
        ..setUint32(38, 0, Endian.little) // external attributes
        ..setUint32(42, offset, Endian.little); // where the file starts
      directory
        ..add(entry.buffer.asUint8List())
        ..add(name);

      offset += 30 + name.length + size;
    }

    final directoryBytes = directory.toBytes();
    final end = ByteData(22)
      ..setUint32(0, 0x06054b50, Endian.little)
      ..setUint16(4, 0, Endian.little)
      ..setUint16(6, 0, Endian.little)
      ..setUint16(8, _files.length, Endian.little)
      ..setUint16(10, _files.length, Endian.little)
      ..setUint32(12, directoryBytes.length, Endian.little)
      ..setUint32(16, offset, Endian.little)
      ..setUint16(20, 0, Endian.little);

    body
      ..add(directoryBytes)
      ..add(end.buffer.asUint8List());
    return body.toBytes();
  }
}