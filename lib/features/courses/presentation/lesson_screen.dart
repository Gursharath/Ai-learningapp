import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/services/providers.dart';
import '../../notes/data/notes_repository.dart';


class LessonScreen extends ConsumerStatefulWidget {
  final String courseId;
  final String lessonId;

  const LessonScreen({
    super.key,
    required this.courseId,
    required this.lessonId,
  });

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  bool _isPlayingVoice = false;
  bool? _isBookmarkedLocally;

  @override
  void dispose() {
    // Make sure we stop speaking when navigating away
    ref.read(voiceServiceProvider).stopSpeaking();
    super.dispose();
  }

  void _toggleVoiceReading(String text) async {
    final voiceService = ref.read(voiceServiceProvider);
    if (_isPlayingVoice) {
      await voiceService.stopSpeaking();
      setState(() {
        _isPlayingVoice = false;
      });
    } else {
      setState(() {
        _isPlayingVoice = true;
      });
      // Speak plain text (stripping markdown headings)
      final cleanText = text.replaceAll('#', '').replaceAll('*', '').replaceAll('`', '');
      await voiceService.speak(cleanText);
    }
  }

  void _handleBookmarkToggle(Course course, Lesson lesson) async {
    final notesRepo = ref.read(notesRepositoryProvider);
    final currentStatus = _isBookmarkedLocally ?? await notesRepo.isBookmarked(lesson.id);
    
    await notesRepo.toggleBookmark(
      courseId: course.id,
      lessonId: lesson.id,
      lessonTitle: lesson.title,
      courseTitle: course.title,
      moduleName: lesson.moduleName,
    );

    setState(() {
      _isBookmarkedLocally = !currentStatus;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !currentStatus ? '📌 Lesson bookmarked!' : '📌 Bookmark removed.',
          ),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  void _openNoteTakingModal(Course course, Lesson lesson) async {
    final notesRepo = ref.read(notesRepositoryProvider);
    final notes = await notesRepo.getNotes();
    
    // Find note matching this course and lesson title
    StudyNote? existingNote;
    for (var note in notes) {
      if (note.courseId == course.id && note.lessonTitle == lesson.title) {
        existingNote = note;
        break;
      }
    }

    final titleController = TextEditingController(text: existingNote?.title ?? 'Notes: ${lesson.title}');
    final contentController = TextEditingController(text: existingNote?.content ?? '');

    if (mounted) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppTheme.darkBg,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (context) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              left: 20,
              right: 20,
              top: 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existingNote == null ? '📝 Take Study Note' : '📝 Edit Study Note',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Topic: ${course.title} • ${lesson.title}',
                    style: const TextStyle(fontSize: 12, color: AppTheme.primaryCyan),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Note Title',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: contentController,
                    style: const TextStyle(color: Colors.white),
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Content Details',
                      hintText: 'Summarize key points, formulas, or takeaways from this lesson...',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () async {
                      final title = titleController.text.trim();
                      final content = contentController.text.trim();
                      if (title.isEmpty) return;

                      await notesRepo.saveNote(
                        id: existingNote?.id ?? const Uuid().v4(),
                        title: title,
                        content: content,
                        courseId: course.id,
                        courseTitle: course.title,
                        lessonTitle: lesson.title,
                      );

                      if (context.mounted) {
                        final scaffoldMessenger = ScaffoldMessenger.of(context);
                        Navigator.pop(context);
                        scaffoldMessenger.showSnackBar(
                          const SnackBar(content: Text('🎉 Lesson note saved!')),
                        );
                      }
                    },
                    child: const Text('Save Note'),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final courseRepo = ref.watch(courseRepositoryProvider);

    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        courseRepo.getLessons(widget.courseId),
        courseRepo.getCourses().then((list) => list.firstWhere(
          (c) => c.id == widget.courseId,
          orElse: () => Course(
            id: widget.courseId,
            title: 'Custom Course',
            description: '',
            category: '',
            imageUrl: '',
            difficulty: '',
            createdBy: '',
            createdAt: DateTime.now(),
          ),
        )),
        ref.read(notesRepositoryProvider).isBookmarked(widget.lessonId),
      ]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final lessons = snapshot.data![0] as List<Lesson>;
        final course = snapshot.data![1] as Course;
        final isBookmarkedDb = snapshot.data![2] as bool;

        final currentIdx = lessons.indexWhere((l) => l.id == widget.lessonId);
        if (currentIdx == -1) return const Scaffold(body: Center(child: Text('Lesson not found.')));

        final lesson = lessons[currentIdx];
        final content = lesson.contentMarkdown ?? 'No content loaded for this lesson.';
        
        final isBookmarked = _isBookmarkedLocally ?? isBookmarkedDb;

        return Scaffold(
          appBar: AppBar(
            title: Text(lesson.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.note_add_outlined, color: AppTheme.primaryCyan),
                tooltip: 'Take Study Notes',
                onPressed: () => _openNoteTakingModal(course, lesson),
              ),
              IconButton(
                icon: Icon(
                  isBookmarked ? Icons.bookmark : Icons.bookmark_border_outlined,
                  color: AppTheme.primaryCyan,
                ),
                tooltip: isBookmarked ? 'Remove Bookmark' : 'Bookmark Lesson',
                onPressed: () => _handleBookmarkToggle(course, lesson),
              ),
              IconButton(
                icon: Icon(_isPlayingVoice ? Icons.volume_up : Icons.volume_up_outlined, color: AppTheme.primaryCyan),
                tooltip: 'Read Lesson Aloud',
                onPressed: () => _toggleVoiceReading(content),
              ),
            ],
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Scrollable Markdown content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: MarkdownBody(
                    data: content,
                    styleSheet: MarkdownStyleSheet(
                      h1: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, height: 1.5),
                      h2: const TextStyle(color: AppTheme.primaryCyan, fontSize: 20, fontWeight: FontWeight.bold, height: 1.5),
                      h3: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600, height: 1.5),
                      p: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 15, height: 1.6),
                      code: const TextStyle(backgroundColor: AppTheme.darkSurfaceSecondary, color: AppTheme.primaryCyan, fontSize: 13),
                      codeblockDecoration: BoxDecoration(
                        color: AppTheme.darkSurfaceSecondary,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white10),
                      ),
                    ),
                  ),
                ),
              ),

              // Completion Actions & Navigation
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                decoration: BoxDecoration(
                  color: AppTheme.darkBg,
                  border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.05))),
                ),
                child: Row(
                  children: [
                    // Next / Mark Complete button
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          // Update enrollment progress
                          final progressPercent = ((currentIdx + 1) / lessons.length) * 100.0;
                          await courseRepo.updateProgress(widget.courseId, progressPercent);

                          if (mounted) {
                            if (currentIdx + 1 < lessons.length) {
                              // Move to next lesson
                              final nextLesson = lessons[currentIdx + 1];
                              context.pushReplacement('/lesson/${widget.courseId}/${nextLesson.id}');
                            } else {
                              // Show success, complete course
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('🎉 Congratulations! You completed this course topic!')),
                              );
                              context.pop();
                            }
                          }
                        },
                        icon: const Icon(Icons.check_circle_outline),
                        label: Text(currentIdx + 1 < lessons.length ? 'Next Lesson' : 'Complete Course'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    
                    // Trigger AI Quiz
                    OutlinedButton(
                      onPressed: () {
                        context.push('/quiz/${lesson.title}/Medium');
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppTheme.primaryCyan),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Start Quiz', style: TextStyle(color: AppTheme.primaryCyan)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
