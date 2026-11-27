import 'settings_controller.dart';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter/semantics.dart';
import 'package:http/http.dart' as http;

class TranslationScreen extends StatefulWidget {
  const TranslationScreen({super.key, this.settings});
  final SettingsController? settings;

  @override
  State<TranslationScreen> createState() => _TranslationScreenState();
}

class _TranslationScreenState extends State<TranslationScreen> {
  final TextEditingController textController = TextEditingController();
  final FlutterTts _translationTts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _speechReady = false;
  bool _listening = false;
  String _microphoneStatus = 'Microphone not initialized';

  @override
  void initState() {
    super.initState();
    _initializeMicrophone();
  }

  Future<void> _initializeMicrophone() async {
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          setState(() {
            _listening = status == 'listening';
            _microphoneStatus =
                _listening ? 'Listening...' : 'Microphone ready';
          });
        },
        onError: (error) {
          if (!mounted) return;
          setState(() {
            _listening = false;
            _microphoneStatus = 'Microphone error: ${error.errorMsg}';
          });
        },
      );

      if (!mounted) return;
      setState(() {
        _speechReady = available;
        _microphoneStatus = available
            ? 'Microphone ready'
            : 'Speech recognition unavailable';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _microphoneStatus = 'Microphone setup failed: $error';
      });
    }
  }

  Future<void> _toggleMicrophone() async {
    if (_listening) {
      await _speech.stop();
      if (!mounted) return;
      setState(() {
        _listening = false;
        _microphoneStatus = 'Listening stopped';
      });
      return;
    }

    if (!_speechReady || isLoading) return;

    try {
      await _translationTts.stop();

      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;
          setState(() {
            textController.text = result.recognizedWords;
            textController.selection = TextSelection.collapsed(
              offset: textController.text.length,
            );
          });
        },
        listenOptions: stt.SpeechListenOptions(
          localeId: 'en_US',
          listenFor: const Duration(seconds: 20),
          pauseFor: const Duration(seconds: 3),
        ),
      );

      if (!mounted) return;
      setState(() {
        _listening = _speech.isListening;
        _microphoneStatus =
            _listening ? 'Listening...' : 'Microphone ready';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _listening = false;
        _microphoneStatus = 'Could not start microphone: $error';
      });
    }
  }
  Future<void> speakTranslation() async {
    if (translatedText.isEmpty) return;

    final languageCode = switch (targetLanguage) {
      'hi' => 'hi-IN',
      'mr' => 'mr-IN',
      _ => 'en-IN',
    };

    try {
      await _translationTts.stop();
      await _translationTts.setLanguage(languageCode);
      await _translationTts.setSpeechRate(0.45);
      await _translationTts.setVolume(1.0);
      await _translationTts.speak(translatedText);
    } catch (error) {
      debugPrint('Translation speech error: $error');
    }
  }

  static const Map<String, String> languages = {
    'en': 'English',
    'hi': 'Hindi',
    'mr': 'Marathi',
  };

  String sourceLanguage = 'auto';
  String targetLanguage = 'hi';
  String translatedText = '';
  String errorMessage = '';
  bool isLoading = false;

  Future<void> translate() async {
    final text = textController.text.trim();

    if (text.isEmpty) {
      setState(() {
        errorMessage = 'Please enter text to translate.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = '';
      translatedText = '';
    });

    try {
      final response = await http
          .post(
            Uri.parse('http://127.0.0.1:8000/translate'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'text': text,
              'source_language': sourceLanguage,
              'target_language': targetLanguage,
            }),
          )
          .timeout(const Duration(seconds: 30));

      final data = jsonDecode(utf8.decode(response.bodyBytes));

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          translatedText = data['translated_text'] ?? '';
        });

        if (translatedText.isNotEmpty) {
          SemanticsService.sendAnnouncement(
            View.of(context),
            'Translation result: $translatedText',
            TextDirection.ltr,
          );
        }
      } else {
        setState(() {
          errorMessage =
              data['detail']?.toString() ?? 'Translation failed.';
        });
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        errorMessage =
            'Cannot connect to translation service. Check the backend and internet connection.';
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Language Translation')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Enter text',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              maxLines: 5,
              maxLength: 3000,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Type or paste text here',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: isLoading || (!_speechReady && !_listening)
                  ? null
                  : _toggleMicrophone,
              icon: Icon(_listening ? Icons.mic_off : Icons.mic),
              label: Text(
                _listening ? 'Stop Listening' : 'Speak English',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _microphoneStatus,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: sourceLanguage,
              decoration: const InputDecoration(
                labelText: 'From',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(
                  value: 'auto',
                  child: Text('Detect automatically'),
                ),
                ...languages.entries.map(
                  (entry) => DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.value),
                  ),
                ),
              ],
              onChanged: isLoading
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => sourceLanguage = value);
                      }
                    },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: targetLanguage,
              decoration: const InputDecoration(
                labelText: 'To',
                border: OutlineInputBorder(),
              ),
              items: languages.entries.map(
                (entry) => DropdownMenuItem(
                  value: entry.key,
                  child: Text(entry.value),
                ),
              ).toList(),
              onChanged: isLoading
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => targetLanguage = value);
                      }
                    },
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: isLoading ? null : translate,
              icon: const Icon(Icons.translate),
              label: Text(
                isLoading ? 'Translating...' : 'Translate',
              ),
            ),
            if (isLoading) ...[
              const SizedBox(height: 20),
              const Center(child: CircularProgressIndicator()),
            ],
            if (errorMessage.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                errorMessage,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
            if (translatedText.isNotEmpty) ...[
              const SizedBox(height: 28),
              const Text(
                'Translation result',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: speakTranslation,
                icon: const Icon(Icons.volume_up),
                label: const Text('Speak Translation'),
              ),
              const SizedBox(height: 12),
              Semantics(
                excludeSemantics: true,
                attributedLabel: AttributedString(
                  translatedText,
                  attributes: [
                    LocaleStringAttribute(
                      range: TextRange(
                        start: 0,
                        end: translatedText.length,
                      ),
                      locale: Locale(targetLanguage, 'IN'),
                    ),
                  ],
                ),
                child: SelectableText(
                  translatedText,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}






