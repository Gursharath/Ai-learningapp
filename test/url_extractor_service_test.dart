import 'package:flutter_test/flutter_test.dart';
import 'package:learnflow/core/services/url_extractor_service.dart';
import 'package:learnflow/core/services/groq_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('UrlExtractorService tests', () {
    late GroqService mockGroq;

    setUp(() {
      mockGroq = GroqService();
    });

    test('isYouTubeUrl detects YouTube URLs correctly', () {
      final service = UrlExtractorService(groq: mockGroq);
      
      expect(service.isYouTubeUrl('https://www.youtube.com/watch?v=dQw4w9WgXcQ'), true);
      expect(service.isYouTubeUrl('https://youtu.be/dQw4w9WgXcQ'), true);
      expect(service.isYouTubeUrl('https://youtube.com/shorts/dQw4w9WgXcQ'), true);
      expect(service.isYouTubeUrl('https://example.com/article'), false);
    });

    test('extractContent YouTube oEmbed and Groq compilation fallback', () async {
      // Mock HTTP client returning simulated oEmbed response
      final mockClient = MockClient((request) async {
        if (request.url.host.contains('youtube.com')) {
          return http.Response('{"title": "Never Gonna Give You Up", "author_name": "Rick Astley"}', 200);
        }
        return http.Response('Not Found', 404);
      });

      final service = UrlExtractorService(groq: mockGroq, client: mockClient);
      final result = await service.extractContent('https://www.youtube.com/watch?v=dQw4w9WgXcQ');

      expect(result.isYouTube, true);
      expect(result.title, 'Never Gonna Give You Up');
      expect(result.content.contains('Never Gonna Give You Up'), true);
    });

    test('extractContent Web page download and Groq cleaning', () async {
      // Mock HTTP client returning simulated HTML article page
      final mockClient = MockClient((request) async {
        return http.Response(
          '''
          <html>
            <head><title>Dart Concurrency Tutorial</title></head>
            <body>
              <nav>Navigation header</nav>
              <article>
                <h1>Dart Concurrency</h1>
                <p>Dart handles concurrency using isolates and async-await.</p>
              </article>
              <footer>Footer info</footer>
            </body>
          </html>
          ''',
          200,
        );
      });

      final service = UrlExtractorService(groq: mockGroq, client: mockClient);
      final result = await service.extractContent('https://dart.dev/concurrency');

      expect(result.isYouTube, false);
      expect(result.title, 'Dart Concurrency Tutorial');
      expect(result.content.isNotEmpty, true);
    });
  });
}
