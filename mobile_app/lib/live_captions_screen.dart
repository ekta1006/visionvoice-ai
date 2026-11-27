import 'settings_controller.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class LiveCaptionsScreen extends StatefulWidget {
  const LiveCaptionsScreen({super.key, this.settings});
  final SettingsController? settings;

  @override
  State<LiveCaptionsScreen> createState() => _LiveCaptionsScreenState();
}

class _LiveCaptionsScreenState extends State<LiveCaptionsScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _ready = false;
  bool _shouldListen = false;
  bool _starting = false;
  bool _initializingCaptions = false;
  bool _stoppingCaptions = false;
  String? _recognitionLocale;

  String _completedText = '';
  String _currentText = '';
  String _status = 'Tap Start Captions to begin.';

  Timer? _restartTimer;

  String get _captions {
    if (_completedText.isEmpty) return _currentText;
    if (_currentText.isEmpty) return _completedText;
    return '$_completedText\n$_currentText';
  }

  void _saveCurrentText() {
    final text = _currentText.trim();
    if (text.isEmpty) return;

    final lastLine = _completedText.split('\n').last.trim();

    if (text == lastLine) {
      _currentText = '';
      return;
    }

    _completedText = _completedText.isEmpty
        ? text
        : '$_completedText\n$text';

    _currentText = '';
  }

  void _scheduleRestart() {
    if (!_shouldListen || !mounted) return;

    _restartTimer?.cancel();
    _restartTimer = Timer(const Duration(milliseconds: 2500), () {
      if (!mounted || !_shouldListen) return;

      if (_starting) {
        _scheduleRestart();
        return;
      }

      _listenAgain();
    });
  }

  Future<void> _listenAgain() async {
    if (!_shouldListen || !mounted || _starting) return;

    _starting = true;

    try {
      if (_speech.isListening) {
        _scheduleRestart();
        return;
      }

      await _speech.stop();

      if (!_shouldListen || !mounted) return;

      await _speech.listen(
        onResult: (result) {
          if (!mounted || !_shouldListen) return;

          setState(() {
            _currentText = result.recognizedWords;
          });
        },
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          localeId: _recognitionLocale,
        ),
      );

      if (!_shouldListen || !mounted) {
        await _speech.stop();
        return;
      }

      setState(() {
        _status = 'Listening...';
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _shouldListen = false;
          _status = 'Unable to start captions: $error';
        });
      }
    } finally {
      _starting = false;
    }
  }

  Future<void> _startCaptions() async {
    if (_shouldListen ||
        _initializingCaptions ||
        _stoppingCaptions ||
        _starting) {
      return;
    }

    _initializingCaptions = true;
    _shouldListen = true;
    _restartTimer?.cancel();

    try {
      if (!_ready) {
        _ready = await _speech.initialize(
          onStatus: (status) {
            if (!mounted || !_shouldListen) return;

            if (status == 'done' || status == 'notListening') {
              setState(() {
                _saveCurrentText();
                _status = 'Restarting listening...';
              });

              _scheduleRestart();
            }
          },
          onError: (error) {
            if (!mounted || !_shouldListen) return;

            if (error.permanent) {
              _restartTimer?.cancel();
              setState(() {
                _saveCurrentText();
                _shouldListen = false;
                _status =
                    'Speech recognition error: ${error.errorMsg}';
              });
            } else {
              setState(() {
                _saveCurrentText();
                _status = 'Restarting listening...';
              });

              _scheduleRestart();
            }
          },
        );
      }

      if (!_ready) {
        _shouldListen = false;

        if (mounted) {
          setState(() {
            _status =
                'Speech recognition is unavailable or permission was denied.';
          });
        }
        return;
      }

      if (!mounted || !_shouldListen) return;

      final selectedLanguage =
          widget.settings?.selectedLanguage ?? 'English';

      final requestedLocale = switch (selectedLanguage) {
        'English' => 'en_US',
        'Hindi' => 'hi_IN',
        'Marathi' => 'mr_IN',
        _ => null,
      };

      if (requestedLocale == null) {
        _shouldListen = false;
        if (!mounted) return;
        setState(() {
          _status =
              'Live captions are not configured for $selectedLanguage.';
        });
        return;
      }

      final locales = await _speech.locales();

      if (!mounted || !_shouldListen) return;

      final matchingLocales = locales.where((locale) {
        final normalized = locale.localeId.replaceAll('-', '_');
        return normalized.toLowerCase() ==
            requestedLocale.toLowerCase();
      }).toList();

      if (matchingLocales.isEmpty) {
        _shouldListen = false;
        setState(() {
          _status =
              '$selectedLanguage speech recognition is unavailable '
              'on this device.';
        });
        return;
      }

      _recognitionLocale = matchingLocales.first.localeId;

      await _listenAgain();
    } catch (error) {
      _shouldListen = false;

      if (mounted) {
        setState(() {
          _status = 'Unable to start captions: $error';
        });
      }
    } finally {
      _initializingCaptions = false;
    }
  }

  Future<void> _stopCaptions() async {
    if (_stoppingCaptions) return;

    _stoppingCaptions = true;
    _shouldListen = false;
    _restartTimer?.cancel();

    try {
      await _speech.stop();
    } finally {
      _stoppingCaptions = false;
    }

    if (!mounted) return;

    setState(() {
      _saveCurrentText();
      _status = 'Captions stopped.';
    });
  }

  @override
  void dispose() {
    _shouldListen = false;
    _restartTimer?.cancel();
    _speech.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Live Captions')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Icon(Icons.closed_caption, size: 60),
              const SizedBox(height: 16),
              const Text(
                'Live Speech-to-Text Captions',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(_status, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      _captions.isEmpty
                          ? 'Recognized speech will appear here.'
                          : _captions,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed:
                    _shouldListen ? _stopCaptions : _startCaptions,
                icon: Icon(
                  _shouldListen ? Icons.stop : Icons.mic,
                ),
                label: Text(
                  _shouldListen
                      ? 'Stop Captions'
                      : 'Start Captions',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}









