import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class Prediction {
  final String label;
  final double confidence; // 0..1
  const Prediction(this.label, this.confidence);
}

/// On-device plant disease classifier using the bundled TFLite model.
/// Model expects: [1, 224, 224, 3] float32, RGB, normalized to 0..1.
class DiseaseClassifier {
  DiseaseClassifier._(this._interpreter, this._labels);

  final Interpreter _interpreter;
  final List<String> _labels;

  static const int _inputSize = 224;

  static Future<DiseaseClassifier> create() async {
    final interpreter = await Interpreter.fromAsset('assets/ml/smart_spice_model.tflite');
    final labelsRaw = await rootBundle.loadString('assets/ml/labels.txt');
    final labels = labelsRaw
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return DiseaseClassifier._(interpreter, labels);
  }

  /// Runs inference on image bytes (jpg/png).
  /// Returns top-K predictions sorted by confidence desc.
  Future<List<Prediction>> predict(Uint8List imageBytes, {int topK = 3}) async {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw Exception('Could not decode image.');
    }

    // Center-crop to square then resize to 224.
    final square = _centerCropSquare(decoded);
    final resized = img.copyResize(square, width: _inputSize, height: _inputSize);

    // Build input tensor: [1, 224, 224, 3] float32
    final input = Float32List(_inputSize * _inputSize * 3);
    var i = 0;
    for (var y = 0; y < _inputSize; y++) {
      for (var x = 0; x < _inputSize; x++) {
        final pixel = resized.getPixel(x, y);
        // image package v4+ returns a Pixel object with r/g/b channels.
        final r = (pixel.r.toDouble()) / 255.0;
        final g = (pixel.g.toDouble()) / 255.0;
        final b = (pixel.b.toDouble()) / 255.0;
        input[i++] = r;
        input[i++] = g;
        input[i++] = b;
      }
    }

    final inputTensor = input.reshape([1, _inputSize, _inputSize, 3]);

    // Output: [1, numClasses]
    final outputShape = _interpreter.getOutputTensor(0).shape;
    final numClasses = outputShape.last;
    final output = List.generate(1, (_) => List.filled(numClasses, 0.0));

    _interpreter.run(inputTensor, output);

    final probs = output[0].cast<double>();
    final pairs = <Prediction>[];
    for (var idx = 0; idx < math.min(_labels.length, probs.length); idx++) {
      pairs.add(Prediction(_labels[idx], probs[idx]));
    }
    pairs.sort((a, b) => b.confidence.compareTo(a.confidence));
    return pairs.take(topK).toList();
  }

  img.Image _centerCropSquare(img.Image src) {
    final size = math.min(src.width, src.height);
    final x0 = ((src.width - size) / 2).round();
    final y0 = ((src.height - size) / 2).round();
    return img.copyCrop(src, x: x0, y: y0, width: size, height: size);
  }

  void close() {
    _interpreter.close();
  }
}
