import 'package:flutter/services.dart';

import 'flutter_ppocrv5.dart';
import 'flutter_ppocrv5_platform_interface.dart';

class MethodChannelFlutterPpocrv5 extends FlutterPpocrv5Platform {
  final methodChannel = const MethodChannel('flutter_ppocrv5');

  @override
  Future<bool> loadModel({int cpugpu = 0}) async {
    final result = await methodChannel.invokeMethod<bool>(
      'loadModel',
      {'cpugpu': cpugpu},
    );
    return result ?? false;
  }

  @override
  Future<List<OcrResult>> detectFromImage(
    Uint8List nv21Bytes,
    int width,
    int height, {
    int rotation = 0,
  }) async {
    final result = await methodChannel.invokeMethod<List<dynamic>>(
      'detectFromImage',
      {
        'imageData': nv21Bytes,
        'width': width,
        'height': height,
        'rotation': rotation,
      },
    );
    if (result == null) return [];
    return result
        .cast<Map<dynamic, dynamic>>()
        .map((m) => OcrResult.fromMap(m))
        .toList();
  }

  @override
  Future<List<OcrResult>> detectFromFile(String filePath) async {
    final result = await methodChannel.invokeMethod<List<dynamic>>(
      'detectFromFile',
      {'filePath': filePath},
    );
    if (result == null) return [];
    return result
        .cast<Map<dynamic, dynamic>>()
        .map((m) => OcrResult.fromMap(m))
        .toList();
  }

  @override
  Future<void> setTargetSize(int size) async {
    await methodChannel.invokeMethod<void>(
      'setTargetSize',
      {'size': size},
    );
  }
}
