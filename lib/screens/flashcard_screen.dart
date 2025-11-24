import 'package:flutter/material.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import '../models/flashcard.dart';
import '../services/storage_service.dart';

/// Flashcard screen - Displays flashcards with swipeable interface
class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({super.key});

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  final CardSwiperController _swiperController = CardSwiperController();
  final _storageService = StorageService();

  bool _showAnswer = false;
  int _currentIndex = 0;
  bool _isLoading = true;

  List<Flashcard> _flashcards = [];

  @override
  void initState() {
    super.initState();
    _loadFlashcards();
  }

  @override
  void dispose() {
    _swiperController.dispose();
    super.dispose();
  }

  Future<void> _loadFlashcards() async {
    try {
      setState(() => _isLoading = true);

      // Load all flashcards (or use getDueFlashcards() for spaced repetition)
      final flashcards = await _storageService.getAllFlashcards();

      if (!mounted) return;

      setState(() {
        _flashcards = flashcards;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load flashcards: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Session'),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: _showOptions,
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // Progress indicator
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        LinearProgressIndicator(
                          value: _flashcards.isEmpty
                              ? 0
                              : (_currentIndex + 1) / _flashcards.length,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _flashcards.isEmpty
                              ? 'No flashcards'
                              : 'Card ${_currentIndex + 1} of ${_flashcards.length}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),

                  // Flashcard swiper
                  Expanded(
                    child: _flashcards.isEmpty
                        ? _buildEmptyState()
                        : Padding(
                            padding: const EdgeInsets.all(16),
                            child: CardSwiper(
                              controller: _swiperController,
                              cardsCount: _flashcards.length,
                              onSwipe: _onSwipe,
                              numberOfCardsDisplayed: 2,
                              backCardOffset: const Offset(0, 20),
                              padding: const EdgeInsets.all(8),
                              cardBuilder:
                                  (
                                    context,
                                    index,
                                    percentThresholdX,
                                    percentThresholdY,
                                  ) {
                                    return _buildFlashcard(_flashcards[index]);
                                  },
                            ),
                          ),
                  ),

                  // Action buttons
                  if (_flashcards.isNotEmpty) _buildActionButtons(),
                ],
              ),
      ),
    );
  }

  Widget _buildFlashcard(Flashcard flashcard) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _showAnswer = !_showAnswer;
        });
      },
      child: Card(
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _showAnswer
                  ? [Colors.green[100]!, Colors.green[50]!]
                  : [Colors.blue[100]!, Colors.blue[50]!],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _showAnswer ? Icons.check_circle : Icons.help_outline,
                size: 48,
                color: _showAnswer ? Colors.green : Colors.blue,
              ),
              const SizedBox(height: 24),
              Text(
                _showAnswer ? 'ANSWER' : 'QUESTION',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _showAnswer ? Colors.green[700] : Colors.blue[700],
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Text(
                      _showAnswer ? flashcard.answer : flashcard.question,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _showAnswer ? 'Tap to see question' : 'Tap to reveal answer',
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildDifficultyButton(
            icon: Icons.close,
            label: 'Again',
            color: Colors.red,
            difficulty: FlashcardDifficulty.again,
          ),
          _buildDifficultyButton(
            icon: Icons.remove,
            label: 'Hard',
            color: Colors.orange,
            difficulty: FlashcardDifficulty.hard,
          ),
          _buildDifficultyButton(
            icon: Icons.check,
            label: 'Good',
            color: Colors.blue,
            difficulty: FlashcardDifficulty.good,
          ),
          _buildDifficultyButton(
            icon: Icons.done_all,
            label: 'Easy',
            color: Colors.green,
            difficulty: FlashcardDifficulty.easy,
          ),
        ],
      ),
    );
  }

  Widget _buildDifficultyButton({
    required IconData icon,
    required String label,
    required Color color,
    required FlashcardDifficulty difficulty,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filled(
          onPressed: () => _handleDifficultySelection(difficulty),
          icon: Icon(icon),
          color: Colors.white,
          style: IconButton.styleFrom(
            backgroundColor: color,
            padding: const EdgeInsets.all(16),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.style_outlined, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'No flashcards to review',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Upload study materials to generate flashcards',
            style: TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pushNamed(context, '/upload');
            },
            icon: const Icon(Icons.upload_file),
            label: const Text('Upload Note'),
          ),
        ],
      ),
    );
  }

  bool _onSwipe(
    int previousIndex,
    int? currentIndex,
    CardSwiperDirection direction,
  ) {
    // Map swipe direction to difficulty
    FlashcardDifficulty? difficulty;
    switch (direction) {
      case CardSwiperDirection.left:
        difficulty = FlashcardDifficulty.again;
        break;
      case CardSwiperDirection.right:
        difficulty = FlashcardDifficulty.good;
        break;
      case CardSwiperDirection.top:
        difficulty = FlashcardDifficulty.easy;
        break;
      case CardSwiperDirection.bottom:
        difficulty = FlashcardDifficulty.hard;
        break;
      default:
        break;
    }

    if (difficulty != null) {
      _handleDifficultySelection(difficulty);
    }

    setState(() {
      _currentIndex = currentIndex ?? _flashcards.length;
      _showAnswer = false;
    });

    // Check if we've finished all cards
    if (currentIndex == null) {
      _showCompletionDialog();
      return false;
    }

    return true;
  }

  void _handleDifficultySelection(FlashcardDifficulty difficulty) async {
    final currentCard = _flashcards[_currentIndex];
    final updatedCard = currentCard.updateAfterReview(difficulty);

    // Save updated flashcard to database
    try {
      await _storageService.updateReviewSchedule(updatedCard);
      print('Card reviewed with difficulty: ${difficulty.name}');
      print('Next review in ${updatedCard.interval} days');
    } catch (e) {
      print('Failed to update flashcard: $e');
    }
  }

  void _showOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit Flashcard'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Implement edit functionality
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Delete Flashcard'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Implement delete functionality
              },
            ),
            ListTile(
              leading: const Icon(Icons.shuffle),
              title: const Text('Shuffle Cards'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Implement shuffle functionality
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🎉 Great job!'),
        content: const Text(
          'You\'ve completed this study session.\n\nKeep up the great work!',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _currentIndex = 0;
                _showAnswer = false;
              });
            },
            child: const Text('Review Again'),
          ),
        ],
      ),
    );
  }
}
