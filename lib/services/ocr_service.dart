import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// OCR Service - Handles text extraction from images using ML Kit
///
/// **Phase 2: Core Features Implementation**
///
/// This service uses Google ML Kit's text recognition to extract text from images.
/// It supports Latin script (English, Spanish, French, etc.) and runs entirely
/// on-device without requiring internet connectivity or API calls.
///
/// **Example Usage:**
/// ```dart
/// final ocrService = OcrService();
///
/// // Extract text from a single image
/// try {
///   final text = await ocrService.extractTextFromImage('/path/to/image.jpg');
///   if (text != null) {
///     print('Extracted text: $text');
///   }
/// } catch (e) {
///   print('OCR failed: $e');
/// } finally {
///   ocrService.dispose(); // Always clean up resources
/// }
/// ```
///
/// **Key Features:**
/// - Latin script support (covers most European languages)
/// - On-device processing (free, no API costs)
/// - Error handling with try-catch
/// - Resource cleanup with dispose()
/// - Text quality validation
class OcrService {
  late final TextRecognizer _textRecognizer;

  /// Initialize OCR service with Latin script support
  ///
  /// Latin script covers: English, Spanish, French, German, Italian, Portuguese,
  /// Dutch, Polish, Romanian, Swedish, Norwegian, Danish, Finnish, etc.
  OcrService() {
    _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
  }

  /// Extract text from an image file
  ///
  /// **Parameters:**
  /// - `imagePath`: Full file path to the image (from image_picker)
  ///
  /// **Returns:**
  /// - Extracted text as String, or null if extraction fails
  ///
  /// **Example:**
  /// ```dart
  /// final picker = ImagePicker();
  /// final image = await picker.pickImage(source: ImageSource.camera);
  /// if (image != null) {
  ///   final text = await ocrService.extractTextFromImage(image.path);
  /// }
  /// ```
  Future<String?> extractTextFromImage(String imagePath) async {
    try {
      // Create InputImage from file path
      final inputImage = InputImage.fromFilePath(imagePath);

      // Process image with ML Kit Text Recognition
      final RecognizedText recognizedText = await _textRecognizer.processImage(
        inputImage,
      );

      // Check if any text was found
      if (recognizedText.text.isEmpty) {
        return null;
      }

      // Combine all text blocks into a single string
      final StringBuffer buffer = StringBuffer();
      for (TextBlock block in recognizedText.blocks) {
        for (TextLine line in block.lines) {
          buffer.writeln(line.text);
        }
      }

      final extractedText = buffer.toString().trim();
      return extractedText.isNotEmpty ? extractedText : null;
    } catch (e) {
      // Handle errors gracefully
      print('OCR Error: Failed to extract text from image - $e');
      return null;
    }
  }

  /// Extract text from multiple images (for multi-page documents)
  Future<String> extractTextFromImages(List<String> imagePaths) async {
    final StringBuffer buffer = StringBuffer();

    for (int i = 0; i < imagePaths.length; i++) {
      try {
        final text = await extractTextFromImage(imagePaths[i]);
        buffer.writeln(text);

        if (i < imagePaths.length - 1) {
          buffer.writeln('\n--- Page ${i + 2} ---\n');
        }
      } catch (e) {
        print('Failed to extract text from image ${i + 1}: $e');
        continue;
      }
    }

    return buffer.toString().trim();
  }

  /// Check if the extracted text meets minimum requirements
  bool isTextValid(String text) {
    if (text.isEmpty) return false;

    // Minimum 50 characters for meaningful content
    if (text.length < 50) return false;

    // Check for at least some words (not just special characters)
    final words = text.split(RegExp(r'\s+'));
    return words.length >= 10;
  }

  /// Clean up extracted text (remove excessive whitespace, etc.)
  String cleanText(String text) {
    // Remove excessive whitespace
    String cleaned = text.replaceAll(RegExp(r'\n\s*\n'), '\n\n');
    cleaned = cleaned.replaceAll(RegExp(r' +'), ' ');

    // Trim each line
    final lines = cleaned.split('\n');
    cleaned = lines.map((line) => line.trim()).join('\n');

    return cleaned.trim();
  }

  /// Get text quality score (0-100)
  int getTextQualityScore(String text) {
    if (text.isEmpty) return 0;

    int score = 100;

    // Penalty for very short text
    if (text.length < 100) {
      score -= 30;
    } else if (text.length < 200) {
      score -= 15;
    }

    // Penalty for too many special characters (indicates poor OCR)
    final specialCharCount = text
        .replaceAll(RegExp(r'[a-zA-Z0-9\s]'), '')
        .length;
    final ratio = specialCharCount / text.length;
    if (ratio > 0.2) {
      score -= 30;
    } else if (ratio > 0.1) {
      score -= 15;
    }

    // Bonus for proper capitalization
    final sentences = text.split(RegExp(r'[.!?]'));
    int capitalizedSentences = 0;
    for (var sentence in sentences) {
      final trimmed = sentence.trim();
      if (trimmed.isNotEmpty && trimmed[0] == trimmed[0].toUpperCase()) {
        capitalizedSentences++;
      }
    }
    if (sentences.isNotEmpty && capitalizedSentences / sentences.length > 0.8) {
      score += 10;
    }

    return score.clamp(0, 100);
  }

  /// Dispose of resources
  void dispose() {
    _textRecognizer.close();
  }
}
