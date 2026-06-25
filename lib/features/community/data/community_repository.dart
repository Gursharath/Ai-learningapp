import 'package:flutter/foundation.dart';
import '../../../core/models/models.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/storage_service.dart';
import 'package:uuid/uuid.dart';

class CommunityRepository {
  final SupabaseService _supabaseService;
  final StorageService _storageService;

  CommunityRepository({
    SupabaseService? supabaseService,
    StorageService? storageService,
  })  : _supabaseService = supabaseService ?? SupabaseService(),
        _storageService = storageService ?? StorageService();

  Future<List<Discussion>> getDiscussions() async {
    if (_supabaseService.useMockMode) {
      final cached = _storageService.coursesBox.get('all_discussions');
      if (cached == null) {
        final seed = [
          Discussion(
            id: 'disc-1',
            userId: 'mock-user-123',
            title: 'How does pgvector indexes work?',
            content: 'I am trying to speed up my semantic searches. Should I use HNSW or IVFFlat? What is the standard practice in 2026?',
            createdAt: DateTime.now().subtract(const Duration(hours: 4)),
            userName: 'Sarah AI-Student',
            userAvatar: 'https://api.dicebear.com/7.x/bottts/png?seed=Sarah',
          ),
          Discussion(
            id: 'disc-2',
            userId: 'mock-user-123',
            title: 'Struggling with Spaced Repetition box calculations',
            content: 'How do you structure the next review schedules? Is a box-dependent duration array the best option or is a custom formula like SM2 better?',
            createdAt: DateTime.now().subtract(const Duration(days: 1)),
            userName: 'Marcus Code',
            userAvatar: 'https://api.dicebear.com/7.x/bottts/png?seed=Marcus',
          ),
        ];
        await _storageService.coursesBox.put('all_discussions', seed.map((d) => d.toJson()).toList());
        return seed;
      }
      final list = List<dynamic>.from(cached);
      return list.map((e) => Discussion.fromJson(Map<String, dynamic>.from(e))).toList();
    }

    try {
      final response = await _supabaseService.client
          .from('discussions')
          .select('*, users(name, avatar_url)')
          .order('created_at', ascending: false);

      final List<dynamic> data = response;
      return data.map((e) => Discussion.fromJson(e)).toList();
    } catch (e) {
      debugPrint('Error getting discussions: $e');
      final cached = _storageService.coursesBox.get('all_discussions');
      if (cached != null) {
        final list = List<dynamic>.from(cached);
        return list.map((e) => Discussion.fromJson(Map<String, dynamic>.from(e))).toList();
      }
      return [];
    }
  }

  Future<Discussion> createDiscussion(String title, String content, {String? courseId}) async {
    final userId = _supabaseService.currentUserId ?? 'mock-user-123';
    final id = const Uuid().v4();

    final disc = Discussion(
      id: id,
      courseId: courseId,
      userId: userId,
      title: title,
      content: content,
      createdAt: DateTime.now(),
      userName: 'You',
      userAvatar: 'https://api.dicebear.com/7.x/bottts/png?seed=You',
    );

    if (_supabaseService.useMockMode) {
      final list = await getDiscussions();
      list.insert(0, disc);
      await _storageService.coursesBox.put('all_discussions', list.map((e) => e.toJson()).toList());
      return disc;
    }

    final response = await _supabaseService.client.from('discussions').insert({
      'id': id,
      'user_id': userId,
      'course_id': courseId,
      'title': title,
      'content': content,
      'created_at': DateTime.now().toIso8601String(),
    }).select('*, users(name, avatar_url)').single();

    return Discussion.fromJson(response);
  }

  Future<List<DiscussionComment>> getComments(String discussionId) async {
    if (_supabaseService.useMockMode) {
      final cached = _storageService.coursesBox.get('comments_$discussionId');
      if (cached == null) {
        final seed = [
          DiscussionComment(
            id: 'c-1',
            discussionId: discussionId,
            userId: 'mock-user-123',
            content: 'HNSW is generally preferred in pgvector now! It has a much higher recall for semantic queries though it takes longer to construct the index.',
            createdAt: DateTime.now().subtract(const Duration(hours: 2)),
            userName: 'Expert Dev',
            userAvatar: 'https://api.dicebear.com/7.x/bottts/png?seed=Expert',
          )
        ];
        await _storageService.coursesBox.put('comments_$discussionId', seed.map((e) => e.toJson()).toList());
        return seed;
      }
      final list = List<dynamic>.from(cached);
      return list.map((e) => DiscussionComment.fromJson(Map<String, dynamic>.from(e))).toList();
    }

    try {
      final response = await _supabaseService.client
          .from('comments')
          .select('*, users(name, avatar_url)')
          .eq('discussion_id', discussionId)
          .order('created_at');

      final List<dynamic> data = response;
      return data.map((e) => DiscussionComment.fromJson(e)).toList();
    } catch (e) {
      debugPrint('Error getting comments: $e');
      final cached = _storageService.coursesBox.get('comments_$discussionId');
      if (cached != null) {
        final list = List<dynamic>.from(cached);
        return list.map((e) => DiscussionComment.fromJson(Map<String, dynamic>.from(e))).toList();
      }
      return [];
    }
  }

  Future<DiscussionComment> addComment(String discussionId, String content) async {
    final userId = _supabaseService.currentUserId ?? 'mock-user-123';
    final id = const Uuid().v4();

    final comment = DiscussionComment(
      id: id,
      discussionId: discussionId,
      userId: userId,
      content: content,
      createdAt: DateTime.now(),
      userName: 'You',
      userAvatar: 'https://api.dicebear.com/7.x/bottts/png?seed=You',
    );

    if (_supabaseService.useMockMode) {
      final list = await getComments(discussionId);
      list.add(comment);
      await _storageService.coursesBox.put('comments_$discussionId', list.map((e) => e.toJson()).toList());
      return comment;
    }

    final response = await _supabaseService.client.from('comments').insert({
      'id': id,
      'discussion_id': discussionId,
      'user_id': userId,
      'content': content,
      'created_at': DateTime.now().toIso8601String(),
    }).select('*, users(name, avatar_url)').single();

    return DiscussionComment.fromJson(response);
  }
}
