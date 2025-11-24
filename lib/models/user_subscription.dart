/// Represents user's subscription status and limits
class UserSubscription {
  final String userId;
  final SubscriptionTier tier;
  final DateTime? subscriptionStart;
  final DateTime? subscriptionEnd;
  final bool isActive;
  final int monthlyUploadsUsed;
  final int monthlyFlashcardsGenerated;
  final DateTime lastResetDate;

  UserSubscription({
    required this.userId,
    required this.tier,
    this.subscriptionStart,
    this.subscriptionEnd,
    required this.isActive,
    this.monthlyUploadsUsed = 0,
    this.monthlyFlashcardsGenerated = 0,
    required this.lastResetDate,
  });

  /// Check if user has reached monthly upload limit
  bool get hasReachedUploadLimit {
    if (tier == SubscriptionTier.premium) return false;
    return monthlyUploadsUsed >= tier.maxMonthlyUploads;
  }

  /// Check if user has reached flashcard generation limit
  bool get hasReachedFlashcardLimit {
    if (tier == SubscriptionTier.premium) return false;
    return monthlyFlashcardsGenerated >= tier.maxFlashcardsPerNote;
  }

  /// Check if monthly limits should be reset
  bool get shouldResetLimits {
    final now = DateTime.now();
    return now.difference(lastResetDate).inDays >= 30;
  }

  /// Reset monthly usage counters
  UserSubscription resetMonthlyLimits() {
    return copyWith(
      monthlyUploadsUsed: 0,
      monthlyFlashcardsGenerated: 0,
      lastResetDate: DateTime.now(),
    );
  }

  /// Convert from Map (from local storage)
  factory UserSubscription.fromMap(Map<String, dynamic> map) {
    return UserSubscription(
      userId: map['userId'] as String,
      tier: SubscriptionTier.values[map['tier'] as int],
      subscriptionStart: map['subscriptionStart'] != null
          ? DateTime.parse(map['subscriptionStart'] as String)
          : null,
      subscriptionEnd: map['subscriptionEnd'] != null
          ? DateTime.parse(map['subscriptionEnd'] as String)
          : null,
      isActive: map['isActive'] as bool,
      monthlyUploadsUsed: map['monthlyUploadsUsed'] as int? ?? 0,
      monthlyFlashcardsGenerated:
          map['monthlyFlashcardsGenerated'] as int? ?? 0,
      lastResetDate: DateTime.parse(map['lastResetDate'] as String),
    );
  }

  /// Convert to Map (for local storage)
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'tier': tier.index,
      'subscriptionStart': subscriptionStart?.toIso8601String(),
      'subscriptionEnd': subscriptionEnd?.toIso8601String(),
      'isActive': isActive,
      'monthlyUploadsUsed': monthlyUploadsUsed,
      'monthlyFlashcardsGenerated': monthlyFlashcardsGenerated,
      'lastResetDate': lastResetDate.toIso8601String(),
    };
  }

  /// Create a copy with updated fields
  UserSubscription copyWith({
    String? userId,
    SubscriptionTier? tier,
    DateTime? subscriptionStart,
    DateTime? subscriptionEnd,
    bool? isActive,
    int? monthlyUploadsUsed,
    int? monthlyFlashcardsGenerated,
    DateTime? lastResetDate,
  }) {
    return UserSubscription(
      userId: userId ?? this.userId,
      tier: tier ?? this.tier,
      subscriptionStart: subscriptionStart ?? this.subscriptionStart,
      subscriptionEnd: subscriptionEnd ?? this.subscriptionEnd,
      isActive: isActive ?? this.isActive,
      monthlyUploadsUsed: monthlyUploadsUsed ?? this.monthlyUploadsUsed,
      monthlyFlashcardsGenerated:
          monthlyFlashcardsGenerated ?? this.monthlyFlashcardsGenerated,
      lastResetDate: lastResetDate ?? this.lastResetDate,
    );
  }
}

/// Subscription tier types
enum SubscriptionTier { free, premium }

extension SubscriptionTierExtension on SubscriptionTier {
  /// Maximum monthly uploads allowed
  int get maxMonthlyUploads {
    switch (this) {
      case SubscriptionTier.free:
        return 3; // 3 uploads per month
      case SubscriptionTier.premium:
        return -1; // Unlimited
    }
  }

  /// Maximum flashcards generated per note
  int get maxFlashcardsPerNote {
    switch (this) {
      case SubscriptionTier.free:
        return 10; // 10 flashcards per note
      case SubscriptionTier.premium:
        return -1; // Unlimited
    }
  }

  /// Display name for the tier
  String get displayName {
    switch (this) {
      case SubscriptionTier.free:
        return 'Free';
      case SubscriptionTier.premium:
        return 'Premium';
    }
  }

  /// Price per month (in USD cents for in-app purchase)
  int get priceInCents {
    switch (this) {
      case SubscriptionTier.free:
        return 0;
      case SubscriptionTier.premium:
        return 499; // $4.99/month
    }
  }

  /// Features list for the tier
  List<String> get features {
    switch (this) {
      case SubscriptionTier.free:
        return [
          '3 uploads per month',
          '10 flashcards per upload',
          'Basic spaced repetition',
          'Ads supported',
        ];
      case SubscriptionTier.premium:
        return [
          'Unlimited uploads',
          'Unlimited flashcards',
          'Advanced spaced repetition',
          'No ads',
          'Priority AI processing',
          'Export to Anki',
        ];
    }
  }
}
