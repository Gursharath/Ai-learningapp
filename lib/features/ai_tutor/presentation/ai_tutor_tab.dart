import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/providers.dart';
import '../../../core/constants/constants.dart';

class AiTutorTab extends ConsumerStatefulWidget {
  const AiTutorTab({super.key});

  @override
  ConsumerState<AiTutorTab> createState() => _AiTutorTabState();
}

class _AiTutorTabState extends ConsumerState<AiTutorTab> {
  final List<Map<String, dynamic>> _messages = [];
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  
  bool _isThinking = false;
  bool _isVoiceMode = false;
  bool _isPlayingVoice = false;
  String _selectedModel = AppConstants.modelLlama3;

  @override
  void initState() {
    super.initState();
    _messages.add({
      'role': 'assistant',
      'content': 'Hello! I am your **LearnFlow AI Tutor**. You can ask me to explain algorithms, simplify mathematical formulas, or quiz you on topics. How can I help you learn today?',
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    ref.read(voiceServiceProvider).stopSpeaking();
    super.dispose();
  }

  void _sendMessage() async {
    final query = _textController.text.trim();
    if (query.isEmpty) return;

    _textController.clear();
    setState(() {
      _messages.add({'role': 'user', 'content': query});
      _isThinking = true;
    });
    _scrollToBottom();

    try {
      final orchestrator = ref.read(agentOrchestratorProvider);
      final responseStream = await orchestrator.processQueryStream(query);
      
      setState(() {
        _messages.add({'role': 'assistant', 'content': ''});
        _isThinking = false;
      });

      final assistantMsgIdx = _messages.length - 1;

      await for (final chunk in responseStream) {
        if (mounted) {
          setState(() {
            _messages[assistantMsgIdx]['content'] = 
                _messages[assistantMsgIdx]['content'] + chunk;
          });
          _scrollToBottom();
        }
      }

      // If voice mode is toggled, read the response out loud automatically
      if (_isVoiceMode && mounted) {
        _readAloud(_messages[assistantMsgIdx]['content']);
      }
    } catch (e) {
      setState(() {
        _isThinking = false;
        _messages.add({'role': 'assistant', 'content': 'Error generating completion: $e'});
      });
      _scrollToBottom();
    }
  }

  void _startVoiceListening() async {
    final voice = ref.read(voiceServiceProvider);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('🎙️ Listening to your question... speak now.')),
    );

    await voice.startListening(
      onResult: (words) {
        setState(() {
          _textController.text = words;
        });
      },
      onComplete: () {
        _sendMessage();
      },
    );
  }

  void _readAloud(String text) async {
    final voice = ref.read(voiceServiceProvider);
    if (_isPlayingVoice) {
      await voice.stopSpeaking();
      setState(() {
        _isPlayingVoice = false;
      });
    } else {
      setState(() {
        _isPlayingVoice = true;
      });
      // Strip markdown syntax
      final clean = text.replaceAll('#', '').replaceAll('*', '').replaceAll('`', '');
      await voice.speak(clean);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final storage = ref.watch(storageServiceProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => ref.read(mainScaffoldKeyProvider).currentState?.openDrawer(),
        ),
        title: const Text('AI Personal Tutor', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          // LLM model selection with friendly names
          DropdownButton<String>(
            value: _selectedModel,
            dropdownColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
            underline: const SizedBox(),
            icon: Icon(Icons.arrow_drop_down, color: theme.colorScheme.primary),
            items: AppConstants.availableModels.map((m) {
              return DropdownMenuItem<String>(
                value: m,
                child: Text(
                  AppConstants.getModelDisplayName(m),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _selectedModel = val;
                });
                storage.setPreferredModel(val);
              }
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          // Chat Thread area
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['role'] == 'user';
                final content = msg['content'] as String;

                return Column(
                  crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!isUser) ...[
                          const CircleAvatar(
                            backgroundColor: AppTheme.primaryIndigo,
                            radius: 14,
                            child: FaIcon(FontAwesomeIcons.robot, size: 12, color: Colors.white),
                          ),
                          const SizedBox(width: 8),
                        ],
                        
                        Flexible(
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isUser 
                                  ? AppTheme.primaryIndigo.withValues(alpha: 0.15)
                                  : AppTheme.darkSurface,
                              borderRadius: BorderRadius.circular(16).copyWith(
                                topRight: isUser ? const Radius.circular(0) : const Radius.circular(16),
                                bottomLeft: isUser ? const Radius.circular(16) : const Radius.circular(0),
                              ),
                              border: Border.all(
                                color: isUser 
                                    ? AppTheme.primaryIndigo.withValues(alpha: 0.25)
                                    : Colors.white.withValues(alpha: 0.03),
                              ),
                            ),
                            child: MarkdownBody(
                              data: content,
                              styleSheet: MarkdownStyleSheet(
                                p: TextStyle(fontSize: 14, height: 1.5, color: Colors.white.withValues(alpha: 0.9)),
                                code: const TextStyle(backgroundColor: AppTheme.darkSurfaceSecondary, color: AppTheme.primaryCyan, fontSize: 12),
                                codeblockDecoration: BoxDecoration(
                                  color: AppTheme.darkSurfaceSecondary,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.white10),
                                ),
                              ),
                            ),
                          ),
                        ),
                        
                        if (isUser) ...[
                          const SizedBox(width: 8),
                          const CircleAvatar(
                            backgroundColor: Colors.white24,
                            radius: 14,
                            child: Icon(Icons.person, size: 14, color: Colors.white),
                          ),
                        ]
                      ],
                    ),
                    
                    // Secondary action buttons for AI responses
                    if (!isUser && content.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(left: 36.0, bottom: 16.0),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.copy, size: 16, color: Colors.white30),
                              tooltip: 'Copy response',
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: content));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Response copied to clipboard.')),
                                );
                              },
                            ),
                            IconButton(
                              icon: Icon(
                                _isPlayingVoice ? Icons.stop_circle_outlined : Icons.volume_up, 
                                size: 16, 
                                color: _isPlayingVoice ? Colors.redAccent : Colors.white30
                              ),
                              tooltip: 'Read text',
                              onPressed: () => _readAloud(content),
                            ),
                          ],
                        ),
                      )
                    ]
                  ],
                );
              },
            ),
          ),

          // Typing & Mic Controls Area
          if (_isThinking)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Tutor is thinking',
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                  // Animated dots
                  ...List.generate(3, (i) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: Text(
                        '.',
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                        ),
                      ),
                    ).animate(
                      onComplete: (controller) => controller.repeat(),
                    ).fadeIn(
                      delay: Duration(milliseconds: 200 * i),
                      duration: 400.ms,
                    ).fadeOut(
                      delay: 600.ms,
                      duration: 400.ms,
                    );
                  }),
                ],
              ),
            ),

          // Suggested Prompt Chips (shown when only welcome message exists)
          if (_messages.length == 1 && !_isThinking)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildPromptChip(context, '💡 Explain recursion simply'),
                    _buildPromptChip(context, '📝 Quiz me on Data Structures'),
                    _buildPromptChip(context, '🎴 Create flashcards on Flutter'),
                    _buildPromptChip(context, '📅 Make a study plan'),
                  ],
                ),
              ),
            ),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.darkBg,
              border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.05))),
            ),
            child: Row(
              children: [
                // Voice mode toggle
                IconButton(
                  icon: Icon(
                    _isVoiceMode ? Icons.spatial_audio_off : Icons.record_voice_over, 
                    color: _isVoiceMode ? AppTheme.primaryCyan : Colors.white60
                  ),
                  tooltip: 'Voice Tutor Mode',
                  onPressed: () {
                    setState(() {
                      _isVoiceMode = !_isVoiceMode;
                    });
                  },
                ),
                const SizedBox(width: 8),

                // Textfield input
                Expanded(
                  child: TextField(
                    controller: _textController,
                    decoration: const InputDecoration(
                      hintText: 'Ask AI tutor to explain something...',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),

                // Mic icon or Send Icon
                CircleAvatar(
                  backgroundColor: AppTheme.primaryIndigo,
                  radius: 22,
                  child: IconButton(
                    icon: Icon(
                      _textController.text.trim().isEmpty && _isVoiceMode ? Icons.mic : Icons.send, 
                      color: Colors.white, 
                      size: 18
                    ),
                    onPressed: () {
                      if (_textController.text.trim().isEmpty && _isVoiceMode) {
                        _startVoiceListening();
                      } else {
                        _sendMessage();
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromptChip(BuildContext context, String label) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: theme.colorScheme.primary,
          ),
        ),
        side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.2)),
        backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.05),
        onPressed: () {
          _textController.text = label.replaceAll(RegExp(r'^[\u{1F300}-\u{1F9FF}\u{2600}-\u{26FF}\u{2700}-\u{27BF}]\s*', unicode: true), '');
          _sendMessage();
        },
      ),
    );
  }
}
