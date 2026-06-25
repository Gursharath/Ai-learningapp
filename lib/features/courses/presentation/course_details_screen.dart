import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/services/providers.dart';

class CourseDetailsScreen extends ConsumerStatefulWidget {
  final String courseId;

  const CourseDetailsScreen({
    super.key,
    required this.courseId,
  });

  @override
  ConsumerState<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends ConsumerState<CourseDetailsScreen> {
  @override
  Widget build(BuildContext context) {
    final courseRepo = ref.watch(courseRepositoryProvider);

    return FutureBuilder<Course?>(
      future: courseRepo.getCourses().then((list) => list.firstWhere(
        (c) => c.id == widget.courseId,
        orElse: () => list.first,
      )),
      builder: (context, courseSnapshot) {
        if (!courseSnapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        
        final course = courseSnapshot.data!;

        return Scaffold(
          body: FutureBuilder<List<Lesson>>(
            future: courseRepo.getLessons(widget.courseId),
            builder: (context, lessonsSnapshot) {
              final lessons = lessonsSnapshot.data ?? [];

              return FutureBuilder<Enrollment?>(
                future: courseRepo.getEnrollment(widget.courseId),
                builder: (context, enrollSnapshot) {
                  final enrollment = enrollSnapshot.data;
                  final isEnrolled = enrollment != null;
                  final progress = enrollment?.progress ?? 0.0;

                  // Group lessons by moduleName
                  final Map<String, List<Lesson>> modules = {};
                  for (var lesson in lessons) {
                    modules.putIfAbsent(lesson.moduleName, () => []).add(lesson);
                  }

                  return CustomScrollView(
                    slivers: [
                      // Sliver App Bar with parallax background image
                      SliverAppBar(
                        expandedHeight: 220.0,
                        floating: false,
                        pinned: true,
                        backgroundColor: AppTheme.darkBg,
                        flexibleSpace: FlexibleSpaceBar(
                          titlePadding: const EdgeInsets.only(left: 48, bottom: 16, right: 16),
                          title: Text(
                            course.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.white,
                              shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          background: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                course.imageUrl ?? 'https://images.unsplash.com/photo-1516321318423-f06f85e504b3?w=500',
                                fit: BoxFit.cover,
                              ),
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Colors.black54, Colors.black87],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Enrollment summary banner
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                course.category,
                                style: const TextStyle(color: AppTheme.primaryCyan, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                course.description ?? 'No description provided.',
                                style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                              ),
                              const SizedBox(height: 20),

                              if (isEnrolled) ...[
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Course Progress: ${progress.toInt()}%',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                    Text(
                                      '${lessons.length} Lessons',
                                      style: const TextStyle(color: Colors.white60, fontSize: 13),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                LinearProgressIndicator(
                                  value: progress / 100.0,
                                  minHeight: 8,
                                  borderRadius: BorderRadius.circular(4),
                                  backgroundColor: Colors.white10,
                                  valueColor: const AlwaysStoppedAnimation(AppTheme.primaryCyan),
                                ),
                              ] else ...[
                                ElevatedButton(
                                  onPressed: () async {
                                    await courseRepo.enrollInCourse(course.id);
                                    setState(() {});
                                  },
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(48),
                                  ),
                                  child: const Text('Enroll & Begin studying'),
                                ),
                              ],
                              
                              const SizedBox(height: 24),
                              const Divider(color: Colors.white10),
                              const SizedBox(height: 12),
                              
                              Text(
                                'Course Syllabus',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Module expansion sections
                      if (modules.isEmpty)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Center(
                              child: Text('Syllabus is currently being generated by the Quiz & Planner agents...', style: TextStyle(color: Colors.white38)),
                            ),
                          ),
                        )
                      else
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final moduleName = modules.keys.elementAt(index);
                              final moduleLessons = modules[moduleName]!;

                              return ExpansionTile(
                                title: Text(
                                  moduleName,
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                initiallyExpanded: true,
                                children: moduleLessons.map((lesson) {
                                  return ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                                    leading: const CircleAvatar(
                                      backgroundColor: Colors.white10,
                                      radius: 16,
                                      child: Icon(Icons.play_arrow, size: 16, color: AppTheme.primaryCyan),
                                    ),
                                    title: Text(
                                      lesson.title,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                    trailing: isEnrolled 
                                        ? const Icon(Icons.chevron_right, size: 18, color: Colors.white30)
                                        : const Icon(Icons.lock_outline, size: 18, color: Colors.white30),
                                    onTap: () {
                                      if (isEnrolled) {
                                        context.go('/lesson/${course.id}/${lesson.id}');
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Please enroll in the course to access lessons.')),
                                        );
                                      }
                                    },
                                  );
                                }).toList(),
                              );
                            },
                            childCount: modules.keys.length,
                          ),
                        ),
                      
                      const SliverToBoxAdapter(child: SizedBox(height: 48)),
                    ],
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
