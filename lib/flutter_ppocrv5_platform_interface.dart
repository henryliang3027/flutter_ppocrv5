import 'dart:typed_data';

import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'flutter_ppocrv5.dart';
import 'flutter_ppocrv5_method_channel.dart';

abstract class FlutterPpocrv5Platform extends PlatformInterface {
  FlutterPpocrv5Platform() : super(token: _token);

  static final Object _token = Object();

  static FlutterPpocrv5Platform _instance = MethodChannelFlutterPpocrv5();

  static FlutterPpocrv5Platform get instance => _instance;

  static set instance(FlutterPpocrv5Platform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<bool> loadModel({int cpugpu = 0}) {
    throw UnimplementedError('loadModel() has not been implemented.');
  }

  Future<List<OcrResult>> detectFromImage(
    Uint8List nv21Bytes,
    int width,
    int height, {
    int rotation = 0,
  }) {
    throw UnimplementedError('detectFromImage() has not been implemented.');
  }

  Future<List<OcrResult>> detectFromFile(String filePath) {
    throw UnimplementedError('detectFromFile() has not been implemented.');
  }

  Future<void> setTargetSize(int size) {
    throw UnimplementedError('setTargetSize() has not been implemented.');
  }
}
