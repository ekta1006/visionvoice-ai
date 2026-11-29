import 'settings_controller.dart';
import 'ui_translations.dart';
import 'speak_for_me_screen.dart';
import 'live_captions_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'text_recognition_screen.dart';

class VoiceAssistantScreen extends StatefulWidget {
  const VoiceAssistantScreen({super.key, this.settings});
  final SettingsController? settings;

  @override
  State<VoiceAssistantScreen> createState() => _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends State<VoiceAssistantScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _controller = TextEditingController();

  bool _speechReady = false;
  bool _initializing = false;
  bool _listening = false;
  String _status = 'Ready';
  String _response = 'Try saying "help" or "open text recognition".';

  @override
  void initState() {
    super.initState();
    _setupVoice();
  }

  Future<void> _setupVoice() async {
    if (_initializing) return;
    _initializing = true;

    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);

      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          setState(() {
            _listening = status == 'listening';
            _status = status == 'listening'
                ? 'Listening...'
                : 'Ready';
          });
        },
        onError: (error) {
          if (!mounted) return;
          setState(() {
            _listening = false;
            _status = 'Microphone error: ${error.errorMsg}';
          });
        },
      );

      if (!mounted) return;

      setState(() {
        _speechReady = available;
        _status = available
            ? 'Microphone ready'
            : 'Speech recognition unavailable. You can type commands.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _status = 'Voice setup unavailable: $error';
      });
    } finally {
      _initializing = false;
    }
  }

  Future<void> _startListening() async {
    if (!_speechReady || _listening) return;

    try {
      await _tts.stop();

      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;

          setState(() {
            _controller.text = result.recognizedWords;
          });

          if (result.finalResult &&
              result.recognizedWords.trim().isNotEmpty) {
            _runCommand();
          }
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
        if (_listening) _status = 'Listening...';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _listening = false;
        _status = 'Could not start microphone: $error';
      });
    }
  }

  Future<void> _stopListening() async {
    try {
      await _speech.stop();
    } catch (_) {
      // Keep typed commands usable if microphone stopping fails.
    }

    if (!mounted) return;
    setState(() {
      _listening = false;
      _status = 'Listening stopped';
    });
  }

  Future<void> _speak(String message) async {
    try {
      if (message.trim().isEmpty) return;
      await _tts.speak(message);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _status = 'Speech output unavailable: $error';
      });
    }
  }

  Future<void> _runCommand() async {
    final command = _controller.text.trim().toLowerCase();

    if (command.isEmpty) {
      setState(() {
        _response = 'Please speak or type a command first.';
      });
      return;
    }

    if (_listening) {
      await _stopListening();
    }

    if (!mounted) return;

    String reply;
    bool openTextRecognition = false;
    bool openLiveCaptions = false;
    bool openSpeakForMe = false;

    if (command.contains('stop speaking') ||
        command.contains('be quiet')) {
      await _tts.stop();
      if (!mounted) return;
      setState(() {
        _response = 'Speech stopped.';
      });
      return;
    } else if (command.contains('open live captions')) {
      reply = 'Opening Live Captions.';
      openLiveCaptions = true;
    } else if (command.contains('open speak for me')) {
      reply = 'Opening Speak for Me.';
      openSpeakForMe = true;
    } else if (command.contains('open text recognition') ||
        command.contains('read text')) {
      reply = 'Opening Text Recognition.';
      openTextRecognition = true;
    } else if (command.contains('hello') ||
        command.contains('hi assistant')) {
      reply = 'Hello. I am the VisionVoice AI voice assistant.';
    } else if (command.contains('help') ||
        command.contains('what can you do')) {
      reply =
          'You can say hello, ask for the time, ask for the date, '
          'or say open text recognition, open live captions, or open speak for me.';
    } else if (command.contains('time')) {
      if (!mounted) return;
      final now = TimeOfDay.now();
      reply = 'The time is ${now.format(context)}.';
    } else if (command.contains('date') ||
        command.contains('today')) {
      final now = DateTime.now();
      reply = 'Today is ${now.day}/${now.month}/${now.year}.';
    } else {
      reply =
          'I do not recognize that command yet. '
          'Say help to hear the available commands.';
    }

    if (!mounted) return;

    setState(() {
      _response = reply;
    });

    if (!openLiveCaptions && !openSpeakForMe && !openTextRecognition) {
      await _speak(reply);
    }

    if (openLiveCaptions && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LiveCaptionsScreen(settings: widget.settings),
        ),
      );
    }

    if (openSpeakForMe && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SpeakForMeScreen(settings: widget.settings),
        ),
      );
    }

    if (openTextRecognition && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TextRecognitionScreen(settings: widget.settings),
        ),
      );
    }
  }

  @override
  void dispose() {
    _speech.cancel();
    _tts.stop();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(uiT('Voice Assistant', widget.settings)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Icon(
                _listening ? Icons.mic : Icons.record_voice_over,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(uiT(_status, widget.settings),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _controller,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: uiT('Voice or typed command', widget.settings),
                hintText: uiT('Example: open text recognition', widget.settings),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _speechReady && !_listening
                  ? _startListening
                  : null,
              icon: const Icon(Icons.mic),
              label: Text(uiT('Start Listening', widget.settings)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _listening ? _stopListening : null,
              icon: const Icon(Icons.stop),
              label: Text(uiT('Stop Listening', widget.settings)),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _runCommand,
              icon: const Icon(Icons.play_arrow),
              label: Text(uiT('Run Command', widget.settings)),
            ),
            const SizedBox(height: 24),
            Text(uiT('Assistant Response', widget.settings),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: SelectableText(
                  uiT(_response, widget.settings),
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _speak(_response),
              icon: const Icon(Icons.volume_up),
              label: Text(uiT('Read Response Aloud', widget.settings)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                await _tts.stop();
              },
              icon: const Icon(Icons.volume_off),
              label: Text(uiT('Stop Speaking', widget.settings)),
            ),
            const SizedBox(height: 24),
            Text(uiT('Available commands: hello, help, time, date, open text recognition, open live captions, open speak for me, stop speaking.', widget.settings),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}





