import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/models/models.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/services/groq_service.dart';
import '../../auth/data/auth_repository.dart';
import 'package:uuid/uuid.dart';

class QuizRepository {
  final SupabaseService _supabaseService;
  final StorageService _storageService;
  final GroqService _groqService;

  QuizRepository({
    SupabaseService? supabaseService,
    StorageService? storageService,
    GroqService? groqService,
  })  : _supabaseService = supabaseService ?? SupabaseService(),
        _storageService = storageService ?? StorageService(),
        _groqService = groqService ?? GroqService();

  /// Generates a customized quiz based on topic, difficulty, and question count
  Future<Quiz> generateQuiz({
    required String topic,
    required String difficulty,
    int count = 5,
  }) async {
    final systemPrompt = '''
You are a Quiz Generation Agent. Generate a JSON formatted quiz containing $count questions about "$topic".
Difficulty: $difficulty.
The JSON must match the following format exactly:
{
  "title": "Quiz on $topic",
  "difficulty": "$difficulty",
  "questions": [
    {
      "id": "q1",
      "type": "MCQ",
      "question": "Write the question text here",
      "options": ["Option A", "Option B", "Option C", "Option D"],
      "correct": "Option A",
      "explanation": "Provide a brief explanation of why this answer is correct."
    }
  ]
}
Do not return any text other than the raw JSON block.
''';

    try {
      final responseStr = await _groqService.getChatCompletion([
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': 'Generate the quiz JSON now.'}
      ]);

      // Clean response (extract JSON if LLM returned markdown code fences)
      var jsonStr = responseStr.trim();
      if (jsonStr.contains('```json')) {
        jsonStr = jsonStr.split('```json')[1].split('```')[0].trim();
      } else if (jsonStr.contains('```')) {
        jsonStr = jsonStr.split('```')[1].split('```')[0].trim();
      }

      final Map<String, dynamic> data = jsonDecode(jsonStr);
      data['id'] = const Uuid().v4();
      data['created_at'] = DateTime.now().toIso8601String();
      
      final quiz = Quiz.fromJson(data);
      
      // Save locally if needed
      if (_supabaseService.useMockMode) {
        final quizzes = _storageService.studyBox.get('all_quizzes', defaultValue: []) as List;
        final list = List<dynamic>.from(quizzes)..add(quiz.toJson());
        await _storageService.studyBox.put('all_quizzes', list);
      } else {
        await _supabaseService.client.from('quizzes').insert(quiz.toJson());
      }
      
      return quiz;
    } catch (e) {
      debugPrint('Failed to generate AI quiz: $e. Falling back to default.');
      return _generateFallbackQuiz(topic, difficulty);
    }
  }

  Future<QuizAttempt> submitAttempt(Quiz quiz, Map<String, String> answers) async {
    final userId = _supabaseService.currentUserId ?? 'mock-user-123';
    
    // Grade the quiz
    int score = 0;
    for (var q in quiz.questions) {
      if (answers[q.id]?.trim().toLowerCase() == q.correctAnswer.trim().toLowerCase()) {
        score++;
      }
    }

    final attempt = QuizAttempt(
      id: const Uuid().v4(),
      userId: userId,
      quizId: quiz.id,
      score: score,
      totalQuestions: quiz.questions.length,
      answers: answers,
      completedAt: DateTime.now(),
    );

    if (_supabaseService.useMockMode) {
      final attempts = _storageService.studyBox.get('quiz_attempts', defaultValue: []) as List;
      final list = List<dynamic>.from(attempts)..add(attempt.toJson());
      await _storageService.studyBox.put('quiz_attempts', list);
      
      // Also reward XP for mock mode (e.g. 20 XP per correct answer)
      final AuthRepository authRepo = AuthRepository();
      await authRepo.addXp(score * 20);
    } else {
      await _supabaseService.client.from('quiz_attempts').insert(attempt.toJson());
      
      // Reward XP through profile call
      final AuthRepository authRepo = AuthRepository();
      await authRepo.addXp(score * 20);
    }

    return attempt;
  }

  Future<List<QuizAttempt>> getAttempts() async {
    if (_supabaseService.useMockMode) {
      final cached = _storageService.studyBox.get('quiz_attempts');
      if (cached == null) return [];
      final list = List<dynamic>.from(cached);
      return list.map((e) => QuizAttempt.fromJson(Map<String, dynamic>.from(e))).toList();
    }

    try {
      final userId = _supabaseService.currentUserId;
      if (userId == null) return [];

      final response = await _supabaseService.client
          .from('quiz_attempts')
          .select()
          .eq('user_id', userId)
          .order('completed_at', ascending: false);

      final List<dynamic> data = response;
      return data.map((e) => QuizAttempt.fromJson(e)).toList();
    } catch (e) {
      debugPrint('Error getting attempts: $e');
      return [];
    }
  }

  Quiz _generateFallbackQuiz(String topic, String difficulty) {
    return Quiz(
      id: const Uuid().v4(),
      title: 'Practice Quiz on $topic',
      difficulty: difficulty,
      createdAt: DateTime.now(),
      questions: [
        QuizQuestion(
          id: 'fq1',
          type: 'MCQ',
          question: 'What is the primary goal when studying "$topic"?',
          options: [
            'A) Rote memorization of terms',
            'B) Developing a structural mental model and practical utility',
            'C) Completing pages without testing',
            'D) Memorizing exam patterns only'
          ],
          correctAnswer: 'B) Developing a structural mental model and practical utility',
          explanation: 'Personalized AI models aim to help students understand core paradigms rather than shallow facts.',
        ),
        QuizQuestion(
          id: 'fq2',
          type: 'MCQ',
          question: 'Which element is crucial for validating our understanding of $topic?',
          options: [
            'A) Spaced Repetition',
            'B) Explaining concepts in simple terms (Feynman Technique)',
            'C) Active Quiz Testing',
            'D) All of the above'
          ],
          correctAnswer: 'D) All of the above',
          explanation: 'Combining spaced retrieval, active testing, and explanations creates the best cognitive retention.',
        )
      ],
    );
  }
}
