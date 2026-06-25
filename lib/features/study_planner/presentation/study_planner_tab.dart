import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/providers.dart';
import '../data/study_planner_repository.dart';

class StudyPlannerTab extends ConsumerStatefulWidget {
  const StudyPlannerTab({super.key});

  @override
  ConsumerState<StudyPlannerTab> createState() => _StudyPlannerTabState();
}

class _StudyPlannerTabState extends ConsumerState<StudyPlannerTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Pomodoro state
  int _pomodoroMinutes = 25;
  int _breakMinutes = 5;
  int _secondsRemaining = 25 * 60;
  bool _isRunning = false;
  bool _isBreak = false;
  Timer? _timer;
  final _subjectController = TextEditingController(text: 'General Study');

  // AI Schedule
  String? _aiSchedule;
  bool _isGeneratingSchedule = false;

  // Goal editing
  final _goalTitleController = TextEditingController();
  final _goalSubjectsController = TextEditingController();
  double _goalDailyHours = 3.0;
  DateTime? _goalExamDate;

  // Data
  Map<String, double>? _weeklyData;
  Map<String, dynamic>? _pomodoroStats;
  Map<String, dynamic>? _currentGoal;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tabController.dispose();
    _subjectController.dispose();
    _goalTitleController.dispose();
    _goalSubjectsController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final repo = ref.read(studyPlannerRepositoryProvider);
    final weekly = await repo.getWeeklyStudyTime();
    final pomodoro = await repo.getPomodoroStats();
    final goal = await repo.getStudyGoal();

    if (mounted) {
      setState(() {
        _weeklyData = weekly;
        _pomodoroStats = pomodoro;
        _currentGoal = goal;
        if (goal != null) {
          _goalTitleController.text = goal['title'] as String? ?? '';
          _goalSubjectsController.text = (goal['subjects'] as List?)?.join(', ') ?? '';
          _goalDailyHours = (goal['daily_hours'] as num?)?.toDouble() ?? 3.0;
          if (goal['exam_date'] != null) {
            _goalExamDate = DateTime.parse(goal['exam_date'] as String);
          }
        }
        _isLoading = false;
      });
    }
  }

  // ── Pomodoro Timer Logic ──

  void _startTimer() {
    setState(() {
      _isRunning = true;
      _secondsRemaining = (_isBreak ? _breakMinutes : _pomodoroMinutes) * 60;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining <= 0) {
        timer.cancel();
        _onTimerComplete();
      } else {
        setState(() {
          _secondsRemaining--;
        });
      }
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    setState(() => _isRunning = false);
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isBreak = false;
      _secondsRemaining = _pomodoroMinutes * 60;
    });
  }

  void _onTimerComplete() async {
    if (!_isBreak) {
      // Work session completed
      final repo = ref.read(studyPlannerRepositoryProvider);
      await repo.completePomodoroSession(_pomodoroMinutes);
      await repo.logStudySession(
        subject: _subjectController.text.trim().isEmpty
            ? 'General Study'
            : _subjectController.text.trim(),
        durationMinutes: _pomodoroMinutes,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🎉 Focus session complete! +${_pomodoroMinutes} min logged. Take a break!'),
            backgroundColor: AppTheme.accentEmerald,
          ),
        );
      }

      setState(() {
        _isBreak = true;
        _secondsRemaining = _breakMinutes * 60;
        _isRunning = false;
      });
      _loadData();
    } else {
      // Break completed
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Break over! Ready for another round? 💪')),
        );
      }
      setState(() {
        _isBreak = false;
        _secondsRemaining = _pomodoroMinutes * 60;
        _isRunning = false;
      });
    }
  }

  String _formatTime(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  // ── AI Schedule Generation ──

  void _generateSchedule() async {
    final subjects = _goalSubjectsController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add subjects in the Goals tab first')),
      );
      return;
    }

    setState(() => _isGeneratingSchedule = true);

    try {
      final repo = ref.read(studyPlannerRepositoryProvider);
      final schedule = await repo.generateAISchedule(
        subjects: subjects,
        dailyHours: _goalDailyHours,
        examDate: _goalExamDate,
      );
      setState(() {
        _aiSchedule = schedule;
        _isGeneratingSchedule = false;
      });
    } catch (e) {
      setState(() => _isGeneratingSchedule = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate schedule: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => ref.read(mainScaffoldKeyProvider).currentState?.openDrawer(),
        ),
        title: const Text('Study Planner', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryCyan,
          labelColor: AppTheme.primaryCyan,
          unselectedLabelColor: colorScheme.onSurface.withValues(alpha: 0.4),
          tabs: const [
            Tab(icon: Icon(Icons.timer_outlined), text: 'Focus'),
            Tab(icon: Icon(Icons.flag_outlined), text: 'Goals'),
            Tab(icon: Icon(Icons.auto_awesome), text: 'AI Schedule'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPomodoroTab(theme, colorScheme),
          _buildGoalsTab(theme, colorScheme),
          _buildAIScheduleTab(theme, colorScheme),
        ],
      ),
    );
  }

  // ─────── Pomodoro Focus Tab ───────

  Widget _buildPomodoroTab(ThemeData theme, ColorScheme colorScheme) {
    final progress = 1.0 - (_secondsRemaining / ((_isBreak ? _breakMinutes : _pomodoroMinutes) * 60));
    final pomodorosToday = _pomodoroStats?['completed'] as int? ?? 0;
    final minutesToday = _pomodoroStats?['total_minutes'] as int? ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timer Display
          Container(
            padding: const EdgeInsets.all(32),
            decoration: AppTheme.glassDecoration(context: context),
            child: Column(
              children: [
                Text(
                  _isBreak ? '☕ Break Time' : '🎯 Focus Session',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _isBreak ? Colors.amber : AppTheme.primaryCyan,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 200,
                  height: 200,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 200,
                        height: 200,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 8,
                          backgroundColor: colorScheme.onSurface.withValues(alpha: 0.05),
                          valueColor: AlwaysStoppedAnimation(
                            _isBreak ? Colors.amber : AppTheme.primaryCyan,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _formatTime(_secondsRemaining),
                            style: theme.textTheme.displayLarge?.copyWith(
                              fontSize: 48,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                            ),
                          ),
                          Text(
                            _isBreak ? 'Resting...' : 'Studying',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Subject input
                if (!_isRunning) ...[
                  TextField(
                    controller: _subjectController,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: 'What are you studying?',
                      hintStyle: theme.textTheme.bodyMedium,
                      border: InputBorder.none,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                // Timer Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_isRunning)
                      _buildTimerButton(
                        icon: Icons.pause,
                        label: 'Pause',
                        color: Colors.amber,
                        onTap: _pauseTimer,
                      )
                    else
                      _buildTimerButton(
                        icon: Icons.play_arrow,
                        label: _secondsRemaining < (_pomodoroMinutes * 60) && !_isBreak
                            ? 'Resume'
                            : 'Start',
                        color: AppTheme.accentEmerald,
                        onTap: _startTimer,
                      ),
                    const SizedBox(width: 16),
                    _buildTimerButton(
                      icon: Icons.stop,
                      label: 'Reset',
                      color: colorScheme.error,
                      onTap: _resetTimer,
                    ),
                  ],
                ),

                // Duration selector
                if (!_isRunning) ...[
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [15, 25, 45, 60].map((min) {
                      final selected = _pomodoroMinutes == min;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text('${min}m'),
                          selected: selected,
                          selectedColor: AppTheme.primaryCyan.withValues(alpha: 0.2),
                          onSelected: (val) {
                            setState(() {
                              _pomodoroMinutes = min;
                              _secondsRemaining = min * 60;
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.95, 0.95)),

          const SizedBox(height: 24),

          // Today's Stats
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  context,
                  icon: Icons.check_circle,
                  iconColor: AppTheme.accentEmerald,
                  title: '$pomodorosToday',
                  subtitle: 'Sessions today',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  context,
                  icon: Icons.schedule,
                  iconColor: AppTheme.primaryCyan,
                  title: '${(minutesToday / 60).toStringAsFixed(1)}h',
                  subtitle: 'Focused today',
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Weekly bar chart
          if (_weeklyData != null) ...[
            Text(
              'This Week',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              height: 200,
              decoration: AppTheme.glassDecoration(context: context, opacity: 0.04),
              child: BarChart(
                BarChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (val, _) {
                          final keys = _weeklyData!.keys.toList();
                          final idx = val.toInt();
                          if (idx >= 0 && idx < keys.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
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
                    _weeklyData!.length,
                    (i) {
                      final keys = _weeklyData!.keys.toList();
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: _weeklyData![keys[i]]!,
                            gradient: const LinearGradient(
                              colors: [AppTheme.primaryIndigo, AppTheme.primaryCyan],
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                            ),
                            width: 14,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  // ─────── Goals Tab ───────

  Widget _buildGoalsTab(ThemeData theme, ColorScheme colorScheme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: AppTheme.glassDecoration(context: context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.flag, color: AppTheme.primaryCyan),
                    const SizedBox(width: 12),
                    Text(
                      'Study Goal',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _goalTitleController,
                  decoration: const InputDecoration(
                    labelText: 'Goal Title',
                    hintText: 'e.g. Final Exams Prep, Flutter Mastery',
                    prefixIcon: Icon(Icons.title),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _goalSubjectsController,
                  decoration: const InputDecoration(
                    labelText: 'Subjects (comma-separated)',
                    hintText: 'e.g. Data Structures, Algorithms, Flutter',
                    prefixIcon: Icon(Icons.subject),
                  ),
                ),
                const SizedBox(height: 16),

                // Daily hours slider
                Text(
                  'Daily Study Target: ${_goalDailyHours.toStringAsFixed(1)} hours',
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                Slider(
                  value: _goalDailyHours,
                  min: 0.5,
                  max: 12,
                  divisions: 23,
                  activeColor: AppTheme.primaryCyan,
                  label: '${_goalDailyHours.toStringAsFixed(1)}h',
                  onChanged: (val) => setState(() => _goalDailyHours = val),
                ),

                const SizedBox(height: 12),

                // Exam date picker
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.calendar_today, color: colorScheme.primary),
                  title: Text(
                    _goalExamDate != null
                        ? 'Exam: ${_goalExamDate!.day}/${_goalExamDate!.month}/${_goalExamDate!.year}'
                        : 'Set Exam Date (optional)',
                    style: theme.textTheme.bodyLarge,
                  ),
                  subtitle: _goalExamDate != null
                      ? Text(
                          '${_goalExamDate!.difference(DateTime.now()).inDays} days remaining',
                          style: TextStyle(color: AppTheme.accentEmerald, fontSize: 12),
                        )
                      : null,
                  trailing: _goalExamDate != null
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () => setState(() => _goalExamDate = null),
                        )
                      : null,
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(const Duration(days: 30)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      setState(() => _goalExamDate = date);
                    }
                  },
                ),

                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () async {
                    final title = _goalTitleController.text.trim();
                    final subjects = _goalSubjectsController.text
                        .split(',')
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList();

                    if (title.isEmpty || subjects.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please fill in the goal title and at least one subject')),
                      );
                      return;
                    }

                    final repo = ref.read(studyPlannerRepositoryProvider);
                    await repo.setStudyGoal(
                      title: title,
                      examDate: _goalExamDate,
                      dailyHours: _goalDailyHours,
                      subjects: subjects,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('🎯 Study goal saved!')),
                      );
                    }
                    _loadData();
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('Save Goal'),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 300.ms),

          // Exam countdown
          if (_goalExamDate != null && _goalExamDate!.isAfter(DateTime.now())) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E1E38), Color(0xFF111827)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.primaryIndigo.withValues(alpha: 0.2)),
              ),
              child: Column(
                children: [
                  Text(
                    '📅 Exam Countdown',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${_goalExamDate!.difference(DateTime.now()).inDays}',
                    style: TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primaryCyan,
                    ),
                  ),
                  Text(
                    'days remaining',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
          ],

          const SizedBox(height: 48),
        ],
      ),
    );
  }

  // ─────── AI Schedule Tab ───────

  Widget _buildAIScheduleTab(ThemeData theme, ColorScheme colorScheme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: AppTheme.glassDecoration(context: context),
            child: Column(
              children: [
                const Icon(Icons.auto_awesome, size: 40, color: AppTheme.primaryCyan),
                const SizedBox(height: 12),
                Text(
                  'AI Study Schedule',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Generate a personalized weekly study schedule based on your goals, subjects, and available time.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
                const SizedBox(height: 20),
                if (_isGeneratingSchedule)
                  const Column(
                    children: [
                      CircularProgressIndicator(color: AppTheme.primaryCyan),
                      SizedBox(height: 12),
                      Text('AI is crafting your schedule...', style: TextStyle(fontSize: 12)),
                    ],
                  )
                else
                  ElevatedButton.icon(
                    onPressed: _generateSchedule,
                    icon: const Icon(Icons.auto_awesome),
                    label: Text(_aiSchedule != null ? 'Regenerate Schedule' : 'Generate Schedule'),
                  ),
              ],
            ),
          ),

          if (_aiSchedule != null) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppTheme.glassDecoration(context: context, opacity: 0.04),
              child: MarkdownBody(
                data: _aiSchedule!,
                styleSheet: MarkdownStyleSheet(
                  p: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                  h1: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  h2: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  h3: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
                  code: TextStyle(
                    backgroundColor: colorScheme.surface,
                    color: AppTheme.primaryCyan,
                    fontSize: 12,
                  ),
                  listBullet: theme.textTheme.bodyMedium,
                ),
              ),
            ).animate().fadeIn(duration: 400.ms),
          ],

          const SizedBox(height: 48),
        ],
      ),
    );
  }

  // ─── Helpers ───

  Widget _buildTimerButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.glassDecoration(context: context, opacity: 0.04),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 8),
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          Text(subtitle, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
