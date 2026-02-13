import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_ppocrv5/flutter_ppocrv5_method_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MethodChannelFlutterPpocrv5 platform = MethodChannelFlutterPpocrv5();
  const MethodChannel channel = MethodChannel('flutter_ppocrv5');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall methodCall) async {
        switch (methodCall.method) {
          case 'loadModel':
            return true;
          case 'detectFromImage':
            return <Map<String, dynamic>>[];
          case 'detectFromFile':
            return <Map<String, dynamic>>[];
          case 'setTargetSize':
            return null;
          default:
            return null;
        }
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('loadModel', () async {
    expect(await platform.loadModel(), true);
  });
}
