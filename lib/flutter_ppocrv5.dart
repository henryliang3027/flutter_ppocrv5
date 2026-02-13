import 'dart:typed_data';

import 'flutter_ppocrv5_platform_interface.dart';

class OcrResult {
  final String text;
  final double confidence;
  final double x;
  final double y;
  final double width;
  final double height;
  final double angle;
  final int orientation;
  final List<double> corners;

  OcrResult({
    required this.text,
    required this.confidence,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.angle,
    required this.orientation,
    required this.corners,
  });

  factory OcrResult.fromMap(Map<dynamic, dynamic> map) {
    final cornersList = (map['corners'] as List?)?.cast<num>().map((e) => e.toDouble()).toList() ?? [];
    return OcrResult(
      text: map['text'] as String? ?? '',
      confidence: (map['confidence'] as num?)?.toDouble() ?? 0.0,
      x: (map['x'] as num?)?.toDouble() ?? 0.0,
      y: (map['y'] as num?)?.toDouble() ?? 0.0,
      width: (map['width'] as num?)?.toDouble() ?? 0.0,
      height: (map['height'] as num?)?.toDouble() ?? 0.0,
      angle: (map['angle'] as num?)?.toDouble() ?? 0.0,
      orientation: (map['orientation'] as int?) ?? 0,
      corners: cornersList,
    );
  }

  @override
  String toString() => 'OcrResult(text: "$text", confidence: ${confidence.toStringAsFixed(2)}, '
      'x: ${x.toStringAsFixed(1)}, y: ${y.toStringAsFixed(1)}, '
      'w: ${width.toStringAsFixed(1)}, h: ${height.toStringAsFixed(1)}, '
      'angle: ${angle.toStringAsFixed(1)})';
}

class FlutterPpocrv5 {
  /// Load the PPOCRv5 mobile model.
  /// [cpugpu]: 0=CPU, 1=GPU(Vulkan), 2=Turnip/Freedreno
  Future<bool> loadModel({int cpugpu = 0}) {
    return FlutterPpocrv5Platform.instance.loadModel(cpugpu: cpugpu);
  }

  /// Detect and recognize text from NV21 image bytes.
  /// [nv21Bytes]: raw NV21 byte data from camera
  /// [width], [height]: image dimensions
  /// [rotation]: camera sensor rotation (0, 90, 180, 270)
  Future<List<OcrResult>> detectFromImage(
    Uint8List nv21Bytes,
    int width,
    int height, {
    int rotation = 0,
  }) {
    return FlutterPpocrv5Platform.instance
        .detectFromImage(nv21Bytes, width, height, rotation: rotation);
  }

  /// Detect and recognize text from an image file path.
  Future<List<OcrResult>> detectFromFile(String filePath) {
    return FlutterPpocrv5Platform.instance.detectFromFile(filePath);
  }

  /// Set the target input size for detection (320~640).
  Future<void> setTargetSize(int size) {
    return FlutterPpocrv5Platform.instance.setTargetSize(size);
  }
}
