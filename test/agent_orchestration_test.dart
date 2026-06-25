import 'package:flutter_test/flutter_test.dart';
import 'package:learnflow/core/services/database.dart';
import 'package:learnflow/core/services/storage_service.dart';
import 'package:learnflow/features/agentic_ai/agent_orchestrator.dart';

void main() {
  group('AgentOrchestrator & specialized sub-agents unit tests', () {
    late AgentOrchestrator orchestrator;
    late AppDatabase database;

    setUp(() {
      database = AppDatabase.inMemory();
      StorageService().setDatabaseForTesting(database);
      orchestrator = AgentOrchestrator();
    });

    tearDown(() async {
      await database.close();
    });

    test('Specialized agent instances are successfully initialized', () {
      expect(orchestrator.quizAgent, isNotNull);
      expect(orchestrator.revisionAgent, isNotNull);
      expect(orchestrator.knowledgeAgent, isNotNull);
      expect(orchestrator.motivationAgent, isNotNull);
    });

    test('General question fallback routes to stream successfully', () async {
      final stream = await orchestrator.processQueryStream('What is OOP?');
      final List<String> chunks = [];
      
      await for (final chunk in stream) {
        chunks.add(chunk);
      }
      
      expect(chunks.isNotEmpty, true);
    });
  });
}
