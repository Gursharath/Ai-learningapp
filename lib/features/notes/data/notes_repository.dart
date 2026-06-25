import 'package:flutter/foundation.dart';
import 'package:drift/drift.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/database.dart';

class StudyNote {
  final String id;
  final String? userId;
  final String title;
  final String content;
  final String? courseId;
  final String? courseTitle;
  final String? lessonTitle;
  final DateTime lastEditedAt;

  StudyNote({
    required this.id,
    this.userId,
    required this.title,
    required this.content,
    this.courseId,
    this.courseTitle,
    this.lessonTitle,
    required this.lastEditedAt,
  });

  factory StudyNote.fromJson(Map<String, dynamic> json) {
    return StudyNote(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      title: json['title'] as String? ?? 'Untitled Note',
      content: json['content'] as String? ?? '',
      courseId: json['course_id'] as String?,
      courseTitle: json['course_title'] as String?,
      lessonTitle: json['lesson_title'] as String?,
      lastEditedAt: json['last_edited_at'] != null
          ? DateTime.parse(json['last_edited_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (userId != null) 'user_id': userId,
        'title': title,
        'content': content,
        'course_id': courseId,
        'course_title': courseTitle,
        'lesson_title': lessonTitle,
        'last_edited_at': lastEditedAt.toIso8601String(),
      };
}

class LessonBookmark {
  final String courseId;
  final String lessonId;
  final String lessonTitle;
  final String courseTitle;
  final String moduleName;
  final DateTime bookmarkedAt;

  LessonBookmark({
    required this.courseId,
    required this.lessonId,
    required this.lessonTitle,
    required this.courseTitle,
    required this.moduleName,
    required this.bookmarkedAt,
  });

  factory LessonBookmark.fromJson(Map<String, dynamic> json) {
    return LessonBookmark(
      courseId: json['course_id'] as String,
      lessonId: json['lesson_id'] as String,
      lessonTitle: json['lesson_title'] as String? ?? 'Lesson',
      courseTitle: json['course_title'] as String? ?? 'Course',
      moduleName: json['module_name'] as String? ?? 'Module',
      bookmarkedAt: json['bookmarked_at'] != null
          ? DateTime.parse(json['bookmarked_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'course_id': courseId,
        'lesson_id': lessonId,
        'lesson_title': lessonTitle,
        'course_title': courseTitle,
        'module_name': moduleName,
        'bookmarked_at': bookmarkedAt.toIso8601String(),
      };
}

class NotesRepository {
  final StorageService _storageService;
  final SupabaseService _supabaseService;
  List<StudyNote>? _notesCache;

  NotesRepository({StorageService? storageService, SupabaseService? supabaseService})
      : _storageService = storageService ?? StorageService(),
        _supabaseService = supabaseService ?? SupabaseService();

  void clearCache() {
    _notesCache = null;
  }

  void _fetchNotesFromSupabaseInBackground() async {
    try {
      final userId = _supabaseService.currentUserId ?? 'mock-user-123';
      final response = await _supabaseService.client
          .from('notes')
          .select()
          .eq('user_id', userId)
          .order('last_edited_at', ascending: false);

      final List<dynamic> data = response;
      final notes = data.map((e) => StudyNote.fromJson(e)).toList();

      _notesCache = notes;
      
      final db = _storageService.database;
      await db.transaction(() async {
        for (var n in notes) {
          await db.into(db.studyNotes).insertOnConflictUpdate(
            LocalStudyNote(
              id: n.id,
              userId: n.userId,
              title: n.title,
              content: n.content,
              courseId: n.courseId,
              courseTitle: n.courseTitle,
              lessonTitle: n.lessonTitle,
              lastEditedAt: n.lastEditedAt,
            ),
          );
        }
      });
    } catch (e) {
      debugPrint('Error fetching notes in background: $e');
    }
  }

  // Notes Management
  Future<List<StudyNote>> getNotes({bool forceRefresh = false}) async {
    final db = _storageService.database;

    Future<List<StudyNote>> getLocalNotes() async {
      final rows = await (db.select(db.studyNotes)
            ..orderBy([
              (t) => OrderingTerm(expression: t.lastEditedAt, mode: OrderingMode.desc)
            ]))
          .get();
      return rows.map((r) => StudyNote(
        id: r.id,
        userId: r.userId,
        title: r.title,
        content: r.content,
        courseId: r.courseId,
        courseTitle: r.courseTitle,
        lessonTitle: r.lessonTitle,
        lastEditedAt: r.lastEditedAt,
      )).toList();
    }

    if (_supabaseService.useMockMode) {
      if (_notesCache != null && !forceRefresh) {
        return _notesCache!..sort((a, b) => b.lastEditedAt.compareTo(a.lastEditedAt));
      }
      final local = await getLocalNotes();
      _notesCache = local;
      return _notesCache!..sort((a, b) => b.lastEditedAt.compareTo(a.lastEditedAt));
    }

    if (_notesCache != null && !forceRefresh) {
      return _notesCache!..sort((a, b) => b.lastEditedAt.compareTo(a.lastEditedAt));
    }

    // Load from local Drift database first
    final local = await getLocalNotes();
    _notesCache = local;

    // Fetch from Supabase in the background
    _fetchNotesFromSupabaseInBackground();

    return _notesCache!..sort((a, b) => b.lastEditedAt.compareTo(a.lastEditedAt));
  }

  Future<void> saveNote({
    required String id,
    required String title,
    required String content,
    String? courseId,
    String? courseTitle,
    String? lessonTitle,
  }) async {
    try {
      final userId = _supabaseService.currentUserId ?? 'mock-user-123';
      
      // Load cache if not loaded
      if (_notesCache == null) {
        await getNotes();
      }

      final newNote = StudyNote(
        id: id,
        userId: userId,
        title: title,
        content: content,
        courseId: courseId,
        courseTitle: courseTitle,
        lessonTitle: lessonTitle,
        lastEditedAt: DateTime.now(),
      );

      final index = _notesCache!.indexWhere((n) => n.id == id);
      if (index != -1) {
        _notesCache![index] = newNote;
      } else {
        _notesCache!.insert(0, newNote);
      }

      // Always write to local Drift database
      final db = _storageService.database;
      await db.into(db.studyNotes).insertOnConflictUpdate(
        LocalStudyNote(
          id: id,
          userId: userId,
          title: title,
          content: content,
          courseId: courseId,
          courseTitle: courseTitle,
          lessonTitle: lessonTitle,
          lastEditedAt: newNote.lastEditedAt,
        ),
      );

      // Write to Supabase asynchronously in the background
      if (!_supabaseService.useMockMode) {
        _supabaseService.client.from('notes').upsert(newNote.toJson()).then((_) {
          // Success
        }).catchError((dbErr) {
          debugPrint('Error upserting note to Supabase: $dbErr');
        });
      }
    } catch (e) {
      debugPrint('Error saving note: $e');
    }
  }

  Future<void> deleteNote(String id) async {
    try {
      if (_notesCache == null) {
        await getNotes();
      }
      _notesCache!.removeWhere((n) => n.id == id);
      
      // Always delete from local Drift database
      final db = _storageService.database;
      await (db.delete(db.studyNotes)..where((t) => t.id.equals(id))).go();

      if (!_supabaseService.useMockMode) {
        _supabaseService.client.from('notes').delete().eq('id', id).then((_) {
          // Success
        }).catchError((dbErr) {
          debugPrint('Error deleting note from Supabase: $dbErr');
        });
      }
    } catch (e) {
      debugPrint('Error deleting note: $e');
    }
  }

  // Bookmarks Management
  Future<List<LessonBookmark>> getBookmarks() async {
    try {
      final db = _storageService.database;
      final rows = await (db.select(db.bookmarks)
            ..orderBy([
              (t) => OrderingTerm(expression: t.bookmarkedAt, mode: OrderingMode.desc)
            ]))
          .get();
      return rows.map((r) => LessonBookmark(
        courseId: r.courseId,
        lessonId: r.lessonId,
        lessonTitle: r.lessonTitle,
        courseTitle: r.courseTitle,
        moduleName: r.moduleName,
        bookmarkedAt: r.bookmarkedAt,
      )).toList();
    } catch (e) {
      debugPrint('Error getting bookmarks: $e');
      return [];
    }
  }

  Future<void> toggleBookmark({
    required String courseId,
    required String lessonId,
    required String lessonTitle,
    required String courseTitle,
    required String moduleName,
  }) async {
    try {
      final db = _storageService.database;
      final isBookmarked = await this.isBookmarked(lessonId);

      if (isBookmarked) {
        await (db.delete(db.bookmarks)..where((t) => t.lessonId.equals(lessonId))).go();
      } else {
        await db.into(db.bookmarks).insertOnConflictUpdate(
          LocalBookmark(
            lessonId: lessonId,
            courseId: courseId,
            lessonTitle: lessonTitle,
            courseTitle: courseTitle,
            moduleName: moduleName,
            bookmarkedAt: DateTime.now(),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error toggling bookmark: $e');
    }
  }

  Future<bool> isBookmarked(String lessonId) async {
    try {
      final db = _storageService.database;
      final row = await (db.select(db.bookmarks)..where((t) => t.lessonId.equals(lessonId))).getSingleOrNull();
      return row != null;
    } catch (e) {
      debugPrint('Error checking bookmark: $e');
      return false;
    }
  }
}
