import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/services/providers.dart';

class DiscussionCommentsScreen extends ConsumerStatefulWidget {
  final String discussionId;

  const DiscussionCommentsScreen({
    super.key,
    required this.discussionId,
  });

  @override
  ConsumerState<DiscussionCommentsScreen> createState() => _DiscussionCommentsScreenState();
}

class _DiscussionCommentsScreenState extends ConsumerState<DiscussionCommentsScreen> {
  final _commentController = TextEditingController();
  List<DiscussionComment> _comments = [];
  bool _loading = true;
  Discussion? _discussion;

  @override
  void initState() {
    super.initState();
    _loadDiscussionAndComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _loadDiscussionAndComments() async {
    final communityRepo = ref.read(communityRepositoryProvider);
    
    // Fetch discussion thread context
    final threads = await communityRepo.getDiscussions();
    final thread = threads.firstWhere((element) => element.id == widget.discussionId);
    
    // Fetch comments
    final list = await communityRepo.getComments(widget.discussionId);

    setState(() {
      _discussion = thread;
      _comments = list;
      _loading = false;
    });
  }

  void _postComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    _commentController.clear();
    final communityRepo = ref.read(communityRepositoryProvider);
    final comment = await communityRepo.addComment(widget.discussionId, text);

    setState(() {
      _comments.add(comment);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Discussion Thread', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Original thread question post
          if (_discussion != null)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFF0F172A),
                border: Border(bottom: BorderSide(color: Colors.white10)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundImage: NetworkImage(_discussion!.userAvatar ?? 'https://api.dicebear.com/7.x/bottts/png?seed=learnflow'),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _discussion!.userName ?? 'Student',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _discussion!.title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _discussion!.content,
                    style: const TextStyle(color: Colors.white60, fontSize: 13, height: 1.4),
                  ),
                ],
              ),
            ),

          // Replies Feed list
          Expanded(
            child: _comments.isEmpty
                ? const Center(
                    child: Text('No replies yet. Be the first to answer!', style: TextStyle(color: Colors.white38, fontSize: 13)),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _comments.length,
                    itemBuilder: (context, index) {
                      final comment = _comments[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundImage: NetworkImage(comment.userAvatar ?? 'https://api.dicebear.com/7.x/bottts/png?seed=learnflow'),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.darkSurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.03)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      comment.userName ?? 'User',
                                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.primaryCyan),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      comment.content,
                                      style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12, height: 1.4),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // Reply composer text field
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.darkBg,
              border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.05))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: const InputDecoration(
                      hintText: 'Post a helpful reply...',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    onSubmitted: (_) => _postComment(),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: AppTheme.primaryCyan,
                  radius: 20,
                  child: IconButton(
                    icon: const Icon(Icons.reply, color: Colors.white, size: 16),
                    onPressed: _postComment,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
