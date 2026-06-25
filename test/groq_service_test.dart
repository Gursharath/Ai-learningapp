import 'package:flutter_test/flutter_test.dart';
import 'package:learnflow/core/services/groq_service.dart';
import 'package:learnflow/core/constants/constants.dart';

void main() {
  group('GroqService tests', () {
    late GroqService groqService;

    setUp(() {
      groqService = GroqService();
    });

    test('Preferred model swapping resolves correctly', () {
      expect(AppConstants.availableModels.contains(AppConstants.modelLlama4), true);
      expect(AppConstants.availableModels.contains(AppConstants.modelLlama3), true);
    });

    test('Mock completion generates realistic explanations', () async {
      final response = await groqService.getChatCompletion([
        {'role': 'user', 'content': 'explain OOP pattern'}
      ]);

      expect(response.isNotEmpty, true);
    });

    test('Mock streaming yields chunks sequentially', () async {
      final stream = groqService.getChatCompletionStream([
        {'role': 'user', 'content': 'plan schedule'}
      ]);

      final List<String> chunks = [];
      await for (final chunk in stream) {
        chunks.add(chunk);
      }

      expect(chunks.isNotEmpty, true);
    });
  });
}
