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
  String tr(String english, String hindi, String marathi, String kannada) {
    switch (widget.settings?.selectedLanguage ?? 'English') {
      case 'Hindi':
        return hindi;
      case 'Marathi':
        return marathi;
      case 'Kannada':
        return kannada;
      default:
        return english;
    }
  }

  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _ready = false;
  bool _shouldListen = false;
  bool _starting = false;
  bool _initializingCaptions = false;
  bool _stoppingCaptions = false;
  String? _recognitionLocale;

  String _completedText = '';
  String _currentText = '';
  String _status = '';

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
        _status = tr(
  'Listening...',
  'सुन रहा है...',
  'ऐकत आहे...',
  'ಆಲಿಸಲಾಗುತ್ತಿದೆ...',
);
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
                _status = tr(
  'Restarting listening...',
  'फिर से सुनना शुरू हो रहा है...',
  'पुन्हा ऐकणे सुरू होत आहे...',
  'ಮತ್ತೆ ಆಲಿಸಲು ಪ್ರಾರಂಭಿಸಲಾಗುತ್ತಿದೆ...',
);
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

      // Try the selected language directly, as the Voice Assistant does.
// Browser locale lists may be incomplete.
_recognitionLocale = requestedLocale;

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
     _status = tr(
  'Captions stopped.',
  'कैप्शन बंद हो गए।',
  'उपशीर्षके थांबली.',
  'ಉಪಶೀರ್ಷಿಕೆಗಳನ್ನು ನಿಲ್ಲಿಸಲಾಗಿದೆ.',
);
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
      appBar: AppBar(
  title: Text(
    tr(
      'Live Captions',
      'लाइव कैप्शन',
      'थेट उपशीर्षके',
      'ನೇರ ಉಪಶೀರ್ಷಿಕೆಗಳು',
    ),
  ),
),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Icon(Icons.closed_caption, size: 60),
              const SizedBox(height: 16),
             Text(
  tr(
    'Live Speech-to-Text Captions',
    'बोली गई बातों के लाइव कैप्शन',
    'बोलण्याचे थेट मजकूर उपशीर्षक',
    'ಮಾತಿನ ನೇರ ಪಠ್ಯ ಉಪಶೀರ್ಷಿಕೆಗಳು',
  ),
  style: const TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
  ),
  textAlign: TextAlign.center,
),
              const SizedBox(height: 12),
              Text(
  _status.isEmpty
      ? tr(
          'Tap Start Captions to begin.',
          'शुरू करने के लिए कैप्शन शुरू करें दबाएँ।',
          'सुरू करण्यासाठी उपशीर्षके सुरू करा दाबा.',
          'ಪ್ರಾರಂಭಿಸಲು ಉಪಶೀರ್ಷಿಕೆಗಳನ್ನು ಪ್ರಾರಂಭಿಸಿ ಒತ್ತಿರಿ.',
        )
      : _status,
  textAlign: TextAlign.center,
),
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
    ? tr(
        'Recognized speech will appear here.',
        'पहचानी गई आवाज़ का टेक्स्ट यहाँ दिखाई देगा।',
        'ओळखलेल्या भाषणाचा मजकूर येथे दिसेल.',
        'ಗುರುತಿಸಲಾದ ಮಾತಿನ ಪಠ್ಯ ಇಲ್ಲಿ ಕಾಣಿಸುತ್ತದೆ.',
      )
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
      ? tr(
          'Stop Captions',
          'कैप्शन बंद करें',
          'उपशीर्षके थांबवा',
          'ಉಪಶೀರ್ಷಿಕೆಗಳನ್ನು ನಿಲ್ಲಿಸಿ',
        )
      : tr(
          'Start Captions',
          'कैप्शन शुरू करें',
          'उपशीर्षके सुरू करा',
          'ಉಪಶೀರ್ಷಿಕೆಗಳನ್ನು ಪ್ರಾರಂಭಿಸಿ',
        ),
),
              ),
            ],
          ),
        ),
      ),
    );
  }
}









