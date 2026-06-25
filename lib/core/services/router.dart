import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers.dart';

// Import Screens (to be created)
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/dashboard/presentation/main_layout.dart';
import '../../features/courses/presentation/course_details_screen.dart';
import '../../features/courses/presentation/lesson_screen.dart';
import '../../features/quiz/presentation/quiz_screen.dart';
import '../../features/flashcards/presentation/flashcard_study_screen.dart';
import '../../features/rag_chat/presentation/rag_chat_screen.dart';
import '../../features/community/presentation/discussion_comments_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen(authProvider, (_, __) {
      Future.microtask(() => notifyListeners());
    });
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = RouterNotifier(ref);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final isLoggedIn = authState.valueOrNull != null;
      final isLoading = authState.isLoading;
      final isLoggingIn = state.matchedLocation == '/login';

      if (isLoading) return null;

      if (!isLoggedIn) {
        return '/login';
      }

      if (isLoggedIn && isLoggingIn) {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => const NoTransitionPage(
          child: AuthScreen(),
        ),
      ),
      GoRoute(
        path: '/',
        pageBuilder: (context, state) => const NoTransitionPage(
          child: MainLayout(),
        ),
        routes: [
          GoRoute(
            path: 'course/:id',
            builder: (context, state) => CourseDetailsScreen(
              courseId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: 'lesson/:courseId/:lessonId',
            builder: (context, state) => LessonScreen(
              courseId: state.pathParameters['courseId']!,
              lessonId: state.pathParameters['lessonId']!,
            ),
          ),
          GoRoute(
            path: 'quiz/:topic/:difficulty',
            builder: (context, state) => QuizScreen(
              topic: state.pathParameters['topic']!,
              difficulty: state.pathParameters['difficulty']!,
            ),
          ),
          GoRoute(
            path: 'flashcards/:deckName',
            builder: (context, state) => FlashcardStudyScreen(
              deckName: state.pathParameters['deckName']!,
            ),
          ),
          GoRoute(
            path: 'rag-chat',
            builder: (context, state) => const RagChatScreen(),
          ),
          GoRoute(
            path: 'comments/:discussionId',
            builder: (context, state) => DiscussionCommentsScreen(
              discussionId: state.pathParameters['discussionId']!,
            ),
          ),
          GoRoute(
            path: 'settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
  );
});
