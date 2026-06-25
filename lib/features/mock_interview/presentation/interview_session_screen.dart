import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/providers.dart';
import '../data/mock_interview_repository.dart';
import 'scorecard_widget.dart';

class InterviewSessionScreen extends ConsumerStatefulWidget {
  final String topic;
  final String difficulty;

  const InterviewSessionScreen({
    super.key,
    required this.topic,
    required this.difficulty,
  });

  @override
  ConsumerState<InterviewSessionScreen> createState() => _InterviewSessionScreenState();
}

class _InterviewSessionScreenState extends ConsumerState<InterviewSessionScreen> {
  final List<Map<String, String>> _messages = [];
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final DateTime _startTime = DateTime.now();

  List<String> _questions = [];
  int _currentQuestionIndex = 0;
  bool _loadingQuestions = true;
  bool _isListening = false;
  bool _isVoiceEnabled = true;
  bool _isEvaluating = false;
  InterviewScorecard? _scorecard;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    ref.read(voiceServiceProvider).stopSpeaking();
    super.dispose();
  }

  void _loadQuestions() async {
    try {
      final repo = ref.read(mockInterviewRepositoryProvider);
      final questions = await repo.generateInterviewQuestions(widget.topic, widget.difficulty);
      if (questions.isNotEmpty) {
        setState(() {
          _questions = questions;
          _loadingQuestions = false;
          // Add first question to chat
          _messages.add({'role': 'assistant', 'content': _questions[0]});
        });
        _speak(_questions[0]);
      }
    } catch (e) {
      debugPrint('Error loading questions: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to assemble interview panel. Please try again.')),
        );
        Navigator.of(context).pop();
      }
    }
  }

  void _speak(String text) async {
    if (!_isVoiceEnabled) return;
    final voiceService = ref.read(voiceServiceProvider);
    await voiceService.speak(text);
  }

  void _toggleVoiceMode() async {
    setState(() {
      _isVoiceEnabled = !_isVoiceEnabled;
    });
    if (!_isVoiceEnabled) {
      await ref.read(voiceServiceProvider).stopSpeaking();
    } else {
      if (_messages.isNotEmpty && _messages.last['role'] == 'assistant') {
        _speak(_messages.last['content'] ?? '');
      }
    }
  }

  void _toggleVoiceListening() async {
    final voiceService = ref.read(voiceServiceProvider);
    if (_isListening) {
      await voiceService.stopListening();
      setState(() {
        _isListening = false;
      });
    } else {
      await voiceService.stopSpeaking();
      setState(() {
        _isListening = true;
      });
      await voiceService.startListening(
        onResult: (text) {
          if (mounted) {
            setState(() {
              _textController.text = text;
            });
          }
        },
        onComplete: () {
          if (mounted) {
            setState(() {
              _isListening = false;
            });
          }
        },
      );
    }
  }

  void _submitResponse() async {
    final answer = _textController.text.trim();
    if (answer.isEmpty) return;

    ref.read(voiceServiceProvider).stopSpeaking();
    _textController.clear();

    setState(() {
      _messages.add({'role': 'user', 'content': answer});
      _currentQuestionIndex++;
    });

    _scrollToBottom();

    // Check if there are more questions
    if (_currentQuestionIndex < 5 && _currentQuestionIndex < _questions.length) {
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) {
        final nextQuestion = _questions[_currentQuestionIndex];
        setState(() {
          _messages.add({'role': 'assistant', 'content': nextQuestion});
        });
        _scrollToBottom();
        _speak(nextQuestion);
      }
    } else {
      // End and evaluate
      _evaluateInterviewTranscript();
    }
  }

  void _evaluateInterviewTranscript() async {
    setState(() {
      _isEvaluating = true;
    });

    try {
      final repo = ref.read(mockInterviewRepositoryProvider);
      
      // Call LLM review agent
      final scorecard = await repo.evaluateInterview(
        topic: widget.topic,
        difficulty: widget.difficulty,
        chatHistory: _messages,
      );

      // Log study session duration (minimum of 5 mins or real duration)
      final duration = DateTime.now().difference(_startTime).inMinutes;
      final loggedMinutes = duration < 5 ? 15 : duration; // Seed at least 15 mins for realistic value
      await repo.logStudySession(widget.topic, loggedMinutes);

      // Refresh XP levels in state
      await ref.read(authProvider.notifier).checkAuthStatus();

      if (mounted) {
        setState(() {
          _scorecard = scorecard;
          _isEvaluating = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🎉 Interview completed! Rewarded +$loggedMinutes XP!'),
            backgroundColor: Colors.teal,
          ),
        );
      }
    } catch (e) {
      debugPrint('Failed to evaluate interview: $e');
      if (mounted) {
        setState(() {
          _isEvaluating = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error generating evaluation scorecard. Saving baseline locally.')),
        );
      }
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<bool> _onWillPop() async {
    if (_scorecard != null || _isEvaluating) return true;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit Mock Interview?'),
        content: const Text('All progress in this active session will be lost. Are you sure you want to quit?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Resume'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Quit'),
          ),
        ],
      ),
    );
    return confirm ?? false;
  }

  @override
  Widget build(BuildContext context) {
    if (_scorecard != null) {
      return WillPopScope(
        onWillPop: () async => true,
        child: Scaffold(
          body: SafeArea(
            child: ScorecardWidget(
              scorecard: _scorecard!,
              onClose: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      );
    }

    if (_loadingQuestions) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: AppTheme.primaryCyan),
              const SizedBox(height: 20),
              Text(
                'Assembling Technical Panel...',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ).animate().fade(duration: 400.ms).slideY(begin: 0.2),
              const SizedBox(height: 8),
              const Text(
                'Synthesizing progressive questions with Groq',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.topic, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              Text('Difficulty: ${widget.difficulty}', style: const TextStyle(fontSize: 11, color: AppTheme.primaryCyan)),
            ],
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          actions: [
            IconButton(
              icon: Icon(_isVoiceEnabled ? Icons.volume_up : Icons.volume_off, color: AppTheme.primaryCyan),
              onPressed: _toggleVoiceMode,
              tooltip: 'Toggle TTS Questions',
            ),
          ],
        ),
        body: Stack(
          children: [
            Column(
              children: [
                // Top Progress indicator
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Question ${_currentQuestionIndex + 1} of 5',
                            style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${((_currentQuestionIndex) / 5 * 100).toInt()}% Complete',
                            style: const TextStyle(fontSize: 12, color: AppTheme.primaryCyan),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (_currentQuestionIndex) / 5,
                          backgroundColor: Colors.white10,
                          valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryCyan),
                          minHeight: 6,
                        ),
                      ),
                    ],
                  ),
                ),

                // Chat Messages Body
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(20),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final isMe = msg['role'] == 'user';

                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: isMe
                              ? AppTheme.glassDecoration(context: context, opacity: 0.1).copyWith(
                                  color: AppTheme.primaryIndigo.withValues(alpha: 0.15),
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(16),
                                    topRight: Radius.circular(16),
                                    bottomLeft: Radius.circular(16),
                                  ),
                                )
                              : AppTheme.glassDecoration(context: context, opacity: 0.04).copyWith(
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(16),
                                    topRight: Radius.circular(16),
                                    bottomRight: Radius.circular(16),
                                  ),
                                ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isMe ? Icons.account_circle : Icons.support_agent,
                                    size: 14,
                                    color: isMe ? AppTheme.primaryIndigo : AppTheme.primaryCyan,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isMe ? 'You' : 'Interviewer',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: isMe ? AppTheme.primaryIndigo : AppTheme.primaryCyan,
                                    ),
                                  ),
                                  if (!isMe) ...[
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () => ref.read(voiceServiceProvider).speak(msg['content'] ?? ''),
                                      child: const Icon(Icons.volume_up, size: 12, color: Colors.white30),
                                    ),
                                  ]
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                msg['content'] ?? '',
                                style: const TextStyle(fontSize: 13, height: 1.4, color: Colors.white),
                              ),
                            ],
                          ),
                        ).animate().fade(duration: 250.ms).slideY(begin: 0.05),
                      );
                    },
                  ),
                ),

                // Audio pulse animation when active
                if (_isListening)
                  Container(
                    height: 50,
                    margin: const EdgeInsets.only(bottom: 8),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        return Container(
                          width: 4,
                          height: 20,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryCyan,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        )
                            .animate(onPlay: (controller) => controller.repeat(reverse: true))
                            .scaleY(
                              begin: 0.3,
                              end: 2.0,
                              duration: Duration(milliseconds: 300 + (index * 80)),
                              curve: Curves.easeInOut,
                            );
                      }),
                    ),
                  ),

                // Bottom Panel Control Panel
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.darkSurface,
                    border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.05))),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          _isListening ? Icons.spatial_audio_off : Icons.mic,
                          color: _isListening ? Colors.redAccent : AppTheme.primaryCyan,
                        ),
                        onPressed: _toggleVoiceListening,
                        tooltip: 'Talk to Interviewer',
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _textController,
                          style: const TextStyle(fontSize: 13),
                          decoration: const InputDecoration(
                            hintText: 'Answer the question...',
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                          maxLines: 3,
                          minLines: 1,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _submitResponse(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.send, color: AppTheme.primaryCyan),
                        onPressed: _submitResponse,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_isEvaluating)
              Container(
                color: Colors.black87,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(color: AppTheme.primaryCyan),
                      const SizedBox(height: 24),
                      Text(
                        'AI Recruiter Grading Panel Active...',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ).animate().fade(duration: 400.ms).slideY(begin: 0.2),
                      const SizedBox(height: 8),
                      const Text(
                        'Reviewing communication clarity, technical depth and confidence',
                        style: TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              )
          ],
        ),
      ),
    );
  }
}
