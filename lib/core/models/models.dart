import 'package:uuid/uuid.dart';

// User Profile Model
class UserProfile {
  final String id;
  final String name;
  final String? avatarUrl;
  final String? bio;
  final String? education;
  final List<String> interests;
  final int xp;
  final int level;
  final int streak;
  final DateTime lastActiveAt;
  final DateTime createdAt;

  UserProfile({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.bio,
    this.education,
    required this.interests,
    required this.xp,
    required this.level,
    required this.streak,
    required this.lastActiveAt,
    required this.createdAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'New Student',
      avatarUrl: (json['avatar_url'] as String?)?.replaceAll('bottts/svg', 'bottts/png'),
      bio: json['bio'] as String?,
      education: json['education'] as String?,
      interests: List<String>.from(json['interests'] ?? []),
      xp: json['xp'] as int? ?? 0,
      level: json['level'] as int? ?? 1,
      streak: json['streak'] as int? ?? 0,
      lastActiveAt: json['last_active_at'] != null 
          ? DateTime.parse(json['last_active_at'] as String) 
          : DateTime.now(),
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at'] as String) 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'avatar_url': avatarUrl,
    'bio': bio,
    'education': education,
    'interests': interests,
    'xp': xp,
    'level': level,
    'streak': streak,
    'last_active_at': lastActiveAt.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
  };

  UserProfile copyWith({
    String? name,
    String? avatarUrl,
    String? bio,
    String? education,
    List<String>? interests,
    int? xp,
    int? level,
    int? streak,
    DateTime? lastActiveAt,
  }) {
    return UserProfile(
      id: id,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      education: education ?? this.education,
      interests: interests ?? this.interests,
      xp: xp ?? this.xp,
      level: level ?? this.level,
      streak: streak ?? this.streak,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      createdAt: createdAt,
    );
  }
}

// Course Model
class Course {
  final String id;
  final String title;
  final String? description;
  final String category;
  final String? imageUrl;
  final String difficulty;
  final String? createdBy;
  final DateTime createdAt;

  Course({
    required this.id,
    required this.title,
    this.description,
    required this.category,
    this.imageUrl,
    required this.difficulty,
    this.createdBy,
    required this.createdAt,
  });

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      category: json['category'] as String? ?? 'General',
      imageUrl: json['image_url'] as String?,
      difficulty: json['difficulty'] as String? ?? 'Medium',
      createdBy: json['created_by'] as String?,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at'] as String) 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category,
    'image_url': imageUrl,
    'difficulty': difficulty,
    'created_by': createdBy,
    'created_at': createdAt.toIso8601String(),
  };
}

// Lesson Model
class Lesson {
  final String id;
  final String courseId;
  final String moduleName;
  final String title;
  final String? contentMarkdown;
  final String? videoUrl;
  final int orderIndex;

  Lesson({
    required this.id,
    required this.courseId,
    required this.moduleName,
    required this.title,
    this.contentMarkdown,
    this.videoUrl,
    required this.orderIndex,
  });

  factory Lesson.fromJson(Map<String, dynamic> json) {
    return Lesson(
      id: json['id'] as String,
      courseId: json['course_id'] as String,
      moduleName: json['module_name'] as String? ?? 'Introduction',
      title: json['title'] as String,
      contentMarkdown: json['content_markdown'] as String?,
      videoUrl: json['video_url'] as String?,
      orderIndex: json['order_index'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'course_id': courseId,
    'module_name': moduleName,
    'title': title,
    'content_markdown': contentMarkdown,
    'video_url': videoUrl,
    'order_index': orderIndex,
  };
}

// Enrollment Model
class Enrollment {
  final String id;
  final String userId;
  final String courseId;
  final double progress;
  final bool completed;
  final DateTime lastAccessedAt;

  Enrollment({
    required this.id,
    required this.userId,
    required this.courseId,
    required this.progress,
    required this.completed,
    required this.lastAccessedAt,
  });

  factory Enrollment.fromJson(Map<String, dynamic> json) {
    return Enrollment(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      courseId: json['course_id'] as String,
      progress: (json['progress'] as num? ?? 0.0).toDouble(),
      completed: json['completed'] as bool? ?? false,
      lastAccessedAt: json['last_accessed_at'] != null
          ? DateTime.parse(json['last_accessed_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'course_id': courseId,
    'progress': progress,
    'completed': completed,
    'last_accessed_at': lastAccessedAt.toIso8601String(),
  };
}

// RAG Document Model
class RagDocument {
  final String id;
  final String userId;
  final String name;
  final String fileType;
  final String? fileUrl;
  final int? fileSize;
  final String status;
  final DateTime createdAt;

  RagDocument({
    required this.id,
    required this.userId,
    required this.name,
    required this.fileType,
    this.fileUrl,
    this.fileSize,
    required this.status,
    required this.createdAt,
  });

  factory RagDocument.fromJson(Map<String, dynamic> json) {
    return RagDocument(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      name: json['name'] as String,
      fileType: json['file_type'] as String,
      fileUrl: json['file_url'] as String?,
      fileSize: json['file_size'] as int?,
      status: json['status'] as String? ?? 'processing',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'file_type': fileType,
    'file_url': fileUrl,
    'file_size': fileSize,
    'status': status,
    'created_at': createdAt.toIso8601String(),
  };
}

// Document Chunk
class DocumentChunk {
  final String id;
  final String documentId;
  final String userId;
  final String content;
  final List<double>? embedding;
  final Map<String, dynamic> metadata;

  DocumentChunk({
    required this.id,
    required this.documentId,
    required this.userId,
    required this.content,
    this.embedding,
    required this.metadata,
  });

  factory DocumentChunk.fromJson(Map<String, dynamic> json) {
    return DocumentChunk(
      id: json['id'] as String,
      documentId: json['document_id'] as String,
      userId: json['user_id'] as String,
      content: json['content'] as String,
      embedding: json['embedding'] != null
          ? List<double>.from(json['embedding'].map((e) => (e as num).toDouble()))
          : null,
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'document_id': documentId,
    'user_id': userId,
    'content': content,
    if (embedding != null) 'embedding': embedding,
    'metadata': metadata,
  };
}

// Flashcard Model
class Flashcard {
  final String id;
  final String userId;
  final String deckName;
  final String front;
  final String back;
  final int box;
  final DateTime nextReviewAt;
  final DateTime createdAt;

  Flashcard({
    required this.id,
    required this.userId,
    required this.deckName,
    required this.front,
    required this.back,
    required this.box,
    required this.nextReviewAt,
    required this.createdAt,
  });

  factory Flashcard.fromJson(Map<String, dynamic> json) {
    return Flashcard(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      deckName: json['deck_name'] as String? ?? 'General',
      front: json['front'] as String,
      back: json['back'] as String,
      box: json['box'] as int? ?? 1,
      nextReviewAt: json['next_review_at'] != null
          ? DateTime.parse(json['next_review_at'] as String)
          : DateTime.now(),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'deck_name': deckName,
    'front': front,
    'back': back,
    'box': box,
    'next_review_at': nextReviewAt.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
  };

  Flashcard copyWith({
    int? box,
    DateTime? nextReviewAt,
  }) {
    return Flashcard(
      id: id,
      userId: userId,
      deckName: deckName,
      front: front,
      back: back,
      box: box ?? this.box,
      nextReviewAt: nextReviewAt ?? this.nextReviewAt,
      createdAt: createdAt,
    );
  }
}

// Quiz Model
class Quiz {
  final String id;
  final String? courseId;
  final String? lessonId;
  final String title;
  final String? description;
  final String difficulty;
  final List<QuizQuestion> questions;
  final String? createdBy;
  final DateTime createdAt;

  Quiz({
    required this.id,
    this.courseId,
    this.lessonId,
    required this.title,
    this.description,
    required this.difficulty,
    required this.questions,
    this.createdBy,
    required this.createdAt,
  });

  factory Quiz.fromJson(Map<String, dynamic> json) {
    var list = json['questions'] as List? ?? [];
    List<QuizQuestion> questionList = list.map((i) => QuizQuestion.fromJson(Map<String, dynamic>.from(i as Map))).toList();

    return Quiz(
      id: json['id'] as String,
      courseId: json['course_id'] as String?,
      lessonId: json['lesson_id'] as String?,
      title: json['title'] as String? ?? 'AI Quiz',
      description: json['description'] as String?,
      difficulty: json['difficulty'] as String? ?? 'Medium',
      questions: questionList,
      createdBy: json['created_by'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'course_id': courseId,
    'lesson_id': lessonId,
    'title': title,
    'description': description,
    'difficulty': difficulty,
    'questions': questions.map((q) => q.toJson()).toList(),
    'created_by': createdBy,
    'created_at': createdAt.toIso8601String(),
  };
}

// Quiz Question Helper
class QuizQuestion {
  final String id;
  final String type; // MCQ, TF, Fill, Desc
  final String question;
  final List<String> options; // empty for Fill/Desc
  final String correctAnswer;
  final String explanation;

  QuizQuestion({
    required this.id,
    required this.type,
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    return QuizQuestion(
      id: json['id'] as String? ?? const Uuid().v4(),
      type: json['type'] as String? ?? 'MCQ',
      question: json['question'] as String? ?? '',
      options: List<String>.from(json['options'] ?? []),
      correctAnswer: json['correct'] as String? ?? (json['correct_answer'] as String? ?? ''),
      explanation: json['explanation'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'question': question,
    'options': options,
    'correct': correctAnswer,
    'explanation': explanation,
  };
}

// Quiz Attempt
class QuizAttempt {
  final String id;
  final String userId;
  final String quizId;
  final int score;
  final int totalQuestions;
  final Map<String, String> answers;
  final DateTime completedAt;

  QuizAttempt({
    required this.id,
    required this.userId,
    required this.quizId,
    required this.score,
    required this.totalQuestions,
    required this.answers,
    required this.completedAt,
  });

  factory QuizAttempt.fromJson(Map<String, dynamic> json) {
    return QuizAttempt(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      quizId: json['quiz_id'] as String,
      score: json['score'] as int? ?? 0,
      totalQuestions: json['total_questions'] as int? ?? 0,
      answers: Map<String, String>.from(json['answers'] ?? {}),
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'quiz_id': quizId,
    'score': score,
    'total_questions': totalQuestions,
    'answers': answers,
    'completed_at': completedAt.toIso8601String(),
  };
}

// Study Plan Model
class StudyPlan {
  final String id;
  final String userId;
  final String title;
  final List<String> subjects;
  final DateTime? examDate;
  final double availableHoursPerDay;
  final List<dynamic> dailySchedule;
  final List<dynamic> weeklySchedule;

  StudyPlan({
    required this.id,
    required this.userId,
    required this.title,
    required this.subjects,
    this.examDate,
    required this.availableHoursPerDay,
    required this.dailySchedule,
    required this.weeklySchedule,
  });

  factory StudyPlan.fromJson(Map<String, dynamic> json) {
    return StudyPlan(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String? ?? 'General Plan',
      subjects: List<String>.from(json['subjects'] ?? []),
      examDate: json['exam_date'] != null ? DateTime.parse(json['exam_date'] as String) : null,
      availableHoursPerDay: (json['available_hours_per_day'] as num? ?? 2.0).toDouble(),
      dailySchedule: json['daily_schedule'] as List? ?? [],
      weeklySchedule: json['weekly_schedule'] as List? ?? [],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'subjects': subjects,
    if (examDate != null) 'exam_date': examDate!.toIso8601String(),
    'available_hours_per_day': availableHoursPerDay,
    'daily_schedule': dailySchedule,
    'weekly_schedule': weeklySchedule,
  };
}

// Study Session
class StudySession {
  final String id;
  final String userId;
  final String subject;
  final int durationMinutes;
  final DateTime completedAt;

  StudySession({
    required this.id,
    required this.userId,
    required this.subject,
    required this.durationMinutes,
    required this.completedAt,
  });

  factory StudySession.fromJson(Map<String, dynamic> json) {
    return StudySession(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      subject: json['subject'] as String? ?? 'General',
      durationMinutes: json['duration_minutes'] as int? ?? 0,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'subject': subject,
    'duration_minutes': durationMinutes,
    'completed_at': completedAt.toIso8601String(),
  };
}

// Leaderboard Row
class LeaderboardRow {
  final String userId;
  final String username;
  final String? avatarUrl;
  final int level;
  final int xp;

  LeaderboardRow({
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.level,
    required this.xp,
  });

  factory LeaderboardRow.fromJson(Map<String, dynamic> json) {
    return LeaderboardRow(
      userId: json['user_id'] as String,
      username: json['username'] as String? ?? 'Student',
      avatarUrl: (json['avatar_url'] as String?)?.replaceAll('bottts/svg', 'bottts/png'),
      level: json['level'] as int? ?? 1,
      xp: json['xp'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'username': username,
    'avatar_url': avatarUrl,
    'level': level,
    'xp': xp,
  };
}

// Community Discussion
class Discussion {
  final String id;
  final String? courseId;
  final String userId;
  final String title;
  final String content;
  final DateTime createdAt;
  final String? userName; // Joined helper field
  final String? userAvatar; // Joined helper field

  Discussion({
    required this.id,
    this.courseId,
    required this.userId,
    required this.title,
    required this.content,
    required this.createdAt,
    this.userName,
    this.userAvatar,
  });

  factory Discussion.fromJson(Map<String, dynamic> json) {
    return Discussion(
      id: json['id'] as String,
      courseId: json['course_id'] as String?,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      userName: json['users']?['name'] as String?,
      userAvatar: (json['users']?['avatar_url'] as String?)?.replaceAll('bottts/svg', 'bottts/png'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'course_id': courseId,
    'user_id': userId,
    'title': title,
    'content': content,
    'created_at': createdAt.toIso8601String(),
  };
}

// Discussion Comment
class DiscussionComment {
  final String id;
  final String discussionId;
  final String userId;
  final String content;
  final DateTime createdAt;
  final String? userName; // Joined helper field
  final String? userAvatar; // Joined helper field

  DiscussionComment({
    required this.id,
    required this.discussionId,
    required this.userId,
    required this.content,
    required this.createdAt,
    this.userName,
    this.userAvatar,
  });

  factory DiscussionComment.fromJson(Map<String, dynamic> json) {
    return DiscussionComment(
      id: json['id'] as String,
      discussionId: json['discussion_id'] as String,
      userId: json['user_id'] as String,
      content: json['content'] as String,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      userName: json['users']?['name'] as String?,
      userAvatar: (json['users']?['avatar_url'] as String?)?.replaceAll('bottts/svg', 'bottts/png'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'discussion_id': discussionId,
    'user_id': userId,
    'content': content,
    'created_at': createdAt.toIso8601String(),
  };
}

// App Notification
class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String message;
  final String type; // reminder, achievement, system, recommendation
  final bool isRead;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String? ?? 'Notification',
      message: json['message'] as String? ?? '',
      type: json['type'] as String? ?? 'system',
      isRead: json['is_read'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'message': message,
    'type': type,
    'is_read': isRead,
    'created_at': createdAt.toIso8601String(),
  };
}
