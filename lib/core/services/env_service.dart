import 'dart:io';
import 'package:flutter/services.dart';

class EnvService {
  static final Map<String, String> _env = {};

  static Future<void> initialize() async {
    String content = '';
    try {
      // Try loading using Flutter's rootBundle (runtime)
      content = await rootBundle.loadString('.env');
    } catch (_) {
      try {
        // Fallback to direct file read (unit tests / local shell runs)
        final file = File('.env');
        if (await file.exists()) {
          content = await file.readAsString();
        }
      } catch (_) {
        // No .env found, fallback to defaults
      }
    }

    if (content.isNotEmpty) {
      _parse(content);
    }
  }

  static void _parse(String content) {
    final lines = content.split('\n');
    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      
      final idx = line.indexOf('=');
      if (idx == -1) continue;
      
      final key = line.substring(0, idx).trim();
      final value = line.substring(idx + 1).trim();
      
      var cleanVal = value;
      if (cleanVal.startsWith('"') && cleanVal.endsWith('"')) {
        cleanVal = cleanVal.substring(1, cleanVal.length - 1);
      } else if (cleanVal.startsWith("'") && cleanVal.endsWith("'")) {
        cleanVal = cleanVal.substring(1, cleanVal.length - 1);
      }
      
      _env[key] = cleanVal;
    }
  }

  static String get(String key, {String defaultValue = ''}) {
    return _env[key] ?? defaultValue;
  }
}
