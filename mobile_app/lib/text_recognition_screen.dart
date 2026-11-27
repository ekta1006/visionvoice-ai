import 'settings_controller.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class TextRecognitionScreen extends StatefulWidget {
  const TextRecognitionScreen({super.key, this.settings});
  final SettingsController? settings;

  @override
  State<TextRecognitionScreen> createState() =>
      _TextRecognitionScreenState();
}

class _TextRecognitionScreenState
    extends State<TextRecognitionScreen> {
  final ImagePicker _picker = ImagePicker();
  final FlutterTts _flutterTts = FlutterTts();
  bool _isSpeaking = false;

  Uint8List? _imageBytes;
  String? _imageName;

  String _recognizedText = '';
  String? _errorMessage;

  bool _isProcessing = false;
  String _selectedLanguage = 'en';

final Map<String, String> _languages = {
  'en': 'English',
  'hi': 'Hindi',
  'mr': 'Marathi',
};


  Future<void> _chooseImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      await _flutterTts.stop();

      setState(() {
        _imageBytes = bytes;
        _imageName = image.name;
        _recognizedText = '';
        _errorMessage = null;
        _isSpeaking = false;
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to select image: $error'),
        ),
      );
    }
  }

  Future<void> _recognizeText() async {
    if (_imageBytes == null || _isProcessing) return;

    await _flutterTts.stop();

    setState(() {
      _isProcessing = true;
      _isSpeaking = false;
      _errorMessage = null;
      _recognizedText = '';
    });

    try {
     final request = http.MultipartRequest(
  'POST',
  Uri.parse('http://127.0.0.1:8000/recognize-text'),
);

// Send the selected language to the Python backend
request.fields['language'] = _selectedLanguage;

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          _imageBytes!,
          filename: _imageName ?? 'image.jpg',
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(minutes: 3),
      );

      final response = await http.Response.fromStream(
        streamedResponse,
      ).timeout(const Duration(minutes: 3));

      if (response.statusCode != 200) {
        throw Exception(
          'Server returned ${response.statusCode}: ${response.body}',
        );
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final text = data['text']?.toString() ?? '';

      if (!mounted) return;

      setState(() {
        _recognizedText = text.trim().isEmpty
            ? 'No text was detected in this image.'
            : text;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Text recognition failed: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _copyText() async {
    await Clipboard.setData(
      ClipboardData(text: _recognizedText),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Text copied to clipboard'),
      ),
    );
  }

  Future<void> _readAloud() async {
    if (_recognizedText.isEmpty || _isSpeaking) return;

    setState(() {
      _isSpeaking = true;
    });

    try {
      final speechLocale = switch (_selectedLanguage) {
        'hi' => 'hi-IN',
        'mr' => 'mr-IN',
        _ => 'en-US',
      };
      final available =
          await _flutterTts.isLanguageAvailable(speechLocale);
      if (!mounted) return;
      if (available != true && available != 1) {
        throw Exception(
          'Speech language $speechLocale is not available '
          'on this device.',
        );
      }
      await _flutterTts.setLanguage(speechLocale);
      await _flutterTts.setSpeechRate(0.45);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.awaitSpeakCompletion(true);

      await _flutterTts.speak(_recognizedText);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to read aloud: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSpeaking = false;
        });
      }
    }
  }

  Future<void> _stopReading() async {
    await _flutterTts.stop();

    if (mounted) {
      setState(() {
        _isSpeaking = false;
      });
    }
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Text Recognition'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Extract Text from Images',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Choose an image containing printed text.',
          ),

          const SizedBox(height: 24),

          ElevatedButton.icon(
            onPressed: _isProcessing ? null : _chooseImage,
            icon: const Icon(Icons.image),
            label: const Text('Choose Image'),
          ),
          DropdownButtonFormField<String>(
initialValue: _selectedLanguage,
  decoration: const InputDecoration(
    labelText: 'Select Language',
    border: OutlineInputBorder(),
  ),
  items: _languages.entries.map((entry) {
    return DropdownMenuItem<String>(
      value: entry.key,
      child: Text(entry.value),
    );
  }).toList(),
  onChanged: _isProcessing
      ? null
      : (value) {
          if (value == null) return;

          _flutterTts.stop();

          setState(() {
            _selectedLanguage = value;
            _recognizedText = '';
            _errorMessage = null;
            _isSpeaking = false;
          });
        },
),

const SizedBox(height: 16),

          const SizedBox(height: 24),

          if (_imageBytes != null) ...[
            Text('Selected: ${_imageName ?? "Image"}'),

            const SizedBox(height: 12),

            Image.memory(
              _imageBytes!,
              height: 250,
              fit: BoxFit.contain,
            ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: _isProcessing ? null : _recognizeText,
              icon: const Icon(Icons.document_scanner),
              label: const Text('Recognize Text'),
            ),

            if (_isProcessing) ...[
              const SizedBox(height: 20),

              const Center(
                child: CircularProgressIndicator(),
              ),

              const SizedBox(height: 8),

              const Center(
                child: Text('Recognizing text...'),
              ),
            ],

            if (_errorMessage != null) ...[
              const SizedBox(height: 20),

              Text(
                _errorMessage!,
                style: const TextStyle(
                  color: Colors.red,
                ),
              ),
            ],

            if (_recognizedText.isNotEmpty) ...[
              const SizedBox(height: 24),

              const Text(
                'Recognized Text',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              SelectableText(_recognizedText),

              const SizedBox(height: 16),

              ElevatedButton.icon(
                onPressed: _copyText,
                icon: const Icon(Icons.copy),
                label: const Text('Copy Text'),
              ),

              const SizedBox(height: 12),

              ElevatedButton.icon(
                onPressed: _isSpeaking ? null : _readAloud,
                icon: const Icon(Icons.volume_up),
                label: const Text('Read Aloud'),
              ),

              if (_isSpeaking) ...[
                const SizedBox(height: 12),

                ElevatedButton.icon(
                  onPressed: _stopReading,
                  icon: const Icon(Icons.stop),
                  label: const Text('Stop Reading'),
                ),
              ],
            ],
          ] else
            const Center(
              child: Text('No image selected yet.'),
            ),
        ],
      ),
    );
  }
}
