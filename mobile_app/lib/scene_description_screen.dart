import 'settings_controller.dart';
import 'ui_translations.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

class SceneDescriptionScreen extends StatefulWidget {
  const SceneDescriptionScreen({super.key, this.settings});
  final SettingsController? settings;

  @override
  State<SceneDescriptionScreen> createState() =>
      _SceneDescriptionScreenState();
}

class _SceneDescriptionScreenState
    extends State<SceneDescriptionScreen> {
  final ImagePicker _picker = ImagePicker();

  Uint8List? _imageBytes;
  String? _imageName;
  String? _description;
  String? _error;

  bool _loading = false;
  bool _describing = false;

  Future<void> _selectImage() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      if (bytes.length > 10 * 1024 * 1024) {
        throw Exception('Image must be smaller than 10 MB.');
      }

      if (!mounted) return;

      setState(() {
        _imageBytes = bytes;
        _imageName = file.name;
        _description = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load image: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _describeScene() async {
    if (_imageBytes == null) return;

    setState(() {
      _describing = true;
      _error = null;
      _description = null;
    });

    try {
      final uri = Uri.parse(
        'http://127.0.0.1:8000/describe-scene',
      );

      final request = http.MultipartRequest('POST', uri);

      final fileName = _imageName ?? 'image.jpg';
      final extension =
          fileName.split('.').last.toLowerCase();

      late final MediaType mediaType;

      if (extension == 'png') {
        mediaType = MediaType('image', 'png');
      } else if (extension == 'webp') {
        mediaType = MediaType('image', 'webp');
      } else if (extension == 'jpg' ||
          extension == 'jpeg' ||
          extension == 'jfif') {
        mediaType = MediaType('image', 'jpeg');
      } else {
        throw Exception(
          'Please select a JPG, PNG, or WebP image.',
        );
      }

      // Attach the actual image bytes.
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          _imageBytes!,
          filename: fileName,
          contentType: mediaType,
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
          'Server returned ${response.statusCode}: '
          '${response.body}',
        );
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));

      if (!mounted) return;

      setState(() {
        _description =
            data['description']?.toString() ??
            'No description generated.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Scene description failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _describing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(uiT('Scene Description', widget.settings)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(
              Icons.landscape,
              size: 72,
            ),
            const SizedBox(height: 16),
            Text(uiT('AI Scene Description', widget.settings),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(uiT('Choose a photo to describe its surroundings.', widget.settings),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            ElevatedButton.icon(
              onPressed: (_loading || _describing)
                  ? null
                  : _selectImage,
              icon: const Icon(Icons.upload_file),
              label: Text(uiT('Upload Image', widget.settings)),
            ),

            if (_loading || _describing) ...[
              const SizedBox(height: 20),
              Center(
                child: CircularProgressIndicator(),
              ),
              const SizedBox(height: 8),
              Text(
                _describing
                    ? 'AI is analyzing your image...'
                    : 'Loading image...',
                textAlign: TextAlign.center,
              ),
            ],

            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(
                  color: Theme.of(context)
                      .colorScheme
                      .error,
                ),
              ),
            ],

            if (_imageBytes != null) ...[
              const SizedBox(height: 24),
              Text(
                'Selected image: ${_imageName ?? "Photo"}',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  _imageBytes!,
                  height: 280,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: (_loading || _describing)
                    ? null
                    : _describeScene,
                icon: const Icon(Icons.auto_awesome),
                label: Text(uiT('Describe Scene', widget.settings)),
              ),
            ],

            if (_description != null) ...[
              const SizedBox(height: 24),
              Text(uiT('AI Description', widget.settings),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              SelectableText(
                _description!,
                style: const TextStyle(fontSize: 17),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

