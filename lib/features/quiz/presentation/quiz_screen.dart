import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/services/providers.dart';

class QuizScreen extends ConsumerStatefulWidget {
  final String topic;
  final String difficulty;

  const QuizScreen({
    super.key,
    required this.topic,
    required this.difficulty,
  });

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  Quiz? _quiz;
  bool _loading = true;
  String? _errorMessage;

  int _currentIndex = 0;
  final Map<String, String> _userAnswers = {};
  bool _showExplanation = false;
  QuizAttempt? _attemptResult;

  @override
  void initState() {
    super.initState();
    _loadQuiz();
  }

  void _loadQuiz() async {
    try {
      final quizRepo = ref.read(quizRepositoryProvider);
      final quiz = await quizRepo.generateQuiz(
        topic: widget.topic,
        difficulty: widget.difficulty,
      );
      setState(() {
        _quiz = quiz;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Quiz Generation Interrupted. Please check your credentials or network connections.';
        _loading = false;
      });
    }
  }

  void _selectAnswer(String questionId, String option) {
    if (_attemptResult != null) return; // Disable after submission
    setState(() {
      _userAnswers[questionId] = option;
      _showExplanation = true;
    });
  }

  void _submitQuiz() async {
    if (_quiz == null) return;
    
    setState(() {
      _loading = true;
    });

    try {
      final quizRepo = ref.read(quizRepositoryProvider);
      final result = await quizRepo.submitAttempt(_quiz!, _userAnswers);
      setState(() {
        _attemptResult = result;
        _loading = false;
      });
      
      // Update profile XP status
      ref.read(authProvider.notifier).checkAuthStatus();
    } catch (e) {
      setState(() {
        _loading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit quiz: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: AppTheme.primaryCyan),
              const SizedBox(height: 24),
              const Text(
                'Quiz Agent is generating dynamic questions...',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white70),
              ).animate().fade().scale(),
              const SizedBox(height: 8),
              const Text(
                'Designing concepts, grading criteria and explanations',
                style: TextStyle(fontSize: 12, color: Colors.white38),
              ),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.redAccent),
                const SizedBox(height: 16),
                Text(_errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _loading = true;
                      _errorMessage = null;
                    });
                    _loadQuiz();
                  },
                  child: const Text('Try Again'),
                )
              ],
            ),
          ),
        ),
      );
    }

    if (_attemptResult != null) {
      return _buildResultScreen();
    }

    final questions = _quiz!.questions;
    final question = questions[_currentIndex];
    final selectedOption = _userAnswers[question.id];

    return Scaffold(
      appBar: AppBar(
        title: Text('Quiz: ${widget.topic}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Progress indicators
            LinearProgressIndicator(
              value: (_currentIndex + 1) / questions.length,
              borderRadius: BorderRadius.circular(4),
              backgroundColor: Colors.white10,
              valueColor: const AlwaysStoppedAnimation(AppTheme.primaryCyan),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Question ${_currentIndex + 1} of ${questions.length}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                Text('Difficulty: ${widget.difficulty}', style: const TextStyle(color: AppTheme.primaryCyan, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 24),

            // Question Box Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppTheme.glassDecoration(context: context),
              child: Text(
                question.question,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, height: 1.4),
              ),
            ),
            const SizedBox(height: 24),

            // MCQ Options
            Expanded(
              child: ListView.builder(
                itemCount: question.options.length,
                itemBuilder: (context, index) {
                  final option = question.options[index];
                  final isSelected = selectedOption == option;
                  
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: OutlinedButton(
                      onPressed: () => _selectAnswer(question.id, option),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: isSelected 
                            ? AppTheme.primaryIndigo.withValues(alpha: 0.15)
                            : Colors.transparent,
                        side: BorderSide(
                          color: isSelected ? AppTheme.primaryCyan : Colors.white10,
                          width: isSelected ? 2 : 1,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        alignment: Alignment.centerLeft,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        option,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.white70,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Contextual explanations
            if (_showExplanation && selectedOption != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: selectedOption.trim().toLowerCase() == question.correctAnswer.trim().toLowerCase()
                      ? AppTheme.accentEmerald.withValues(alpha: 0.1)
                      : Colors.redAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selectedOption.trim().toLowerCase() == question.correctAnswer.trim().toLowerCase()
                        ? AppTheme.accentEmerald.withValues(alpha: 0.3)
                        : Colors.redAccent.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedOption.trim().toLowerCase() == question.correctAnswer.trim().toLowerCase()
                          ? '✅ Correct Answer!'
                          : '❌ Incorrect. Correct is: ${question.correctAnswer}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      question.explanation,
                      style: const TextStyle(fontSize: 12, color: Colors.white70, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Bottom Navigation Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (_currentIndex > 0)
                  OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _currentIndex--;
                        _showExplanation = _userAnswers[_quiz!.questions[_currentIndex].id] != null;
                      });
                    },
                    child: const Text('Back'),
                  )
                else
                  const SizedBox(),
                
                if (_currentIndex < questions.length - 1)
                  ElevatedButton(
                    onPressed: selectedOption == null ? null : () {
                      setState(() {
                        _currentIndex++;
                        _showExplanation = _userAnswers[_quiz!.questions[_currentIndex].id] != null;
                      });
                    },
                    child: const Text('Next'),
                  )
                else
                  ElevatedButton(
                    onPressed: _userAnswers.length < questions.length ? null : _submitQuiz,
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentEmerald),
                    child: const Text('Submit Quiz'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultScreen() {
    final score = _attemptResult!.score;
    final total = _attemptResult!.totalQuestions;
    final accuracy = (score / total) * 100;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.stars, size: 84, color: Colors.amber).animate().scale(duration: 400.ms),
              const SizedBox(height: 16),
              Text(
                'Quiz Completed!',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'You answered $score out of $total questions correctly.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 32),

              // Glassmorphic result board
              Container(
                padding: const EdgeInsets.all(24),
                decoration: AppTheme.glassDecoration(context: context),
                child: Column(
                  children: [
                    Text(
                      '${accuracy.toInt()}%',
                      style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: AppTheme.primaryCyan),
                    ),
                    const Text('Total Accuracy', style: TextStyle(color: Colors.white38, fontSize: 12)),
                    const SizedBox(height: 16),
                    const Divider(color: Colors.white10),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Text('$score / $total', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryCyan, fontSize: 18)),
                            const Text('Marks', style: TextStyle(color: Colors.white38, fontSize: 10)),
                          ],
                        ),
                        Column(
                          children: [
                            Text('+${score * 20} XP', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentEmerald, fontSize: 18)),
                            const Text('XP Earned', style: TextStyle(color: Colors.white38, fontSize: 10)),
                          ],
                        ),
                        Column(
                          children: [
                            Text(accuracy >= 80 ? 'Master' : 'Scholar', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber, fontSize: 18)),
                            const Text('Rank Achieved', style: TextStyle(color: Colors.white38, fontSize: 10)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ).animate().slideY(begin: 0.1, duration: 400.ms),
              
              const SizedBox(height: 48),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back to Course Workspace'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
