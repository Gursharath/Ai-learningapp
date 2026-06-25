import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/providers.dart';

class AppSidebar extends ConsumerWidget {
  const AppSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    final currentIndex = ref.watch(mainNavigationProvider);
    final userAsync = ref.watch(authProvider);

    return Drawer(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // User Profile Header Section
            userAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24.0),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, stack) => Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text('Error: $err', style: const TextStyle(color: Colors.red)),
              ),
              data: (profile) {
                if (profile == null) return const SizedBox();

                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark 
                          ? [const Color(0xFF0F172A), AppTheme.darkSurface] 
                          : [const Color(0xFFEFF6FF), Colors.white],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border(
                      bottom: BorderSide(
                        color: isDark ? Colors.white10 : Colors.black12,
                        width: 1,
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundImage: NetworkImage(
                              profile.avatarUrl ?? 
                              'https://api.dicebear.com/7.x/bottts/png?seed=learnflow'
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8, 
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.local_fire_department, 
                                        color: Colors.orange, 
                                        size: 14,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${profile.streak} Days',
                                        style: TextStyle(
                                          color: Colors.orange.shade700,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Level Progress Bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Level ${profile.level}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold, 
                              fontSize: 12, 
                              color: AppTheme.primaryCyan,
                            ),
                          ),
                          Text(
                            '${profile.xp % 1000} / 1000 XP',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: (profile.xp % 1000) / 1000.0,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                        backgroundColor: isDark ? Colors.white10 : Colors.black12,
                        valueColor: const AlwaysStoppedAnimation(AppTheme.primaryCyan),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 8),

            // Navigation Menu Options List
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  children: [
                    _buildMenuItem(
                      context: context,
                      ref: ref,
                      index: 0,
                      label: 'Home',
                      iconData: Icons.dashboard_outlined,
                      selectedIconData: Icons.dashboard,
                      currentIndex: currentIndex,
                    ),
                    _buildMenuItem(
                      context: context,
                      ref: ref,
                      index: 1,
                      label: 'Courses',
                      iconData: Icons.school_outlined,
                      selectedIconData: Icons.school,
                      currentIndex: currentIndex,
                    ),
                    _buildMenuItemWidget(
                      context: context,
                      ref: ref,
                      index: 2,
                      label: 'AI Tutor',
                      icon: const FaIcon(FontAwesomeIcons.robot, size: 20),
                      selectedIcon: const FaIcon(FontAwesomeIcons.robot, size: 20),
                      currentIndex: currentIndex,
                    ),
                    _buildMenuItem(
                      context: context,
                      ref: ref,
                      index: 3,
                      label: 'Study Planner',
                      iconData: Icons.timer_outlined,
                      selectedIconData: Icons.timer,
                      currentIndex: currentIndex,
                    ),
                    _buildMenuItem(
                      context: context,
                      ref: ref,
                      index: 4,
                      label: 'Notes Hub',
                      iconData: Icons.note_alt_outlined,
                      selectedIconData: Icons.note_alt,
                      currentIndex: currentIndex,
                    ),
                    _buildMenuItem(
                      context: context,
                      ref: ref,
                      index: 5,
                      label: 'Mock Interview',
                      iconData: Icons.psychology_outlined,
                      selectedIconData: Icons.psychology,
                      currentIndex: currentIndex,
                    ),
                    _buildMenuItem(
                      context: context,
                      ref: ref,
                      index: 6,
                      label: 'RAG PDF Agent',
                      iconData: Icons.picture_as_pdf_outlined,
                      selectedIconData: Icons.picture_as_pdf,
                      currentIndex: currentIndex,
                    ),
                    _buildMenuItem(
                      context: context,
                      ref: ref,
                      index: 7,
                      label: 'Flashcards',
                      iconData: Icons.amp_stories_outlined,
                      selectedIconData: Icons.amp_stories,
                      currentIndex: currentIndex,
                    ),
                    _buildMenuItem(
                      context: context,
                      ref: ref,
                      index: 8,
                      label: 'AI Video Finder',
                      iconData: Icons.video_library_outlined,
                      selectedIconData: Icons.video_library,
                      currentIndex: currentIndex,
                    ),
                    _buildMenuItem(
                      context: context,
                      ref: ref,
                      index: 9,
                      label: 'My Profile',
                      iconData: Icons.person_outline,
                      selectedIconData: Icons.person,
                      currentIndex: currentIndex,
                    ),
                  ],
                ),
              ),
            ),

            const Divider(height: 1),

            // Footer Options (Settings, Logout)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.settings_outlined, 
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                    title: Text(
                      'Settings', 
                      style: TextStyle(
                        color: isDark ? Colors.white70 : Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    onTap: () {
                      Navigator.pop(context); // Close drawer
                      context.go('/settings');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.logout_outlined, color: Colors.redAccent),
                    title: const Text(
                      'Log Out', 
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    onTap: () => _confirmLogout(context, ref),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required BuildContext context,
    required WidgetRef ref,
    required int index,
    required String label,
    required IconData iconData,
    required IconData selectedIconData,
    required int currentIndex,
  }) {
    return _buildMenuItemWidget(
      context: context,
      ref: ref,
      index: index,
      label: label,
      icon: Icon(iconData),
      selectedIcon: Icon(selectedIconData),
      currentIndex: currentIndex,
    );
  }

  Widget _buildMenuItemWidget({
    required BuildContext context,
    required WidgetRef ref,
    required int index,
    required String label,
    required Widget icon,
    required Widget selectedIcon,
    required int currentIndex,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isSelected = index == currentIndex;

    final IconThemeData activeIconTheme = IconThemeData(
      color: isDark ? Colors.white : colorScheme.primary,
    );
    final IconThemeData inactiveIconTheme = IconThemeData(
      color: isDark ? Colors.white54 : Colors.black54,
    );

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: isSelected
            ? LinearGradient(
                colors: [
                  colorScheme.primary.withValues(alpha: 0.18),
                  colorScheme.secondary.withValues(alpha: 0.08),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        border: isSelected
            ? Border.all(
                color: colorScheme.primary.withValues(alpha: 0.25),
                width: 1,
              )
            : null,
      ),
      child: ListTile(
        leading: IconTheme(
          data: isSelected ? activeIconTheme : inactiveIconTheme,
          child: isSelected ? selectedIcon : icon,
        ),
        title: Text(
          label,
          style: TextStyle(
            color: isSelected 
                ? (isDark ? Colors.white : colorScheme.primary) 
                : (isDark ? Colors.white70 : Colors.black87),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 15,
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        selected: isSelected,
        onTap: () {
          ref.read(mainNavigationProvider.notifier).state = index;
          Navigator.pop(context); // Close drawer
        },
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to log out of LearnFlow AI?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close drawer
              await ref.read(authProvider.notifier).logOut();
            },
            child: const Text('Log Out', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
