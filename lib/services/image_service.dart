import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:image_picker/image_picker.dart';

class PickedPhoto {
  final Uint8List bytes;
  final String base64; // small thumbnail stored inside the Firestore document
  final List<String> labels; // ML Kit labels, lower-case (on-device AI)
  const PickedPhoto(this.bytes, this.base64, this.labels);
}

/// Camera/gallery + on-device image labelling (Google ML Kit, no internet needed).
class ImageService {
  ImageService._();
  static final ImageService instance = ImageService._();

  final ImagePicker _picker = ImagePicker();

  Future<PickedPhoto?> pick(ImageSource source) async {
    final x = await _picker.pickImage(
      source: source,
      maxWidth: 480,
      maxHeight: 480,
      imageQuality: 45, // keeps the thumbnail around 20-50 KB
    );
    if (x == null) return null;
    final bytes = await x.readAsBytes();

    var labels = <String>[];
    ImageLabeler? labeler;
    try {
      labeler = ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.6));
      final res = await labeler.processImage(InputImage.fromFilePath(x.path));
      labels = res.map((l) => l.label.toLowerCase()).take(8).toList();
    } catch (e) {
      debugPrint('ML Kit labelling failed: $e');
    } finally {
      await labeler?.close();
    }
    return PickedPhoto(bytes, base64Encode(bytes), labels);
  }
}
