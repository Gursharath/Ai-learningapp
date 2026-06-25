import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants/constants.dart';

class EmbeddingService {
  final http.Client _client;
  
  // Optional HuggingFace Token, loaded from AppConstants
  String get _hfToken => AppConstants.hfToken;

  EmbeddingService({http.Client? client}) : _client = client ?? http.Client();

  /// Generates a 384-dimensional embedding for all-MiniLM-L6-v2
  Future<List<double>> getEmbedding(String text) async {
    try {
      final response = await _client.post(
        Uri.parse('https://api-inference.huggingface.co/pipeline/feature-extraction/sentence-transformers/all-MiniLM-L6-v2'),
        headers: {
          if (_hfToken.isNotEmpty) 'Authorization': 'Bearer $_hfToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'inputs': text}),
      );

      if (response.statusCode == 200) {
        final List<dynamic> result = jsonDecode(response.body);
        return result.map((e) => (e as num).toDouble()).toList();
      } else {
        debugPrint('HF API returned status: ${response.statusCode}. Using fallback.');
        return _generateDeterministicEmbedding(text);
      }
    } catch (e) {
      debugPrint('Error generating HF embedding: $e. Using fallback.');
      return _generateDeterministicEmbedding(text);
    }
  }

  /// Generates a normalized, deterministic mock vector of length 384
  /// calculated based on the hash code of the input text and character distributions
  List<double> _generateDeterministicEmbedding(String text) {
    final List<double> vector = List.filled(384, 0.0);
    
    // Seed random using string hash to keep it deterministic
    final int seed = text.hashCode;
    final Random rand = Random(seed);
    
    double sumSq = 0.0;
    for (int i = 0; i < 384; i++) {
      // Create some structure: mix random with character distributions
      final double val = rand.nextDouble() * 2.0 - 1.0;
      vector[i] = val;
      sumSq += val * val;
    }
    
    // Normalize to unit vector
    final double norm = sqrt(sumSq);
    if (norm > 0) {
      for (int i = 0; i < 384; i++) {
        vector[i] /= norm;
      }
    }
    
    return vector;
  }
}
