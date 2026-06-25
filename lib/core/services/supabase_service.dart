import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/constants.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  bool _initialized = false;
  bool _useMockMode = false;

  bool get useMockMode => !_initialized || _useMockMode;

  Future<void> initialize() async {
    if (_initialized) return;

    final url = AppConstants.supabaseUrl;
    final anonKey = AppConstants.supabaseAnonKey;

    if (url == 'https://placeholder.supabase.co' || anonKey == 'placeholder-anon-key') {
      debugPrint('Supabase credentials not configured. Running in high-fidelity MOCK MODE.');
      _useMockMode = true;
      _initialized = true;
      return;
    }

    try {
      await Supabase.initialize(
        url: url,
        anonKey: anonKey,
      );
      _initialized = true;
      _useMockMode = false;
      debugPrint('Supabase client initialized successfully.');
    } catch (e) {
      debugPrint('Failed to initialize Supabase: $e. Falling back to MOCK MODE.');
      _useMockMode = true;
      _initialized = true;
    }
  }

  SupabaseClient get client {
    if (_useMockMode) {
      throw Exception('Supabase is running in Mock Mode. Use mock repositories/services.');
    }
    return Supabase.instance.client;
  }

  GoTrueClient get auth {
    if (_useMockMode) {
      throw Exception('Supabase is running in Mock Mode.');
    }
    return Supabase.instance.client.auth;
  }

  // Check if user is logged in
  bool get hasSession {
    if (useMockMode) return true; // Simulate being logged in for mock mode demo
    return Supabase.instance.client.auth.currentSession != null;
  }

  String? get currentUserId {
    if (useMockMode) return 'mock-user-123';
    return Supabase.instance.client.auth.currentUser?.id;
  }
}
