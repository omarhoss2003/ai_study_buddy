import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/study_note.dart';
import '../models/flashcard.dart';
import '../models/user_subscription.dart';

/// Storage Service - Handles local database and preferences storage
class StorageService {
  static Database? _database;
  static const String _dbName = 'study_ai.db';
  static const int _dbVersion = 2; // Incremented for user_stats table

  // Table names
  static const String _notesTable = 'study_notes';
  static const String _flashcardsTable = 'flashcards';
  static const String _userStatsTable = 'user_stats';

  /// Get database instance
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Initialize database
  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    // For development: Delete old database to force recreation
    // TODO: Remove this in production after first release
    try {
      await deleteDatabase(path);
      print('Old database deleted for migration');
    } catch (e) {
      print('No old database to delete: $e');
    }

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Create database tables
  Future<void> _onCreate(Database db, int version) async {
    // Study notes table
    await db.execute('''
      CREATE TABLE $_notesTable (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        filePath TEXT NOT NULL,
        extractedText TEXT,
        createdAt TEXT NOT NULL,
        lastModified TEXT,
        fileType TEXT NOT NULL
      )
    ''');

    // Flashcards table
    await db.execute('''
      CREATE TABLE $_flashcardsTable (
        id TEXT PRIMARY KEY,
        noteId TEXT NOT NULL,
        question TEXT NOT NULL,
        answer TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        lastReviewedAt TEXT,
        reviewCount INTEGER DEFAULT 0,
        easeFactor REAL DEFAULT 2.5,
        interval INTEGER DEFAULT 0,
        lastDifficulty INTEGER,
        FOREIGN KEY (noteId) REFERENCES $_notesTable (id) ON DELETE CASCADE
      )
    ''');

    // User statistics table
    await db.execute('''
      CREATE TABLE $_userStatsTable (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        total_cards_created INTEGER DEFAULT 0,
        total_reviews_today INTEGER DEFAULT 0,
        streak_days INTEGER DEFAULT 0,
        last_review_date TEXT
      )
    ''');

    // Initialize user stats with default values
    await db.insert(_userStatsTable, {
      'id': 1,
      'total_cards_created': 0,
      'total_reviews_today': 0,
      'streak_days': 0,
      'last_review_date': DateTime.now().toIso8601String(),
    });

    // Create indexes for better query performance
    await db.execute(
      'CREATE INDEX idx_flashcards_noteId ON $_flashcardsTable(noteId)',
    );
    await db.execute(
      'CREATE INDEX idx_flashcards_lastReviewedAt ON $_flashcardsTable(lastReviewedAt)',
    );
  }

  /// Handle database upgrades
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Migration from v1 to v2: Add user_stats table
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS $_userStatsTable (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          total_cards_created INTEGER DEFAULT 0,
          total_reviews_today INTEGER DEFAULT 0,
          streak_days INTEGER DEFAULT 0,
          last_review_date TEXT
        )
      ''');

      // Initialize user stats if not exists
      final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM $_userStatsTable'),
      );
      if (count == 0) {
        await db.insert(_userStatsTable, {
          'id': 1,
          'total_cards_created': 0,
          'total_reviews_today': 0,
          'streak_days': 0,
          'last_review_date': DateTime.now().toIso8601String(),
        });
      }
    }
  }

  // ==================== Study Notes Operations ====================

  /// Save a study note
  Future<void> saveNote(StudyNote note) async {
    final db = await database;
    await db.insert(
      _notesTable,
      note.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get a study note by ID
  Future<StudyNote?> getNoteById(String id) async {
    final db = await database;
    final results = await db.query(
      _notesTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (results.isEmpty) return null;
    return StudyNote.fromMap(results.first);
  }

  /// Get all study notes
  Future<List<StudyNote>> getAllNotes() async {
    final db = await database;
    final results = await db.query(_notesTable, orderBy: 'createdAt DESC');

    return results.map((map) => StudyNote.fromMap(map)).toList();
  }

  /// Delete a study note
  Future<void> deleteNote(String id) async {
    final db = await database;
    await db.delete(_notesTable, where: 'id = ?', whereArgs: [id]);
  }

  // ==================== Flashcards Operations ====================

  /// Save a flashcard
  Future<void> saveFlashcard(Flashcard flashcard) async {
    final db = await database;
    await db.insert(
      _flashcardsTable,
      flashcard.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Save multiple flashcards and update stats
  Future<void> saveFlashcards(List<Flashcard> flashcards) async {
    final db = await database;
    final batch = db.batch();

    for (var flashcard in flashcards) {
      batch.insert(
        _flashcardsTable,
        flashcard.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);

    // Update total cards created in stats
    await _incrementTotalCardsCreated(flashcards.length);
  }

  /// Get all flashcards for a note
  Future<List<Flashcard>> getFlashcardsByNoteId(String noteId) async {
    final db = await database;
    final results = await db.query(
      _flashcardsTable,
      where: 'noteId = ?',
      whereArgs: [noteId],
      orderBy: 'createdAt ASC',
    );

    return results.map((map) => Flashcard.fromMap(map)).toList();
  }

  /// Get all flashcards
  Future<List<Flashcard>> getAllFlashcards() async {
    final db = await database;
    final results = await db.query(_flashcardsTable, orderBy: 'createdAt DESC');

    return results.map((map) => Flashcard.fromMap(map)).toList();
  }

  /// Get flashcards due for review
  Future<List<Flashcard>> getDueFlashcards() async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    final results = await db.query(
      _flashcardsTable,
      where:
          'lastReviewedAt IS NULL OR datetime(lastReviewedAt, "+" || interval || " days") <= datetime(?)',
      whereArgs: [now],
      orderBy: 'lastReviewedAt ASC',
    );

    return results.map((map) => Flashcard.fromMap(map)).toList();
  }

  /// Update a flashcard
  Future<void> updateFlashcard(Flashcard flashcard) async {
    final db = await database;
    await db.update(
      _flashcardsTable,
      flashcard.toMap(),
      where: 'id = ?',
      whereArgs: [flashcard.id],
    );
  }

  /// Delete a flashcard
  Future<void> deleteFlashcard(String id) async {
    final db = await database;
    await db.delete(_flashcardsTable, where: 'id = ?', whereArgs: [id]);
  }

  /// Get flashcards due for review today (simplified check)
  Future<List<Flashcard>> getFlashcardsDueToday() async {
    final db = await database;
    final today = DateTime.now();
    final endOfDay = DateTime(
      today.year,
      today.month,
      today.day,
      23,
      59,
      59,
    ).toIso8601String();

    // Get flashcards that are due (either never reviewed or due date has passed)
    // SQLite doesn't support NULLS FIRST/LAST, so we use CASE to sort NULLs first
    final results = await db.query(
      _flashcardsTable,
      where:
          'lastReviewedAt IS NULL OR datetime(lastReviewedAt, "+" || interval || " days") <= datetime(?)',
      whereArgs: [endOfDay],
      orderBy:
          'CASE WHEN lastReviewedAt IS NULL THEN 0 ELSE 1 END, lastReviewedAt ASC',
      limit: 50, // Limit to 50 cards per day for manageable review sessions
    );

    return results.map((map) => Flashcard.fromMap(map)).toList();
  }

  /// Update flashcard review schedule after review (SM-2 Algorithm)
  /// This is handled by the Flashcard model's updateAfterReview method
  Future<void> updateReviewSchedule(Flashcard flashcard) async {
    await updateFlashcard(flashcard);
    await _incrementTodayReviews();
    await _updateStreak();
  }

  // ==================== User Subscription Operations ====================

  /// Save user subscription
  Future<void> saveSubscription(UserSubscription subscription) async {
    final prefs = await SharedPreferences.getInstance();
    final json = subscription.toMap();

    for (var entry in json.entries) {
      if (entry.value is String) {
        await prefs.setString('sub_${entry.key}', entry.value as String);
      } else if (entry.value is int) {
        await prefs.setInt('sub_${entry.key}', entry.value as int);
      } else if (entry.value is bool) {
        await prefs.setBool('sub_${entry.key}', entry.value as bool);
      }
    }
  }

  /// Get user subscription
  Future<UserSubscription?> getSubscription() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('sub_userId');

    if (userId == null) return null;

    return UserSubscription.fromMap({
      'userId': userId,
      'tier': prefs.getInt('sub_tier') ?? 0,
      'subscriptionStart': prefs.getString('sub_subscriptionStart'),
      'subscriptionEnd': prefs.getString('sub_subscriptionEnd'),
      'isActive': prefs.getBool('sub_isActive') ?? false,
      'monthlyUploadsUsed': prefs.getInt('sub_monthlyUploadsUsed') ?? 0,
      'monthlyFlashcardsGenerated':
          prefs.getInt('sub_monthlyFlashcardsGenerated') ?? 0,
      'lastResetDate':
          prefs.getString('sub_lastResetDate') ??
          DateTime.now().toIso8601String(),
    });
  }

  // ==================== Statistics ====================

  /// Get total count of notes
  Future<int> getNotesCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $_notesTable',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Get total count of flashcards
  Future<int> getFlashcardsCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $_flashcardsTable',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ==================== User Statistics Operations ====================

  /// Get user statistics
  Future<Map<String, dynamic>> getUserStats() async {
    final db = await database;
    final result = await db.query(_userStatsTable, where: 'id = 1', limit: 1);

    if (result.isEmpty) {
      // Initialize if not exists
      await db.insert(_userStatsTable, {
        'id': 1,
        'total_cards_created': 0,
        'total_reviews_today': 0,
        'streak_days': 0,
        'last_review_date': DateTime.now().toIso8601String(),
      });
      return {
        'total_cards_created': 0,
        'total_reviews_today': 0,
        'streak_days': 0,
        'last_review_date': DateTime.now().toIso8601String(),
      };
    }

    return result.first;
  }

  /// Increment total cards created counter
  Future<void> _incrementTotalCardsCreated(int count) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE $_userStatsTable SET total_cards_created = total_cards_created + ? WHERE id = 1',
      [count],
    );
  }

  /// Increment today's review counter
  Future<void> _incrementTodayReviews() async {
    final db = await database;
    final stats = await getUserStats();
    final lastReviewDate = DateTime.parse(stats['last_review_date'] as String);
    final today = DateTime.now();

    // Reset counter if it's a new day
    if (!_isSameDay(lastReviewDate, today)) {
      await db.update(_userStatsTable, {
        'total_reviews_today': 1,
        'last_review_date': today.toIso8601String(),
      }, where: 'id = 1');
    } else {
      await db.rawUpdate(
        'UPDATE $_userStatsTable SET total_reviews_today = total_reviews_today + 1, last_review_date = ? WHERE id = 1',
        [today.toIso8601String()],
      );
    }
  }

  /// Update streak days
  Future<void> _updateStreak() async {
    final db = await database;
    final stats = await getUserStats();
    final lastReviewDate = DateTime.parse(stats['last_review_date'] as String);
    final today = DateTime.now();
    final currentStreak = stats['streak_days'] as int;

    if (_isSameDay(lastReviewDate, today)) {
      // Same day, no streak change
      return;
    } else if (_isConsecutiveDay(lastReviewDate, today)) {
      // Consecutive day, increment streak
      await db.update(_userStatsTable, {
        'streak_days': currentStreak + 1,
      }, where: 'id = 1');
    } else {
      // Streak broken, reset to 1
      await db.update(_userStatsTable, {'streak_days': 1}, where: 'id = 1');
    }
  }

  /// Check if two dates are the same day
  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  /// Check if date2 is the day after date1
  bool _isConsecutiveDay(DateTime date1, DateTime date2) {
    final nextDay = DateTime(date1.year, date1.month, date1.day + 1);
    return _isSameDay(nextDay, date2);
  }

  /// Reset today's review counter (call at midnight or app start)
  Future<void> resetTodayReviews() async {
    final db = await database;
    final stats = await getUserStats();
    final lastReviewDate = DateTime.parse(stats['last_review_date'] as String);
    final today = DateTime.now();

    if (!_isSameDay(lastReviewDate, today)) {
      await db.update(_userStatsTable, {
        'total_reviews_today': 0,
      }, where: 'id = 1');
    }
  }

  /// Close database
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
