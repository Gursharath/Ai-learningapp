import 'package:flutter/foundation.dart';
import '../../../core/models/models.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/storage_service.dart';

class AuthRepository {
  final SupabaseService _supabaseService;
  final StorageService _storageService;

  AuthRepository({
    SupabaseService? supabaseService,
    StorageService? storageService,
  })  : _supabaseService = supabaseService ?? SupabaseService(),
        _storageService = storageService ?? StorageService();

  bool get isLoggedIn {
    if (_supabaseService.useMockMode) {
      return _storageService.profileBox.containsKey('user_profile');
    }
    return _supabaseService.hasSession;
  }

  Future<UserProfile?> getCurrentProfile() async {
    if (_supabaseService.useMockMode) {
      final cached = await _storageService.getCachedProfile();
      if (cached != null) {
        return UserProfile.fromJson(cached);
      }
      // Seed a default profile if not exists
      final newProfile = UserProfile(
        id: 'mock-user-123',
        name: 'Alex LearnFlow',
        avatarUrl: 'https://api.dicebear.com/7.x/bottts/png?seed=Alex',
        bio: 'Aspiring AI Developer & Computer Science Student',
        education: 'B.S. in Computer Science',
        interests: ['Flutter', 'Artificial Intelligence', 'Data Science'],
        xp: 150,
        level: 2,
        streak: 3,
        lastActiveAt: DateTime.now(),
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
      );
      await _storageService.cacheProfile(newProfile.toJson());
      return newProfile;
    }

    try {
      final userId = _supabaseService.currentUserId;
      if (userId == null) return null;

      final response = await _supabaseService.client
          .from('users')
          .select()
          .eq('id', userId)
          .single();

      final profile = UserProfile.fromJson(response);
      await _storageService.cacheProfile(profile.toJson());
      return profile;
    } catch (e) {
      debugPrint('Error loading remote profile: $e. Using local cache.');
      final cached = await _storageService.getCachedProfile();
      if (cached != null) return UserProfile.fromJson(cached);
      return null;
    }
  }

  Future<UserProfile> loginWithEmail(String email, String password) async {
    if (_supabaseService.useMockMode) {
      await Future.delayed(const Duration(seconds: 1));
      final profile = UserProfile(
        id: 'mock-user-123',
        name: email.split('@')[0],
        avatarUrl: 'https://api.dicebear.com/7.x/bottts/png?seed=${email.hashCode}',
        bio: 'AI scholar learning coding',
        education: 'University Student',
        interests: ['Dart', 'Machine Learning'],
        xp: 0,
        level: 1,
        streak: 1,
        lastActiveAt: DateTime.now(),
        createdAt: DateTime.now(),
      );
      await _storageService.cacheProfile(profile.toJson());
      return profile;
    }

    final response = await _supabaseService.auth.signInWithPassword(
      email: email,
      password: password,
    );
    if (response.user == null) throw Exception('Login failed: user not found');
    
    // Fetch profile
    final profile = await getCurrentProfile();
    if (profile == null) throw Exception('Profile not found for user');
    return profile;
  }

  Future<UserProfile> registerWithEmail(String email, String password, String name) async {
    if (_supabaseService.useMockMode) {
      await Future.delayed(const Duration(seconds: 1));
      final profile = UserProfile(
        id: 'mock-user-123',
        name: name,
        avatarUrl: 'https://api.dicebear.com/7.x/bottts/png?seed=${name.hashCode}',
        bio: 'AI Scholar learning coding',
        education: 'High School / Student',
        interests: ['Technology', 'AI'],
        xp: 0,
        level: 1,
        streak: 1,
        lastActiveAt: DateTime.now(),
        createdAt: DateTime.now(),
      );
      await _storageService.cacheProfile(profile.toJson());
      return profile;
    }

    final response = await _supabaseService.auth.signUp(
      email: email,
      password: password,
      data: {'name': name},
    );
    
    if (response.user == null) throw Exception('Registration failed.');

    // Wait a brief moment for database trigger to complete, then return profile
    await Future.delayed(const Duration(milliseconds: 500));
    final profile = await getCurrentProfile();
    return profile ?? UserProfile(
      id: response.user!.id,
      name: name,
      interests: [],
      xp: 0,
      level: 1,
      streak: 1,
      lastActiveAt: DateTime.now(),
      createdAt: DateTime.now(),
    );
  }

  Future<void> updateProfile(UserProfile profile) async {
    if (_supabaseService.useMockMode) {
      await _storageService.cacheProfile(profile.toJson());
      return;
    }

    await _supabaseService.client
        .from('users')
        .update(profile.toJson())
        .eq('id', profile.id);
        
    await _storageService.cacheProfile(profile.toJson());
  }

  Future<void> addXp(int amount) async {
    final current = await getCurrentProfile();
    if (current == null) return;
    
    final newXp = current.xp + amount;
    // Simple level formula: level = floor(sqrt(xp / 100)) + 1
    final newLevel = (newXp / 100).floor() + 1;
    
    final updated = current.copyWith(
      xp: newXp,
      level: newLevel > current.level ? newLevel : current.level,
    );
    await updateProfile(updated);
  }

  Future<void> logOut() async {
    try {
      if (!_supabaseService.useMockMode) {
        await _supabaseService.auth.signOut();
      }
    } catch (e) {
      debugPrint('Supabase signOut error: $e');
    }
    await _storageService.clearProfileCache();
  }
}
