import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:drift/drift.dart';
import '../../../core/models/models.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/services/groq_service.dart';
import '../../../core/services/database.dart';

class CourseRepository {
  final SupabaseService _supabaseService;
  final StorageService _storageService;
  final GroqService _groqService;
  final Set<String> _deletedCourseIds = {};

  CourseRepository({
    SupabaseService? supabaseService,
    StorageService? storageService,
    GroqService? groqService,
  }) : _supabaseService = supabaseService ?? SupabaseService(),
       _storageService = storageService ?? StorageService(),
       _groqService = groqService ?? GroqService();

  void clearDeletedCourses() {
    _deletedCourseIds.clear();
  }

  List<Course> _getDefaultLocalCourses() {
    return [
      Course(
        id: 'course-1',
        title: 'Introduction to Flutter & Riverpod',
        description:
            'Master clean architecture, state management, and modern responsive UIs in Flutter.',
        category: 'Mobile Development',
        imageUrl:
            'https://images.unsplash.com/photo-1551288049-bebda4e38f71?w=600',
        difficulty: 'Easy',
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
      Course(
        id: 'course-2',
        title: 'Mastering AI Agents & Groq API',
        description:
            'Learn to design multi-agent systems, task orchestration, and LLM reasoning workflows using Groq.',
        category: 'Artificial Intelligence',
        imageUrl:
            'https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?w=600',
        difficulty: 'Hard',
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
      ),
      Course(
        id: 'course-3',
        title: 'RAG Systems & Vector Databases',
        description:
            'Dive deep into semantic search, pgvector, document chunking, and embedding generation.',
        category: 'AI & Data Science',
        imageUrl:
            'https://images.unsplash.com/photo-1504384308090-c894fdcc538d?w=600',
        difficulty: 'Medium',
        createdAt: DateTime.now().subtract(const Duration(days: 15)),
      ),
    ];
  }

  Future<List<Course>> getCourses() async {
    final db = _storageService.database;

    Future<List<Course>> getSavedCourses() async {
      final rows = await (db.select(db.courses)
            ..orderBy([
              (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)
            ]))
          .get();
      return rows.map((r) => Course(
        id: r.id,
        title: r.title,
        description: r.description,
        category: r.category,
        imageUrl: r.imageUrl,
        difficulty: r.difficulty,
        createdBy: r.createdBy,
        createdAt: r.createdAt,
      )).toList();
    }

    if (_supabaseService.useMockMode) {
      final local = await getSavedCourses();
      if (local.isNotEmpty) {
        return local.where((c) => !_deletedCourseIds.contains(c.id)).toList();
      }
      
      // Seed default courses in SQLite
      final seed = _getDefaultLocalCourses();
      await db.transaction(() async {
        for (var c in seed) {
          await db.into(db.courses).insertOnConflictUpdate(
            LocalCourse(
              id: c.id,
              title: c.title,
              description: c.description,
              category: c.category,
              imageUrl: c.imageUrl,
              difficulty: c.difficulty,
              createdBy: c.createdBy,
              createdAt: c.createdAt,
              isCustom: false,
            ),
          );
        }
      });
      return seed;
    }

    // Online Mode
    try {
      final response = await _supabaseService.client
          .from('courses')
          .select()
          .order('created_at', ascending: false);

      final List<dynamic> data = response;
      var courses = data.map((e) => Course.fromJson(e)).toList();

      if (courses.isEmpty) {
        try {
          courses = await _seedOnlineCourses();
        } catch (seedErr) {
          debugPrint('Failed to seed online courses: $seedErr');
        }
      }

      if (courses.isNotEmpty) {
        // Cache online courses in SQLite
        await db.transaction(() async {
          for (var c in courses) {
            await db.into(db.courses).insertOnConflictUpdate(
              LocalCourse(
                id: c.id,
                title: c.title,
                description: c.description,
                category: c.category,
                imageUrl: c.imageUrl,
                difficulty: c.difficulty,
                createdBy: c.createdBy,
                createdAt: c.createdAt,
                isCustom: false,
              ),
            );
          }
        });
      }
    } catch (e) {
      debugPrint('Error fetching courses from DB: $e. Using local DB.');
    }

    final local = await getSavedCourses();
    
    // Fallback: If SQLite cache is empty because remote fetch/seed failed, seed it locally!
    if (local.isEmpty) {
      final seed = _getDefaultLocalCourses();
      await db.transaction(() async {
        for (var c in seed) {
          await db.into(db.courses).insertOnConflictUpdate(
            LocalCourse(
              id: c.id,
              title: c.title,
              description: c.description,
              category: c.category,
              imageUrl: c.imageUrl,
              difficulty: c.difficulty,
              createdBy: c.createdBy,
              createdAt: c.createdAt,
              isCustom: false,
            ),
          );
        }
      });
      return seed;
    }

    return local.where((c) => !_deletedCourseIds.contains(c.id)).toList();
  }

  List<Lesson> _getDefaultLessonsForCourse(String courseId) {
    final cId = courseId;
    final isFlutter = courseId == 'course-1' || courseId == '2a373b57-3f36-47b8-89c5-8f6a9c3666b6';
    final isAI = courseId == 'course-2' || courseId == '8d7c4912-32b4-4b53-a5ff-25c28ad99e30';

    if (isFlutter) {
      return [
        Lesson(
          id: 'l-1-1',
          courseId: cId,
          moduleName: 'Module 1: Foundations',
          title: '1.1 Introduction to Flutter Framework',
          contentMarkdown: '''
### Welcome to Flutter!
Flutter is Google's UI toolkit for building beautiful, natively compiled applications for mobile, web, desktop, and embedded devices from a single codebase.

#### Core Concepts:
- **Everything is a Widget**: The visual interface is built entirely of widgets.
- **Composition over Inheritance**: Combine small, focused widgets to form complex layouts.
- **Reactive UI**: Flutter redraws the screen instantly when state variables change.
''',
          orderIndex: 1,
        ),
        Lesson(
          id: 'l-1-2',
          courseId: cId,
          moduleName: 'Module 1: Foundations',
          title: '1.2 Understanding State & Riverpod',
          contentMarkdown: '''
### State Management with Riverpod
Riverpod is a complete rewrite of Provider to make it compile-safe, testable, and independent of the Flutter widget tree.

#### Why Riverpod?
1. **Compile-safe**: No more `ProviderNotFoundException`.
2. **Auto-disposal**: Automatically cleans up memory when widgets stop using providers.
3. **Decoupled Business Logic**: Easy to separate data fetching from widgets.
''',
          orderIndex: 2,
        ),
        Lesson(
          id: 'l-1-3',
          courseId: cId,
          moduleName: 'Module 2: Clean Architecture',
          title: '1.3 Clean Architecture in Flutter',
          contentMarkdown: '''
### Clean Architecture in Flutter
Clean Architecture separates software logic into layers to decouple business rules from external frameworks or database clients.

#### Three Core Layers:
1. **Domain Layer**: Represents entities, use cases, and repository interfaces. Contains no external dependencies.
2. **Data Layer**: Contains API implementations, local databases (Hive/SQLite), and concrete repositories.
3. **Presentation Layer**: Contains views, UI components, and state management logic.
''',
          orderIndex: 3,
        ),
        Lesson(
          id: 'l-1-4',
          courseId: cId,
          moduleName: 'Module 2: Clean Architecture',
          title: '1.4 Unit & Widget Testing',
          contentMarkdown: '''
### Testing and Verification in Flutter
Robust portfolio projects require testing code logic to check that refactoring does not introduce errors.

#### Testing Formats:
- **Unit Tests**: Verifies raw Dart functions, repository classes, and state notifier loops.
- **Widget Tests**: Runs component layouts in a simulated tree to test responsive styling and user events.
- **Integration Tests**: Tests flow across pages (e.g., signing in and enrolling in courses).
''',
          orderIndex: 4,
        ),
      ];
    } else if (isAI) {
      return [
        Lesson(
          id: 'l-2-1',
          courseId: cId,
          moduleName: 'Module 1: Multi-Agent Systems',
          title: '2.1 Introduction to Agentic Architectures',
          contentMarkdown: '''
### What is an Agentic AI?
Unlike single prompt-response LLMs, **Agentic AI** systems run autonomous loops, plan tasks, gather information, use tools, and make decisions based on dynamic feedback.

#### Essential Components:
1. **Planning**: Breaking goals into manageable tasks.
2. **Memory**: Storing conversation logs and file snippets.
3. **Tools**: Calculators, databases, APIs, code execution.
''',
          orderIndex: 1,
        ),
        Lesson(
          id: 'l-2-2',
          courseId: cId,
          moduleName: 'Module 1: Multi-Agent Systems',
          title: '2.2 Function Calling & Tool Integration',
          contentMarkdown: '''
### LLM Function Calling
Function calling enables LLMs to intelligently generate arguments to invoke specific client APIs or local code functions.

#### Lifecycle Loop:
- Configure tools inside agent prompts.
- Model evaluates query and returns tool names + arguments.
- App runs the function and feeds the response back to the LLM to complete its summary.
''',
          orderIndex: 2,
        ),
        Lesson(
          id: 'l-2-3',
          courseId: cId,
          moduleName: 'Module 2: Agent Orchestration',
          title: '2.3 Multi-Agent Routing Protocols',
          contentMarkdown: '''
### Orchestrating Multiple Agents
Large systems work best when splitting tasks among focused agents rather than using one massive LLM configuration.

#### Coordination Patterns:
- **Supervisor-Worker**: A router classifies queries and coordinates tasks among sub-agents.
- **Agent Chains**: Output of Agent A is passed sequentially as input to Agent B.
''',
          orderIndex: 3,
        ),
        Lesson(
          id: 'l-2-4',
          courseId: cId,
          moduleName: 'Module 2: Agent Orchestration',
          title: '2.4 Chain of Thought & DeepSeek Reasoning',
          contentMarkdown: '''
### Chain of Thought (CoT)
Reasoning models like DeepSeek R1 output a detailed thinking process before generating answers, which is crucial for complex planning and mathematical debugging.

#### Guidelines:
- Parse and display reasoning tags (`<think>...</think>`).
- Increase timeout limits to accommodate thinking latency.
- Ground steps with structured system instructions.
''',
          orderIndex: 4,
        ),
      ];
    } else {
      return [
        Lesson(
          id: 'l-3-1',
          courseId: cId,
          moduleName: 'Module 1: Vectors & Search',
          title: '3.1 Embeddings & Vector Space',
          contentMarkdown: '''
### Understanding Embeddings
An embedding is a vector (list of floating-point numbers) representing the semantic meaning of a word, sentence, or document.

- **pgvector**: A Postgres extension for storing and performing similarity searches on vectors.
- **Cosine Distance**: Measures the angle between vectors, which matches semantic similarity.
''',
          orderIndex: 1,
        ),
        Lesson(
          id: 'l-3-2',
          courseId: cId,
          moduleName: 'Module 1: Vectors & Search',
          title: '3.2 Document Chunking Strategies',
          contentMarkdown: '''
### Chunking & Slit Boundaries
To perform vector searches, document contents must be parsed and split into chunks of structured text segments.

#### Crucial Split Parameters:
- **Chunk Size**: Total character count per chunk.
- **Overlap**: Overlapping character bounds to preserve context across splits.
''',
          orderIndex: 2,
        ),
        Lesson(
          id: 'l-3-3',
          courseId: cId,
          moduleName: 'Module 2: Indexing & Retrieval',
          title: '3.3 pgvector Indexes: HNSW vs IVFFlat',
          contentMarkdown: '''
### Vector Index Types
To query large document chunk catalogs efficiently, indices are constructed to bypass sequential full table scans.

#### Indices Compared:
- **HNSW (Hierarchical Navigable Small World)**: Fast searches, high accuracy, but slower index construction times.
- **IVFFlat**: Clusters chunks into centroids, fast build times, but lower recall accuracy.
''',
          orderIndex: 3,
        ),
        Lesson(
          id: 'l-3-4',
          courseId: cId,
          moduleName: 'Module 2: Indexing & Retrieval',
          title: '3.4 Grounded Generation & Guardrails',
          contentMarkdown: '''
### Grounded Streaming Responses
Retrieval-Augmented Generation (RAG) feeds document chunks directly into the LLM system instructions, grounding responses and preventing model hallucinations.

#### Best Practices:
- Always show reference citations.
- Stream results word-by-word to maximize response speed.
- Warn the user if no grounded context is retrieved.
''',
          orderIndex: 4,
        ),
      ];
    }
  }

  Future<List<Lesson>> getLessons(String courseId) async {
    final db = _storageService.database;

    Future<List<Lesson>> getLocalLessons() async {
      final rows = await (db.select(db.lessons)
            ..where((t) => t.courseId.equals(courseId))
            ..orderBy([(t) => OrderingTerm(expression: t.orderIndex)]))
          .get();
      return rows.map((r) => Lesson(
        id: r.id,
        courseId: r.courseId,
        moduleName: r.moduleName,
        title: r.title,
        contentMarkdown: r.contentMarkdown,
        videoUrl: r.videoUrl,
        orderIndex: r.orderIndex,
      )).toList();
    }

    Future<void> saveLocalLessons(List<Lesson> list) async {
      await db.transaction(() async {
        for (var l in list) {
          await db.into(db.lessons).insertOnConflictUpdate(
            LocalLesson(
              id: l.id,
              courseId: l.courseId,
              moduleName: l.moduleName,
              title: l.title,
              contentMarkdown: l.contentMarkdown,
              videoUrl: l.videoUrl,
              orderIndex: l.orderIndex,
            ),
          );
        }
      });
    }

    if (_supabaseService.useMockMode) {
      final local = await getLocalLessons();
      if (local.isNotEmpty) return local;

      final seed = _getDefaultLessonsForCourse(courseId);
      await saveLocalLessons(seed);
      return seed;
    }

    try {
      final response = await _supabaseService.client
          .from('lessons')
          .select()
          .eq('course_id', courseId)
          .order('order_index');

      final List<dynamic> data = response;
      final lessons = data.map((e) => Lesson.fromJson(e)).toList();

      if (lessons.isEmpty) {
        final local = await getLocalLessons();
        if (local.isNotEmpty) {
          try {
            await _supabaseService.client
                .from('lessons')
                .insert(local.map((l) => l.toJson()).toList());
          } catch (_) {}
          return local;
        }

        final seed = _getDefaultLessonsForCourse(courseId);
        try {
          await _supabaseService.client
              .from('lessons')
              .insert(seed.map((l) => l.toJson()).toList());
        } catch (_) {}
        await saveLocalLessons(seed);
        return seed;
      }

      await saveLocalLessons(lessons);
      return lessons;
    } catch (e) {
      debugPrint('Error fetching lessons: $e');
      final local = await getLocalLessons();
      if (local.isNotEmpty) return local;

      final seed = _getDefaultLessonsForCourse(courseId);
      await saveLocalLessons(seed);
      return seed;
    }
  }

  Future<Enrollment> enrollInCourse(String courseId) async {
    final userId = _supabaseService.currentUserId ?? 'mock-user-123';
    final db = _storageService.database;

    final enrollment = Enrollment(
      id: 'enroll-$courseId',
      userId: userId,
      courseId: courseId,
      progress: 0.0,
      completed: false,
      lastAccessedAt: DateTime.now(),
    );

    await db.into(db.enrollments).insertOnConflictUpdate(
      LocalEnrollment(
        id: enrollment.id,
        userId: enrollment.userId,
        courseId: enrollment.courseId,
        progress: enrollment.progress,
        completed: enrollment.completed,
        lastAccessedAt: enrollment.lastAccessedAt,
      ),
    );

    if (_supabaseService.useMockMode) {
      return enrollment;
    }

    try {
      final response = await _supabaseService.client
          .from('enrollments')
          .upsert({
            'user_id': userId,
            'course_id': courseId,
            'progress': 0.0,
            'completed': false,
            'last_accessed_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      final remote = Enrollment.fromJson(response);
      await db.into(db.enrollments).insertOnConflictUpdate(
        LocalEnrollment(
          id: remote.id,
          userId: remote.userId,
          courseId: remote.courseId,
          progress: remote.progress,
          completed: remote.completed,
          lastAccessedAt: remote.lastAccessedAt,
        ),
      );
      return remote;
    } catch (e) {
      debugPrint('Error enrolling online: $e. Returning optimistic local enrollment.');
      return enrollment;
    }
  }

  Future<Enrollment?> getEnrollment(String courseId) async {
    final db = _storageService.database;

    Future<Enrollment?> getLocalEnrollment() async {
      final row = await (db.select(db.enrollments)..where((t) => t.courseId.equals(courseId))).getSingleOrNull();
      if (row == null) return null;
      return Enrollment(
        id: row.id,
        userId: row.userId,
        courseId: row.courseId,
        progress: row.progress,
        completed: row.completed,
        lastAccessedAt: row.lastAccessedAt,
      );
    }

    if (_supabaseService.useMockMode) {
      return getLocalEnrollment();
    }

    try {
      final userId = _supabaseService.currentUserId;
      if (userId == null) return getLocalEnrollment();

      final response = await _supabaseService.client
          .from('enrollments')
          .select()
          .eq('user_id', userId)
          .eq('course_id', courseId)
          .maybeSingle();

      if (response == null) return null;
      final remote = Enrollment.fromJson(response);

      await db.into(db.enrollments).insertOnConflictUpdate(
        LocalEnrollment(
          id: remote.id,
          userId: remote.userId,
          courseId: remote.courseId,
          progress: remote.progress,
          completed: remote.completed,
          lastAccessedAt: remote.lastAccessedAt,
        ),
      );
      return remote;
    } catch (e) {
      debugPrint('Error loading enrollment: $e');
      return getLocalEnrollment();
    }
  }

  Future<void> updateProgress(String courseId, double progress) async {
    final enrollment = await getEnrollment(courseId);
    if (enrollment == null) return;

    final db = _storageService.database;
    await db.into(db.enrollments).insertOnConflictUpdate(
      LocalEnrollment(
        id: enrollment.id,
        userId: enrollment.userId,
        courseId: enrollment.courseId,
        progress: progress,
        completed: progress >= 100.0,
        lastAccessedAt: DateTime.now(),
      ),
    );

    if (_supabaseService.useMockMode) return;

    try {
      await _supabaseService.client
          .from('enrollments')
          .update({
            'progress': progress,
            'completed': progress >= 100.0,
            'last_accessed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', enrollment.id);
    } catch (e) {
      debugPrint('Error updating progress online: $e');
    }
  }

  Future<List<Course>> _seedOnlineCourses() async {
    final c1Id = '2a373b57-3f36-47b8-89c5-8f6a9c3666b6';
    final c2Id = '8d7c4912-32b4-4b53-a5ff-25c28ad99e30';
    final c3Id = '9f8e4d25-e51c-4b71-9b63-d1f868c2aa5b';

    final courses = [
      Course(
        id: c1Id,
        title: 'Introduction to Flutter & Riverpod',
        description:
            'Master clean architecture, state management, and modern responsive UIs in Flutter.',
        category: 'Mobile Development',
        imageUrl:
            'https://images.unsplash.com/photo-1551288049-bebda4e38f71?w=600',
        difficulty: 'Easy',
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
      Course(
        id: c2Id,
        title: 'Mastering AI Agents & Groq API',
        description:
            'Learn to design multi-agent systems, task orchestration, and LLM reasoning workflows using Groq.',
        category: 'Artificial Intelligence',
        imageUrl:
            'https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?w=600',
        difficulty: 'Hard',
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
      ),
      Course(
        id: c3Id,
        title: 'RAG Systems & Vector Databases',
        description:
            'Dive deep into semantic search, pgvector, document chunking, and embedding generation.',
        category: 'AI & Data Science',
        imageUrl:
            'https://images.unsplash.com/photo-1504384308090-c894fdcc538d?w=600',
        difficulty: 'Medium',
        createdAt: DateTime.now().subtract(const Duration(days: 15)),
      ),
    ];

    try {
      await _supabaseService.client
          .from('courses')
          .insert(courses.map((c) => c.toJson()).toList());

      final lessons = [
        ..._getDefaultLessonsForCourse(c1Id),
        ..._getDefaultLessonsForCourse(c2Id),
        ..._getDefaultLessonsForCourse(c3Id),
      ];

      await _supabaseService.client
          .from('lessons')
          .insert(lessons.map((l) => l.toJson()).toList());
    } catch (e) {
      debugPrint('Error seeding online courses: $e');
    }

    return courses;
  }

  Future<Course> generateCustomCourse({
    required String title,
    required String topic,
    required String difficulty,
  }) async {
    final userId = _supabaseService.currentUserId ?? 'mock-user-123';
    final courseId = const Uuid().v4();
    final db = _storageService.database;

    final systemPrompt = '''
You are an expert AI Course Generation Agent. Generate a high-fidelity mini-course about the topic "$topic" with the title "$title".
The difficulty level is $difficulty.

You must output a single JSON object. Do not wrap it in markdown code blocks or any other text except raw JSON. Do not include any introductory or concluding comments.

The JSON schema must be exactly:
{
  "title": "$title",
  "description": "Short summary of what this custom course covers.",
  "category": "Custom AI Courses",
  "image_url": "https://images.unsplash.com/photo-1516321318423-f06f85e504b3?w=500",
  "lessons": [
    {
      "title": "Lesson Title here",
      "module_name": "Module Name here",
      "content_markdown": "Markdown content here",
      "order_index": 1
    }
  ]
}

CRITICAL REQUIREMENTS:
1. You must generate EXACTLY 4 lessons (order_index 1 to 4) representing a step-by-step learning path covering the topic.
2. The "content_markdown" of EACH lesson must be substantial, educational, and comprehensive (at least 300 words per lesson). Do not use placeholders or truncated text.
3. Each lesson's content must contain:
   - Several detailed paragraphs thoroughly explaining the concept.
   - Bullet points summarizing key concepts.
   - Key points and takeaways highlighted prominently (using markdown bold or blockquotes, e.g., > **Key Takeaway:** ...).
   - Code examples or practical applications where relevant.
''';

    try {
      final responseStr = await _groqService.getChatCompletion([
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': 'Generate the custom course JSON.'},
      ]);

      var jsonStr = responseStr.trim();
      final firstBrace = jsonStr.indexOf('{');
      final lastBrace = jsonStr.lastIndexOf('}');
      if (firstBrace != -1 && lastBrace != -1 && lastBrace > firstBrace) {
        jsonStr = jsonStr.substring(firstBrace, lastBrace + 1);
      }

      final Map<String, dynamic> data = jsonDecode(jsonStr);

      final Course course = Course(
        id: courseId,
        title: data['title'] as String? ?? title,
        description:
            data['description'] as String? ?? 'Custom course on $topic.',
        category: 'Custom AI Courses',
        imageUrl:
            data['image_url'] as String? ??
            'https://images.unsplash.com/photo-1516321318423-f06f85e504b3?w=500',
        difficulty: difficulty,
        createdBy: userId,
        createdAt: DateTime.now(),
      );

      final List<dynamic> rawLessons = data['lessons'] as List? ?? [];
      final List<Lesson> lessons = [];
      for (var item in rawLessons) {
        lessons.add(
          Lesson(
            id: const Uuid().v4(),
            courseId: courseId,
            moduleName: item['module_name'] as String? ?? 'Module 1',
            title: item['title'] as String? ?? 'Introduction',
            contentMarkdown:
                item['content_markdown'] as String? ?? 'Content in progress.',
            orderIndex: (item['order_index'] as num? ?? 1).toInt(),
          ),
        );
      }

      if (lessons.length != 4) {
        lessons.clear();
        lessons.addAll(
          _generateHighFidelityFallbackLessons(courseId, title, topic),
        );
      }

      // Save course locally in Drift courses table
      await db.into(db.courses).insertOnConflictUpdate(
        LocalCourse(
          id: course.id,
          title: course.title,
          description: course.description,
          category: course.category,
          imageUrl: course.imageUrl,
          difficulty: course.difficulty,
          createdBy: course.createdBy,
          createdAt: course.createdAt,
          isCustom: true,
        ),
      );

      // Save lessons locally in Drift lessons table
      await db.transaction(() async {
        for (var l in lessons) {
          await db.into(db.lessons).insertOnConflictUpdate(
            LocalLesson(
              id: l.id,
              courseId: l.courseId,
              moduleName: l.moduleName,
              title: l.title,
              contentMarkdown: l.contentMarkdown,
              videoUrl: l.videoUrl,
              orderIndex: l.orderIndex,
            ),
          );
        }
      });

      if (!_supabaseService.useMockMode) {
        try {
          await _supabaseService.client.from('courses').insert(course.toJson());
          await _supabaseService.client
              .from('lessons')
              .insert(lessons.map((l) => l.toJson()).toList());
        } catch (dbErr) {
          debugPrint('Error inserting generated course to Supabase: $dbErr');
        }
      }

      return course;
    } catch (e) {
      debugPrint(
        'Error generating custom AI course: $e. Using fallback course.',
      );
      final Course course = Course(
        id: courseId,
        title: title,
        description: 'Auto-generated syllabus for studying $topic.',
        category: 'Custom AI Courses',
        imageUrl:
            'https://images.unsplash.com/photo-1516321318423-f06f85e504b3?w=500',
        difficulty: difficulty,
        createdBy: userId,
        createdAt: DateTime.now(),
      );

      final List<Lesson> lessons = _generateHighFidelityFallbackLessons(
        courseId,
        title,
        topic,
      );

      // Save course locally in Drift courses table
      await db.into(db.courses).insertOnConflictUpdate(
        LocalCourse(
          id: course.id,
          title: course.title,
          description: course.description,
          category: course.category,
          imageUrl: course.imageUrl,
          difficulty: course.difficulty,
          createdBy: course.createdBy,
          createdAt: course.createdAt,
          isCustom: true,
        ),
      );

      // Save lessons locally in Drift lessons table
      await db.transaction(() async {
        for (var l in lessons) {
          await db.into(db.lessons).insertOnConflictUpdate(
            LocalLesson(
              id: l.id,
              courseId: l.courseId,
              moduleName: l.moduleName,
              title: l.title,
              contentMarkdown: l.contentMarkdown,
              videoUrl: l.videoUrl,
              orderIndex: l.orderIndex,
            ),
          );
        }
      });

      if (!_supabaseService.useMockMode) {
        try {
          await _supabaseService.client.from('courses').insert(course.toJson());
          await _supabaseService.client
              .from('lessons')
              .insert(lessons.map((l) => l.toJson()).toList());
        } catch (_) {}
      }

      return course;
    }
  }

  List<Lesson> _generateHighFidelityFallbackLessons(
    String courseId,
    String title,
    String topic,
  ) {
    return [
      Lesson(
        id: const Uuid().v4(),
        courseId: courseId,
        moduleName: 'Module 1: Getting Started',
        title: '1.1 Introduction to $title',
        contentMarkdown: '''
### Foundations of $title

Welcome to this comprehensive study guide. We will explore the fundamentals of **$topic**, analyzing how it helps design robust, scalable solutions.

#### Key Principles
- **Core Concepts**: Understanding the foundational definitions.
- **Architectural Rules**: Standard practices that structure this topic.
- **Modularity**: Organizing logic into independent parts.

> **Key Takeaway**: Mastering the basics of $topic establishes a firm groundwork for constructing complex systems. Focus on simple definitions before deep-diving into execution.

This subdivision serves as an educational walkthrough. For instance, when beginning with $topic, one must grasp that all downstream structures depend directly on these foundations. Take your time to review the core paradigms before moving on.
''',
        orderIndex: 1,
      ),
      Lesson(
        id: const Uuid().v4(),
        courseId: courseId,
        moduleName: 'Module 1: Getting Started',
        title: '1.2 Core Structures and Variables of $title',
        contentMarkdown: '''
### Core Structures of $title

In this second subdivision, we deep dive into the primary structural components and rules of **$topic**.

#### Fundamental Aspects
- **Data Definition**: Defining how elements interact inside the system.
- **State Management**: Ensuring states transition cleanly without side-effects.
- **Consistency**: Organizing names and declarations.

> **Key Takeaway**: Predictable structures prevent bugs. When elements are strictly defined, finding errors and scaling capabilities becomes trivial.

We implement these rules to guarantee that as applications grow in size, components do not overlap or conflict. Consistent declarations ensure that other team members can easily read and extend your work.
''',
        orderIndex: 2,
      ),
      Lesson(
        id: const Uuid().v4(),
        courseId: courseId,
        moduleName: 'Module 2: Advanced Topics',
        title: '2.1 Control Flow and Implementation',
        contentMarkdown: '''
### Control Flow and Execution

Now we analyze how logic flows dynamically under **$topic**. This section explains how decisions are made programmatically.

#### Decision Mechanics
- **Unidirectional Logic**: Transactions proceed along a single predictable path.
- **Branching**: Choosing different logical pathways depending on input states.
- **Error Boundaries**: Catching and resolving exceptions.

> **Key Takeaway**: Design defensive logical flows. Always prepare for invalid input states and ensure the system recovers gracefully.

A robust implementation ensures that if one component fails, the rest of the application remains isolated. Testing branching statements is a critical phase of validation.
''',
        orderIndex: 3,
      ),
      Lesson(
        id: const Uuid().v4(),
        courseId: courseId,
        moduleName: 'Module 2: Advanced Topics',
        title: '2.2 Advanced Workflows and Optimization',
        contentMarkdown: '''
### Production Readiness & Optimization

Finally, we explore how to optimize and deploy systems centered around **$topic** in real-world environments.

#### Key Practices
- **Minimize Overhead**: Avoid redundant calls and synchronous bottlenecks.
- **Caching**: Store frequent lookups in memory to speed up response times.
- **Lazy Loading**: Initialize resources only when they are needed.

> **Key Takeaway**: Optimization is an ongoing process. Profile your components regularly to identify and remove bottlenecks.

Following these practices ensures high-performance execution. Always document design decisions and keep performance objectives aligned with standard user flows.
''',
        orderIndex: 4,
      ),
    ];
  }

  Future<void> deleteCourse(String courseId) async {
    _deletedCourseIds.add(courseId);

    final db = _storageService.database;
    // Delete course record from SQLite database.
    // Relational ON DELETE CASCADE handles deleting all related LocalLessons & LocalEnrollments in SQLite.
    await (db.delete(db.courses)..where((t) => t.id.equals(courseId))).go();

    if (!_supabaseService.useMockMode) {
      try {
        final response = await _supabaseService.client
            .from('courses')
            .delete()
            .eq('id', courseId)
            .select();
            
        if (response == null || (response as List).isEmpty) {
          throw Exception(
            'Deletion did not affect any rows. This usually means that your Supabase '
            'Row-Level Security (RLS) policies are blocking delete permissions on the '
            '"courses" table for your user account.'
          );
        }
      } catch (e) {
        debugPrint('Error deleting course from Supabase: $e');
        rethrow;
      }
    }
  }
}
