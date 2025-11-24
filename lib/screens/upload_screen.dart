import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../services/ocr_service.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';
import '../models/study_note.dart';
import '../utils/constants.dart';

/// Upload screen - Handles image/PDF upload and OCR processing
class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _ocrService = OcrService();
  final _aiService = AIService();
  final _storageService = StorageService();

  bool _isProcessing = false;
  String? _extractedText;
  String? _processingStatus;
  String? _noteId;

  @override
  void initState() {
    super.initState();
    // Storage service initializes lazily when first used
  }

  @override
  void dispose() {
    _ocrService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Study Material')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Upload options
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Text(
                        'Choose your study material',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Camera button
                      _buildUploadButton(
                        context,
                        icon: Icons.camera_alt,
                        label: 'Take Photo',
                        onPressed: _isProcessing ? null : _pickImageFromCamera,
                      ),
                      const SizedBox(height: 12),

                      // Gallery button
                      _buildUploadButton(
                        context,
                        icon: Icons.photo_library,
                        label: 'Choose from Gallery',
                        onPressed: _isProcessing ? null : _pickImageFromGallery,
                      ),
                      const SizedBox(height: 12),

                      // PDF button
                      _buildUploadButton(
                        context,
                        icon: Icons.picture_as_pdf,
                        label: 'Upload PDF',
                        onPressed: _isProcessing ? null : _pickPDF,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Processing indicator
              if (_isProcessing)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          _processingStatus ?? 'Processing your document...',
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'This may take a few moments',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),

              // Preview extracted text
              if (_extractedText != null && !_isProcessing)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Extracted Text Preview',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _extractedText!.length > 500
                                ? '${_extractedText!.substring(0, 500)}...'
                                : _extractedText!,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _generateFlashcards,
                          icon: const Icon(Icons.auto_awesome),
                          label: const Text('Generate Flashcards'),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Tips card
              if (!_isProcessing && _extractedText == null)
                Card(
                  color: Colors.blue[50],
                  child: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.lightbulb, color: Colors.blue),
                            SizedBox(width: 8),
                            Text(
                              'Tips for best results',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        Text('• Ensure text is clearly visible'),
                        Text('• Good lighting for photos'),
                        Text('• Avoid shadows and glare'),
                        Text('• Hold camera steady'),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUploadButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 28),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _pickImageFromCamera() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 100, // High quality for better OCR
      );

      if (image == null) return;

      await _processImage(image.path);
    } catch (e) {
      _showError('Failed to capture image: ${e.toString()}');
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 100,
      );

      if (image == null) return;

      await _processImage(image.path);
    } catch (e) {
      _showError('Failed to select image: ${e.toString()}');
    }
  }

  Future<void> _pickPDF() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: false, // Don't load into memory
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) return;

      final pickedFile = result.files.first;

      // Check if we have a path (local file) or bytes (cloud file)
      String? filePath = pickedFile.path;

      if (filePath == null) {
        // For cloud files (Google Drive, etc.), we need to use bytes
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please download the file to your device first'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'PDF support coming soon! For now, please take a photo of your PDF pages.',
          ),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 4),
        ),
      );

      // TODO: Implement PDF to image conversion
      // Will need pdf_render or similar package to convert PDF pages to images
      // then use OCR on each page
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking file: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _generateFlashcards() async {
    if (_extractedText == null || _noteId == null) return;

    try {
      setState(() {
        _isProcessing = true;
        _processingStatus = 'Generating flashcards with AI...';
      });

      // Check API key configuration
      if (!_aiService.isConfigured) {
        throw Exception('API key not configured. Please check constants.dart');
      }

      // Generate flashcards using AI service
      final flashcards = await _aiService.generateFlashcards(
        text: _extractedText!,
        noteId: _noteId!,
        maxCards: AppConstants.defaultMaxFlashcards,
      );

      // Save flashcards to database
      await _storageService.saveFlashcards(flashcards);

      if (!mounted) return;

      setState(() => _isProcessing = false);

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✨ Generated ${flashcards.length} flashcards!'),
          backgroundColor: Colors.green,
        ),
      );

      // Navigate to flashcard screen
      Navigator.pushReplacementNamed(context, AppConstants.flashcardsRoute);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      _showError('Failed to generate flashcards: ${e.toString()}');
    }
  }

  /// Process image with OCR service
  Future<void> _processImage(String imagePath) async {
    try {
      setState(() {
        _isProcessing = true;
        _processingStatus = 'Extracting text from image...';
      });

      // Extract text using OCR service
      final extractedText = await _ocrService.extractTextFromImage(imagePath);

      if (extractedText == null || extractedText.isEmpty) {
        throw Exception(AppConstants.errorOCR);
      }

      // Validate text quality
      if (!_ocrService.isTextValid(extractedText)) {
        throw Exception('Text quality too low. Please try a clearer image.');
      }

      // Clean the extracted text
      final cleanedText = _ocrService.cleanText(extractedText);
      final qualityScore = _ocrService.getTextQualityScore(cleanedText);

      // Create and save study note
      final note = StudyNote(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: 'Note ${DateTime.now().toString().substring(0, 16)}',
        filePath: imagePath,
        extractedText: cleanedText,
        createdAt: DateTime.now(),
        lastModified: DateTime.now(),
        fileType: 'image',
      );

      await _storageService.saveNote(note);

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        _extractedText = cleanedText;
        _noteId = note.id;
        _processingStatus = null;
      });

      // Show quality feedback
      if (qualityScore < 60) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '⚠️ Text quality is low. Consider retaking the photo.',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✓ Text extracted successfully! (Quality: $qualityScore/100)',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _processingStatus = null;
      });
      _showError(e.toString());
    }
  }

  /// Show error message to user
  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {},
        ),
      ),
    );
  }
}
