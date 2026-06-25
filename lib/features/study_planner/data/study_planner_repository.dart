import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/constants.dart';
import '../../../core/services/groq_service.dart';
import '../../../core/services/storage_service.dart';

class StudyPlannerRepository {
  final StorageService _storage;
  final GroqService _groq;

  StudyPlannerRepository({
    StorageService? storageService,
    GroqService? groqService,
  })  : _storage = storageService ?? StorageService(),
        _groq = groqService ?? GroqService();

  Box get _studyBox => _storage.studyBox;

  // ── Study Sessions ──

  Future<List<Map<String, dynamic>>> getStudySessions() async {
    final raw = _studyBox.get('study_sessions', defaultValue: <dynamic>[]) as List;
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
      ..sort((a, b) => DateTime.parse(b['completed_at'] as String)
          .compareTo(DateTime.parse(a['completed_at'] as String)));
  }

  Future<void> logStudySession({
    required String subject,
    required int durationMinutes,
  }) async {
    final sessions = await getStudySessions();
    sessions.insert(0, {
      'id': const Uuid().v4(),
      'subject': subject,
      'duration_minutes': durationMinutes,
      'completed_at': DateTime.now().toIso8601String(),
    });
    await _studyBox.put('study_sessions', sessions);
  }

  Future<void> clearSessions() async {
    await _studyBox.put('study_sessions', <dynamic>[]);
  }

  // ── Study Goals ──

  Future<Map<String, dynamic>?> getStudyGoal() async {
    final raw = _studyBox.get('study_goal');
    if (raw == null) return null;
    return Map<String, dynamic>.from(raw as Map);
  }

  Future<void> setStudyGoal({
    required String title,
    required DateTime? examDate,
    required double dailyHours,
    required List<String> subjects,
  }) async {
    await _studyBox.put('study_goal', {
      'title': title,
      'exam_date': examDate?.toIso8601String(),
      'daily_hours': dailyHours,
      'subjects': subjects,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ── Pomodoro State ──

  Future<Map<String, dynamic>> getPomodoroStats() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final raw = _studyBox.get('pomodoro_$today');
    if (raw == null) {
      return {'completed': 0, 'total_minutes': 0};
    }
    return Map<String, dynamic>.from(raw as Map);
  }

  Future<void> completePomodoroSession(int minutes) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final stats = await getPomodoroStats();
    stats['completed'] = (stats['completed'] as int? ?? 0) + 1;
    stats['total_minutes'] = (stats['total_minutes'] as int? ?? 0) + minutes;
    await _studyBox.put('pomodoro_$today', stats);
  }

  // ── Weekly Summary ──

  Future<Map<String, double>> getWeeklyStudyTime() async {
    final sessions = await getStudySessions();
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));

    final Map<String, double> weekMap = {
      'Mon': 0, 'Tue': 0, 'Wed': 0, 'Thu': 0, 'Fri': 0, 'Sat': 0, 'Sun': 0,
    };
    final dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    for (var session in sessions) {
      final dt = DateTime.parse(session['completed_at'] as String);
      if (dt.isAfter(weekStart.subtract(const Duration(days: 1)))) {
        final dayIdx = dt.weekday - 1;
        if (dayIdx >= 0 && dayIdx < 7) {
          weekMap[dayLabels[dayIdx]] =
              (weekMap[dayLabels[dayIdx]] ?? 0) +
                  (session['duration_minutes'] as int) / 60.0;
        }
      }
    }
    return weekMap;
  }

  Future<double> getTotalStudyHoursThisWeek() async {
    final weekly = await getWeeklyStudyTime();
    return weekly.values.fold<double>(0.0, (sum, val) => sum + val);
  }

  // ── AI Schedule Generator ──

  Future<String> generateAISchedule({
    required List<String> subjects,
    required double dailyHours,
    DateTime? examDate,
  }) async {
    final daysUntilExam = examDate != null
        ? examDate.difference(DateTime.now()).inDays
        : null;

    final prompt = '''
You are a Study Planner AI. Generate a detailed, practical weekly study schedule.

Student Details:
- Subjects: ${subjects.join(', ')}
- Available Study Hours Per Day: ${dailyHours.toStringAsFixed(1)}
${daysUntilExam != null ? '- Days Until Exam: $daysUntilExam' : '- No exam deadline set'}

Create a markdown-formatted weekly schedule with:
1. **Daily Time Blocks** with specific subjects and activities (reading, practice, revision)
2. **Priority subjects** weighted by complexity
3. **Built-in breaks** using the Pomodoro technique (25 min work / 5 min rest)
4. **Weekend review sessions** for spaced repetition

Keep the schedule realistic and motivating. Use emojis for visual clarity.
''';

    return _groq.getChatCompletion([
      {'role': 'system', 'content': prompt},
      {'role': 'user', 'content': 'Generate my study schedule now.'},
    ]);
  }
}
