import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:learnflow/core/constants/constants.dart';
import 'package:learnflow/core/services/database.dart';
import 'package:learnflow/core/services/storage_service.dart';
import 'package:learnflow/features/notes/data/notes_repository.dart';

void main() {
  group('Notes & Bookmarks Repository Tests', () {
    late NotesRepository repository;
    late Directory tempDir;
    late AppDatabase database;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp();
      Hive.init(tempDir.path);

      await Hive.openBox(AppConstants.settingsBox);
      await Hive.openBox(AppConstants.profileBox);
      await Hive.openBox(AppConstants.coursesBox);
      await Hive.openBox(AppConstants.studyBox);

      database = AppDatabase.inMemory();
      StorageService().setDatabaseForTesting(database);

      repository = NotesRepository();
    });

    tearDown(() async {
      await database.close();
      await Hive.close();
      await tempDir.delete(recursive: true);
    });

    test('Save and retrieve notes correctly', () async {
      final initialNotes = await repository.getNotes();
      expect(initialNotes.length, 0);

      await repository.saveNote(
        id: 'test-note-1',
        title: 'Python Memory Management',
        content: 'Python uses private heaps to manage memory.',
        courseId: 'course-1',
        courseTitle: 'Python Basics',
        lessonTitle: 'Garbage Collection',
      );

      final notes = await repository.getNotes();
      expect(notes.length, 1);
      expect(notes.first.title, 'Python Memory Management');
      expect(notes.first.content, 'Python uses private heaps to manage memory.');
      expect(notes.first.courseId, 'course-1');
      expect(notes.first.lessonTitle, 'Garbage Collection');
    });

    test('Delete notes successfully', () async {
      await repository.saveNote(
        id: 'test-note-1',
        title: 'Clean Code',
        content: 'Functions should do one thing.',
      );

      var notes = await repository.getNotes();
      expect(notes.length, 1);

      await repository.deleteNote('test-note-1');

      notes = await repository.getNotes();
      expect(notes.length, 0);
    });

    test('Toggle bookmarks and verify status', () async {
      expect(await repository.isBookmarked('lesson-1'), false);

      await repository.toggleBookmark(
        courseId: 'course-1',
        lessonId: 'lesson-1',
        lessonTitle: 'Introduction to Python',
        courseTitle: 'Python Basics',
        moduleName: 'Module 1',
      );

      expect(await repository.isBookmarked('lesson-1'), true);

      final bookmarks = await repository.getBookmarks();
      expect(bookmarks.length, 1);
      expect(bookmarks.first.lessonTitle, 'Introduction to Python');

      await repository.toggleBookmark(
        courseId: 'course-1',
        lessonId: 'lesson-1',
        lessonTitle: 'Introduction to Python',
        courseTitle: 'Python Basics',
        moduleName: 'Module 1',
      );

      expect(await repository.isBookmarked('lesson-1'), false);
    });
  });
}
