import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:learnflow/core/models/models.dart';
import 'package:learnflow/core/constants/constants.dart';
import 'package:learnflow/core/services/database.dart';
import 'package:learnflow/core/services/storage_service.dart';
import 'package:learnflow/features/flashcards/data/flashcard_repository.dart';

void main() {
  group('Spaced Repetition Leitner Box tests', () {
    late FlashcardRepository repository;
    late Flashcard initialCard;
    late Directory tempDir;
    late AppDatabase database;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp();
      Hive.init(tempDir.path);
      
      // Open default boxes manually to avoid platform path_provider channel failures
      await Hive.openBox(AppConstants.settingsBox);
      await Hive.openBox(AppConstants.profileBox);
      await Hive.openBox(AppConstants.coursesBox);
      await Hive.openBox(AppConstants.studyBox);

      database = AppDatabase.inMemory();
      StorageService().setDatabaseForTesting(database);

      repository = FlashcardRepository();
      initialCard = Flashcard(
        id: 'test-card-1',
        userId: 'test-user',
        deckName: 'Test Deck',
        front: 'Front Question',
        back: 'Back Answer',
        box: 2,
        nextReviewAt: DateTime.now(),
        createdAt: DateTime.now(),
      );
    });

    tearDown(() async {
      await database.close();
      await Hive.close();
      await tempDir.delete(recursive: true);
    });

    test('Promote box level on correct answer (Box 2 to Box 3)', () async {
      final updated = await repository.updateReviewResult(initialCard, true);
      expect(updated.box, 3);
      expect(updated.nextReviewAt.isAfter(DateTime.now().add(const Duration(days: 5))), true);
    });

    test('Demote card back to Box 1 on incorrect answer (Box 2 to Box 1)', () async {
      final updated = await repository.updateReviewResult(initialCard, false);
      expect(updated.box, 1);
      expect(updated.nextReviewAt.isBefore(DateTime.now().add(const Duration(days: 1, minutes: 5))), true);
    });

    test('Box level clamps at maximum limit of 6', () async {
      final maxCard = Flashcard(
        id: 'test-card-max',
        userId: 'test-user',
        deckName: 'Test Deck',
        front: 'Front',
        back: 'Back',
        box: 6,
        nextReviewAt: DateTime.now(),
        createdAt: DateTime.now(),
      );
      final updated = await repository.updateReviewResult(maxCard, true);
      expect(updated.box, 6);
    });
  });
}
