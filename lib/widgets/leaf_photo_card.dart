import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/models/batch_result.dart';
import 'package:tealense/state/history_store.dart';
import 'package:tealense/theme/app_colors.dart';

/// The leaf photo of a batch, shown on the result screen.
///
/// For a result that was just analyzed, the photo is on the phone. For a
/// saved batch, it is loaded from Firestore. Shows nothing if there is no
/// photo.
class LeafPhotoCard extends StatefulWidget {
  const LeafPhotoCard({super.key, required this.result});

  final BatchResult result;

  @override
  State<LeafPhotoCard> createState() => _LeafPhotoCardState();
}

class _LeafPhotoCardState extends State<LeafPhotoCard> {
  Future<Uint8List?>? _saved;

  @override
  void initState() {
    super.initState();
    final entry = widget.result.entry;
    if (widget.result.photoPath == null && entry != null && entry.hasPhoto) {
      _saved = HistoryStore.instance.loadPhoto(entry);
    }
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.result.photoPath;
    final Widget? picture;
    if (path != null) {
      picture = Image.file(File(path), fit: BoxFit.cover, cacheWidth: 900);
    } else if (_saved != null) {
      picture = FutureBuilder<Uint8List?>(
        future: _saved,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.iconGreen,
              ),
            );
          }
          final bytes = snapshot.data;
          if (bytes == null) {
            return Center(
              child: Text(
                'Photo not available',
                style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.muted),
              ),
            );
          }
          return Image.memory(bytes, fit: BoxFit.cover);
        },
      );
    } else {
      picture = null;
    }
    if (picture == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.divider),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: ColoredBox(color: AppColors.fieldFill, child: picture),
          ),
        ),
      ),
    );
  }
}