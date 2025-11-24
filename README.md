# AI Study Buddy (StudyAI)

Transform your lecture notes and PDFs into AI-generated flashcards and quizzes with intelligent spaced repetition.

## 🎯 Features

### Core Features
- 📸 **OCR Text Extraction** - Capture text from images and PDFs using ML Kit
- 🤖 **AI-Powered Flashcards** - Generate study cards automatically with Gemini AI
- 🎴 **Spaced Repetition** - Smart review scheduling using SM-2 algorithm
- 📊 **Progress Tracking** - Monitor your study streaks and progress
- 💎 **Premium Subscription** - Unlimited uploads and flashcards

### Free Tier
- 3 uploads per month
- 10 flashcards per upload
- Basic spaced repetition
- Ad-supported

### Premium Features ($4.99/month)
- ✨ Unlimited uploads
- ✨ Unlimited flashcards
- ✨ Advanced spaced repetition
- ✨ No ads
- ✨ Priority AI processing
- ✨ Export to Anki (coming soon)

## 🏗️ Project Structure

```
lib/
├── main.dart                 # App entry point
├── models/                   # Data models
│   ├── study_note.dart
│   ├── flashcard.dart
│   └── user_subscription.dart
├── screens/                  # UI screens
│   ├── home_screen.dart
│   ├── upload_screen.dart
│   ├── flashcard_screen.dart
│   └── subscription_screen.dart
├── services/                 # Business logic
│   ├── ocr_service.dart
│   ├── ai_service.dart
│   ├── storage_service.dart
│   └── billing_service.dart
├── widgets/                  # Reusable widgets
│   ├── flashcard_widget.dart
│   ├── upload_button.dart
│   └── paywall_modal.dart
└── utils/                    # Utilities
    ├── constants.dart
    └── theme.dart
```

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (3.9.2 or higher)
- Dart SDK (3.9.2 or higher)
- Android Studio / VS Code
- Google Play Developer Account (for publishing)

### Installation

1. Clone the repository
```bash
git clone <repository-url>
cd ai_study_buddy
```

2. Install dependencies
```bash
flutter pub get
```

3. Configure API Keys

Edit `lib/utils/constants.dart` and `lib/services/ai_service.dart`:
```dart
static const String geminiApiKey = 'YOUR_GEMINI_API_KEY';
```

Get your Gemini API key from: https://makersuite.google.com/app/apikey

4. Configure In-App Purchases

Update product IDs in `lib/utils/constants.dart`:
```dart
static const String premiumMonthlyProductId = 'your_product_id';
```

5. Run the app
```bash
flutter run
```

## 🔑 API Keys Required

### Gemini AI (FREE)
- Get API key: https://makersuite.google.com/app/apikey
- Free tier: 60 requests per minute
- Used for: Flashcard generation

### Google Play Billing
- Set up in Google Play Console
- Required for: In-app purchases
- Uses Billing Library v7.0.0+

## 📦 Key Dependencies

```yaml
dependencies:
  # State Management
  provider: ^6.1.2
  
  # Image & File Handling
  image_picker: ^1.1.2
  file_picker: ^8.1.4
  
  # ML Kit OCR (FREE!)
  google_mlkit_text_recognition: ^0.13.1
  
  # AI Integration
  google_generative_ai: ^0.4.6
  
  # Local Storage
  sqflite: ^2.4.1
  shared_preferences: ^2.3.3
  
  # Monetization
  in_app_purchase: ^3.2.3
  google_mobile_ads: ^5.2.0
  
  # UI/UX
  flutter_card_swiper: ^7.0.2
```

## 🛠️ Development Roadmap

### Phase 1: Foundation (COMPLETED ✅)
- [x] Project structure setup
- [x] Core models (StudyNote, Flashcard, UserSubscription)
- [x] UI screens (Home, Upload, Flashcard, Subscription)
- [x] Services (OCR, AI, Storage, Billing)
- [x] Widgets (Flashcard, Upload Button, Paywall)
- [x] Theme and constants

### Phase 2: Integration (Next Steps)
- [ ] Integrate OCR service with ML Kit
- [ ] Connect Gemini AI for flashcard generation
- [ ] Set up SQLite database
- [ ] Implement in-app purchase flow
- [ ] Add Google AdMob integration

### Phase 3: Testing
- [ ] Unit tests for services
- [ ] Widget tests for UI
- [ ] Integration tests
- [ ] Beta testing with users

### Phase 4: Launch
- [ ] Play Store listing
- [ ] App screenshots and videos
- [ ] Privacy policy and terms
- [ ] Marketing materials
- [ ] Soft launch

## ⚠️ Important Notes

### Google Play Billing Library v7
This app uses Billing Library v7.0.0+ (via `in_app_purchase` v3.2.3+), which is **required** by Google Play as of August 2025.

### OCR is FREE
We use Google ML Kit for OCR, which runs **on-device** and doesn't require any API calls or billing.

### Gemini API
- Free tier: 60 requests/minute
- Cost-effective for MVP
- Consider caching responses to reduce API calls

### Local Storage
- Flashcards stored in SQLite (on-device)
- No backend server required initially
- Consider cloud sync for future versions

## 🔒 Privacy & Security

- All user data stored locally on device
- No personal data collected without consent
- Gemini API calls include only study content
- Follow GDPR and COPPA guidelines

## 📝 TODO List

1. **CRITICAL**: Add your Gemini API key
2. **CRITICAL**: Set up Google Play Console for billing
3. Implement OCR integration
4. Add error handling and loading states
5. Implement analytics (Firebase/Google Analytics)
6. Add onboarding flow
7. Implement export to Anki
8. Add push notifications for study reminders
9. Create app icon and splash screen
10. Write privacy policy and terms

## 📧 Support

For support, email omar.hossam2003@gmail.com or open an issue on GitHub.

---

**Built with Flutter 💙**
