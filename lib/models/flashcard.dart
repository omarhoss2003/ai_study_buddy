/// Represents a single flashcard generated from study notes
class Flashcard {
  final String id;
  final String noteId; // Reference to parent StudyNote
  final String question;
  final String answer;
  final DateTime createdAt;
  final DateTime? lastReviewedAt;
  final int reviewCount;
  final double easeFactor; // For spaced repetition (2.5 default)
  final int interval; // Days until next review
  final FlashcardDifficulty? lastDifficulty;

  Flashcard({
    required this.id,
    required this.noteId,
    required this.question,
    required this.answer,
    required this.createdAt,
    this.lastReviewedAt,
    this.reviewCount = 0,
    this.easeFactor = 2.5,
    this.interval = 0,
    this.lastDifficulty,
  });

  /// Convert from Map (from database)
  factory Flashcard.fromMap(Map<String, dynamic> map) {
    return Flashcard(
      id: map['id'] as String,
      noteId: map['noteId'] as String,
      question: map['question'] as String,
      answer: map['answer'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
      lastReviewedAt: map['lastReviewedAt'] != null
          ? DateTime.parse(map['lastReviewedAt'] as String)
          : null,
      reviewCount: map['reviewCount'] as int? ?? 0,
      easeFactor: map['easeFactor'] as double? ?? 2.5,
      interval: map['interval'] as int? ?? 0,
      lastDifficulty: map['lastDifficulty'] != null
          ? FlashcardDifficulty.values[map['lastDifficulty'] as int]
          : null,
    );
  }

  /// Convert to Map (for database storage)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'noteId': noteId,
      'question': question,
      'answer': answer,
      'createdAt': createdAt.toIso8601String(),
      'lastReviewedAt': lastReviewedAt?.toIso8601String(),
      'reviewCount': reviewCount,
      'easeFactor': easeFactor,
      'interval': interval,
      'lastDifficulty': lastDifficulty?.index,
    };
  }

  /// Update flashcard after review (Spaced Repetition Algorithm)
  Flashcard updateAfterReview(FlashcardDifficulty difficulty) {
    double newEaseFactor = easeFactor;
    int newInterval = interval;

    // SM-2 Algorithm (simplified)
    switch (difficulty) {
      case FlashcardDifficulty.easy:
        newEaseFactor = (easeFactor + 0.15).clamp(1.3, 2.5);
        newInterval = (interval * newEaseFactor * 1.3).round();
        break;
      case FlashcardDifficulty.good:
        newInterval = (interval * newEaseFactor).round();
        break;
      case FlashcardDifficulty.hard:
        newEaseFactor = (easeFactor - 0.15).clamp(1.3, 2.5);
        newInterval = (interval * 0.7).round();
        break;
      case FlashcardDifficulty.again:
        newEaseFactor = (easeFactor - 0.2).clamp(1.3, 2.5);
        newInterval = 1; // Review tomorrow
        break;
    }

    // First review
    if (reviewCount == 0) {
      newInterval = 1;
    }

    return copyWith(
      lastReviewedAt: DateTime.now(),
      reviewCount: reviewCount + 1,
      easeFactor: newEaseFactor,
      interval: newInterval.clamp(1, 365),
      lastDifficulty: difficulty,
    );
  }

  /// Check if card is due for review
  bool get isDue {
    if (lastReviewedAt == null) return true;
    final nextReview = lastReviewedAt!.add(Duration(days: interval));
    return DateTime.now().isAfter(nextReview);
  }

  /// Create a copy with updated fields
  Flashcard copyWith({
    String? id,
    String? noteId,
    String? question,
    String? answer,
    DateTime? createdAt,
    DateTime? lastReviewedAt,
    int? reviewCount,
    double? easeFactor,
    int? interval,
    FlashcardDifficulty? lastDifficulty,
  }) {
    return Flashcard(
      id: id ?? this.id,
      noteId: noteId ?? this.noteId,
      question: question ?? this.question,
      answer: answer ?? this.answer,
      createdAt: createdAt ?? this.createdAt,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      reviewCount: reviewCount ?? this.reviewCount,
      easeFactor: easeFactor ?? this.easeFactor,
      interval: interval ?? this.interval,
      lastDifficulty: lastDifficulty ?? this.lastDifficulty,
    );
  }
}

/// Difficulty rating for flashcard review
enum FlashcardDifficulty {
  again, // Forgot completely
  hard, // Remembered with difficulty
  good, // Remembered correctly
  easy, // Remembered easily
}
