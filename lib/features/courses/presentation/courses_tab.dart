import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/services/providers.dart';
import '../data/course_repository.dart';

class CoursesTab extends ConsumerStatefulWidget {
  const CoursesTab({super.key});

  @override
  ConsumerState<CoursesTab> createState() => _CoursesTabState();
}

class _CoursesTabState extends ConsumerState<CoursesTab> {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  bool _isBuildingCourse = false;
  List<Course>? _courses;
  bool _isLoadingCourses = true;

  final List<String> _categories = ['All', 'Custom AI Courses', 'Mobile Development', 'Artificial Intelligence', 'AI & Data Science'];

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    try {
      final repo = ref.read(courseRepositoryProvider);
      final courses = await repo.getCourses();
      if (mounted) {
        setState(() {
          _courses = courses;
          _isLoadingCourses = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingCourses = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final courseRepo = ref.watch(courseRepositoryProvider);

    return Stack(
      children: [
        Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => ref.read(mainScaffoldKeyProvider).currentState?.openDrawer(),
        ),
        title: const Text('My Courses', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome, color: AppTheme.primaryCyan),
            tooltip: 'Create Custom AI Course',
            onPressed: () => _showCourseBuilderDialog(context),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search subjects or concepts...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty 
                    ? IconButton(
                        icon: const Icon(Icons.clear), 
                        onPressed: () => setState(() => _searchQuery = ''))
                    : null,
              ),
            ),
          ),

          // Categories Filter Row
          SizedBox(
            height: 56,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final isSelected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = cat;
                      });
                    },
                    selectedColor: AppTheme.primaryIndigo.withValues(alpha: 0.25),
                    checkmarkColor: AppTheme.primaryCyan,
                    labelStyle: TextStyle(
                      color: isSelected ? AppTheme.primaryCyan : Colors.white60,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 8),

          // Course Grid / List
          Expanded(
            child: _isLoadingCourses
                ? const Center(child: CircularProgressIndicator())
                : _buildCoursesGrid(courseRepo),
          ),
        ],
      ),
    ),
    if (_isBuildingCourse)
      _buildLoadingOverlay(),
    ],
  );
}

  void _showDeleteConfirmation(BuildContext context, Course course) {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: AppTheme.darkSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
              SizedBox(width: 10),
              Text('Delete Course', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          content: Text(
            'Are you sure you want to delete "${course.title}"? This will permanently remove all lessons, study progress, and custom notes related to this course.',
            style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogCtx);
                _runCourseDeletion(course.id);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              child: const Text('Delete', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _runCourseDeletion(String courseId) async {
    final List<Course>? previousCourses = _courses != null ? List<Course>.from(_courses!) : null;

    try {
      final repo = ref.read(courseRepositoryProvider);
      
      // Optimistic UI update
      setState(() {
        _courses?.removeWhere((c) => c.id == courseId);
      });
      
      await repo.deleteCourse(courseId);

      _showSafeSnackBar('🗑️ Course successfully deleted.');
    } catch (e) {
      _showSafeSnackBar('Error deleting course: $e', isError: true);
      if (mounted) {
        setState(() {
          _courses = previousCourses;
        });
      }
    }
  }

  Widget _buildCoursesGrid(CourseRepository courseRepo) {
    final allCourses = _courses ?? [];
    
    // Filter list
    final courses = allCourses.where((c) {
      final catLower = c.category.trim().toLowerCase();
      final selectedLower = _selectedCategory.trim().toLowerCase();
      final matchesCat = _selectedCategory == 'All' ||
          catLower == selectedLower ||
          (selectedLower == 'custom ai courses' && catLower.contains('custom'));
      
      final matchesSearch = c.title.toLowerCase().contains(_searchQuery) ||
          (c.description?.toLowerCase().contains(_searchQuery) ?? false) ||
          c.category.toLowerCase().contains(_searchQuery);
      return matchesCat && matchesSearch;
    }).toList();

    if (courses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.find_in_page_outlined, size: 64, color: Colors.white30),
            const SizedBox(height: 16),
            const Text('No courses found.', style: TextStyle(color: Colors.white60)),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 380,
        mainAxisSpacing: 18,
        crossAxisSpacing: 18,
        childAspectRatio: 0.82,
      ),
      itemCount: courses.length,
      itemBuilder: (context, index) {
        final course = courses[index];
        
        return FutureBuilder<Enrollment?>(
          future: courseRepo.getEnrollment(course.id),
          builder: (context, enrollSnapshot) {
            final enrollment = enrollSnapshot.data;
            final isEnrolled = enrollment != null;
            final progress = enrollment?.progress ?? 0.0;

            return CourseCard(
              course: course,
              isEnrolled: isEnrolled,
              progress: progress,
              onEnroll: () async {
                await courseRepo.enrollInCourse(course.id);
                _loadCourses();
              },
              onDelete: () => _showDeleteConfirmation(context, course),
              onTap: () => context.go('/course/${course.id}'),
            );
          },
        );
      },
    );
  }

  void _showCourseBuilderDialog(BuildContext context) {
    final titleController = TextEditingController();
    final topicController = TextEditingController();
    String difficulty = 'Medium';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              backgroundColor: AppTheme.darkSurface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.auto_awesome, color: AppTheme.primaryCyan),
                  SizedBox(width: 10),
                  Text('AI Course Builder', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Describe what you want to learn, and our AI study agent will construct a complete multi-lesson syllabus and quiz catalog for you!',
                      style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Course Title',
                        hintText: 'e.g. Clean Architecture in Flutter',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: topicController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Detailed Topic / Outline',
                        hintText: 'e.g. Entities, Use Cases, Repositories, state flow with Riverpod, and dependency injection',
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Select Difficulty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white70)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: difficulty,
                      dropdownColor: AppTheme.darkSurfaceSecondary,
                      items: ['Easy', 'Medium', 'Hard'].map((diff) {
                        return DropdownMenuItem(
                          value: diff,
                          child: Text(diff),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() {
                            difficulty = val;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
                ),
                ElevatedButton(
                  onPressed: () {
                    final title = titleController.text.trim();
                    final topic = topicController.text.trim();

                    if (title.isEmpty || topic.isEmpty) {
                      _showSafeSnackBar('Please enter a title and topic details.', isError: true);
                      return;
                    }

                    Navigator.pop(context); // Close inputs dialog
                    _runCourseGeneration(title, topic, difficulty);
                  },
                  child: const Text('Build Course'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _runCourseGeneration(String title, String topic, String difficulty) async {
    setState(() {
      _isBuildingCourse = true;
    });

    try {
      final repo = ref.read(courseRepositoryProvider);
      final newCourse = await repo.generateCustomCourse(
        title: title,
        topic: topic,
        difficulty: difficulty,
      );

      debugPrint('Generated custom course: ID=${newCourse.id}, Category=${newCourse.category}');
      final updated = await repo.getCourses();
      debugPrint('Total courses fetched: ${updated.length}');
      for (var c in updated) {
        debugPrint('Course in list: Title=${c.title}, Category=${c.category}');
      }

      _showSafeSnackBar('🎉 Custom course "${newCourse.title}" successfully created!');
      if (mounted) {
        setState(() {
          _courses = updated;
          _isBuildingCourse = false;
          _selectedCategory = 'Custom AI Courses';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isBuildingCourse = false;
        });
      }
      _showSafeSnackBar('Error generating course: $e', isError: true);
    }
  }

  Widget _buildLoadingOverlay() {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        color: Colors.black.withValues(alpha: 0.7),
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppTheme.darkSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white10),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppTheme.primaryCyan),
                SizedBox(height: 24),
                Text(
                  'Generating AI Course...',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                ),
                SizedBox(height: 8),
                Text(
                  'Our Study Planner is outlining chapters, drafting lesson texts, and composing quizzes. Please wait...',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.4, fontWeight: FontWeight.normal),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSafeSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.redAccent : null,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      debugPrint('Failed to show snackbar: $e');
    }
  }
}

class CourseCard extends StatefulWidget {
  final Course course;
  final bool isEnrolled;
  final double progress;
  final VoidCallback onEnroll;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const CourseCard({
    super.key,
    required this.course,
    required this.isEnrolled,
    required this.progress,
    required this.onEnroll,
    required this.onDelete,
    required this.onTap,
  });

  @override
  State<CourseCard> createState() => _CourseCardState();
}

class _CourseCardState extends State<CourseCard> {
  bool _isHovered = false;

  String _getCoursePlaceholderImage(String title) {
    final t = title.toLowerCase();
    if (t.contains('flutter') || t.contains('dart') || t.contains('mobile') || t.contains('ios') || t.contains('android')) {
      return 'https://images.unsplash.com/photo-1551288049-bebda4e38f71?w=600'; // Code screen
    }
    if (t.contains('python') || t.contains('algorithm') || t.contains('code') || t.contains('programming') || t.contains('java') || t.contains('rust')) {
      return 'https://images.unsplash.com/photo-1542831371-29b0f74f9713?w=600'; // Dark code neon
    }
    if (t.contains('ai') || t.contains('agent') || t.contains('robot') || t.contains('intelligence') || t.contains('neural') || t.contains('deep learning') || t.contains('groq')) {
      return 'https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?w=600'; // Neon abstract neural
    }
    if (t.contains('rag') || t.contains('vector') || t.contains('database') || t.contains('data') || t.contains('sql') || t.contains('postgres') || t.contains('semantic')) {
      return 'https://images.unsplash.com/photo-1504384308090-c894fdcc538d?w=600'; // Server stacks blue neon
    }
    if (t.contains('design') || t.contains('ui') || t.contains('ux') || t.contains('figma') || t.contains('frontend') || t.contains('css') || t.contains('html')) {
      return 'https://images.unsplash.com/photo-1507238691740-187a5b1d37b8?w=600'; // Design UI neon desk
    }
    // Default abstract tech neon image
    return 'https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?w=600';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final String courseImage;
    final imgUrl = widget.course.imageUrl;
    if (imgUrl == null || imgUrl.contains('photo-1516321318423-f06f85e504b3')) {
      courseImage = _getCoursePlaceholderImage(widget.course.title);
    } else {
      courseImage = imgUrl;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        transform: Matrix4.identity()..translate(0, _isHovered ? -6 : 0),
        decoration: BoxDecoration(
          color: isDark 
              ? Colors.white.withValues(alpha: _isHovered ? 0.05 : 0.03)
              : Colors.black.withValues(alpha: _isHovered ? 0.05 : 0.03),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isHovered 
                ? AppTheme.primaryCyan.withValues(alpha: 0.5) 
                : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.08)),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: _isHovered 
                  ? AppTheme.primaryCyan.withValues(alpha: 0.15) 
                  : Colors.black.withValues(alpha: 0.1),
              blurRadius: _isHovered ? 16 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cover Image stack
            Expanded(
              flex: 11,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: InkWell(
                      onTap: widget.onTap,
                      child: Image.network(
                        courseImage,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05),
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryCyan),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: isDark ? AppTheme.darkSurfaceSecondary : AppTheme.lightSurfaceSecondary,
                            child: const Icon(Icons.school, size: 40, color: Colors.white30),
                          );
                        },
                      ),
                    ),
                  ),
                  // Gradient Overlay
                  IgnorePointer(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.transparent, Colors.black87],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                  // Difficulty tag
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryIndigo.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            widget.course.difficulty,
                            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Delete Button
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Tooltip(
                      message: 'Delete Course',
                      child: InkWell(
                        onTap: widget.onDelete,
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _isHovered 
                                ? Colors.redAccent.withValues(alpha: 0.9)
                                : Colors.black.withValues(alpha: 0.4),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _isHovered ? Colors.redAccent : Colors.white.withValues(alpha: 0.15),
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            Icons.delete_outline,
                            size: 16,
                            color: _isHovered ? Colors.white : Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Text Content details
            Expanded(
              flex: 12,
              child: InkWell(
                onTap: widget.onTap,
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.course.category,
                        style: const TextStyle(color: AppTheme.primaryCyan, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.course.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, height: 1.2),
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: Text(
                          widget.course.description ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isDark ? Colors.white60 : Colors.black54, 
                            fontSize: 11,
                            height: 1.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Enrollment CTA or Progress
                      if (widget.isEnrolled) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Progress: ${widget.progress.toInt()}%',
                              style: TextStyle(
                                fontSize: 10, 
                                color: isDark ? Colors.white54 : Colors.black54, 
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              widget.progress >= 100 ? 'Completed' : 'Resume',
                              style: const TextStyle(
                                fontSize: 10, 
                                color: AppTheme.accentEmerald, 
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: widget.progress / 100.0,
                          backgroundColor: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.1),
                          valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryCyan),
                          borderRadius: BorderRadius.circular(4),
                          minHeight: 5,
                        ),
                      ] else ...[
                        ElevatedButton(
                          onPressed: widget.onEnroll,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(36),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Enroll', style: TextStyle(fontSize: 12)),
                        ),
                      ]
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

