import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/services/providers.dart';
import '../../../core/constants/constants.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _nameController;
  late TextEditingController _bioController;
  late TextEditingController _educationController;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _bioController = TextEditingController();
    _educationController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _educationController.dispose();
    super.dispose();
  }

  void _initControllers(UserProfile profile) {
    if (!_isEditing) {
      _nameController.text = profile.name;
      _bioController.text = profile.bio ?? '';
      _educationController.text = profile.education ?? '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(authProvider);
    final storage = ref.watch(storageServiceProvider);
    final isDark = storage.isDarkMode;
    final currentModel = storage.preferredModel;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (profile) {
          if (profile == null) return const SizedBox();
          _initControllers(profile);

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Profile Section
                _buildSectionHeader(context, 'Account'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.glassDecoration(context: context, opacity: 0.04),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundImage: NetworkImage(
                              profile.avatarUrl ?? AppConstants.defaultAvatar,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.name,
                                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Level ${profile.level} • ${profile.xp} XP',
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              _isEditing ? Icons.close : Icons.edit_outlined,
                              color: colorScheme.primary,
                            ),
                            onPressed: () {
                              setState(() {
                                _isEditing = !_isEditing;
                                if (!_isEditing) {
                                  _initControllers(profile);
                                }
                              });
                            },
                          ),
                        ],
                      ),
                      if (_isEditing) ...[
                        const SizedBox(height: 20),
                        TextField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Display Name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _bioController,
                          decoration: const InputDecoration(
                            labelText: 'Bio',
                            prefixIcon: Icon(Icons.info_outline),
                          ),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _educationController,
                          decoration: const InputDecoration(
                            labelText: 'Education',
                            prefixIcon: Icon(Icons.school_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () async {
                            final updated = profile.copyWith(
                              name: _nameController.text.trim(),
                              bio: _bioController.text.trim(),
                              education: _educationController.text.trim(),
                            );
                            await ref.read(authProvider.notifier).updateProfile(updated);
                            setState(() => _isEditing = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Profile updated!')),
                              );
                            }
                          },
                          child: const Text('Save Changes'),
                        ),
                      ],
                    ],
                  ),
                ).animate().fadeIn(duration: 300.ms),

                const SizedBox(height: 28),

                // Appearance Section
                _buildSectionHeader(context, 'Appearance'),
                const SizedBox(height: 12),
                Container(
                  decoration: AppTheme.glassDecoration(context: context, opacity: 0.04),
                  child: SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    title: Text('Dark Mode', style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      isDark ? 'Dark theme active' : 'Light theme active',
                      style: theme.textTheme.bodyMedium,
                    ),
                    secondary: Icon(
                      isDark ? Icons.dark_mode : Icons.light_mode,
                      color: isDark ? Colors.amber : Colors.orange,
                    ),
                    value: isDark,
                    activeColor: AppTheme.primaryCyan,
                    onChanged: (value) async {
                      await storage.setDarkMode(value);
                      // Force rebuild to apply theme change
                      ref.invalidate(storageServiceProvider);
                      setState(() {});
                    },
                  ),
                ),

                const SizedBox(height: 28),

                // AI Model Section
                _buildSectionHeader(context, 'AI Model'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.glassDecoration(context: context, opacity: 0.04),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Preferred LLM',
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      ...AppConstants.availableModels.map((modelId) {
                        final isSelected = currentModel == modelId;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: RadioListTile<String>(
                            value: modelId,
                            groupValue: currentModel,
                            title: Text(
                              AppConstants.getModelDisplayName(modelId),
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? colorScheme.primary : theme.textTheme.bodyLarge?.color,
                              ),
                            ),
                            subtitle: Text(
                              modelId,
                              style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                            ),
                            activeColor: AppTheme.primaryCyan,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: isSelected
                                    ? colorScheme.primary.withValues(alpha: 0.3)
                                    : colorScheme.onSurface.withValues(alpha: 0.05),
                              ),
                            ),
                            tileColor: isSelected
                                ? colorScheme.primary.withValues(alpha: 0.05)
                                : Colors.transparent,
                            onChanged: (val) async {
                              if (val != null) {
                                await storage.setPreferredModel(val);
                                setState(() {});
                              }
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // Data Management
                _buildSectionHeader(context, 'Data'),
                const SizedBox(height: 12),
                Container(
                  decoration: AppTheme.glassDecoration(context: context, opacity: 0.04),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                        leading: Icon(Icons.cleaning_services_outlined, color: colorScheme.error),
                        title: Text('Clear Local Cache', style: theme.textTheme.bodyLarge),
                        subtitle: Text('Removes all cached data', style: theme.textTheme.bodyMedium),
                        trailing: Icon(Icons.chevron_right, color: colorScheme.onSurface.withValues(alpha: 0.3)),
                        onTap: () => _showClearCacheDialog(context),
                      ),
                      Divider(height: 1, indent: 20, endIndent: 20, color: colorScheme.onSurface.withValues(alpha: 0.05)),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                        leading: Icon(Icons.logout, color: colorScheme.error),
                        title: Text('Sign Out', style: theme.textTheme.bodyLarge?.copyWith(color: colorScheme.error)),
                        subtitle: Text('Log out of your account', style: theme.textTheme.bodyMedium),
                        trailing: Icon(Icons.chevron_right, color: colorScheme.onSurface.withValues(alpha: 0.3)),
                        onTap: () => _showLogoutDialog(context),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // About Section
                _buildSectionHeader(context, 'About'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.glassDecoration(context: context, opacity: 0.04),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.insights, color: AppTheme.primaryCyan, size: 28),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'LearnFlow AI',
                                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text('Version 1.0.0', style: theme.textTheme.bodyMedium),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'AI-powered personalized study platform with adaptive quizzes, '
                        'spaced repetition, RAG document search, and multi-agent orchestration.',
                        style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppConstants.isMockMode
                            ? '⚠️ Running in Mock Mode — configure API keys in .env'
                            : '✅ Connected to Supabase & Groq APIs',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppConstants.isMockMode ? Colors.amber : AppTheme.accentEmerald,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 48),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.5,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
      ),
    );
  }

  void _showClearCacheDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Cache?'),
        content: const Text(
          'This will remove all locally cached data including offline courses, notes, and preferences. '
          'Your account data on the server will not be affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(storageServiceProvider).clearAll();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Cache cleared successfully')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Clear', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out?'),
        content: const Text('Are you sure you want to log out of LearnFlow?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(authProvider.notifier).logOut();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Sign Out', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
