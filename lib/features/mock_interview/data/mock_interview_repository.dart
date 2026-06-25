import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/models.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/services/groq_service.dart';
import '../../auth/data/auth_repository.dart';
import '../../../core/constants/constants.dart';

class InterviewScorecard {
  final String id;
  final String topic;
  final String difficulty;
  final int accuracyScore;
  final int communicationScore;
  final int confidenceScore;
  final int overallScore;
  final String feedback;
  final List<String> strengths;
  final List<String> weaknesses;
  final List<String> recommendations;
  final DateTime completedAt;

  InterviewScorecard({
    required this.id,
    required this.topic,
    required this.difficulty,
    required this.accuracyScore,
    required this.communicationScore,
    required this.confidenceScore,
    required this.overallScore,
    required this.feedback,
    required this.strengths,
    required this.weaknesses,
    required this.recommendations,
    required this.completedAt,
  });

  factory InterviewScorecard.fromJson(Map<String, dynamic> json) {
    return InterviewScorecard(
      id: json['id'] as String? ?? const Uuid().v4(),
      topic: json['topic'] as String? ?? 'General',
      difficulty: json['difficulty'] as String? ?? 'Medium',
      accuracyScore: (json['accuracy_score'] as num?)?.toInt() ?? 0,
      communicationScore: (json['communication_score'] as num?)?.toInt() ?? 0,
      confidenceScore: (json['confidence_score'] as num?)?.toInt() ?? 0,
      overallScore: (json['overall_score'] as num?)?.toInt() ?? 0,
      feedback: json['feedback'] as String? ?? '',
      strengths: List<String>.from(json['strengths'] ?? []),
      weaknesses: List<String>.from(json['weaknesses'] ?? []),
      recommendations: List<String>.from(json['recommendations'] ?? []),
      completedAt: json['completed_at'] != null 
          ? DateTime.parse(json['completed_at'] as String) 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'topic': topic,
    'difficulty': difficulty,
    'accuracy_score': accuracyScore,
    'communication_score': communicationScore,
    'confidence_score': confidenceScore,
    'overall_score': overallScore,
    'feedback': feedback,
    'strengths': strengths,
    'weaknesses': weaknesses,
    'recommendations': recommendations,
    'completed_at': completedAt.toIso8601String(),
  };
}

class MockInterviewRepository {
  final SupabaseService _supabaseService;
  final StorageService _storageService;
  final GroqService _groqService;

  MockInterviewRepository({
    SupabaseService? supabaseService,
    StorageService? storageService,
    GroqService? groqService,
  })  : _supabaseService = supabaseService ?? SupabaseService(),
        _storageService = storageService ?? StorageService(),
        _groqService = groqService ?? GroqService();

  // Determine if Groq is running in mock mode
  bool get _useMockLLM => AppConstants.groqApiKey == 'placeholder-groq-key' || AppConstants.groqApiKey.isEmpty;

  /// Generates a list of 5 progressive technical interview questions using Groq LLM
  Future<List<String>> generateInterviewQuestions(String topic, String difficulty) async {
    final systemPrompt = '''
You are a Lead Technical Interviewer at a top tier tech company.
Generate a list of 5 progressive, challenging, and professional technical interview questions on the topic: "$topic" at difficulty level "$difficulty".
Ensure the questions cover:
1. Core concepts & definitions
2. Architecture & design patterns
3. Performance tuning & optimizations
4. Coding/logical scenarios
5. Complex troubleshooting or edge cases

Return a JSON array containing EXACTLY 5 string elements, representing the questions.
Do NOT output any markdown tags (like ```json), introduction, or conversational filler. Only return the JSON list.
Example output format:
["Question 1", "Question 2", "Question 3", "Question 4", "Question 5"]
''';

    if (_useMockLLM) {
      await Future.delayed(const Duration(milliseconds: 1200));
      return _getFallbackQuestions(topic);
    }

    try {
      final response = await _groqService.getChatCompletion([
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': 'Generate the questions now.'}
      ]);

      var rawJson = response.trim();
      if (rawJson.contains('```json')) {
        rawJson = rawJson.split('```json')[1].split('```')[0].trim();
      } else if (rawJson.contains('```')) {
        rawJson = rawJson.split('```')[1].split('```')[0].trim();
      }

      final List<dynamic> decoded = jsonDecode(rawJson);
      return decoded.map((e) => e.toString()).toList();
    } catch (e) {
      debugPrint('Failed to generate interview questions via LLM: $e. Using fallback.');
      return _getFallbackQuestions(topic);
    }
  }

  /// Evaluates interview history and returns a structured scorecard
  Future<InterviewScorecard> evaluateInterview({
    required String topic,
    required String difficulty,
    required List<Map<String, String>> chatHistory,
  }) async {
    final formattedHistory = chatHistory.map((m) {
      final role = m['role'] == 'user' ? 'Candidate' : 'Interviewer';
      return '$role: ${m['content']}';
    }).join('\n\n');

    final systemPrompt = '''
You are a Senior Technical Recruiter. Evaluate the candidate's technical interview based on the following conversation transcript.
Topic: $topic
Difficulty: $difficulty

Transcript:
$formattedHistory

Evaluate the candidate out of 100 on these three criteria:
1. accuracy_score (0-100): Depth of knowledge, correct paradigms, correct optimization strategies.
2. communication_score (0-100): Clear formatting, logical structure, articulating thought process.
3. confidence_score (0-100): Assured delivery, prompt capability, owning their background.

Provide:
- overall_score: Average of accuracy, communication, and confidence.
- feedback: A paragraph summarizing their overall performance.
- strengths: A JSON array of 2-3 specific strengths shown.
- weaknesses: A JSON array of 1-2 constructive weaknesses.
- recommendations: A JSON array of 2-3 specific actionable resources or topics they should review in LearnFlow.

Return a single JSON object matching:
{
  "accuracy_score": 85,
  "communication_score": 90,
  "confidence_score": 80,
  "overall_score": 85,
  "feedback": "Feedback paragraph here...",
  "strengths": ["Strength 1", "Strength 2"],
  "weaknesses": ["Weakness 1", "Weakness 2"],
  "recommendations": ["Recommendation 1", "Recommendation 2"]
}
Do NOT output any markdown tags (like ```json), introduction, or conversational filler. Only return the JSON object.
''';

    if (_useMockLLM) {
      await Future.delayed(const Duration(milliseconds: 2000));
      return _getFallbackScorecard(topic, difficulty, chatHistory);
    }

    try {
      final response = await _groqService.getChatCompletion([
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': 'Evaluate the transcript now.'}
      ]);

      var rawJson = response.trim();
      if (rawJson.contains('```json')) {
        rawJson = rawJson.split('```json')[1].split('```')[0].trim();
      } else if (rawJson.contains('```')) {
        rawJson = rawJson.split('```')[1].split('```')[0].trim();
      }

      final Map<String, dynamic> decoded = jsonDecode(rawJson);
      decoded['id'] = const Uuid().v4();
      decoded['topic'] = topic;
      decoded['difficulty'] = difficulty;
      decoded['completed_at'] = DateTime.now().toIso8601String();

      final scorecard = InterviewScorecard.fromJson(decoded);
      await saveScorecard(scorecard);
      return scorecard;
    } catch (e) {
      debugPrint('Failed to evaluate interview via LLM: $e. Using fallback.');
      final fallback = _getFallbackScorecard(topic, difficulty, chatHistory);
      await saveScorecard(fallback);
      return fallback;
    }
  }

  // --- Hive Scorecard Caching ---

  Future<void> saveScorecard(InterviewScorecard scorecard) async {
    final list = await getSavedScorecards();
    list.insert(0, scorecard); // Put latest at top
    final jsonList = list.map((e) => e.toJson()).toList();
    await _storageService.studyBox.put('interview_scorecards', jsonList);
  }

  Future<List<InterviewScorecard>> getSavedScorecards() async {
    final cached = _storageService.studyBox.get('interview_scorecards');
    if (cached == null) return [];
    final list = List<dynamic>.from(cached);
    return list.map((e) => InterviewScorecard.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<void> clearScorecardHistory() async {
    await _storageService.studyBox.delete('interview_scorecards');
  }

  // --- Simulated Study Sessions logic to integrate with Analytics ---

  Future<StudySession> logStudySession(String subject, int durationMinutes) async {
    final userId = _supabaseService.currentUserId ?? 'mock-user-123';
    
    final session = StudySession(
      id: const Uuid().v4(),
      userId: userId,
      subject: subject,
      durationMinutes: durationMinutes,
      completedAt: DateTime.now(),
    );

    if (_supabaseService.useMockMode) {
      final sessions = _storageService.studyBox.get('study_sessions', defaultValue: []) as List;
      final list = List<dynamic>.from(sessions)..add(session.toJson());
      await _storageService.studyBox.put('study_sessions', list);
      
      final AuthRepository auth = AuthRepository();
      await auth.addXp(durationMinutes);
    } else {
      await _supabaseService.client.from('study_sessions').insert(session.toJson());
      final AuthRepository auth = AuthRepository();
      await auth.addXp(durationMinutes);
    }

    return session;
  }

  Future<List<StudySession>> getStudySessions() async {
    if (_supabaseService.useMockMode) {
      final cached = _storageService.studyBox.get('study_sessions');
      if (cached == null) return [];
      final list = List<dynamic>.from(cached);
      return list.map((e) => StudySession.fromJson(Map<String, dynamic>.from(e))).toList();
    }

    try {
      final userId = _supabaseService.currentUserId;
      if (userId == null) return [];

      final response = await _supabaseService.client
          .from('study_sessions')
          .select()
          .eq('user_id', userId)
          .order('completed_at', ascending: false);

      final List<dynamic> data = response;
      return data.map((e) => StudySession.fromJson(e)).toList();
    } catch (e) {
      debugPrint('Error getting study sessions: $e');
      return [];
    }
  }

  // --- Fallback Data Synthesizers ---

  List<String> _getFallbackQuestions(String topic) {
    final topicLower = topic.toLowerCase();
    if (topicLower.contains('flutter') || topicLower.contains('riverpod')) {
      return [
        'What is the core difference between a StatelessWidget and a StatefulWidget in Flutter, and how does Flutter manage widget lifecycles?',
        'How does Riverpod manage and rebuild providers compared to traditional Provider? Detail the difference between ref.watch and ref.read.',
        'Explain the layout boundary and repaint boundary in Flutter. When and why would you use them for performance tuning?',
        'What is the purpose of Keys in Flutter (e.g. ValueKey, UniqueKey, GlobalKey)? Provide a practical example of when they are necessary.',
        'How do you manage expensive background computations in Flutter? Explain Isolate spawning and Port communication.'
      ];
    } else if (topicLower.contains('agent') || topicLower.contains('groq')) {
      return [
        'What is an AI Agent and how does it differ from simple LLM chatbot prompts? Explain the loop of execution.',
        'Detail how function calling or tool calling works in LLMs. What happens in the round-trip from the client to the model?',
        'What is the ReAct reasoning paradigm, and how does it combine reasoning steps with actions?',
        'How do you handle rate-limiting and token window constraints in Groq when orchestrating complex multi-agent workflows?',
        'Explain how you would coordinate two specialized agents—one researching documents and one grading quiz responses—in a single flow.'
      ];
    } else if (topicLower.contains('rag') || topicLower.contains('vector') || topicLower.contains('database')) {
      return [
        'What are the core stages of a Retrieval-Augmented Generation (RAG) pipeline, and what are the major bottlenecks in each?',
        'How do you decide on a chunking strategy for large PDFs or textbooks? What are the tradeoffs between fixed-size and semantic chunking?',
        'Explain the math and design tradeoffs between cosine similarity, dot product, and Euclidean distance in vector embeddings.',
        'What is pgvector, and how do HNSW and IVFFlat indexes optimize vector lookup times? What are their tradeoffs?',
        'Describe how you would implement metadata filtering along with semantic search queries in a relational database.'
      ];
    } else {
      return [
        'Can you explain the core structural paradigms and architecture of $topic?',
        'What are the common performance bottlenecks when scaling applications written or designed with $topic, and how do you resolve them?',
        'Describe a complex technical problem you solved using $topic, detailing your design choices and constraints.',
        'How does concurrency, state management, or security work in the ecosystem of $topic?',
        'What is the most critical design pattern or best practice when engineering software products using $topic?'
      ];
    }
  }

  InterviewScorecard _getFallbackScorecard(String topic, String difficulty, List<Map<String, String>> chatHistory) {
    // Analyze chat history for poor/empty/deflection responses
    int negativeCount = 0;
    int wordCount = 0;
    int answerCount = 0;

    for (var message in chatHistory) {
      if (message['role'] == 'user') {
        answerCount++;
        final text = (message['content'] ?? '').toLowerCase();
        wordCount += text.split(' ').where((w) => w.isNotEmpty).length;
        if (text.contains('dont know') || 
            text.contains("don't know") || 
            text.contains('no idea') || 
            text.contains('sorry') || 
            text.contains('pass') ||
            text.trim().length < 5) {
          negativeCount++;
        }
      }
    }

    final double negativeRatio = answerCount > 0 ? negativeCount / answerCount : 0.0;
    final double avgWords = answerCount > 0 ? wordCount / answerCount : 0.0;

    int accuracy = 82;
    int communication = 88;
    int confidence = 85;
    String feedback = 'You demonstrated a strong foundation in the core concepts of $topic. Your explanations were logical, clear, and well-supported by practical analogies. You successfully covered the primary design rules. To advance to a senior ranking, focus on detailing low-level compilation mechanics and advanced cache management.';
    List<String> strengths = [
      'Excellent articulation of core theoretical principles',
      'Strong grasp of high-level architectural patterns',
      'Good verbal/textual communication flow and structured responses'
    ];
    List<String> weaknesses = [
      'Lacked depth when detailing lower-level memory management and optimization edge cases',
      'Did not fully elaborate on concurrent processes'
    ];
    List<String> recommendations = [
      'Review Lesson 1.2 on Core Structures and Scope isolation',
      'Explore RAG semantic chunking articles for indexing design principles',
      'Run adaptive quizzes in the Quiz tab to drill technical terminology'
    ];

    if (negativeRatio > 0.5 || avgWords < 4) {
      // Very bad interview
      accuracy = 12 + (avgWords.toInt() * 2);
      communication = 20 + (avgWords.toInt() * 3);
      confidence = 15 + (negativeRatio > 0.8 ? 5 : 20);
      
      feedback = 'Unfortunately, you struggled to answer most of the technical questions regarding $topic. Stating that you do not know the concepts makes it difficult to assess your qualification. We highly recommend reviewing the foundational materials before re-attempting.';
      strengths = [
        'Polite demeanor and clear admission of knowledge boundaries'
      ];
      weaknesses = [
        'Unable to define basic terms or answer core structural questions',
        'Extremely brief responses with no technical elaboration'
      ];
      recommendations = [
        'Go to the Courses tab and complete Module 1 on $topic',
        'Review Study Notes on basic terms and definitions',
        'Ask the AI Tutor to explain basic questions on $topic'
      ];
    } else if (negativeRatio > 0.1 || avgWords < 12) {
      // Mediocre interview
      accuracy = 52 + avgWords.toInt();
      communication = 58 + avgWords.toInt();
      confidence = 55 + (negativeRatio > 0.2 ? 5 : 15);
      feedback = 'You made a reasonable attempt at some questions on $topic, but there are significant gaps in your knowledge base. You frequently passed on questions or gave very short answers. With more structured study, you can improve.';
      strengths = [
        'Attempted to answer some foundational questions'
      ];
      weaknesses = [
        'Incomplete explanations of advanced concepts',
        'Brief responses lacking technical detail'
      ];
      recommendations = [
        'Complete courses related to $topic',
        'Create a revision deck for $topic in the Flashcards tab'
      ];
    }

    final overall = ((accuracy + communication + confidence) / 3).round();

    return InterviewScorecard(
      id: const Uuid().v4(),
      topic: topic,
      difficulty: difficulty,
      accuracyScore: accuracy,
      communicationScore: communication,
      confidenceScore: confidence,
      overallScore: overall,
      feedback: feedback,
      strengths: strengths,
      weaknesses: weaknesses,
      recommendations: recommendations,
      completedAt: DateTime.now(),
    );
  }
}
