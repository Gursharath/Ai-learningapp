import '../services/env_service.dart';

class AppConstants {
  // Supabase Configuration loaded dynamically via EnvService
  // Keys MUST be provided via .env file or --dart-define flags.
  // When empty, the app runs in mock mode automatically.
  static String get supabaseUrl =>
      EnvService.get('SUPABASE_URL', defaultValue: '');

  static String get supabaseAnonKey =>
      EnvService.get('SUPABASE_ANON_KEY', defaultValue: '');

  static String get groqApiKey =>
      EnvService.get('GROQ_API_KEY', defaultValue: '');

  static String get hfToken => EnvService.get('HF_TOKEN', defaultValue: '');

  /// Returns true when API keys are not configured — enables mock mode.
  static bool get isMockMode =>
      groqApiKey.isEmpty || supabaseUrl.isEmpty || supabaseAnonKey.isEmpty;

  // Hive Box Names
  static const String settingsBox = 'learnflow_settings';
  static const String profileBox = 'learnflow_profile';
  static const String coursesBox = 'learnflow_courses';
  static const String studyBox = 'learnflow_study';

  // Settings keys
  static const String themeModeKey = 'theme_mode';
  static const String preferredModelKey = 'preferred_model';

  // Available Groq Models with friendly display names
  static const String modelLlama3 = 'llama-3.3-70b-versatile';
  static const String modelLlama4 = 'meta-llama/llama-4-scout-17b-16e-instruct';
  static const String modelQwen = 'qwen/qwen3.6-27b';

  static const List<String> availableModels = [
    modelLlama3,
    modelLlama4,
    modelQwen,
  ];

  /// Returns a user-friendly display name for a model identifier.
  static String getModelDisplayName(String modelId) {
    switch (modelId) {
      case modelLlama3:
        return 'Llama 3.3 70B';
      case modelLlama4:
        return 'Llama 4 Scout';
      case modelQwen:
        return 'Qwen 3.6 27B';
      default:
        return modelId.split('/').last;
    }
  }

  // Asset paths (using online placeholders/unlocked icons to avoid local missing file crashes)
  static const String defaultAvatar =
      'https://api.dicebear.com/7.x/bottts/png?seed=learnflow';
  static const String badgePlaceholder =
      'https://images.unsplash.com/photo-1579546929518-9e396f3cc809';
}
