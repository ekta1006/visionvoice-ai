import 'settings_controller.dart';
import 'ui_translations.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

class ObjectDetectionScreen extends StatefulWidget {
  const ObjectDetectionScreen({super.key, this.settings});
  final SettingsController? settings;

  @override
  State<ObjectDetectionScreen> createState() =>
      _ObjectDetectionScreenState();
}

class _ObjectDetectionScreenState extends State<ObjectDetectionScreen> {
  Uint8List? imageBytes;
  List<dynamic> objects = [];
  bool loading = false;
  String? error;

  Future<void> detectObjects() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
    );

    if (image == null || !mounted) return;

    setState(() {
      loading = true;
      error = null;
      objects = [];
    });

    try {
      final bytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        imageBytes = bytes;
      });

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('http://127.0.0.1:8000/detect-objects'),
      );

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: image.name,
          contentType: MediaType('image', image.name.toLowerCase().endsWith('.png') ? 'png' : image.name.toLowerCase().endsWith('.webp') ? 'webp' : 'jpeg'),
        ),
      );

      final response = await request.send().timeout(
        const Duration(seconds: 60),
      );
      final body = await response.stream
          .toBytes()
          .timeout(const Duration(seconds: 60))
          .then((bytes) => utf8.decode(bytes));

      if (response.statusCode != 200) {
        throw Exception('Server error ${response.statusCode}: $body');
      }

      final data = jsonDecode(body) as Map<String, dynamic>;

      if (!mounted) return;

      setState(() {
        objects = data['objects'] as List<dynamic>;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(uiT('Object Detection', widget.settings)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ElevatedButton.icon(
            onPressed: loading ? null : detectObjects,
            icon: const Icon(Icons.photo_library),
            label: Text(uiT('Select Image and Detect Objects', widget.settings)),
          ),
          const SizedBox(height: 20),
          if (imageBytes != null)
            Image.memory(
              imageBytes!,
              height: 250,
              fit: BoxFit.contain,
            ),
          if (loading)
            Center(
              child: CircularProgressIndicator(),
            ),
          if (error != null)
            Text(
              error!,
              style: const TextStyle(color: Colors.red),
            ),
          if (!loading && error == null && imageBytes != null) ...[
            const SizedBox(height: 20),
            Text(uiT('Detected Objects', widget.settings),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (objects.isEmpty)
              Text(uiT('No objects detected.', widget.settings)),
            ...objects.map((item) {
              final detection = item as Map<String, dynamic>;
              final name = detection['object'] as String;
              final confidence =
                  ((detection['confidence'] as num) * 100).toStringAsFixed(0);

              return ListTile(
                leading: const Icon(Icons.visibility),
                title: Text(name),
                subtitle: Text('${uiT('Confidence', widget.settings)}: $confidence%'),
              );
            }),
          ],
        ],
      ),
    );
  }
}


