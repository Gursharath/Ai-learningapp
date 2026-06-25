import 'package:flutter/foundation.dart';
import '../../core/models/models.dart';
import '../../core/services/groq_service.dart';
import '../rag_chat/data/rag_repository.dart';
import '../flashcards/data/flashcard_repository.dart';
import '../quiz/data/quiz_repository.dart';
import '../auth/data/auth_repository.dart';

// Specialized AI Agents



class QuizAgent {
  final GroqService _groq;
  QuizAgent(this._groq);

  Future<String> evaluateFreeformResponse(QuizQuestion question, String studentResponse) async {
    final prompt = '''
Question: "${question.question}"
Correct Answer Reference: "${question.correctAnswer}"
Student Answer: "$studentResponse"
Explanation: "${question.explanation}"

Please evaluate this answer. Grade it from 0 to 10. Explain what was correct and what can be improved.
''';
    return _groq.getChatCompletion([
      {'role': 'system', 'content': 'You are the Quiz Agent. You evaluate quiz attempts and explain topics.'},
      {'role': 'user', 'content': prompt}
    ]);
  }
}

class RevisionAgent {
  final FlashcardRepository _flashcardRepo;
  RevisionAgent(this._flashcardRepo);

  Future<List<String>> identifyWeakTopics() async {
    final cards = await _flashcardRepo.getFlashcards();
    // Cards in Box 1 or Box 2 represent weaker topics
    final weakCards = cards.where((element) => element.box <= 2).toList();
    
    final topics = weakCards.map((e) => e.deckName).toSet().toList();
    if (topics.isEmpty) {
      return ['General Foundations'];
    }
    return topics;
  }
}

class KnowledgeAgent {
  final RagRepository _rag;
  final GroqService _groq;

  KnowledgeAgent(this._rag, this._groq);

  Future<Stream<String>> answerWithKnowledge(String query) async {
    // 1. Vector Search Similarity Query
    final chunks = await _rag.querySimilarChunks(query, matchCount: 3);

    // 2. Format grounding context
    final StringBuffer contextBuffer = StringBuffer();
    for (var chunk in chunks) {
      contextBuffer.writeln('Source: ${chunk['metadata']?['source_name'] ?? 'Document'}');
      contextBuffer.writeln('Content: ${chunk['content']}');
      contextBuffer.writeln('---');
    }

    final systemPrompt = '''
You are the Knowledge Agent. You answer user queries grounded strictly on the retrieved document context below.
Always cite your source names directly in your response (e.g. "[Source: notes.pdf]").
If the context does not contain enough information to answer the question, state it, and use your baseline knowledge to politely guide the student.

Retrieved Context:
${contextBuffer.toString()}
''';

    return _groq.getChatCompletionStream([
      {'role': 'system', 'content': systemPrompt},
      {'role': 'user', 'content': query}
    ]);
  }
}

class MotivationAgent {
  final AuthRepository _auth;
  final GroqService _groq;

  MotivationAgent(this._auth, this._groq);

  Future<String> getStreakEnforcementMessage() async {
    final profile = await _auth.getCurrentProfile();
    final streak = profile?.streak ?? 0;
    final level = profile?.level ?? 1;

    final prompt = '''
Student Streak: $streak days
Student Level: $level
Send an inspiring and highly motivational 2-3 sentence message to keep them studying today! Keep it exciting and energetic. Use emojis.
''';
    return _groq.getChatCompletion([
      {'role': 'system', 'content': 'You are the Motivation Agent. You encourage and build up learners.'},
      {'role': 'user', 'content': prompt}
    ]);
  }
}

// Agent Orchestration Layer
class AgentOrchestrator {
  final GroqService _groq;
  final RagRepository _rag;
  final FlashcardRepository _flashcardRepo;
  final AuthRepository _authRepo;


  late final QuizAgent quizAgent;
  late final RevisionAgent revisionAgent;
  late final KnowledgeAgent knowledgeAgent;
  late final MotivationAgent motivationAgent;

  AgentOrchestrator({
    GroqService? groq,
    RagRepository? rag,
    FlashcardRepository? flashcardRepo,
    AuthRepository? authRepo,
  })  : _groq = groq ?? GroqService(),
        _rag = rag ?? RagRepository(),
        _flashcardRepo = flashcardRepo ?? FlashcardRepository(),
        _authRepo = authRepo ?? AuthRepository() {

    quizAgent = QuizAgent(_groq);
    revisionAgent = RevisionAgent(_flashcardRepo);
    knowledgeAgent = KnowledgeAgent(_rag, _groq);
    motivationAgent = MotivationAgent(_authRepo, _groq);
  }

  /// Determines the intent and dispatches to the most appropriate specialized agent
  Future<Stream<String>> processQueryStream(String query) async {
    final classificationPrompt = '''
Classify the user intent of the query: "$query".
Available intent categories:
1. KNOWLEDGE: Asking questions about files, uploads, facts, or concepts.
2. MOTIVATION: Expressing tiredness, wanting to quit, or checking streaks.
3. OTHER: Default conversation.

Output only the category name in uppercase (KNOWLEDGE, MOTIVATION, OTHER).
''';

    try {
      final classification = await _groq.getChatCompletion([
        {'role': 'system', 'content': classificationPrompt},
        {'role': 'user', 'content': 'Classify now.'}
      ]);

      final intent = classification.trim().toUpperCase();

      if (intent.contains('KNOWLEDGE')) {
        return await knowledgeAgent.answerWithKnowledge(query);
      } else if (intent.contains('MOTIVATION')) {
        final msg = await motivationAgent.getStreakEnforcementMessage();
        return Stream.value(msg);
      }
    } catch (e) {
      debugPrint('Agent orchestration routing failed: $e. Falling back to general chat.');
    }

    // Default general routing
    return _groq.getChatCompletionStream([
      {'role': 'system', 'content': 'You are the LearnFlow AI assistant coordination layer. Help the student with any educational queries.'},
      {'role': 'user', 'content': query}
    ]);
  }
}
