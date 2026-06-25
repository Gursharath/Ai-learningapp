import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/services/providers.dart';
import '../data/notes_repository.dart';

class NotesTab extends ConsumerStatefulWidget {
  const NotesTab({super.key});

  @override
  ConsumerState<NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends ConsumerState<NotesTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  List<StudyNote>? _notes;
  List<LessonBookmark>? _bookmarks;
  bool _isLoadingNotes = true;
  bool _isLoadingBookmarks = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final repo = ref.read(notesRepositoryProvider);
      final notes = await repo.getNotes();
      final bookmarks = await repo.getBookmarks();
      if (mounted) {
        setState(() {
          _notes = notes;
          _bookmarks = bookmarks;
          _isLoadingNotes = false;
          _isLoadingBookmarks = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingNotes = false;
          _isLoadingBookmarks = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showNoteEditorModal({StudyNote? note}) async {
    List<Course> courses = [];
    try {
      courses = await ref.read(courseRepositoryProvider).getCourses();
    } catch (e) {
      debugPrint('Error fetching courses: $e');
    }
    if (!mounted) return;
    _openNoteEditor(note: note, courses: courses);
  }

  void _openNoteEditor({StudyNote? note, required List<Course> courses}) {
    final titleController = TextEditingController(text: note?.title ?? '');
    final contentController = TextEditingController(text: note?.content ?? '');
    String? selectedCourseId = note?.courseId;
    String? selectedCourseTitle = note?.courseTitle;
    bool isProcessingAI = false;

    void runAiNotesAction(String actionType, StateSetter setModalState) async {
      final noteText = contentController.text.trim();
      if (noteText.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please write some notes content first to process with AI.')),
        );
        return;
      }

      String prompt = '';
      if (actionType == 'format') {
        prompt = 'You are an expert Study Notes Editor. Take the following raw study notes and format them into a highly readable, professional academic note layout using GitHub Markdown. Use appropriate bold keywords, clear headers (H1, H2, H3), bullet points, and code blocks if applicable. Maintain all original definitions and factual information. Do not add conversational intro/outro text.\n\nRaw Notes:\n$noteText';
      } else if (actionType == 'summarize') {
        prompt = 'You are an expert Summarization Agent. Condense the following study notes into a clear, concise bullet-point summary highlighting the key theoretical models and primary takeaways. Keep it under 200 words. Do not add conversational intro/outro text.\n\nNotes:\n$noteText';
      } else if (actionType == 'action_items') {
        prompt = 'You are a task extraction agent. Analyze the following study notes and extract a list of actionable key tasks, homework questions, or checklist study items that a student should do next to master this topic. Return them in a markdown checklist format (e.g. - [ ] Task). Do not add conversational intro/outro text.\n\nNotes:\n$noteText';
      } else if (actionType == 'quiz') {
        prompt = 'You are an AI Quiz Generator. Generate exactly 3 Multiple Choice Questions (MCQs) to test understanding of the following notes. Format each question with a question title, options (A, B, C, D), and a highlighted correct answer with explanation. Do not wrap in markdown blocks, output plain readable text.\n\nNotes:\n$noteText';
      }

      try {
        setModalState(() {
          isProcessingAI = true;
        });

        final groq = ref.read(groqServiceProvider);
        final result = await groq.getChatCompletion([
          {'role': 'system', 'content': prompt},
          {'role': 'user', 'content': 'Optimize my study notes.'}
        ]);

        if (result.trim().isNotEmpty) {
          setModalState(() {
            if (actionType == 'format' || actionType == 'summarize' || actionType == 'action_items') {
              contentController.text = result;
            } else {
              contentController.text = '${contentController.text}\n\n---\n### 🧠 AI Practice Quiz\n$result';
            }
            isProcessingAI = false;
          });

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('✨ Note optimized via AI: ${actionType.toUpperCase()} completed!')),
            );
          }
        }
      } catch (e) {
        setModalState(() {
          isProcessingAI = false;
        });
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('AI processing failed: $e'), backgroundColor: Colors.redAccent),
          );
        }
      }
    }

    // Resolve initial course from available courses if possible
    if (selectedCourseId == null && courses != null && courses.isNotEmpty) {
      // By default no course selected
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.darkBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (builderContext, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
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
                          note == null ? '📝 New Study Note' : '✏️ Edit Study Note',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        if (note != null)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                            onPressed: () async {
                              final confirmed = await showDialog<bool>(
                                context: sheetContext,
                                builder: (dialogContext) => AlertDialog(
                                  backgroundColor: AppTheme.darkSurface,
                                  title: const Text('Delete Note'),
                                  content: const Text('Are you sure you want to delete this study note permanently?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(dialogContext, false),
                                      child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
                                    ),
                                    ElevatedButton(
                                      onPressed: () => Navigator.pop(dialogContext, true),
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                                      child: const Text('Delete', style: TextStyle(color: Colors.white)),
                                    ),
                                  ],
                                ),
                              );

                              if (confirmed == true && sheetContext.mounted) {
                                final repo = ref.read(notesRepositoryProvider);
                                setState(() {
                                  _notes?.removeWhere((n) => n.id == note.id);
                                });
                                final scaffoldMessenger = ScaffoldMessenger.of(context);
                                Navigator.pop(sheetContext); // close editor bottom sheet
                                scaffoldMessenger.showSnackBar(
                                  const SnackBar(content: Text('Note deleted successfully')),
                                );
                                await repo.deleteNote(note.id);
                              }
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Course Selector dropdown
                    if (courses != null && courses.isNotEmpty) ...[
                      DropdownButtonFormField<String?>(
                        value: selectedCourseId,
                        dropdownColor: AppTheme.darkSurface,
                        decoration: const InputDecoration(
                          labelText: 'Select Course Topic',
                          prefixIcon: Icon(Icons.school_outlined, color: AppTheme.primaryCyan),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('General / No Course Topic', style: TextStyle(color: Colors.white70)),
                          ),
                          ...courses.map((course) {
                            return DropdownMenuItem<String?>(
                              value: course.id,
                              child: SizedBox(
                                width: 220,
                                child: Text(
                                  course.title,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              ),
                            );
                          }),
                        ],
                        onChanged: (val) {
                          setModalState(() {
                            selectedCourseId = val;
                            if (val == null) {
                              selectedCourseTitle = null;
                            } else {
                              selectedCourseTitle = courses.firstWhere((c) => c.id == val).title;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextField(
                      controller: titleController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Note Title',
                        hintText: 'e.g. Memory Management, Big O rules...',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: contentController,
                      style: const TextStyle(color: Colors.white),
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText: 'Notes Content (Markdown supported)',
                        hintText: 'Type your detailed learning summary here...',
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (isProcessingAI) ...[
                      const SizedBox(height: 16),
                      const LinearProgressIndicator(
                        backgroundColor: Colors.white10,
                        valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryCyan),
                      ),
                      const SizedBox(height: 6),
                      const Center(
                        child: Text(
                          'AI is optimizing your notes...',
                          style: TextStyle(fontSize: 11, color: AppTheme.primaryCyan),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'AI NOTES TOOLS ✨',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white30, letterSpacing: 1.2),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildAiToolButton(
                            context: context,
                            icon: Icons.auto_awesome,
                            label: 'Polish Format',
                            color: Colors.purpleAccent,
                            onPressed: isProcessingAI ? null : () => runAiNotesAction('format', setModalState),
                          ),
                          _buildAiToolButton(
                            context: context,
                            icon: Icons.summarize_outlined,
                            label: 'Summarize',
                            color: Colors.blueAccent,
                            onPressed: isProcessingAI ? null : () => runAiNotesAction('summarize', setModalState),
                          ),
                          _buildAiToolButton(
                            context: context,
                            icon: Icons.checklist_outlined,
                            label: 'Action Items',
                            color: Colors.greenAccent,
                            onPressed: isProcessingAI ? null : () => runAiNotesAction('action_items', setModalState),
                          ),
                          _buildAiToolButton(
                            context: context,
                            icon: Icons.quiz_outlined,
                            label: 'Quiz Me',
                            color: Colors.orangeAccent,
                            onPressed: isProcessingAI ? null : () => runAiNotesAction('quiz', setModalState),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () async {
                        final title = titleController.text.trim();
                        final content = contentController.text.trim();
                        if (title.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter a note title'), backgroundColor: Colors.orange),
                          );
                          return;
                        }

                        final repo = ref.read(notesRepositoryProvider);
                        final noteId = note?.id ?? const Uuid().v4();

                        // Optimistic UI update:
                        final newOrUpdatedNote = StudyNote(
                          id: noteId,
                          userId: note?.userId,
                          title: title,
                          content: content,
                          courseId: selectedCourseId,
                          courseTitle: selectedCourseTitle,
                          lessonTitle: note?.lessonTitle,
                          lastEditedAt: DateTime.now(),
                        );

                        setState(() {
                          if (_notes == null) {
                            _notes = [newOrUpdatedNote];
                          } else {
                            final idx = _notes!.indexWhere((n) => n.id == noteId);
                            if (idx != -1) {
                              _notes![idx] = newOrUpdatedNote;
                            } else {
                              _notes!.insert(0, newOrUpdatedNote);
                            }
                            _notes!.sort((a, b) => b.lastEditedAt.compareTo(a.lastEditedAt));
                          }
                        });

                        if (context.mounted) {
                          final scaffoldMessenger = ScaffoldMessenger.of(context);
                          Navigator.pop(context);
                          scaffoldMessenger.showSnackBar(
                            SnackBar(content: Text(note == null ? '🎉 Note created!' : '🎉 Note updated!')),
                          );
                        }

                        // Background execution
                        await repo.saveNote(
                          id: noteId,
                          title: title,
                          content: content,
                          courseId: selectedCourseId,
                          courseTitle: selectedCourseTitle,
                          lessonTitle: note?.lessonTitle,
                        );
                      },
                      child: const Text('Save Note'),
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

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(mainNavigationProvider, (previous, next) {
      if (next == 4) {
        _loadData();
      }
    });

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => ref.read(mainScaffoldKeyProvider).currentState?.openDrawer(),
        ),
        title: const Text('My Study Hub', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryCyan,
          labelColor: AppTheme.primaryCyan,
          unselectedLabelColor: Colors.white38,
          tabs: const [
            Tab(icon: Icon(Icons.note_alt_outlined), text: 'My Notes'),
            Tab(icon: Icon(Icons.bookmark_outline), text: 'Bookmarks'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildNotesView(),
          _buildBookmarksView(),
        ],
      ),
    );
  }

  Widget _buildNotesView() {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showNoteEditorModal(note: null),
        backgroundColor: AppTheme.primaryCyan,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // Search box
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search notes by title, content, or topic...',
                prefixIcon: const Icon(Icons.search, color: Colors.white30),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white30),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: _isLoadingNotes
                ? const Center(child: CircularProgressIndicator())
                : _buildNotesList(),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesList() {
    final allNotes = _notes ?? [];
    final filteredNotes = allNotes.where((note) {
      final titleMatch = note.title.toLowerCase().contains(_searchQuery);
      final contentMatch = note.content.toLowerCase().contains(_searchQuery);
      final courseMatch = note.courseTitle?.toLowerCase().contains(_searchQuery) ?? false;
      return titleMatch || contentMatch || courseMatch;
    }).toList();

    if (filteredNotes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notes, size: 48, color: Colors.white.withValues(alpha: 0.1)),
            const SizedBox(height: 12),
            Text(
              _searchQuery.isEmpty ? 'No study notes taken yet.' : 'No notes match your search.',
              style: const TextStyle(color: Colors.white38),
            ),
            if (_searchQuery.isEmpty) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => _showNoteEditorModal(note: null),
                icon: const Icon(Icons.add, color: AppTheme.primaryCyan),
                label: const Text('Add your first note', style: TextStyle(color: AppTheme.primaryCyan)),
              ),
            ]
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 80),
      itemCount: filteredNotes.length,
      itemBuilder: (context, index) {
        final note = filteredNotes[index];
        
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: AppTheme.glassDecoration(context: context, opacity: 0.04),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _showNoteEditorModal(note: note),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          note.title,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatDate(note.lastEditedAt),
                        style: const TextStyle(fontSize: 10, color: Colors.white30),
                      ),
                    ],
                  ),
                  if (note.courseTitle != null || note.lessonTitle != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.school, size: 10, color: AppTheme.primaryCyan),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            note.courseTitle ?? 'General Course',
                            style: const TextStyle(fontSize: 10, color: AppTheme.primaryCyan, fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (note.lessonTitle != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 3,
                            height: 3,
                            decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white30),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              note.lessonTitle!,
                              style: const TextStyle(fontSize: 10, color: Colors.white38),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ]
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    note.content.isEmpty ? 'No description text.' : note.content,
                    style: const TextStyle(fontSize: 12, color: Colors.white54, height: 1.4),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ).animate().fade(duration: 200.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOut);
      },
    );
  }

  Widget _buildBookmarksView() {
    if (_isLoadingBookmarks) {
      return const Center(child: CircularProgressIndicator());
    }

    final bookmarks = _bookmarks ?? [];

    if (bookmarks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bookmark_outline, size: 48, color: Colors.white.withValues(alpha: 0.1)),
            const SizedBox(height: 12),
            const Text('No bookmarked lessons yet.', style: TextStyle(color: Colors.white38)),
            const SizedBox(height: 6),
            const Text('Tap the bookmark icon in any lesson to add it.', style: TextStyle(color: Colors.white24, fontSize: 11)),
          ],
        ),
      );
    }

    final notesRepo = ref.watch(notesRepositoryProvider);

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      itemCount: bookmarks.length,
      itemBuilder: (context, index) {
        final bookmark = bookmarks[index];

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: AppTheme.glassDecoration(context: context, opacity: 0.03),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              bookmark.lessonTitle,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bookmark.courseTitle,
                    style: const TextStyle(fontSize: 11, color: AppTheme.primaryCyan, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    bookmark.moduleName,
                    style: const TextStyle(fontSize: 10, color: Colors.white38),
                  ),
                ],
              ),
            ),
            leading: const CircleAvatar(
              backgroundColor: Colors.white10,
              child: Icon(Icons.school, size: 20, color: AppTheme.primaryCyan),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.bookmark_remove, color: Colors.redAccent, size: 20),
                  onPressed: () async {
                    final bookmarkToRemove = bookmark;
                    setState(() {
                      _bookmarks?.removeWhere((b) => b.lessonId == bookmarkToRemove.lessonId);
                    });
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Removed bookmark')),
                      );
                    }
                    await notesRepo.toggleBookmark(
                      courseId: bookmarkToRemove.courseId,
                      lessonId: bookmarkToRemove.lessonId,
                      lessonTitle: bookmarkToRemove.lessonTitle,
                      courseTitle: bookmarkToRemove.courseTitle,
                      moduleName: bookmarkToRemove.moduleName,
                    );
                  },
                ),
                const Icon(Icons.chevron_right, color: Colors.white24),
              ],
            ),
            onTap: () {
              context.push('/lesson/${bookmark.courseId}/${bookmark.lessonId}');
            },
          ),
        ).animate().fade(duration: 200.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOut);
      },
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year % 100}';
  }

  Widget _buildAiToolButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback? onPressed,
  }) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: color.withValues(alpha: 0.3)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          backgroundColor: color.withValues(alpha: 0.05),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        icon: Icon(icon, size: 14, color: color),
        label: Text(label, style: TextStyle(color: color, fontSize: 11)),
      ),
    );
  }
}
