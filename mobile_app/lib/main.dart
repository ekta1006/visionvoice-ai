import 'speak_for_me_screen.dart';
import 'live_captions_screen.dart';
import 'object_detection_screen.dart';
import 'scene_description_screen.dart';
import 'emergency_assistance_screen.dart';
import 'voice_assistant_screen.dart';
import 'translation_screen.dart';
import 'additional_modules.dart';
import 'settings_controller.dart';
import 'dashboard_translations.dart';
import 'text_recognition_screen.dart';

import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final settings = SettingsController();
  await settings.load();

  runApp(VisionVoiceApp(settings: settings));
}

class VisionVoiceApp extends StatelessWidget {
  final SettingsController settings;

  const VisionVoiceApp({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, child) {
        final normalTheme = ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
        );

        final contrastTheme = ThemeData(
          colorScheme: const ColorScheme.light(
            primary: Colors.black,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: Colors.black,
          ),
          scaffoldBackgroundColor: Colors.white,
          useMaterial3: true,
        );

        return MaterialApp(
          title: 'VisionVoice AI',
          debugShowCheckedModeBanner: false,
          theme: settings.highContrast ? contrastTheme : normalTheme,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);

            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(settings.largeText ? 1.3 : 1.0),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: DashboardScreen(settings: settings),
        );
      },
    );
  }
}

class DashboardScreen extends StatelessWidget {
  final SettingsController settings;

  const DashboardScreen({super.key, required this.settings});

  static const List<ModuleInfo> modules = [
    ModuleInfo(
      title: 'Speak for Me',
      subtitle: 'Type messages and speak them aloud',
      icon: Icons.record_voice_over,
      description: 'Convert typed messages into spoken words.',
    ),
    ModuleInfo(
      title: 'Live Captions',
      subtitle: 'Convert speech into readable text',
      icon: Icons.closed_caption,
      description: 'Display recognized speech as text.',
    ),
    ModuleInfo(
      title: 'Object Detection',
      subtitle: 'Identify objects around you',
      icon: Icons.visibility,
      description:
          'Object detection will use the camera to identify '
          'objects in the surrounding environment.',
    ),
    ModuleInfo(
      title: 'Text Recognition',
      subtitle: 'Read printed text',
      icon: Icons.text_fields,
      description:
          'Text recognition will extract readable text '
          'from camera images.',
    ),
    ModuleInfo(
      title: 'Voice Assistant',
      subtitle: 'Interact using speech',
      icon: Icons.mic,
      description:
          'The voice assistant will support spoken '
          'commands and audio responses.',
    ),
    ModuleInfo(
      title: 'Scene Description',
      subtitle: 'Understand your surroundings',
      icon: Icons.landscape,
      description:
          'Scene description will summarize the '
          'environment captured by the camera.',
    ),
    ModuleInfo(
      title: 'Language Translation',
      subtitle: 'Translate text and speech',
      icon: Icons.translate,
      description:
          'Language translation will support '
          'multilingual communication.',
    ),
    ModuleInfo(
      title: 'Emergency Assistance',
      subtitle: 'Access important safety tools',
      icon: Icons.health_and_safety,
      description:
          'Emergency assistance will provide '
          'quick access to safety-related features.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('VisionVoice AI'),
        centerTitle: true,

        actions: [
          IconButton(
            tooltip: 'Accessibility settings',
            icon: const Icon(Icons.accessibility_new),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AccessibilityScreen(settings: settings),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Icon(
              Icons.remove_red_eye,
              size: 72,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              DashboardTranslations.translate('Welcome to VisionVoice AI', settings.selectedLanguage),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              DashboardTranslations.translate('Your AI-powered accessibility assistant', settings.selectedLanguage),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 28),
            ...modules.map(
              (module) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    titleTextStyle: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    leading: Icon(
                      module.icon,
                      size: 36,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: Semantics(
                      hint: 'Opens ${module.title}',
                      child: Text(
                        DashboardTranslations.translate(
                          module.title,
                          settings.selectedLanguage,
                        ),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    subtitle: Text(
                      DashboardTranslations.translate(
                        module.subtitle,
                        settings.selectedLanguage,
                      ),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) {
                            if (module.title == 'Live Captions') {
                              return LiveCaptionsScreen(settings: settings);
                            }
                            if (module.title == 'Speak for Me') {
                              return SpeakForMeScreen(settings: settings);
                            }
                            if (module.title == 'Text Recognition') {
                              return TextRecognitionScreen(settings: settings);
                            }
                            if (module.title == 'Scene Description') {
                              return SceneDescriptionScreen(settings: settings);
                            }
                            if (module.title == 'Language Translation') {
                              return TranslationScreen(settings: settings);
                            }
                            if (module.title == 'Voice Assistant') {
                              return VoiceAssistantScreen(settings: settings);
                            }
                            if (module.title == 'Emergency Assistance') {
                              return EmergencyAssistanceScreen(settings: settings);
                            }
                            if (module.title == 'Object Detection') {
  return ObjectDetectionScreen(settings: settings);
}
return AdditionalModuleScreen(title: module.title, settings: settings);
                          }
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ModuleInfo {
  final String title;
  final String subtitle;
  final IconData icon;
  final String description;

  const ModuleInfo({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.description,
  });
}

class ModuleScreen extends StatelessWidget {
  final ModuleInfo module;

  const ModuleScreen({super.key, required this.module});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(module.title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  module.icon,
                  size: 90,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  module.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  module.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17),
                ),
                const SizedBox(height: 24),
                Text(
                  'Feature development coming next.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: Text('Back to Dashboard'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AccessibilityScreen extends StatelessWidget {
  final SettingsController settings;

  const AccessibilityScreen({super.key, required this.settings});

  static const List<String> languages = [
    'English',
    'Assamese',
    'Bengali',
    'Bodo',
    'Dogri',
    'Gujarati',
    'Hindi',
    'Kannada',
    'Kashmiri',
    'Konkani',
    'Maithili',
    'Malayalam',
    'Manipuri',
    'Marathi',
    'Nepali',
    'Odia',
    'Punjabi',
    'Sanskrit',
    'Santali',
    'Sindhi',
    'Tamil',
    'Telugu',
    'Urdu',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, child) {
        return Scaffold(
          appBar: AppBar(title: Text(DashboardTranslations.translate('Accessibility Settings', settings.selectedLanguage))),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(DashboardTranslations.translate('Display Preferences', settings.selectedLanguage),
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SwitchListTile(
                title: Text(DashboardTranslations.translate('Large Text', settings.selectedLanguage)),
                subtitle: Text(DashboardTranslations.translate('Increase text size throughout the app', settings.selectedLanguage)),
                value: settings.largeText,
                onChanged: settings.setLargeText,
              ),
              SwitchListTile(
                title: Text(DashboardTranslations.translate('High Contrast', settings.selectedLanguage)),
                subtitle: Text(DashboardTranslations.translate('Use stronger color contrast', settings.selectedLanguage)),
                value: settings.highContrast,
                onChanged: settings.setHighContrast,
              ),
              SwitchListTile(
                title: Text(DashboardTranslations.translate('Voice Feedback', settings.selectedLanguage)),
                subtitle: Text(DashboardTranslations.translate('Save preference for spoken feedback', settings.selectedLanguage)),
                value: settings.voiceFeedback,
                onChanged: settings.setVoiceFeedback,
              ),
              const SizedBox(height: 24),
              Text(DashboardTranslations.translate('Preferred Language', settings.selectedLanguage),
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey(settings.selectedLanguage),
                initialValue: languages.contains(settings.selectedLanguage)
                    ? settings.selectedLanguage
                    : 'English',
                isExpanded: true,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: DashboardTranslations.translate('Select Language', settings.selectedLanguage),
                ),
                items: languages.map((language) {
                  return DropdownMenuItem<String>(
                    value: language,
                    child: Text(language),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    settings.setLanguage(value);
                  }
                },
              ),
              const SizedBox(height: 20),
              Text(
                  DashboardTranslations.translate(
                    'Preferences are saved automatically.',
                    settings.selectedLanguage,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}




















