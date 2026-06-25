import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/providers.dart';
import '../../../core/models/models.dart';
import '../data/mock_interview_repository.dart';
import 'interview_session_screen.dart';
import 'scorecard_widget.dart';

class MockInterviewTab extends ConsumerStatefulWidget {
  const MockInterviewTab({super.key});

  @override
  ConsumerState<MockInterviewTab> createState() => _MockInterviewTabState();
}

class _MockInterviewTabState extends ConsumerState<MockInterviewTab> {
  final _customTopicController = TextEditingController(text: 'React Hook Architecture');
  
  List<Course> _courses = [];
  List<InterviewScorecard> _history = [];
  bool _loading = true;

  String _selectedCourseId = '';
  String _selectedDifficulty = 'Medium';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _customTopicController.dispose();
    super.dispose();
  }

  void _loadData() async {
    setState(() {
      _loading = true;
    });
    try {
      final courses = await ref.read(courseRepositoryProvider).getCourses();
      final history = await ref.read(mockInterviewRepositoryProvider).getSavedScorecards();
      
      setState(() {
        _courses = courses;
        _history = history;
        if (_courses.isNotEmpty) {
          _selectedCourseId = _courses.first.id;
        } else {
          _selectedCourseId = 'custom';
        }
        _loading = false;
      });
    } catch (e) {
      debugPrint('Error loading tab data: $e');
      setState(() {
        _loading = false;
      });
    }
  }

  void _startInterview() async {
    String topic = '';
    if (_selectedCourseId == 'custom') {
      topic = _customTopicController.text.trim();
    } else {
      final match = _courses.firstWhere((c) => c.id == _selectedCourseId, orElse: () => _courses.first);
      topic = match.title;
    }

    if (topic.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select or specify an interview topic.')),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => InterviewSessionScreen(
          topic: topic,
          difficulty: _selectedDifficulty,
        ),
      ),
    );

    // Refresh history when returning
    _loadData();
  }

  void _showScorecardDetails(InterviewScorecard scorecard) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Scaffold(
          backgroundColor: Colors.transparent,
          body: ScorecardWidget(
            scorecard: scorecard,
            onClose: () => Navigator.of(context).pop(),
          ),
        ),
      ),
    );
  }

  void _clearHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Interview History?'),
        content: const Text('Are you sure you want to permanently delete all previous interview scorecards?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(mockInterviewRepositoryProvider).clearScorecardHistory();
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => ref.read(mainScaffoldKeyProvider).currentState?.openDrawer(),
        ),
        title: const Text('AI Mock Interviewer', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, color: Colors.white60),
              onPressed: _clearHistory,
              tooltip: 'Clear History',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Banner Intro
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppTheme.glassDecoration(context: context),
              child: Column(
                children: [
                  const Icon(Icons.record_voice_over, size: 48, color: AppTheme.primaryCyan)
                      .animate()
                      .scale(duration: 400.ms, curve: Curves.easeOutBack),
                  const SizedBox(height: 12),
                  const Text(
                    'Simulated Tech Interviews',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Select a course or custom topic. Undergo a progressive 5-question technical drill, answer via voice or text, and receive a comprehensive score report!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Select Topic Card
            const Text('⚙️ Interview Settings', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppTheme.glassDecoration(context: context, opacity: 0.04),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Select Topic Area', style: TextStyle(fontSize: 12, color: Colors.white60, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _selectedCourseId,
                    dropdownColor: AppTheme.darkSurface,
                    isExpanded: true,
                    items: [
                      ..._courses.map((course) {
                        return DropdownMenuItem<String>(
                          value: course.id,
                          child: Text(course.title, overflow: TextOverflow.ellipsis),
                        );
                      }),
                      const DropdownMenuItem<String>(
                        value: 'custom',
                        child: Text('Custom Concept / Custom Topic'),
                      ),
                    ],
                    onChanged: (val) {
                      setState(() {
                        _selectedCourseId = val ?? 'custom';
                      });
                    },
                  ),
                  if (_selectedCourseId == 'custom') ...[
                    const SizedBox(height: 16),
                    const Text('Custom Topic Title', style: TextStyle(fontSize: 12, color: Colors.white60, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _customTopicController,
                      style: const TextStyle(fontSize: 13),
                      decoration: const InputDecoration(
                        hintText: 'e.g. Next.js Routing, Docker Containers, Calculus',
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Text('Target Difficulty', style: TextStyle(fontSize: 12, color: Colors.white60, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    children: ['Easy', 'Medium', 'Hard'].map((diff) {
                      final isSelected = _selectedDifficulty == diff;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedDifficulty = diff),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected ? AppTheme.primaryCyan.withValues(alpha: 0.15) : Colors.white10,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected ? AppTheme.primaryCyan : Colors.white.withValues(alpha: 0.05),
                              ),
                            ),
                            child: Text(
                              diff,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isSelected ? AppTheme.primaryCyan : Colors.white70,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _startInterview,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('Start Mock Interview session'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Performance History
            Text(
              _history.isEmpty ? '📚 No Interview History' : '📈 Previous Scorecards',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 12),
            if (_history.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.darkSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.03)),
                ),
                child: const Text(
                  'Your technical evaluations will appear here. Completed sessions reward XP levels!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white30, fontSize: 12),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _history.length,
                itemBuilder: (context, index) {
                  final scorecard = _history[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    color: AppTheme.darkSurface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.03)),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      title: Text(
                        scorecard.topic,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Row(
                        children: [
                          Text('Diff: ${scorecard.difficulty}', style: const TextStyle(fontSize: 10, color: AppTheme.primaryCyan)),
                          const SizedBox(width: 8),
                          Text('• ${scorecard.completedAt.toLocal().toString().split(' ')[0]}', style: const TextStyle(fontSize: 10, color: Colors.white30)),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: scorecard.overallScore >= 80
                                  ? Colors.teal.withValues(alpha: 0.15)
                                  : (scorecard.overallScore >= 60 ? Colors.orange.withValues(alpha: 0.15) : Colors.red.withValues(alpha: 0.15)),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${scorecard.overallScore}%',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: scorecard.overallScore >= 80
                                    ? Colors.tealAccent
                                    : (scorecard.overallScore >= 60 ? Colors.orangeAccent : Colors.redAccent),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_ios, size: 12, color: Colors.white30),
                        ],
                      ),
                      onTap: () => _showScorecardDetails(scorecard),
                    ),
                  );
                },
              ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }
}
