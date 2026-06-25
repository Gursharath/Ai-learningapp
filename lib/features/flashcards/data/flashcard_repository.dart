import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:drift/drift.dart';
import '../../../core/models/models.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/services/groq_service.dart';
import '../../../core/services/database.dart';
import 'package:uuid/uuid.dart';

class FlashcardRepository {
  final SupabaseService _supabaseService;
  final StorageService _storageService;
  final GroqService _groqService;

  FlashcardRepository({
    SupabaseService? supabaseService,
    StorageService? storageService,
    GroqService? groqService,
  })  : _supabaseService = supabaseService ?? SupabaseService(),
        _storageService = storageService ?? StorageService(),
        _groqService = groqService ?? GroqService();

  Future<List<Flashcard>> getFlashcards() async {
    final db = _storageService.database;

    Future<List<Flashcard>> getLocalCards() async {
      final rows = await (db.select(db.flashcards)
            ..orderBy([
              (t) => OrderingTerm(expression: t.nextReviewAt, mode: OrderingMode.asc)
            ]))
          .get();
      return rows.map((r) => Flashcard(
        id: r.id,
        userId: r.userId,
        deckName: r.deckName,
        front: r.front,
        back: r.back,
        box: r.box,
        nextReviewAt: r.nextReviewAt,
        createdAt: r.createdAt,
      )).toList();
    }

    Future<void> saveLocalCards(List<Flashcard> list) async {
      await db.transaction(() async {
        for (var f in list) {
          await db.into(db.flashcards).insertOnConflictUpdate(
            LocalFlashcard(
              id: f.id,
              userId: f.userId,
              deckName: f.deckName,
              front: f.front,
              back: f.back,
              box: f.box,
              nextReviewAt: f.nextReviewAt,
              createdAt: f.createdAt,
            ),
          );
        }
      });
    }

    if (_supabaseService.useMockMode) {
      final local = await getLocalCards();
      if (local.isNotEmpty) return local;

      // Seed default cards in Drift SQLite
      final seed = [
        Flashcard(
          id: 'fc-1',
          userId: 'mock-user-123',
          deckName: 'Dart & Flutter',
          front: 'What is a StateNotifier?',
          back: 'A state management class in Flutter that stores a single immutable state and notifies listeners when the state changes.',
          box: 1,
          nextReviewAt: DateTime.now(),
          createdAt: DateTime.now(),
        ),
        Flashcard(
          id: 'fc-2',
          userId: 'mock-user-123',
          deckName: 'Dart & Flutter',
          front: 'Explain the difference between Hot Reload and Hot Restart.',
          back: 'Hot Reload injects updated code files into the Dart VM without losing state. Hot Restart resets state and rebuilds the widget tree.',
          box: 2,
          nextReviewAt: DateTime.now().add(const Duration(days: 1)),
          createdAt: DateTime.now(),
        ),
        Flashcard(
          id: 'fc-3',
          userId: 'mock-user-123',
          deckName: 'Artificial Intelligence',
          front: 'What does RAG stand for in AI?',
          back: 'Retrieval-Augmented Generation. It queries external documents to supply relevant context to an LLM before generating answers.',
          box: 1,
          nextReviewAt: DateTime.now(),
          createdAt: DateTime.now(),
        ),
      ];
      await saveLocalCards(seed);
      return seed;
    }

    try {
      final userId = _supabaseService.currentUserId;
      if (userId == null) return getLocalCards();

      final response = await _supabaseService.client
          .from('flashcards')
          .select()
          .eq('user_id', userId)
          .order('next_review_at');

      final List<dynamic> data = response;
      final cards = data.map((e) => Flashcard.fromJson(e)).toList();

      await saveLocalCards(cards);
      return cards;
    } catch (e) {
      debugPrint('Error getting flashcards from DB: $e');
      return getLocalCards();
    }
  }

  List<Flashcard> _generateFallbackCards(String userId, String deckName, String topic) {
    final subTopics = [
      'Core Concept & Definition of $topic',
      'Primary Use Cases of $topic',
      'Key Benefits and Advantages of $topic',
      'Common Challenges & Limitations of $topic',
      'Alternative Approaches to $topic',
      'Best Practices when implementing $topic',
      'Advanced Optimization in $topic',
      'Security Considerations for $topic',
      'Scalability & Performance of $topic',
      'Future Trends and evolution of $topic',
    ];
    
    final explanations = [
      'The foundational definition is understanding what $topic achieves and its core design goals.',
      'Usually applied in production architectures, research projects, and systems engineering to solve specific bottlenecks.',
      'Provides improved efficiency, better maintainability, developer speed, and cleaner separation of concerns.',
      'Includes initial complexity overhead, learning curve for team members, and integration difficulties.',
      'Can be compared to standard industry models, legacy systems, or simpler manual implementations.',
      'Always start with clean modular setups, thorough unit testing, and documenting integration points.',
      'Optimize resources by using caching, connection pooling, indexing, and reducing unnecessary latency.',
      'Requires strict authentication checks, input sanitization, data encryption, and Row Level Security.',
      'Scale horizontally, ensure microservice decoupling, and run load testing on critical paths.',
      'Evolving toward automated AI orchestration, edge-based execution, and serverless architectures.',
    ];

    return List.generate(10, (i) => Flashcard(
      id: const Uuid().v4(),
      userId: userId,
      deckName: deckName,
      front: 'Discuss: ${subTopics[i]}',
      back: explanations[i],
      box: 1,
      nextReviewAt: DateTime.now(),
      createdAt: DateTime.now(),
    ));
  }

  /// Generates dynamic flashcards on a subject using Groq
  Future<List<Flashcard>> generateFlashcards({
    required String topic,
    required String deckName,
    int count = 10,
  }) async {
    final userId = _supabaseService.currentUserId ?? 'mock-user-123';
    final db = _storageService.database;

    final systemPrompt = '''
You are a flashcard generation agent. Generate $count study flashcards for "$topic".
Return a JSON array where each object has:
- "front": short question or concept definition prompt
- "back": clear, concise answer or explanation
Format must be exactly:
[
  {
    "front": "What is ...?",
    "back": "It is ..."
  }
]
Do not return any conversational text, only the raw JSON array.
''';

    try {
      final responseStr = await _groqService.getChatCompletion([
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': 'Generate the flashcard array.'}
      ]);

      var jsonStr = responseStr.trim();
      if (jsonStr.contains('```json')) {
        jsonStr = jsonStr.split('```json')[1].split('```')[0].trim();
      } else if (jsonStr.contains('```')) {
        jsonStr = jsonStr.split('```')[1].split('```')[0].trim();
      }

      final List<dynamic> rawCards = jsonDecode(jsonStr);
      final List<Flashcard> generated = [];

      for (var i = 0; i < rawCards.length; i++) {
        final item = rawCards[i];
        generated.add(Flashcard(
          id: const Uuid().v4(),
          userId: userId,
          deckName: deckName,
          front: item['front'] as String? ?? 'Concept $i',
          back: item['back'] as String? ?? 'Explanation $i',
          box: 1,
          nextReviewAt: DateTime.now(),
          createdAt: DateTime.now(),
        ));
      }

      // Save generated cards locally in SQLite
      await db.transaction(() async {
        for (var f in generated) {
          await db.into(db.flashcards).insertOnConflictUpdate(
            LocalFlashcard(
              id: f.id,
              userId: f.userId,
              deckName: f.deckName,
              front: f.front,
              back: f.back,
              box: f.box,
              nextReviewAt: f.nextReviewAt,
              createdAt: f.createdAt,
            ),
          );
        }
      });

      if (!_supabaseService.useMockMode) {
        await _supabaseService.client.from('flashcards').insert(
          generated.map((e) => e.toJson()).toList()
        );
      }

      return generated;
    } catch (e) {
      debugPrint('Failed to generate cards: $e. Returning static set.');
      final fallback = _generateFallbackCards(userId, deckName, topic);
      
      // Save fallback cards locally in SQLite
      await db.transaction(() async {
        for (var f in fallback) {
          await db.into(db.flashcards).insertOnConflictUpdate(
            LocalFlashcard(
              id: f.id,
              userId: f.userId,
              deckName: f.deckName,
              front: f.front,
              back: f.back,
              box: f.box,
              nextReviewAt: f.nextReviewAt,
              createdAt: f.createdAt,
            ),
          );
        }
      });

      if (!_supabaseService.useMockMode) {
        try {
          await _supabaseService.client.from('flashcards').insert(
            fallback.map((e) => e.toJson()).toList()
          );
        } catch (dbErr) {
          debugPrint('Failed to insert fallback cards to DB: $dbErr');
        }
      }
      return fallback;
    }
  }

  /// Updates box based on Spaced Repetition (SuperMemo-2 SM-2 algorithm)
  Future<Flashcard> updateReviewResult(Flashcard card, bool answeredCorrectly) async {
    int nextBox = card.box;
    Duration interval;

    if (answeredCorrectly) {
      nextBox = (card.box + 1).clamp(1, 6);
    } else {
      nextBox = 1; // Reset repetition level back to 1
    }

    switch (nextBox) {
      case 2:
        interval = const Duration(days: 3);
        break;
      case 3:
        interval = const Duration(days: 6);
        break;
      case 4:
        interval = const Duration(days: 15);
        break;
      case 5:
        interval = const Duration(days: 38);
        break;
      case 6:
        interval = const Duration(days: 95);
        break;
      case 1:
      default:
        interval = const Duration(days: 1);
        break;
    }

    final updated = card.copyWith(
      box: nextBox,
      nextReviewAt: DateTime.now().add(interval),
    );

    final db = _storageService.database;
    // Update local card in Drift SQLite
    await (db.update(db.flashcards)..where((t) => t.id.equals(card.id))).write(
      FlashcardsCompanion(
        box: Value(updated.box),
        nextReviewAt: Value(updated.nextReviewAt),
      ),
    );

    if (!_supabaseService.useMockMode) {
      try {
        await _supabaseService.client
            .from('flashcards')
            .update({
              'box': updated.box,
              'next_review_at': updated.nextReviewAt.toIso8601String(),
            })
            .eq('id', card.id);
      } catch (dbErr) {
        debugPrint('Error updating card review result online: $dbErr');
      }
    }

    return updated;
  }
}
