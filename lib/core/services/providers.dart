import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/courses/data/course_repository.dart';
import '../../features/quiz/data/quiz_repository.dart';
import '../../features/flashcards/data/flashcard_repository.dart';
import '../../features/mock_interview/data/mock_interview_repository.dart';
import '../../features/rag_chat/data/rag_repository.dart';
import '../../features/community/data/community_repository.dart';
import '../../features/analytics/data/analytics_repository.dart';
import '../../features/agentic_ai/agent_orchestrator.dart';
import '../../features/notes/data/notes_repository.dart';
import '../../features/study_planner/data/study_planner_repository.dart';
import '../models/models.dart';
import 'supabase_service.dart';
import 'storage_service.dart';
import 'groq_service.dart';
import 'url_extractor_service.dart';
import 'voice_service.dart';

// Service Providers
final supabaseServiceProvider = Provider<SupabaseService>((ref) => SupabaseService());
final storageServiceProvider = Provider<StorageService>((ref) => StorageService());
final groqServiceProvider = Provider<GroqService>((ref) => GroqService());
final voiceServiceProvider = Provider<VoiceService>((ref) => VoiceService());
final urlExtractorServiceProvider = Provider<UrlExtractorService>((ref) {
  return UrlExtractorService(
    groq: ref.watch(groqServiceProvider),
  );
});

// Repository Providers
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    supabaseService: ref.watch(supabaseServiceProvider),
    storageService: ref.watch(storageServiceProvider),
  );
});

final courseRepositoryProvider = Provider<CourseRepository>((ref) {
  return CourseRepository(
    supabaseService: ref.watch(supabaseServiceProvider),
    storageService: ref.watch(storageServiceProvider),
  );
});

final quizRepositoryProvider = Provider<QuizRepository>((ref) {
  return QuizRepository(
    supabaseService: ref.watch(supabaseServiceProvider),
    storageService: ref.watch(storageServiceProvider),
    groqService: ref.watch(groqServiceProvider),
  );
});

final flashcardRepositoryProvider = Provider<FlashcardRepository>((ref) {
  return FlashcardRepository(
    supabaseService: ref.watch(supabaseServiceProvider),
    storageService: ref.watch(storageServiceProvider),
    groqService: ref.watch(groqServiceProvider),
  );
});

final mockInterviewRepositoryProvider = Provider<MockInterviewRepository>((ref) {
  return MockInterviewRepository(
    supabaseService: ref.watch(supabaseServiceProvider),
    storageService: ref.watch(storageServiceProvider),
    groqService: ref.watch(groqServiceProvider),
  );
});

final ragRepositoryProvider = Provider<RagRepository>((ref) {
  return RagRepository(
    supabaseService: ref.watch(supabaseServiceProvider),
    storageService: ref.watch(storageServiceProvider),
  );
});

final notesRepositoryProvider = Provider<NotesRepository>((ref) {
  return NotesRepository(
    storageService: ref.watch(storageServiceProvider),
  );
});

final communityRepositoryProvider = Provider<CommunityRepository>((ref) {
  return CommunityRepository(
    supabaseService: ref.watch(supabaseServiceProvider),
    storageService: ref.watch(storageServiceProvider),
  );
});

final analyticsRepositoryProvider = Provider<AnalyticsRepository>((ref) {
  return AnalyticsRepository(
    supabaseService: ref.watch(supabaseServiceProvider),
    studyRepo: ref.watch(mockInterviewRepositoryProvider),
    quizRepo: ref.watch(quizRepositoryProvider),
  );
});

final studyPlannerRepositoryProvider = Provider<StudyPlannerRepository>((ref) {
  return StudyPlannerRepository(
    storageService: ref.watch(storageServiceProvider),
    groqService: ref.watch(groqServiceProvider),
  );
});

// Agentic Orchestrator Provider
final agentOrchestratorProvider = Provider<AgentOrchestrator>((ref) {
  return AgentOrchestrator(
    groq: ref.watch(groqServiceProvider),
    rag: ref.watch(ragRepositoryProvider),
    flashcardRepo: ref.watch(flashcardRepositoryProvider),
    authRepo: ref.watch(authRepositoryProvider),
  );
});

// User State Notifier (State management for logged in profile)
class AuthStateNotifier extends StateNotifier<AsyncValue<UserProfile?>> {
  final Ref _ref;
  final AuthRepository _authRepo;

  AuthStateNotifier(this._ref, this._authRepo) : super(const AsyncValue.loading()) {
    checkAuthStatus();
  }

  Future<void> checkAuthStatus() async {
    try {
      if (_authRepo.isLoggedIn) {
        final profile = await _authRepo.getCurrentProfile();
        state = AsyncValue.data(profile);
      } else {
        state = const AsyncValue.data(null);
      }
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final profile = await _authRepo.loginWithEmail(email, password);
      _ref.read(courseRepositoryProvider).clearDeletedCourses();
      _ref.read(notesRepositoryProvider).clearCache();
      state = AsyncValue.data(profile);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> register(String email, String password, String name) async {
    state = const AsyncValue.loading();
    try {
      final profile = await _authRepo.registerWithEmail(email, password, name);
      _ref.read(courseRepositoryProvider).clearDeletedCourses();
      _ref.read(notesRepositoryProvider).clearCache();
      state = AsyncValue.data(profile);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> updateProfile(UserProfile profile) async {
    try {
      await _authRepo.updateProfile(profile);
      state = AsyncValue.data(profile);
    } catch (e) {
      debugPrint('Failed to update state: $e');
    }
  }

  Future<void> logOut() async {
    state = const AsyncValue.loading();
    try {
      await _authRepo.logOut();
    } catch (e) {
      debugPrint('AuthRepository.logOut error: $e');
    }
    try {
      _ref.read(courseRepositoryProvider).clearDeletedCourses();
      _ref.read(notesRepositoryProvider).clearCache();
    } catch (e) {
      debugPrint('Error clearing other caches during logout: $e');
    }
    state = const AsyncValue.data(null);
  }
}

final authProvider = StateNotifierProvider<AuthStateNotifier, AsyncValue<UserProfile?>>((ref) {
  return AuthStateNotifier(ref, ref.watch(authRepositoryProvider));
});

// UI Navigation Providers
final mainScaffoldKeyProvider = Provider.autoDispose<GlobalKey<ScaffoldState>>((ref) {
  return GlobalKey<ScaffoldState>();
});

final mainNavigationProvider = StateProvider<int>((ref) => 0);
