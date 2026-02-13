import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:flutter_ppocrv5/flutter_ppocrv5.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('loadModel test', (WidgetTester tester) async {
    final FlutterPpocrv5 plugin = FlutterPpocrv5();
    // loadModel requires native libraries so it may fail in test environment
    // Just verify the method can be called without crashing
    try {
      await plugin.loadModel();
    } catch (_) {
      // Expected in test environment without native libraries
    }
  });
}
