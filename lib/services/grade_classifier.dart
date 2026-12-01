import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_litert/flutter_litert.dart';
import 'package:image/image.dart' as img;
import 'package:tealense/models/dashboard_models.dart';

/// An error with a message that is safe to show to the user.
class ClassifierException implements Exception {
  const ClassifierException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// What the model predicted for one photo.
class GradePrediction {
  const GradePrediction({
    required this.probabilities,
    required this.inferenceMs,
  });

  /// One probability per class, in the MODEL's output order:
  /// 0 = High (Healthy in the dataset), 1 = Low, 2 = Medium, 3 = Reject.
  final List<double> probabilities;

  /// How long the model itself took, in milliseconds (for testing).
  final int inferenceMs;

  int get topIndex {
    var best = 0;
    for (var i = 1; i < probabilities.length; i++) {
      if (probabilities[i] > probabilities[best]) best = i;
    }
    return best;
  }

  Grade get grade => GradeClassifier.grades[topIndex];

  /// 0.0 - 1.0
  double get confidence => probabilities[topIndex];

  /// 0 - 100, rounded.
  int get confidencePercent => (confidence * 100).round().clamp(0, 100).toInt();
}

/// Runs the TeaLense MobileNetV2 grading model on the phone.
///
/// The converted model takes an RGB image of 224 x 224 pixels with values
/// 0-255, does the normalisation itself, and returns softmax probabilities.
/// The work (decoding, resizing, running the model) happens in a background
/// isolate so the screen never freezes.
class GradeClassifier {
  GradeClassifier._();

  static final GradeClassifier instance = GradeClassifier._();

  static const modelAsset = 'assets/model/tealense_model.tflite';
  static const inputSize = 224;

  /// The model's output order, confirmed from the training code.
  /// Index 0 is "Healthy" in the dataset, which the app calls High.
  static const grades = [Grade.high, Grade.low, Grade.medium, Grade.reject];

  Uint8List? _modelBytes;

  Future<GradePrediction> classify(String imagePath) async {
    // 1. Read the photo.
    final Uint8List imageBytes;
    try {
      imageBytes = await File(imagePath).readAsBytes();
    } on FileSystemException {
      throw const ClassifierException(
        'The photo could not be opened. Please take or choose it again.',
      );
    }

    // 2. Load the model file from the app's assets (once).
    if (_modelBytes == null) {
      try {
        final data = await rootBundle.load(modelAsset);
        _modelBytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
      } catch (e) {
        debugPrint('Could not load $modelAsset: $e');
        throw const ClassifierException(
          'The AI model file is missing from the app. '
              'Check that it is listed under assets in pubspec.yaml.',
        );
      }
    }
    final modelBytes = _modelBytes!;

    // 3. Decode, resize and run the model in the background.
    final _InferenceOutput output;
    try {
      output = await Isolate.run(() => _runInference(modelBytes, imageBytes));
    } catch (e) {
      debugPrint('Inference isolate failed: $e');
      throw const ClassifierException(
        'The AI model could not run on this phone. Please try again.',
      );
    }

    if (output.error != null) throw ClassifierException(output.error!);

    // Printed in the Run tab. Use these numbers to compare with the PyTorch
    // model on the same photo (order: High, Low, Medium, Reject).
    final fileName = imagePath.split('/').last;
    final numbers = output.probabilities!
        .map((p) => p.toStringAsFixed(4))
        .toList();
    debugPrint(
      'TeaLense prediction for $fileName: $numbers in ${output.milliseconds} ms',
    );
    return GradePrediction(
      probabilities: output.probabilities!,
      inferenceMs: output.milliseconds,
    );
  }
}

class _InferenceOutput {
  const _InferenceOutput.success(this.probabilities, this.milliseconds)
      : error = null;
  const _InferenceOutput.failure(this.error)
      : probabilities = null,
        milliseconds = 0;

  final List<double>? probabilities;
  final int milliseconds;
  final String? error;
}

/// Runs in a background isolate. Must not use anything from the UI.
_InferenceOutput _runInference(Uint8List modelBytes, Uint8List imageBytes) {
  const size = GradeClassifier.inputSize;
  Interpreter? interpreter;
  try {
    // --- Photo -> 224 x 224 RGB -------------------------------------------
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      return const _InferenceOutput.failure(
        'This file could not be read as an image. Use a JPG or PNG photo.',
      );
    }
    if (decoded.width < 64 || decoded.height < 64) {
      return const _InferenceOutput.failure(
        'The photo is too small to grade. Please use a larger photo.',
      );
    }
    // Phone photos can be stored rotated; apply the rotation first.
    final upright = img.bakeOrientation(decoded);
    final resized = img.copyResize(
      upright,
      width: size,
      height: size,
      interpolation: img.Interpolation.average,
    );

    // --- Load the model ----------------------------------------------------
    interpreter = Interpreter.fromBuffer(modelBytes);
    final inputShape = interpreter.getInputTensor(0).shape;
    final outputShape = interpreter.getOutputTensor(0).shape;
    final isNhwc = listEquals(inputShape, [1, size, size, 3]);
    final isNchw = listEquals(inputShape, [1, 3, size, size]);
    if (!isNhwc && !isNchw) {
      return _InferenceOutput.failure(
        'Unexpected model input shape $inputShape. '
            'Expected [1, 224, 224, 3].',
      );
    }
    if (outputShape.isEmpty || outputShape.last != 4) {
      return _InferenceOutput.failure(
        'Unexpected model output shape $outputShape. Expected 4 classes.',
      );
    }

    // --- Fill the input: RGB values 0..255 as float32 -----------------------
    final input = Float32List(size * size * 3);
    const plane = size * size;
    var i = 0;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final p = resized.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();
        if (isNhwc) {
          input[i++] = r;
          input[i++] = g;
          input[i++] = b;
        } else {
          final index = y * size + x;
          input[index] = r;
          input[plane + index] = g;
          input[2 * plane + index] = b;
        }
      }
    }

    // --- Run ---------------------------------------------------------------
    final output = [List<double>.filled(4, 0.0)];
    final stopwatch = Stopwatch()..start();
    interpreter.run(input.buffer.asUint8List(), output);
    stopwatch.stop();

    var probabilities = List<double>.from(output[0]);
    if (probabilities.any((p) => p.isNaN || p.isInfinite)) {
      return const _InferenceOutput.failure(
        'The model returned an invalid result. Please try another photo.',
      );
    }
    // The model already applies softmax. If it ever returns raw scores,
    // convert them so the numbers are still valid probabilities.
    final sum = probabilities.fold<double>(0, (a, b) => a + b);
    final looksLikeProbabilities =
        probabilities.every((p) => p >= 0 && p <= 1) && (sum - 1).abs() < 0.05;
    if (!looksLikeProbabilities) probabilities = _softmax(probabilities);

    return _InferenceOutput.success(
      probabilities,
      stopwatch.elapsedMilliseconds,
    );
  } catch (e) {
    debugPrint('Model run failed: $e');
    return _InferenceOutput.failure('The AI model failed to run: $e');
  } finally {
    interpreter?.close();
  }
}

List<double> _softmax(List<double> values) {
  final maxValue = values.reduce(math.max);
  final exps = values.map((v) => math.exp(v - maxValue)).toList();
  final total = exps.reduce((a, b) => a + b);
  return exps.map((e) => e / total).toList();
}