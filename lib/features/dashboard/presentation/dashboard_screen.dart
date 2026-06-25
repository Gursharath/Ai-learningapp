import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/providers.dart';
import '../../../core/models/models.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Future<double>? _accuracyFuture;
  Future<Map<String, double>>? _weeklyFuture;
  Future<int>? _courseCountFuture;
  Future<int>? _cardsDueFuture;

  @override
  void initState() {
    super.initState();
    _initFutures();
  }

  void _initFutures() {
    final analytics = ref.read(analyticsRepositoryProvider);
    final flashcardRepo = ref.read(flashcardRepositoryProvider);
    final courseRepo = ref.read(courseRepositoryProvider);

    _accuracyFuture = analytics.getAverageQuizAccuracy();
    _weeklyFuture = analytics.getWeeklyStudyTime();
    _courseCountFuture = courseRepo.getCourses().then((c) => c.length);
    _cardsDueFuture = flashcardRepo.getFlashcards().then(
      (cards) => cards.where((c) => c.nextReviewAt.isBefore(DateTime.now().add(const Duration(minutes: 5)))).length,
    );
  }

  @override
  Widget build(BuildContext context, ) {
    final userAsync = ref.watch(authProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => ref.read(mainScaffoldKeyProvider).currentState?.openDrawer(),
        ),
        title: const Text(
          'LearnFlow AI',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: -0.5),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: 'Platform Guide',
            onPressed: () => _showHelpGuide(context),
          ),
          IconButton(
            icon: const Icon(Icons.psychology_alt_outlined),
            tooltip: 'Knowledge Base (RAG)',
            onPressed: () => context.go('/rag-chat'),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.go('/settings'),
          ),
        ],
      ),
      body: userAsync.when(
        loading: () => _buildShimmerLoading(context),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (profile) {
          if (profile == null) return const SizedBox();

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Welcome Greeting Card
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundImage: NetworkImage(profile.avatarUrl ?? 'https://api.dicebear.com/7.x/bottts/png?seed=learnflow'),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello, ${profile.name} 👋',
                            style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          Text(
                            'Level ${profile.level} Scholar • Level XP: ${profile.xp}/1000',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ).animate().fadeIn(duration: 400.ms).slideX(begin: -0.05),

                const SizedBox(height: 24),

                // Glassmorphic Metric Grid — 4 cards
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.5,
                  children: [
                    _buildMetricCard(
                      context,
                      title: 'Current Streak',
                      value: '${profile.streak} Days',
                      subtitle: 'Active study streak',
                      icon: Icons.local_fire_department,
                      iconColor: Colors.orange,
                    ),
                    FutureBuilder<double>(
                      future: _accuracyFuture,
                      builder: (context, snapshot) {
                        final val = snapshot.data ?? 0.0;
                        return _buildMetricCard(
                          context,
                          title: 'Subject Mastery',
                          value: snapshot.hasData ? '${val.toStringAsFixed(0)}%' : '—',
                          subtitle: 'Avg quiz score',
                          icon: Icons.insights,
                          iconColor: AppTheme.accentEmerald,
                        );
                      },
                    ),
                    FutureBuilder<int>(
                      future: _courseCountFuture,
                      builder: (context, snapshot) {
                        return _buildMetricCard(
                          context,
                          title: 'Courses',
                          value: snapshot.hasData ? '${snapshot.data}' : '—',
                          subtitle: 'Enrolled courses',
                          icon: Icons.school,
                          iconColor: AppTheme.primaryIndigo,
                        );
                      },
                    ),
                    FutureBuilder<int>(
                      future: _cardsDueFuture,
                      builder: (context, snapshot) {
                        final due = snapshot.data ?? 0;
                        return _buildMetricCard(
                          context,
                          title: 'Cards Due',
                          value: snapshot.hasData ? '$due' : '—',
                          subtitle: 'For review today',
                          icon: Icons.amp_stories,
                          iconColor: due > 0 ? Colors.amber : AppTheme.primaryCyan,
                        );
                      },
                    ),
                  ],
                ).animate().fade(delay: 150.ms, duration: 400.ms),

                const SizedBox(height: 24),

                // Launch pad shortcuts
                Text(
                  'Quick Workspaces',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildShortcutButton(
                        context,
                        title: 'PDF RAG Chat',
                        subtitle: 'Semantic document search',
                        icon: Icons.picture_as_pdf_outlined,
                        color: Colors.purple,
                        onTap: () => context.go('/rag-chat'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildShortcutButton(
                        context,
                        title: 'Revision Cards',
                        subtitle: 'Spaced repetition',
                        icon: Icons.amp_stories_outlined,
                        color: AppTheme.primaryCyan,
                        onTap: () => _showDecksManager(context, ref),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // FlChart Study Activity Graph
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.glassDecoration(context: context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Weekly Study Hours',
                        style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 24),
                      FutureBuilder<Map<String, double>>(
                        future: _weeklyFuture,
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return SizedBox(
                              height: 180,
                              child: Center(
                                child: CircularProgressIndicator(color: colorScheme.primary),
                              ),
                            );
                          }
                          final data = snapshot.data!;
                          final keys = data.keys.toList();
                          
                          return SizedBox(
                            height: 180,
                            child: BarChart(
                              BarChartData(
                                gridData: const FlGridData(show: false),
                                titlesData: FlTitlesData(
                                  show: true,
                                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (val, meta) {
                                        final idx = val.toInt();
                                        if (idx >= 0 && idx < keys.length) {
                                          return Padding(
                                            padding: const EdgeInsets.only(top: 8.0),
                                            child: Text(
                                              keys[idx],
                                              style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                                            ),
                                          );
                                        }
                                        return const Text('');
                                      },
                                    ),
                                  ),
                                ),
                                borderData: FlBorderData(show: false),
                                barGroups: List.generate(
                                  keys.length,
                                  (index) => BarChartGroupData(
                                    x: index,
                                    barRods: [
                                      BarChartRodData(
                                        toY: data[keys[index]]!,
                                        gradient: const LinearGradient(
                                          colors: [AppTheme.primaryIndigo, AppTheme.primaryCyan],
                                          begin: Alignment.bottomCenter,
                                          end: Alignment.topCenter,
                                        ),
                                        width: 14,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // AI Generated Recommendations — dynamic
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [const Color(0xFF1E1E38), const Color(0xFF111827)]
                          : [const Color(0xFFEEF2FF), const Color(0xFFF0F9FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.primaryIndigo.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryCyan.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.auto_awesome, color: AppTheme.primaryCyan),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AI Recommendation',
                              style: TextStyle(
                                color: AppTheme.primaryCyan,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            FutureBuilder<int>(
                              future: _cardsDueFuture,
                              builder: (context, snapshot) {
                                final due = snapshot.data ?? 0;
                                final text = due > 0
                                    ? 'You have $due flashcard${due > 1 ? 's' : ''} due for review! '
                                      'Revise them now to strengthen your retention and preserve your streak multiplier.'
                                    : 'Great job keeping up with reviews! Try generating a new quiz or exploring a course to keep learning.';
                                return Text(
                                  text,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colorScheme.onSurface.withValues(alpha: 0.6),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Shimmer Loading ──

  Widget _buildShimmerLoading(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? const Color(0xFF1A1F36) : const Color(0xFFE0E0E0);
    final highlightColor = isDark ? const Color(0xFF252B45) : const Color(0xFFF5F5F5);

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(radius: 28),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(width: 180, height: 20, color: Colors.white),
                    const SizedBox(height: 8),
                    Container(width: 120, height: 14, color: Colors.white),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: Container(height: 100, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
                const SizedBox(width: 12),
                Expanded(child: Container(height: 100, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Container(height: 100, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
                const SizedBox(width: 12),
                Expanded(child: Container(height: 100, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))),
              ],
            ),
            const SizedBox(height: 24),
            Container(width: 160, height: 20, color: Colors.white),
            const SizedBox(height: 12),
            Container(height: 200, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(
    BuildContext context, {
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: AppTheme.glassDecoration(context: context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(icon, color: iconColor, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 10,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShortcutButton(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.glassDecoration(context: context, opacity: 0.04),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  void _showHelpGuide(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.psychology_alt, color: AppTheme.primaryCyan, size: 28),
                      const SizedBox(width: 12),
                      Text(
                        'LearnFlow AI Guide',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Welcome to LearnFlow AI! Here is how you can use all our smart features to master your subjects:',
                    style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  _buildHelpItem(context,
                    title: '📚 1. My Courses',
                    description: 'Browse curated course modules. Tap lessons to read concepts in markdown, click the text-to-speech icon to listen, and answer quizzes to gain XP.',
                  ),
                  _buildHelpItem(context,
                    title: '🤖 2. Multi-Agent AI Tutor',
                    description: 'Chat with specialized AI agents! The Knowledge Agent searches your docs, the Motivator keeps your streak alive, and the Planner edits schedules. Supports text and voice speech.',
                  ),
                  _buildHelpItem(context,
                    title: '📄 3. PDF RAG Assistant',
                    description: 'Upload your own PDF/TXT/MD study notes. LearnFlow chunks them, generates vectors, and lets you ask questions grounded strictly on your documents.',
                  ),
                  _buildHelpItem(context,
                    title: '🎴 4. Revision Cards',
                    description: 'Review cards based on the SM-2 adaptive spaced repetition system. Mark cards as Remembered/Forgot to schedule future reviews, or use Preview Mode to study anytime.',
                  ),
                  _buildHelpItem(context,
                    title: '⏱️ 5. Study Planner',
                    description: 'Use the Pomodoro focus timer, set study goals with exam countdowns, and generate AI-powered weekly study schedules.',
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Got it, let\'s study!'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHelpItem(BuildContext context, {required String title, required String description}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.primaryCyan),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  void _showDecksManager(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final newDeckController = TextEditingController();
        final newTopicController = TextEditingController();
        bool isGenerating = false;

        return StatefulBuilder(
          builder: (context, setModalState) {
            final repo = ref.read(flashcardRepositoryProvider);
            final theme = Theme.of(context);

            return Padding(
              padding: EdgeInsets.only(
                top: 24,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Flashcard Decks Manager',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    FutureBuilder<List<Flashcard>>(
                      future: repo.getFlashcards(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20.0),
                              child: CircularProgressIndicator(color: AppTheme.primaryCyan),
                            ),
                          );
                        }

                        final all = snapshot.data ?? [];
                        final Map<String, List<Flashcard>> decks = {};
                        
                        for (var card in all) {
                          decks.putIfAbsent(card.deckName, () => []).add(card);
                        }

                        if (!decks.containsKey('General')) {
                          decks['General'] = [];
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Your Study Decks',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...decks.entries.map((entry) {
                              final deckName = entry.key;
                              final cards = entry.value;
                              final dueCount = cards.where((c) => c.nextReviewAt.isBefore(DateTime.now().add(const Duration(minutes: 5)))).length;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isDark ? AppTheme.darkSurfaceSecondary : AppTheme.lightSurfaceSecondary,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.05)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            deckName,
                                            style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${cards.length} cards total • $dueCount due for review',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: dueCount > 0 ? AppTheme.accentEmerald : theme.colorScheme.onSurface.withValues(alpha: 0.3),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    ElevatedButton(
                                      onPressed: () {
                                        Navigator.pop(context);
                                        context.go('/flashcards/$deckName');
                                      },
                                      style: ElevatedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                        minimumSize: Size.zero,
                                        backgroundColor: AppTheme.primaryIndigo,
                                      ),
                                      child: const Text('Review', style: TextStyle(fontSize: 12)),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 20),
                    Divider(color: theme.colorScheme.onSurface.withValues(alpha: 0.05)),
                    const SizedBox(height: 12),
                    
                    Text(
                      'Create New AI Flashcard Deck',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: newDeckController,
                      decoration: const InputDecoration(
                        labelText: 'Deck Name',
                        hintText: 'e.g. AI Agents, Flutter Widgets',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: newTopicController,
                      decoration: const InputDecoration(
                        labelText: 'Topic Detail (for AI Generation)',
                        hintText: 'e.g. Spaced Repetition algorithms, pgvector queries',
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (isGenerating)
                      const Center(
                        child: Column(
                          children: [
                            CircularProgressIndicator(color: AppTheme.primaryCyan),
                            SizedBox(height: 8),
                            Text('Generating cards with Groq...', style: TextStyle(fontSize: 12)),
                          ],
                        ),
                      )
                    else
                      ElevatedButton.icon(
                        onPressed: () async {
                          final deck = newDeckController.text.trim();
                          final topic = newTopicController.text.trim();
                          
                          if (deck.isEmpty || topic.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please specify both deck name and topic detail.')),
                            );
                            return;
                          }

                          setModalState(() {
                            isGenerating = true;
                          });

                          try {
                            await repo.generateFlashcards(topic: topic, deckName: deck);
                            if (context.mounted) {
                              Navigator.pop(context);
                              context.go('/flashcards/$deck');
                            }
                          } catch (e) {
                            setModalState(() {
                              isGenerating = false;
                            });
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error generating cards: $e')),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.auto_awesome),
                        label: const Text('Generate Cards & Study'),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
