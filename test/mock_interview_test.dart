import 'dart:io';
import 'package:hive/hive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflow/core/constants/constants.dart';
import 'package:learnflow/core/services/database.dart';
import 'package:learnflow/core/services/storage_service.dart';
import 'package:learnflow/features/mock_interview/data/mock_interview_repository.dart';

void main() {
  group('MockInterviewRepository and Scorecard tests', () {
    late MockInterviewRepository repository;
    late AppDatabase database;
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp();
      Hive.init(tempDir.path);

      await Hive.openBox(AppConstants.settingsBox);
      await Hive.openBox(AppConstants.profileBox);
      await Hive.openBox(AppConstants.coursesBox);
      await Hive.openBox(AppConstants.studyBox);

      database = AppDatabase.inMemory();
      StorageService().setDatabaseForTesting(database);
      repository = MockInterviewRepository();
      // Ensure we start with clean history
      await repository.clearScorecardHistory();
    });

    tearDown(() async {
      await database.close();
      await Hive.close();
      await tempDir.delete(recursive: true);
    });

    test('InterviewScorecard serialization and deserialization works correctly', () {
      final scorecard = InterviewScorecard(
        id: 'test-id-123',
        topic: 'Flutter State Management',
        difficulty: 'Hard',
        accuracyScore: 85,
        communicationScore: 90,
        confidenceScore: 95,
        overallScore: 90,
        feedback: 'Excellent work explaining details.',
        strengths: ['Clear terminology usage', 'Good separation of widgets'],
        weaknesses: ['Lacked minor state persistence details'],
        recommendations: ['Review database connections'],
        completedAt: DateTime.now(),
      );

      final json = scorecard.toJson();
      final decoded = InterviewScorecard.fromJson(json);

      expect(decoded.id, scorecard.id);
      expect(decoded.topic, scorecard.topic);
      expect(decoded.difficulty, scorecard.difficulty);
      expect(decoded.overallScore, scorecard.overallScore);
      expect(decoded.feedback, scorecard.feedback);
      expect(decoded.strengths.length, 2);
      expect(decoded.weaknesses.first, scorecard.weaknesses.first);
    });

    test('Questions fallback logic generates correct categories', () async {
      final flutterQuestions = await repository.generateInterviewQuestions('Flutter & Riverpod', 'Medium');
      expect(flutterQuestions.length, 5);
      expect(flutterQuestions.first.isNotEmpty, true);

      final ragQuestions = await repository.generateInterviewQuestions('RAG vector database systems', 'Hard');
      expect(ragQuestions.length, 5);
      expect(ragQuestions.first.isNotEmpty, true);

      final defaultQuestions = await repository.generateInterviewQuestions('Calculus limits', 'Easy');
      expect(defaultQuestions.length, 5);
      expect(defaultQuestions.first.isNotEmpty, true);
    });

    test('Scorecards saving and loading works through Hive caching', () async {
      final card1 = InterviewScorecard(
        id: 'id-1',
        topic: 'AI Agents',
        difficulty: 'Easy',
        accuracyScore: 80,
        communicationScore: 80,
        confidenceScore: 80,
        overallScore: 80,
        feedback: 'Good',
        strengths: [],
        weaknesses: [],
        recommendations: [],
        completedAt: DateTime.now().subtract(const Duration(minutes: 10)),
      );

      final card2 = InterviewScorecard(
        id: 'id-2',
        topic: 'RAG Search',
        difficulty: 'Hard',
        accuracyScore: 90,
        communicationScore: 90,
        confidenceScore: 90,
        overallScore: 90,
        feedback: 'Great',
        strengths: [],
        weaknesses: [],
        recommendations: [],
        completedAt: DateTime.now(),
      );

      await repository.saveScorecard(card1);
      await repository.saveScorecard(card2);

      final saved = await repository.getSavedScorecards();
      expect(saved.length, 2);
      // Verify ordering (latest first)
      expect(saved[0].id, 'id-2');
      expect(saved[1].id, 'id-1');
    });

    test('Study sessions logged through interview repo update correctly', () async {
      final session = await repository.logStudySession('RAG Systems', 20);
      expect(session.subject, 'RAG Systems');
      expect(session.durationMinutes, 20);

      final allSessions = await repository.getStudySessions();
      expect(allSessions.isNotEmpty, true);
      expect(allSessions.any((s) => s.subject == 'RAG Systems'), true);
    });

    test('Fallback scorecard responds dynamically to poor chat history', () async {
      final poorScorecard = await repository.evaluateInterview(
        topic: 'Flutter & Riverpod',
        difficulty: 'Medium',
        chatHistory: [
          {'role': 'assistant', 'content': 'What is StatefulWidget?'},
          {'role': 'user', 'content': 'sorry dont know'},
          {'role': 'assistant', 'content': 'How does Riverpod work?'},
          {'role': 'user', 'content': 'no idea'},
        ],
      );

      expect(poorScorecard.overallScore < 50, true);
      expect(poorScorecard.accuracyScore < 40, true);
      expect(poorScorecard.feedback.isNotEmpty, true);
    });
  });
}
