import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/services/providers.dart';

class ProfileTab extends ConsumerStatefulWidget {
  const ProfileTab({super.key});

  @override
  ConsumerState<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<ProfileTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _newPostTitleController = TextEditingController();
  final _newPostContentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _newPostTitleController.dispose();
    _newPostContentController.dispose();
    super.dispose();
  }

  void _showNewDiscussionModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.darkBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'New Q&A Discussion',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _newPostTitleController,
                decoration: const InputDecoration(
                  labelText: 'Discussion Title',
                  hintText: 'e.g. How does vector search work in Supabase?',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _newPostContentController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Discussion Details',
                  hintText: 'Provide detailed context about your question...',
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  final title = _newPostTitleController.text.trim();
                  final content = _newPostContentController.text.trim();
                  if (title.isEmpty || content.isEmpty) return;

                  final repo = ref.read(communityRepositoryProvider);
                  await repo.createDiscussion(title, content);

                  _newPostTitleController.clear();
                  _newPostContentController.clear();
                  
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Discussion successfully posted!')),
                    );
                    setState(() {}); // refresh community thread list
                  }
                },
                child: const Text('Post Thread'),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(authProvider);

    return Scaffold(
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (profile) {
          if (profile == null) return const SizedBox();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Profile Header Workspace
              Container(
                padding: const EdgeInsets.only(top: 40, left: 12, right: 24, bottom: 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0F172A), AppTheme.darkBg],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.topLeft,
                      child: IconButton(
                        icon: const Icon(Icons.menu, color: Colors.white),
                        onPressed: () => ref.read(mainScaffoldKeyProvider).currentState?.openDrawer(),
                      ),
                    ),
                    CircleAvatar(
                      radius: 36,
                      backgroundImage: NetworkImage(profile.avatarUrl ?? 'https://api.dicebear.com/7.x/bottts/png?seed=learnflow'),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      profile.name,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      profile.bio ?? 'Student & AI explorer',
                      style: const TextStyle(fontSize: 12, color: Colors.white54),
                    ),
                    const SizedBox(height: 16),
                    
                    // Level Progress indicators
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Level ${profile.level}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryCyan)),
                        Text('Level ${profile.level + 1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white30)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: (profile.xp % 1000) / 1000.0,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                      backgroundColor: Colors.white10,
                      valueColor: const AlwaysStoppedAnimation(AppTheme.primaryCyan),
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text('${profile.xp % 1000} / 1000 XP', style: const TextStyle(fontSize: 10, color: Colors.white38)),
                    ),
                  ],
                ),
              ),

              // Tab Selection bar
              TabBar(
                controller: _tabController,
                indicatorColor: AppTheme.primaryCyan,
                labelColor: AppTheme.primaryCyan,
                unselectedLabelColor: Colors.white38,
                tabs: const [
                  Tab(text: 'Achievements'),
                  Tab(text: 'Leaderboard'),
                  Tab(text: 'Community'),
                ],
              ),

              // Tab View Contents
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildAchievementsTab(),
                    _buildLeaderboardTab(),
                    _buildCommunityTab(),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAchievementsTab() {
    // Standard static achievements badges seed
    final badges = [
      {'title': '7 Day Streak', 'desc': 'Study for 7 consecutive days', 'icon': Icons.local_fire_department, 'color': Colors.orange, 'unlocked': true},
      {'title': 'Quiz Master', 'desc': 'Score 90%+ in 5 adaptive evaluations', 'icon': Icons.insights, 'color': Colors.amber, 'unlocked': true},
      {'title': 'Knowledge Explorer', 'desc': 'Upload 3 PDF/TXT reference files', 'icon': Icons.picture_as_pdf, 'color': Colors.purple, 'unlocked': false},
      {'title': 'AI Scholar', 'desc': 'Engage with AI Tutor for 20 messages', 'icon': Icons.psychology, 'color': AppTheme.primaryCyan, 'unlocked': true},
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.1,
      ),
      itemCount: badges.length,
      itemBuilder: (context, idx) {
        final badge = badges[idx];
        final unlocked = badge['unlocked'] as bool;
        return Opacity(
          opacity: unlocked ? 1.0 : 0.4,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: AppTheme.glassDecoration(context: context, opacity: 0.04),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(badge['icon'] as IconData, size: 36, color: badge['color'] as Color),
                const SizedBox(height: 8),
                Text(
                  badge['title'] as String,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                Text(
                  badge['desc'] as String,
                  style: const TextStyle(fontSize: 9, color: Colors.white38),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLeaderboardTab() {
    // Generate high-fidelity mockup leaderboard rank lists
    final ranks = [
      LeaderboardRow(userId: 'u1', username: 'Marcus Code', avatarUrl: 'https://api.dicebear.com/7.x/bottts/png?seed=Marcus', level: 6, xp: 5400),
      LeaderboardRow(userId: 'u2', username: 'Sarah AI-Student', avatarUrl: 'https://api.dicebear.com/7.x/bottts/png?seed=Sarah', level: 5, xp: 4800),
      LeaderboardRow(userId: 'mock-user-123', username: 'You', avatarUrl: 'https://api.dicebear.com/7.x/bottts/png?seed=learnflow', level: 2, xp: 1250),
      LeaderboardRow(userId: 'u4', username: 'Expert Dev', avatarUrl: 'https://api.dicebear.com/7.x/bottts/png?seed=Expert', level: 1, xp: 950),
    ];

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      itemCount: ranks.length,
      itemBuilder: (context, index) {
        final row = ranks[index];
        final isUser = row.userId == 'mock-user-123';

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isUser ? AppTheme.primaryIndigo.withValues(alpha: 0.15) : AppTheme.darkSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isUser ? AppTheme.primaryCyan : Colors.white.withValues(alpha: 0.03),
            ),
          ),
          child: Row(
            children: [
              // Rank number indicator
              Text(
                '#${index + 1}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: index == 0 ? Colors.amber : (index == 1 ? Colors.grey : Colors.white38),
                ),
              ),
              const SizedBox(width: 16),
              CircleAvatar(
                radius: 16,
                backgroundImage: NetworkImage(row.avatarUrl!),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(row.username, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Lvl ${row.level}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.primaryCyan)),
                  Text('${row.xp} XP', style: const TextStyle(fontSize: 10, color: Colors.white38)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCommunityTab() {
    final repo = ref.watch(communityRepositoryProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _showNewDiscussionModal,
        backgroundColor: AppTheme.primaryCyan,
        mini: true,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: FutureBuilder<List<Discussion>>(
        future: repo.getDiscussions(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final threads = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: threads.length,
            itemBuilder: (context, index) {
              final thread = threads[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.glassDecoration(context: context, opacity: 0.03),
                child: InkWell(
                  onTap: () => context.push('/comments/${thread.id}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundImage: NetworkImage(thread.userAvatar ?? 'https://api.dicebear.com/7.x/bottts/png?seed=learnflow'),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            thread.userName ?? 'Student',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.white60),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        thread.title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        thread.content,
                        style: const TextStyle(color: Colors.white54, fontSize: 12, height: 1.3),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const Icon(Icons.mode_comment_outlined, size: 12, color: AppTheme.primaryCyan),
                          const SizedBox(width: 4),
                          const Text('View Discussion comments', style: TextStyle(fontSize: 10, color: AppTheme.primaryCyan, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
