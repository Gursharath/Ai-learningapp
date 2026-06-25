import 'package:flutter_test/flutter_test.dart';
import 'package:learnflow/core/services/env_service.dart';
import 'package:learnflow/core/constants/constants.dart';

void main() {
  group('EnvService & AppConstants tests', () {
    setUp(() async {
      await EnvService.initialize();
    });

    test('EnvService parses SUPABASE_URL from .env file', () {
      final url = EnvService.get('SUPABASE_URL');
      expect(url, equals('https://tlgepliytjjtvcdeafkq.supabase.co'));
    });

    test('AppConstants resolves SUPABASE_URL from .env file', () {
      expect(AppConstants.supabaseUrl, equals('https://tlgepliytjjtvcdeafkq.supabase.co'));
    });

    test('AppConstants resolves GROQ_API_KEY from .env file', () {
      expect(AppConstants.groqApiKey, isNotEmpty);
    });

    test('AppConstants resolves default value when key is missing', () {
      final value = EnvService.get('NON_EXISTENT_KEY', defaultValue: 'default_val');
      expect(value, equals('default_val'));
    });
  });
}
