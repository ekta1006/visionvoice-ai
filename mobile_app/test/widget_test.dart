import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visionvoice_ai/main.dart';
import 'package:visionvoice_ai/settings_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('VisionVoice AI dashboard test', (tester) async {
    SharedPreferences.setMockInitialValues({});

    final settings = SettingsController();
    await settings.load();

    await tester.pumpWidget(VisionVoiceApp(settings: settings));

    expect(find.text('VisionVoice AI'), findsOneWidget);
    expect(find.text('Object Detection'), findsOneWidget);
  });
}
