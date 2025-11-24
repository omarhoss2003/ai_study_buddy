import 'package:flutter/material.dart';

/// App-wide constants and configuration
class AppConstants {
  // App Information
  static const String appName = 'StudyAI';
  static const String appVersion = '1.0.0';
  static const String appTagline = 'Transform your notes into knowledge';

  // API Configuration
  static const String geminiApiKey =
      'AIzaSyB6fYvn4GJ-Ld-xGO3LcZmAuN8q0AM2_j4'; // TODO: Move to environment variables
  static const String geminiModel =
      'gemini-2.5-flash'; // Stable model (best price-performance)

  // In-App Purchase Product IDs
  static const String premiumMonthlyProductId = 'study_ai_premium_monthly';
  static const String premiumYearlyProductId = 'study_ai_premium_yearly';

  // Free Tier Limits
  static const int freeMonthlyUploads = 3;
  static const int freeFlashcardsPerNote = 10;

  // Premium Pricing (in USD cents)
  static const int premiumMonthlyPrice = 499; // $4.99
  static const int premiumYearlyPrice = 4999; // $49.99

  // Spaced Repetition Defaults
  static const double defaultEaseFactor = 2.5;
  static const int minEaseFactor = 130; // 1.3 * 100
  static const int maxEaseFactor = 250; // 2.5 * 100
  static const int maxInterval = 365; // Days

  // OCR Settings
  static const int minTextLength = 50;
  static const int minWordCount = 10;
  static const double maxSpecialCharRatio = 0.2;

  // AI Generation Settings
  static const int defaultMaxFlashcards = 10;
  static const int defaultQuizQuestions = 5;
  static const int maxFlashcards = 50;
  static const double aiTemperature = 0.7;
  static const int aiMaxTokens = 2048;

  // UI Settings
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration flashcardFlipDuration = Duration(milliseconds: 400);
  static const double cardBorderRadius = 20.0;
  static const double defaultPadding = 16.0;

  // Storage Keys
  static const String userIdKey = 'user_id';
  static const String subscriptionKey = 'subscription';
  static const String onboardingCompletedKey = 'onboarding_completed';
  static const String themeKey = 'theme_mode';
  static const String lastSyncKey = 'last_sync';

  // Routes
  static const String homeRoute = '/';
  static const String uploadRoute = '/upload';
  static const String flashcardsRoute = '/flashcards';
  static const String subscriptionRoute = '/subscription';
  static const String settingsRoute = '/settings';
  static const String onboardingRoute = '/onboarding';

  // Error Messages
  static const String errorGeneric = 'Something went wrong. Please try again.';
  static const String errorNetwork =
      'No internet connection. Please check your network.';
  static const String errorOCR =
      'Failed to extract text from image. Please try again.';
  static const String errorAI =
      'Failed to generate flashcards. Please try again.';
  static const String errorStorage = 'Failed to save data. Please try again.';
  static const String errorBilling = 'Purchase failed. Please try again.';
  static const String errorLimit =
      'You\'ve reached your monthly limit. Upgrade to continue.';

  // Success Messages
  static const String successUpload = 'Study material uploaded successfully!';
  static const String successFlashcards = 'Flashcards generated successfully!';
  static const String successSubscription = 'Welcome to Premium! 🎉';
  static const String successRestore = 'Purchase restored successfully!';

  // File Types
  static const List<String> supportedImageExtensions = [
    'jpg',
    'jpeg',
    'png',
    'heic',
  ];
  static const List<String> supportedDocumentExtensions = ['pdf', 'txt'];
  static const int maxFileSize = 10 * 1024 * 1024; // 10 MB

  // Ad Configuration (if using ads)
  static const String admobAppId =
      'ca-app-pub-3940256099942544~3347511713'; // Test ID
  static const String admobBannerId =
      'ca-app-pub-3940256099942544/6300978111'; // Test ID
  static const String admobInterstitialId =
      'ca-app-pub-3940256099942544/1033173712'; // Test ID

  // External Links
  static const String privacyPolicyUrl = 'https://yourdomain.com/privacy';
  static const String termsOfServiceUrl = 'https://yourdomain.com/terms';
  static const String supportEmail = 'support@yourdomain.com';
  static const String rateAppUrl = 'market://details?id=com.yourdomain.studyai';

  // Feature Flags
  static const bool enableAnalytics = true;
  static const bool enableAds = true;
  static const bool enablePushNotifications = true;
  static const bool enableExportToAnki = true;
}

/// Study difficulty levels
enum StudyDifficulty { easy, medium, hard }

extension StudyDifficultyExtension on StudyDifficulty {
  String get displayName {
    switch (this) {
      case StudyDifficulty.easy:
        return 'Easy';
      case StudyDifficulty.medium:
        return 'Medium';
      case StudyDifficulty.hard:
        return 'Hard';
    }
  }

  Color get color {
    switch (this) {
      case StudyDifficulty.easy:
        return Colors.green;
      case StudyDifficulty.medium:
        return Colors.orange;
      case StudyDifficulty.hard:
        return Colors.red;
    }
  }
}

/// App event types for analytics
enum AppEvent {
  appOpened,
  noteUploaded,
  flashcardsGenerated,
  flashcardReviewed,
  subscriptionStarted,
  subscriptionCancelled,
  adShown,
  adClicked,
}
