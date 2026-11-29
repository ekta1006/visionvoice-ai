import 'ui_translations.dart';
import 'settings_controller.dart';
import 'package:material_ui/material_ui.dart';

class AdditionalModuleScreen extends StatelessWidget {
  final String title;
  final SettingsController? settings;

  const AdditionalModuleScreen({
    super.key,
    required this.title,
    this.settings,
  });

  static const Map<String, String> descriptions = {
    'Object Detection':
        'Identify objects in images and understand your surroundings.',
    'Voice Assistant':
        'Use speech commands and receive spoken responses.',
    'Scene Description':
        'Understand what is happening in an image.',
    'Language Translation':
        'Translate text between different languages.',
    'Emergency Assistance':
        'Access important safety information and emergency support.',
  };

  static const Map<String, IconData> icons = {
    'Object Detection': Icons.visibility,
    'Voice Assistant': Icons.mic,
    'Scene Description': Icons.landscape,
    'Language Translation': Icons.translate,
    'Emergency Assistance': Icons.health_and_safety,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(uiT(title, settings))),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icons[title] ?? Icons.apps,
                  size: 80,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  uiT(title, settings),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                Text(
                  uiT(descriptions[title] ?? 'Module information', settings),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(Icons.construction, size: 32),
                        SizedBox(height: 12),
                        Text(uiT('Module interface ready', settings),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(uiT('AI functionality is not connected yet.', settings),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: Text(uiT('Back to Dashboard', settings)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
