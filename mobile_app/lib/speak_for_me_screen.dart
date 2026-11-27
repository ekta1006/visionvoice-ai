import 'dashboard_translations.dart';
import 'settings_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_tts/flutter_tts.dart';

class SpeakForMeScreen extends StatefulWidget {
  const SpeakForMeScreen({super.key, this.settings});
  final SettingsController? settings;

  @override
  State<SpeakForMeScreen> createState() => _SpeakForMeScreenState();
}

class _SpeakForMeScreenState extends State<SpeakForMeScreen> {
  final TextEditingController _controller = TextEditingController();
  final FlutterTts _tts = FlutterTts();

  String _status = 'Type a message and press Speak.';
  bool _speaking = false;
  bool _stopRequested = false;

  @override
  void initState() {
    super.initState();

    _tts.setStartHandler(() {
      if (mounted) {
        setState(() {
          _speaking = true;
          _status = 'Speaking...';
        });
      }
    });

    _tts.setCompletionHandler(() {
      if (mounted) {
        setState(() {
          _speaking = false;
          _status = 'Finished speaking.';
        });
      }
    });

    _tts.setErrorHandler((message) {
      if (mounted) {
        setState(() {
          _speaking = false;
          _status = _stopRequested || message.toString().toLowerCase().contains('interrupt')
              ? 'Speech stopped.'
              : 'Speech error: $message';
        });
      }
    });
  }

  Future<void> _speak() async {
    final message = _controller.text.trim();

    if (message.isEmpty) {
      setState(() {
        _status = 'Please type a message first.';
      });
      return;
    }

    try {
      _stopRequested = false;
      await _tts.stop();
      final selectedLanguage =
          widget.settings?.selectedLanguage ?? 'English';

      final languageCode = switch (selectedLanguage) {
        'English' => 'en-US',
        'Hindi' => 'hi-IN',
        'Marathi' => 'mr-IN',
        _ => null,
      };

      if (languageCode == null) {
        if (!mounted) return;
        setState(() {
          _status =
              'Speech is not configured for $selectedLanguage.';
        });
        return;
      }

      final available =
          await _tts.isLanguageAvailable(languageCode);

      if (!mounted) return;

      if (available != true && available != 1) {
        setState(() {
          _status =
              '$selectedLanguage speech is unavailable on this device.';
        });
        return;
      }

      await _tts.setLanguage(languageCode);
      await _tts.setSpeechRate(0.5);
      await _tts.speak(message);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _speaking = false;
        _status = 'Unable to speak: $error';
      });
    }
  }

  Future<void> _stop() async {
    _stopRequested = true;
    await _tts.stop();

    if (!mounted) return;
    setState(() {
      _speaking = false;
      _status = 'Speech stopped.';
    });
  }

  @override
  void dispose() {
    _tts.stop();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;

    return ListenableBuilder(
      listenable: settings ?? _fallbackSettings,
      builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(
          _tr('Speak for Me'),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.record_voice_over, size: 60),
              const SizedBox(height: 16),
              Text(
                _tr('Type what you want to say'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _controller,
                maxLines: 5,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  hintText: _tr('Enter your message here...'),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _translateStatus(_status),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _speaking ? null : _speak,
                icon: const Icon(Icons.volume_up),
                label: Text(_tr('Speak')),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _stop,
                icon: const Icon(Icons.stop),
                label: Text(_tr('Stop')),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }

  String _tr(String text) {
    return DashboardTranslations.translate(
      text,
      widget.settings?.selectedLanguage ?? 'English',
    );
  }

  String _translateStatus(String status) {
    if (status.startsWith('Speech error: ')) {
      return '${_tr('Speech error: ')}${status.substring(14)}';
    }
    if (status.startsWith('Unable to speak: ')) {
      return '${_tr('Unable to speak: ')}${status.substring(17)}';
    }
    return _tr(status);
  }
}

final SettingsController _fallbackSettings = SettingsController();





