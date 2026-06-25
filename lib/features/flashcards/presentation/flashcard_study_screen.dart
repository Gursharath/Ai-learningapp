import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/services/providers.dart';

class FlashcardStudyScreen extends ConsumerStatefulWidget {
  final String deckName;

  const FlashcardStudyScreen({
    super.key,
    required this.deckName,
  });

  @override
  ConsumerState<FlashcardStudyScreen> createState() => _FlashcardStudyScreenState();
}

class _FlashcardStudyScreenState extends ConsumerState<FlashcardStudyScreen> with SingleTickerProviderStateMixin {
  List<Flashcard> _cards = [];
  int _currentIndex = 0;
  bool _loading = true;
  bool _showBack = false;
  int _totalDeckCount = 0;
  bool _generating = false;
  final _topicController = TextEditingController(text: 'Flutter Development');

  late AnimationController _flipController;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _loadCards();
  }

  @override
  void dispose() {
    _flipController.dispose();
    _topicController.dispose();
    super.dispose();
  }

  void _loadCards({bool forcePreview = false}) async {
    final repo = ref.read(flashcardRepositoryProvider);
    final all = await repo.getFlashcards();
    
    setState(() {
      final deckCards = all.where((element) => element.deckName == widget.deckName).toList();
      
      if (forcePreview) {
        _cards = deckCards;
      } else {
        _cards = deckCards.where((element) => 
          element.nextReviewAt.isBefore(DateTime.now().add(const Duration(minutes: 5)))
        ).toList();
      }
      
      _totalDeckCount = deckCards.length;
      _loading = false;
    });
  }

  void _flipCard() {
    if (_showBack) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() {
      _showBack = !_showBack;
    });
  }

  void _submitReview(bool remembered) async {
    if (_cards.isEmpty) return;
    
    final repo = ref.read(flashcardRepositoryProvider);
    final current = _cards[_currentIndex];
    
    // Animate resetting visual state before updating list
    if (_showBack) {
      _flipController.reverse();
      _showBack = false;
    }
    
    await repo.updateReviewResult(current, remembered);
    
    setState(() {
      if (_currentIndex < _cards.length - 1) {
        _currentIndex++;
      } else {
        // Finished deck study session
        _cards.clear();
      }
    });

    // Refresh XP
    ref.read(authProvider.notifier).checkAuthStatus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Navigator.canPop(context)
            ? const BackButton()
            : IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => ref.read(mainScaffoldKeyProvider).currentState?.openDrawer(),
              ),
        title: Text('Revision: ${widget.deckName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _loading 
          ? const Center(child: CircularProgressIndicator())
          : _cards.isEmpty
              ? _buildCompletionScreen()
              : _buildStudyWorkspace(),
    );
  }

  Widget _buildStudyWorkspace() {
    final card = _cards[_currentIndex];

    // Calculate SM-2 intervals for button labels
    final nextRememberedBox = (card.box + 1).clamp(1, 6);
    String rememberedInterval = 'tomorrow';
    switch (nextRememberedBox) {
      case 2:
        rememberedInterval = 'in 3 days';
        break;
      case 3:
        rememberedInterval = 'in 6 days';
        break;
      case 4:
        rememberedInterval = 'in 15 days';
        break;
      case 5:
        rememberedInterval = 'in 38 days';
        break;
      case 6:
        rememberedInterval = 'in 95 days';
        break;
    }

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // SM-2 Info & Progress indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryCyan.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'SM-2 Level ${card.box}/6',
                  style: const TextStyle(color: AppTheme.primaryCyan, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                'Card ${_currentIndex + 1} of ${_cards.length}',
                style: const TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Flip animated Card container
          Expanded(
            child: GestureDetector(
              onTap: _flipCard,
              child: AnimatedBuilder(
                animation: _flipController,
                builder: (context, child) {
                  // Standard 3D rotation transform along the Y axis
                  final transform = Matrix4.identity()
                    ..setEntry(3, 2, 0.001) // perspective
                    ..rotateY(_flipController.value * pi);

                  return Transform(
                    transform: transform,
                    alignment: Alignment.center,
                    child: _flipController.value < 0.5 
                        ? _buildCardSide(card.front, isFront: true)
                        : Transform(
                            transform: Matrix4.identity()..rotateY(pi),
                            alignment: Alignment.center,
                            child: _buildCardSide(card.back, isFront: false),
                          ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 36),

          // Action revision buttons
          if (_showBack) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _submitReview(false),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.redAccent),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.thumb_down_outlined, color: Colors.redAccent, size: 18),
                    label: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Forgot', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                        SizedBox(height: 2),
                        Text('Review tomorrow', style: TextStyle(color: Colors.redAccent, fontSize: 9, fontWeight: FontWeight.normal)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _submitReview(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentEmerald,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.thumb_up_outlined, size: 18),
                    label: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Remembered', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white)),
                        const SizedBox(height: 2),
                        Text('Review $rememberedInterval', style: const TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.normal)),
                      ],
                    ),
                  ),
                ),
              ],
            ).animate().slideY(begin: 0.1, duration: 200.ms),
          ] else ...[
            ElevatedButton(
              onPressed: _flipCard,
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
              child: const Text('Reveal Card Answer'),
            ).animate().fade(),
          ],
        ],
      ),
    );
  }

  Widget _buildCardSide(String content, {required bool isFront}) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isFront
              ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
              : [const Color(0xFF111827), const Color(0xFF1F2937)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isFront 
              ? AppTheme.primaryIndigo.withValues(alpha: 0.25)
              : AppTheme.primaryCyan.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isFront ? Icons.quiz_outlined : Icons.lightbulb_outline,
                color: isFront ? AppTheme.primaryIndigo : AppTheme.accentEmerald,
                size: 32,
              ),
              const SizedBox(height: 24),
              Text(
                content,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isFront ? Colors.white : const Color(0xFFE2E8F0),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                isFront ? 'Tap card to flip front' : 'Rate your recall accuracy below',
                style: const TextStyle(fontSize: 10, color: Colors.white24),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompletionScreen() {
    if (_generating) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppTheme.primaryCyan),
            SizedBox(height: 16),
            Text('Generating AI Flashcards...', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Our study agent is parsing topic parameters...', style: TextStyle(color: Colors.white38, fontSize: 11)),
          ],
        ),
      );
    }

    if (_totalDeckCount == 0) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.amp_stories_outlined, size: 84, color: AppTheme.primaryCyan).animate().scale(),
            const SizedBox(height: 24),
            const Text(
              'No Flashcards Found',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'There are no flashcards in this deck yet. Type any subject or topic below, and our AI study agent will generate 5 customized flashcards for your revision!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, height: 1.4, fontSize: 13),
            ),
            const SizedBox(height: 32),
            TextField(
              controller: _topicController,
              decoration: const InputDecoration(
                labelText: 'Topic to study',
                hintText: 'e.g. Flutter State Management, Algorithms, Organic Chemistry',
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                final topic = _topicController.text.trim();
                if (topic.isNotEmpty) {
                  _generateCards(topic);
                }
              },
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Generate AI Flashcards'),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to Dashboard', style: TextStyle(color: Colors.white38)),
            ),
          ],
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_outline, size: 84, color: AppTheme.accentEmerald).animate().scale(),
            const SizedBox(height: 24),
            Text(
              'Deck Completed!',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'You have reviewed all due cards in this SM-2 deck. AI revision agent will adjust schedules accordingly.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, height: 1.4),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to Dashboard'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _loading = true;
                });
                _loadCards(forcePreview: true);
              },
              icon: const Icon(Icons.menu_book),
              label: const Text('Study Anyway (Preview Mode)'),
            ),
          ],
        ),
      ),
    );
  }

  void _generateCards(String topic) async {
    setState(() {
      _generating = true;
    });
    try {
      final repo = ref.read(flashcardRepositoryProvider);
      await repo.generateFlashcards(topic: topic, deckName: widget.deckName);
      _loadCards();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating flashcards: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _generating = false;
        });
      }
    }
  }
}
