import 'dart:convert';
import 'package:drift/drift.dart';

import 'database/connection.dart'
    if (dart.library.js) 'database/connection_web.dart'
    if (dart.library.io) 'database/connection_native.dart';

part 'database.g.dart';

// Drift Type Converters
class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) {
    try {
      final List<dynamic> decoded = jsonDecode(fromDb);
      return decoded.map((e) => e.toString()).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  String toSql(List<String> value) {
    return jsonEncode(value);
  }
}

class DoubleListConverter extends TypeConverter<List<double>, String> {
  const DoubleListConverter();

  @override
  List<double> fromSql(String fromDb) {
    try {
      final List<dynamic> decoded = jsonDecode(fromDb);
      return decoded.map((e) => (e as num).toDouble()).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  String toSql(List<double> value) {
    return jsonEncode(value);
  }
}

class MapConverter extends TypeConverter<Map<String, dynamic>, String> {
  const MapConverter();

  @override
  Map<String, dynamic> fromSql(String fromDb) {
    try {
      return jsonDecode(fromDb) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  @override
  String toSql(Map<String, dynamic> value) {
    return jsonEncode(value);
  }
}

// Schemas mapped to drift tables with Local prefixes to prevent conflicts with models.dart
@DataClassName("LocalUserProfile")
class UserProfiles extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get avatarUrl => text().nullable()();
  TextColumn get bio => text().nullable()();
  TextColumn get education => text().nullable()();
  TextColumn get interests => text().map(const StringListConverter())();
  IntColumn get xp => integer().withDefault(const Constant(0))();
  IntColumn get level => integer().withDefault(const Constant(1))();
  IntColumn get streak => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastActiveAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName("LocalCourse")
class Courses extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get category => text()();
  TextColumn get imageUrl => text().nullable()();
  TextColumn get difficulty => text()();
  TextColumn get createdBy => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName("LocalLesson")
class Lessons extends Table {
  TextColumn get id => text()();
  TextColumn get courseId => text().references(Courses, #id, onDelete: KeyAction.cascade)();
  TextColumn get moduleName => text()();
  TextColumn get title => text()();
  TextColumn get contentMarkdown => text().nullable()();
  TextColumn get videoUrl => text().nullable()();
  IntColumn get orderIndex => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName("LocalStudyNote")
class StudyNotes extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get content => text()();
  TextColumn get courseId => text().nullable()();
  TextColumn get courseTitle => text().nullable()();
  TextColumn get lessonTitle => text().nullable()();
  DateTimeColumn get lastEditedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName("LocalFlashcard")
class Flashcards extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get deckName => text()();
  TextColumn get front => text()();
  TextColumn get back => text()();
  IntColumn get box => integer().withDefault(const Constant(1))();
  DateTimeColumn get nextReviewAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName("LocalRagDocument")
class RagDocuments extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get name => text()();
  TextColumn get fileType => text()();
  TextColumn get fileUrl => text().nullable()();
  IntColumn get fileSize => integer().nullable()();
  TextColumn get status => text().withDefault(const Constant('processing'))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName("LocalDocumentChunk")
class DocumentChunks extends Table {
  TextColumn get id => text()();
  TextColumn get documentId => text().references(RagDocuments, #id, onDelete: KeyAction.cascade)();
  TextColumn get userId => text()();
  TextColumn get content => text()();
  TextColumn get embedding => text().map(const DoubleListConverter()).nullable()();
  TextColumn get metadata => text().map(const MapConverter())();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName("LocalBookmark")
class Bookmarks extends Table {
  TextColumn get lessonId => text()();
  TextColumn get courseId => text()();
  TextColumn get lessonTitle => text()();
  TextColumn get courseTitle => text()();
  TextColumn get moduleName => text()();
  DateTimeColumn get bookmarkedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {lessonId};
}

@DataClassName("LocalEnrollment")
class Enrollments extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get courseId => text().references(Courses, #id, onDelete: KeyAction.cascade)();
  RealColumn get progress => real().withDefault(const Constant(0.0))();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  DateTimeColumn get lastAccessedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [
  UserProfiles,
  Courses,
  Lessons,
  StudyNotes,
  Flashcards,
  RagDocuments,
  DocumentChunks,
  Bookmarks,
  Enrollments,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openConnection());
  AppDatabase.inMemory() : super(openInMemoryConnection());

  @override
  int get schemaVersion => 1;
}
