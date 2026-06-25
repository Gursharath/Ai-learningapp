import 'package:hive_flutter/hive_flutter.dart';
import 'package:drift/drift.dart';
import 'package:meta/meta.dart';
import '../constants/constants.dart';
import '../models/models.dart';
import 'database.dart';
import 'supabase_service.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  Box? _settingsBox;
  Box? _profileBox;
  Box? _coursesBox;
  Box? _studyBox;
  late AppDatabase _database;

  AppDatabase get database => _database;

  @visibleForTesting
  void setDatabaseForTesting(AppDatabase db) {
    _database = db;
  }

  Box get settingsBox => _settingsBox ?? Hive.box(AppConstants.settingsBox);
  Box get profileBox => _profileBox ?? Hive.box(AppConstants.profileBox);
  Box get coursesBox => _coursesBox ?? Hive.box(AppConstants.coursesBox);
  Box get studyBox => _studyBox ?? Hive.box(AppConstants.studyBox);

  Future<void> initialize() async {
    await Hive.initFlutter();
    
    // Maintain Hive boxes for backward compatibility with unmigrated features
    _settingsBox = await Hive.openBox(AppConstants.settingsBox);
    _profileBox = await Hive.openBox(AppConstants.profileBox);
    _coursesBox = await Hive.openBox(AppConstants.coursesBox);
    _studyBox = await Hive.openBox(AppConstants.studyBox);
    
    // Initialize sqlite3 database via Drift
    _database = AppDatabase();
  }

  // Settings getters/setters
  bool get isDarkMode {
    if (_settingsBox == null) return true;
    return _settingsBox!.get(AppConstants.themeModeKey, defaultValue: true) as bool;
  }

  Future<void> setDarkMode(bool isDark) async {
    if (_settingsBox == null) return;
    await _settingsBox!.put(AppConstants.themeModeKey, isDark);
  }

  String get preferredModel {
    if (_settingsBox == null) return AppConstants.modelLlama3;
    return _settingsBox!.get(AppConstants.preferredModelKey, defaultValue: AppConstants.modelLlama3) as String;
  }

  Future<void> setPreferredModel(String model) async {
    if (_settingsBox == null) return;
    await _settingsBox!.put(AppConstants.preferredModelKey, model);
  }

  // Profile data caching using Drift
  Future<Map<String, dynamic>?> getCachedProfile() async {
    try {
      final userId = SupabaseService().currentUserId ?? 'mock-user-123';
      final query = _database.select(_database.userProfiles)..where((t) => t.id.equals(userId));
      final profile = await query.getSingleOrNull();
      if (profile == null) return null;
      
      return UserProfile(
        id: profile.id,
        name: profile.name,
        avatarUrl: profile.avatarUrl,
        bio: profile.bio,
        education: profile.education,
        interests: profile.interests,
        xp: profile.xp,
        level: profile.level,
        streak: profile.streak,
        lastActiveAt: profile.lastActiveAt,
        createdAt: profile.createdAt,
      ).toJson();
    } catch (_) {
      return null;
    }
  }

  Future<void> cacheProfile(Map<String, dynamic> profile) async {
    try {
      final model = UserProfile.fromJson(profile);
      await _database.into(_database.userProfiles).insertOnConflictUpdate(
        UserProfilesCompanion(
          id: Value(model.id),
          name: Value(model.name),
          avatarUrl: Value(model.avatarUrl),
          bio: Value(model.bio),
          education: Value(model.education),
          interests: Value(model.interests),
          xp: Value(model.xp),
          level: Value(model.level),
          streak: Value(model.streak),
          lastActiveAt: Value(model.lastActiveAt),
          createdAt: Value(model.createdAt),
        ),
      );
      // Also cache in Hive profileBox for isLoggedIn check in Mock Mode
      await profileBox.put('user_profile', profile);
    } catch (_) {
      // Fail silently
    }
  }

  Future<void> clearProfileCache() async {
    try {
      await _database.delete(_database.userProfiles).go();
      await profileBox.delete('user_profile');
    } catch (_) {
      // Fail silently
    }
  }

  Future<void> clearAll() async {
    await _settingsBox?.clear();
    // Delete all database records across our tables
    await _database.transaction(() async {
      for (final table in _database.allTables) {
        await _database.delete(table).go();
      }
    });
  }
}
