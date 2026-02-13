import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_ppocrv5/flutter_ppocrv5.dart';
import 'package:flutter_ppocrv5/flutter_ppocrv5_platform_interface.dart';
import 'package:flutter_ppocrv5/flutter_ppocrv5_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockFlutterPpocrv5Platform
    with MockPlatformInterfaceMixin
    implements FlutterPpocrv5Platform {

  @override
  Future<bool> loadModel({int cpugpu = 0}) => Future.value(true);

  @override
  Future<List<OcrResult>> detectFromImage(
    Uint8List nv21Bytes, int width, int height, {int rotation = 0}
  ) => Future.value([]);

  @override
  Future<List<OcrResult>> detectFromFile(String filePath) => Future.value([]);

  @override
  Future<void> setTargetSize(int size) => Future.value();
}

void main() {
  final FlutterPpocrv5Platform initialPlatform = FlutterPpocrv5Platform.instance;

  test('$MethodChannelFlutterPpocrv5 is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelFlutterPpocrv5>());
  });

  test('loadModel', () async {
    FlutterPpocrv5 plugin = FlutterPpocrv5();
    MockFlutterPpocrv5Platform fakePlatform = MockFlutterPpocrv5Platform();
    FlutterPpocrv5Platform.instance = fakePlatform;

    expect(await plugin.loadModel(), true);
  });
}
