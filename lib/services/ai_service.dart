import 'package:google_generative_ai/google_generative_ai.dart';
import 'dart:convert';
import '../models/flashcard.dart';
import '../utils/constants.dart';

/// AI Service - Handles Gemini AI integration for flashcard generation
/// Implements rate limiting and exponential backoff for Gemini API
class AIService {
  late final GenerativeModel _model;

  // Rate limiting tracking
  int _requestCount = 0;
  DateTime _lastMinuteReset = DateTime.now();

  // Free tier limits (Gemini API as of Nov 2024):
  // - 15 requests per minute
  // - 1,500 requests per day
  // - 1 million tokens per day
  static const int _maxRequestsPerMinute = 12; // Stay under 15/min limit
  static const int _maxRetries = 3;

  AIService() {
    _model = GenerativeModel(
      model: 'gemini-2.0-flash-exp',
      apiKey: AppConstants.geminiApiKey,
      generationConfig: GenerationConfig(
        temperature: AppConstants.aiTemperature,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: AppConstants.aiMaxTokens,
      ),
    );
  }

  /// Generate flashcards from extracted text
  /// Implements rate limiting and exponential backoff
  Future<List<Flashcard>> generateFlashcards({
    required String text,
    required String noteId,
    int maxCards = 10,
  }) async {
    if (text.isEmpty || text.length < AppConstants.minTextLength) {
      throw Exception('Text is too short to generate flashcards');
    }

    return await _executeWithRetry(() async {
      await _checkRateLimit();

      final prompt = _buildFlashcardPrompt(text, maxCards);
      final response = await _model.generateContent([Content.text(prompt)]);

      if (response.text == null || response.text!.isEmpty) {
        throw Exception('No response from AI');
      }

      final flashcards = _parseFlashcardsFromResponse(response.text!, noteId);

      if (flashcards.isEmpty) {
        throw Exception('Failed to parse flashcards from response');
      }

      return flashcards;
    });
  }

  /// Generate a quiz from extracted text
  Future<Map<String, dynamic>> generateQuiz({
    required String text,
    int questionCount = 5,
  }) async {
    try {
      final prompt = _buildQuizPrompt(text, questionCount);
      final response = await _model.generateContent([Content.text(prompt)]);

      if (response.text == null) {
        throw Exception('No response from AI');
      }

      return _parseQuizFromResponse(response.text!);
    } catch (e) {
      throw Exception('Failed to generate quiz: $e');
    }
  }

  /// Summarize text for quick review
  Future<String> summarizeText(String text) async {
    try {
      final prompt =
          '''
Summarize the following study material in a clear and concise way. 
Focus on the key concepts, main ideas, and important details.
Keep the summary under 200 words.

TEXT:
$text
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Failed to generate summary';
    } catch (e) {
      throw Exception('Failed to summarize text: $e');
    }
  }

  String _buildFlashcardPrompt(String text, int maxCards) {
    return '''
You are an expert educator. Analyze this text and create exactly $maxCards flashcards.

TEXT:
$text

OUTPUT FORMAT (ONLY valid JSON, no markdown):
[
  {"front": "Question or concept", "back": "Answer or definition"},
  {"front": "Question 2", "back": "Answer 2"}
]

Rules:
- Focus on key concepts and definitions
- Make questions clear and testable
- Keep answers concise (1-3 sentences)
- Return ONLY the JSON array, no extra text
- Generate exactly $maxCards flashcards
''';
  }

  String _buildQuizPrompt(String text, int questionCount) {
    return '''
Create a multiple-choice quiz with $questionCount questions based on the following text.

RULES:
1. Each question should have 4 options (A, B, C, D)
2. Only one option should be correct
3. Make distractors plausible but clearly wrong
4. Cover main concepts from the text
5. Vary question difficulty

FORMAT YOUR RESPONSE AS JSON:
{
  "questions": [
    {
      "question": "Question text?",
      "options": ["A) ...", "B) ...", "C) ...", "D) ..."],
      "correctAnswer": "A",
      "explanation": "Brief explanation"
    }
  ]
}

TEXT:
$text

Generate $questionCount questions now:
''';
  }

  List<Flashcard> _parseFlashcardsFromResponse(String response, String noteId) {
    try {
      // Clean response - remove markdown code blocks if present
      String cleanedResponse = response.trim();
      if (cleanedResponse.startsWith('```json')) {
        cleanedResponse = cleanedResponse.substring(7);
      }
      if (cleanedResponse.startsWith('```')) {
        cleanedResponse = cleanedResponse.substring(3);
      }
      if (cleanedResponse.endsWith('```')) {
        cleanedResponse = cleanedResponse.substring(
          0,
          cleanedResponse.length - 3,
        );
      }
      cleanedResponse = cleanedResponse.trim();

      // Try to find JSON array in response
      int jsonStart = cleanedResponse.indexOf('[');
      int jsonEnd = -1;

      // Find matching closing bracket
      if (jsonStart != -1) {
        int bracketCount = 0;
        for (int i = jsonStart; i < cleanedResponse.length; i++) {
          if (cleanedResponse[i] == '[') bracketCount++;
          if (cleanedResponse[i] == ']') {
            bracketCount--;
            if (bracketCount == 0) {
              jsonEnd = i + 1;
              break;
            }
          }
        }
      }

      if (jsonStart == -1 || jsonEnd == -1) {
        // Fallback: Try old format with "flashcards" key
        return _parseOldFormatResponse(cleanedResponse, noteId);
      }

      final jsonString = cleanedResponse.substring(jsonStart, jsonEnd);
      final flashcardsList = jsonDecode(jsonString) as List<dynamic>;

      return flashcardsList.asMap().entries.map((entry) {
        final flashcardData = entry.value as Map<String, dynamic>;
        return Flashcard(
          id: '${DateTime.now().millisecondsSinceEpoch}_${entry.key}',
          noteId: noteId,
          question: flashcardData['front'] as String,
          answer: flashcardData['back'] as String,
          createdAt: DateTime.now(),
        );
      }).toList();
    } catch (e) {
      // Fallback: Try to parse as simple text format
      return _parseFlashcardsFromText(response, noteId);
    }
  }

  List<Flashcard> _parseOldFormatResponse(String response, String noteId) {
    try {
      final jsonStart = response.indexOf('{');
      int jsonEnd = -1;

      // Find matching closing brace
      if (jsonStart != -1) {
        int braceCount = 0;
        for (int i = jsonStart; i < response.length; i++) {
          if (response[i] == '{') braceCount++;
          if (response[i] == '}') {
            braceCount--;
            if (braceCount == 0) {
              jsonEnd = i + 1;
              break;
            }
          }
        }
      }

      if (jsonStart == -1 || jsonEnd == -1) {
        throw Exception('No valid JSON object found in response');
      }

      final jsonString = response.substring(jsonStart, jsonEnd);
      final data = jsonDecode(jsonString) as Map<String, dynamic>;

      if (!data.containsKey('flashcards')) {
        throw Exception('Response does not contain flashcards key');
      }

      final flashcardsList = data['flashcards'] as List<dynamic>;

      return flashcardsList.asMap().entries.map((entry) {
        final flashcardData = entry.value as Map<String, dynamic>;
        return Flashcard(
          id: '${DateTime.now().millisecondsSinceEpoch}_${entry.key}',
          noteId: noteId,
          question:
              flashcardData['question'] as String? ??
              flashcardData['front'] as String,
          answer:
              flashcardData['answer'] as String? ??
              flashcardData['back'] as String,
          createdAt: DateTime.now(),
        );
      }).toList();
    } catch (e) {
      // If old format fails, throw to trigger text parsing fallback
      throw Exception('Failed to parse old format: $e');
    }
  }

  List<Flashcard> _parseFlashcardsFromText(String response, String noteId) {
    final flashcards = <Flashcard>[];
    final lines = response.split('\n');

    String? currentQuestion;

    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;

      if (line.toLowerCase().startsWith('q:') ||
          line.toLowerCase().startsWith('question:')) {
        currentQuestion = line.replaceFirst(
          RegExp(r'^q(uestion)?:\s*', caseSensitive: false),
          '',
        );
      } else if ((line.toLowerCase().startsWith('a:') ||
              line.toLowerCase().startsWith('answer:')) &&
          currentQuestion != null) {
        final answer = line.replaceFirst(
          RegExp(r'^a(nswer)?:\s*', caseSensitive: false),
          '',
        );
        flashcards.add(
          Flashcard(
            id:
                DateTime.now().millisecondsSinceEpoch.toString() +
                flashcards.length.toString(),
            noteId: noteId,
            question: currentQuestion,
            answer: answer,
            createdAt: DateTime.now(),
          ),
        );
        currentQuestion = null;
      }
    }

    return flashcards;
  }

  Map<String, dynamic> _parseQuizFromResponse(String response) {
    try {
      final jsonStart = response.indexOf('{');
      final jsonEnd = response.lastIndexOf('}') + 1;

      if (jsonStart == -1 || jsonEnd == 0) {
        throw Exception('No JSON found in response');
      }

      final jsonString = response.substring(jsonStart, jsonEnd);
      return jsonDecode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Failed to parse quiz response: $e');
    }
  }

  /// Rate limiting check - ensures we stay under API limits
  Future<void> _checkRateLimit() async {
    final now = DateTime.now();

    // Reset counter if a minute has passed
    if (now.difference(_lastMinuteReset).inMinutes >= 1) {
      _requestCount = 0;
      _lastMinuteReset = now;
    }

    // If we're approaching the limit, wait
    if (_requestCount >= _maxRequestsPerMinute) {
      final waitTime = 60 - now.difference(_lastMinuteReset).inSeconds;
      if (waitTime > 0) {
        await Future.delayed(Duration(seconds: waitTime));
        _requestCount = 0;
        _lastMinuteReset = DateTime.now();
      }
    }

    _requestCount++;
  }

  /// Execute API call with exponential backoff retry
  Future<T> _executeWithRetry<T>(Future<T> Function() operation) async {
    int retries = 0;
    Duration delay = const Duration(seconds: 1);

    while (true) {
      try {
        return await operation();
      } catch (e) {
        retries++;

        if (retries >= _maxRetries) {
          // Check for specific error types
          final errorMsg = e.toString().toLowerCase();
          if (errorMsg.contains('network') || errorMsg.contains('connection')) {
            throw Exception(AppConstants.errorNetwork);
          } else if (errorMsg.contains('rate limit') ||
              errorMsg.contains('quota')) {
            throw Exception(
              'Rate limit exceeded. Please try again in a few minutes.',
            );
          } else if (errorMsg.contains('invalid') && errorMsg.contains('key')) {
            throw Exception(
              'Invalid API key. Please check your configuration.',
            );
          }
          throw Exception('${AppConstants.errorAI} (${e.toString()})');
        }

        // Exponential backoff: 1s, 2s, 4s
        await Future.delayed(delay);
        delay *= 2;
      }
    }
  }

  /// Check if API key is configured
  bool get isConfigured =>
      AppConstants.geminiApiKey != 'YOUR_GEMINI_API_KEY' &&
      AppConstants.geminiApiKey.isNotEmpty;
}
