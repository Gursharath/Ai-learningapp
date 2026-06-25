import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/providers.dart';

// Tab imports
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../courses/presentation/courses_tab.dart';
import '../../ai_tutor/presentation/ai_tutor_tab.dart';
import '../../study_planner/presentation/study_planner_tab.dart';
import '../../notes/presentation/notes_tab.dart';
import '../../mock_interview/presentation/mock_interview_tab.dart';
import '../../rag_chat/presentation/rag_chat_screen.dart';
import '../../flashcards/presentation/flashcard_study_screen.dart';
import '../../video_researcher/presentation/video_researcher_tab.dart';
import '../../profile/presentation/profile_tab.dart';
import 'app_sidebar.dart';

class MainLayout extends ConsumerWidget {
  const MainLayout({super.key});

  static const List<Widget> _tabs = [
    DashboardScreen(),
    CoursesTab(),
    AiTutorTab(),
    StudyPlannerTab(),
    NotesTab(),
    MockInterviewTab(),
    RagChatScreen(),
    FlashcardStudyScreen(deckName: 'General'),
    VideoResearcherTab(),
    ProfileTab(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scaffoldKey = ref.watch(mainScaffoldKeyProvider);
    final currentIndex = ref.watch(mainNavigationProvider);

    return Scaffold(
      key: scaffoldKey,
      drawer: const AppSidebar(),
      body: IndexedStack(
        index: currentIndex,
        children: _tabs,
      ),
    );
  }
}
