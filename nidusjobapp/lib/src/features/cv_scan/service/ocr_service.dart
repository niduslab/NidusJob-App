import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// Camera capture + on-device OCR (Google ML Kit, bundled model, offline).
class OcrService {
  final ImagePicker _picker = ImagePicker();

  /// Opens the camera and returns the captured image path, or null if the
  /// user backed out.
  Future<String?> capturePage() async {
    final XFile? shot = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 90,
    );
    return shot?.path;
  }

  /// Runs OCR over each image path and concatenates the recognized text.
  Future<String> recognize(List<String> imagePaths) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final buffer = StringBuffer();
      for (final path in imagePaths) {
        final input = InputImage.fromFilePath(path);
        final result = await recognizer.processImage(input);
        buffer.writeln(result.text);
        buffer.writeln();
      }
      return buffer.toString().trim();
    } finally {
      await recognizer.close();
    }
  }
}
