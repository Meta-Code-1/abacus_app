import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../models/course.dart';
import '../models/quiz.dart';
import 'quiz_screen.dart';
import 'exam_results_screen.dart';
import '../widgets/course_icon_widget.dart';

class ExamScreen extends StatefulWidget {
  const ExamScreen({super.key});

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  final ApiService _apiService = ApiService();
  List<CourseModel> _courses = [];
  List<QuizModel> _examQuizzes = [];
  Set<int> _takenQuizIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _courses = _defaultCourses(); // Render default courses immediately!
    _fetchCoursesAndExams();
  }

  Future<void> _fetchCoursesAndExams() async {
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final userId = auth.currentUser?.id;

      final coursesFuture = _apiService.getCourses();
      final examsFuture = _apiService.getQuizzes(type: 'exam');
      final attemptsFuture = userId != null
          ? _apiService.getUserAttempts(userId)
          : Future.value(<dynamic>[]);

      final results = await Future.wait([coursesFuture, examsFuture, attemptsFuture]);
      final coursesList = results[0] as List<CourseModel>;
      final examsList = results[1] as List<QuizModel>;
      final List attemptsList = results[2];

      final takenIds = attemptsList
          .where((a) => (a['quiz_type'] ?? 'practice') == 'exam')
          .map<int>((a) => a['quiz_id'])
          .toSet();

      if (mounted) {
        setState(() {
          _courses = coursesList.isNotEmpty ? coursesList : _defaultCourses();
          _examQuizzes = examsList;
          _takenQuizIds = takenIds;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _courses = _defaultCourses();
          _isLoading = false;
        });
      }
    }
  }

  List<CourseModel> _defaultCourses() {
    return [
      CourseModel(id: 1, name: 'Abacus', description: 'Abacus speed arithmetic', iconName: 'abacus'),
      CourseModel(id: 2, name: 'Vedic Maths', description: 'Vedic fast multiplication', iconName: 'vedic_maths'),
      CourseModel(id: 3, name: 'Chess', description: 'Chess tactics & strategy', iconName: 'chess'),
      CourseModel(id: 4, name: 'Rubik\'s Cube', description: 'Rubik\'s cube algorithms', iconName: 'rubiks_cube'),
    ];
  }

  QuizModel? _findExamForCourse(CourseModel course) {
    if (_examQuizzes.isEmpty) return null;

    // 1. Try matching active exam by courseId
    final activeById = _examQuizzes.where((q) => q.courseId == course.id && q.isActive).toList();
    if (activeById.isNotEmpty) return activeById.first;

    // 2. Try matching any exam by courseId
    final anyById = _examQuizzes.where((q) => q.courseId == course.id).toList();
    if (anyById.isNotEmpty) return anyById.first;

    // 3. Try matching active exam by course name or title substring
    final cName = course.name.toLowerCase().trim();
    final activeByName = _examQuizzes.where((q) {
      final qTitle = q.title.toLowerCase();
      final qCourse = q.courseName.toLowerCase();
      return (qCourse.contains(cName) || qTitle.contains(cName) || cName.contains(qCourse)) && q.isActive;
    }).toList();
    if (activeByName.isNotEmpty) return activeByName.first;

    // 4. Try matching any exam by course name or title substring
    final anyByName = _examQuizzes.where((q) {
      final qTitle = q.title.toLowerCase();
      final qCourse = q.courseName.toLowerCase();
      return qCourse.contains(cName) || qTitle.contains(cName) || cName.contains(qCourse);
    }).toList();
    if (anyByName.isNotEmpty) return anyByName.first;

    return null;
  }

  String _getImageForCourse(CourseModel course, int index) {
    final name = course.name.toLowerCase();
    final icon = course.iconName.toLowerCase();
    if (name.contains('abacus') || icon.contains('abacus')) return 'assets/images/41.png';
    if (name.contains('vedic') || name.contains('speed') || icon.contains('vedic')) return 'assets/images/42.png';
    if (name.contains('chess') || name.contains('mock') || icon.contains('chess')) return 'assets/images/43.png';
    if (name.contains('rubik') || name.contains('championship') || icon.contains('rubik')) return 'assets/images/44.png';
    
    final fallbacks = ['assets/images/41.png', 'assets/images/42.png', 'assets/images/43.png', 'assets/images/44.png'];
    return fallbacks[index % fallbacks.length];
  }

  Color _getBgColor(int index) {
    const colors = [
      Color(0xFFE6F0FF), // Soft Blue
      Color(0xFFE2F8E5), // Soft Green
      Color(0xFFF5EBFB), // Soft Purple
      Color(0xFFFDF8E2), // Soft Yellow/Amber
    ];
    return colors[index % colors.length];
  }

  Color _getBtnColor(int index) {
    const colors = [
      Color(0xFF0052FF), // Vivid Blue
      Color(0xFF00A859), // Emerald Green
      Color(0xFF7C25D3), // Vivid Purple
      Color(0xFFF5A623), // Amber/Yellow
    ];
    return colors[index % colors.length];
  }

  void _startExam(QuizModel? quiz, String courseName) {
    if (quiz == null || quiz.id == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No exam available for $courseName at the moment.')),
      );
      return;
    }

    if (_takenQuizIds.contains(quiz.id)) {
      if (quiz.isResultsPublished) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ExamResultsScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('You have already submitted the $courseName exam. Re-taking exams is not allowed.'),
            backgroundColor: Colors.amber.shade900,
          ),
        );
      }
      return;
    }

    if (!quiz.isActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$courseName exam is currently non-active by the administrator.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => QuizScreen(quiz: quiz)),
    ).then((_) => _fetchCoursesAndExams());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF007AFF),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _fetchCoursesAndExams,
            color: const Color(0xFF007AFF),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  // 1. Box-like Solid Blue Header
                  Container(
                    width: double.infinity,
                    color: const Color(0xFF007AFF),
                    padding: const EdgeInsets.only(top: 55, left: 24, right: 24, bottom: 28),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text(
                              'Exam',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Explore our courses and\nstart your learning journey',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.all(4),
                          child: const Icon(
                            Icons.notifications_none_rounded,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 2. Main White Sheet with Rounded Top Corners
                  Container(
                    width: double.infinity,
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.of(context).size.height - 180,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // "Choose an exam" title with blue indicator bar below
                        Column(
                          children: [
                            const Text(
                              'Choose an exam',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF007AFF),
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: 44,
                              height: 3.5,
                              decoration: BoxDecoration(
                                color: const Color(0xFF007AFF),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // View Published Exam Results Action Banner Card
                        InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const ExamResultsScreen()),
                            );
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF007AFF), Color(0xFF00C6FF)],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF007AFF).withValues(alpha: 0.3),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 24),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: const [
                                      Text(
                                        'Published Exam Results',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'View official exam scores published by admin',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Dynamic Grid of Course Exam Cards
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _courses.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.72,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                          ),
                          itemBuilder: (context, index) {
                            final course = _courses[index];
                            final exam = _findExamForCourse(course);
                            final imageAsset = _getImageForCourse(course, index);
                            final cardBg = _getBgColor(index);
                            final btnColor = _getBtnColor(index);

                            return _buildCourseExamCard(
                              course: course,
                              exam: exam,
                              imageAsset: imageAsset,
                              cardBg: cardBg,
                              btnColor: btnColor,
                              onTap: () => _startExam(exam, course.name),
                            );
                          },
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Right Corner Loading Indicator (Non-blocking background loading)
          if (_isLoading)
            Positioned(
              bottom: 24,
              right: 24,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.8),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCourseExamCard({
    required CourseModel course,
    required QuizModel? exam,
    required String imageAsset,
    required Color cardBg,
    required Color btnColor,
    required VoidCallback onTap,
  }) {
    final bool isTaken = (exam != null && _takenQuizIds.contains(exam.id));
    final bool isActive = (exam != null && exam.id != 0 && exam.isActive);

    String btnText = 'Inactive';
    Color btnBg = Colors.grey.shade400;
    if (isTaken) {
      btnText = 'Submitted';
      btnBg = const Color(0xFF34C759); // Emerald green badge
    } else if (isActive) {
      btnText = 'Start Exam';
      btnBg = btnColor;
    }

    Widget cardContent = Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          // Course Illustration / Icon from Database
          Expanded(
            child: Center(
              child: CourseIconWidget(
                course: course,
                fallbackAsset: imageAsset,
                size: 90,
              ),
            ),
          ),
          const SizedBox(height: 6),

          // Course Title
          Text(
            course.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),

          // Action Button
          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: btnBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
                padding: EdgeInsets.zero,
              ),
              onPressed: onTap,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isTaken) ...[
                    const Icon(Icons.check_circle, color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    btnText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    // Apply Greyscale filter for Non-Active Exam!
    if (!isActive) {
      return ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0,      0,      0,      1, 0,
        ]),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: cardContent,
        ),
      );
    }

    return cardContent;
  }
}

class ExamHeaderWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 40);
    path.cubicTo(
      size.width * 0.35, size.height,
      size.width * 0.70, size.height - 70,
      size.width, size.height - 25,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class HeaderBlocksPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    
    final w = size.width;
    final h = size.height;
    final side = w * 0.44;

    canvas.drawRect(Rect.fromLTWH(w * 0.28, h * 0.05, side, side), paint);
    canvas.drawRect(Rect.fromLTWH(w * 0.02, h * 0.5, side, side), paint);
    canvas.drawRect(Rect.fromLTWH(w * 0.54, h * 0.5, side, side), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class HeaderMathPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final double w = size.width;
    final double h = size.height;

    // Draw 1+2=3
    final path1 = Path()
      ..moveTo(0.08 * w, 0.35 * h)
      ..lineTo(0.12 * w, 0.25 * h)
      ..lineTo(0.12 * w, 0.75 * h);
    canvas.drawPath(path1, paint);

    final pathPlus = Path()
      ..moveTo(0.22 * w, 0.5 * h)
      ..lineTo(0.32 * w, 0.5 * h)
      ..moveTo(0.27 * w, 0.4 * h)
      ..lineTo(0.27 * w, 0.6 * h);
    canvas.drawPath(pathPlus, paint);

    final path2 = Path()
      ..moveTo(0.38 * w, 0.35 * h)
      ..cubicTo(0.38 * w, 0.22 * h, 0.48 * w, 0.22 * h, 0.48 * w, 0.4 * h)
      ..quadraticBezierTo(0.48 * w, 0.6 * h, 0.38 * w, 0.75 * h)
      ..lineTo(0.5 * w, 0.75 * h);
    canvas.drawPath(path2, paint);

    final pathEquals = Path()
      ..moveTo(0.54 * w, 0.45 * h)
      ..lineTo(0.64 * w, 0.45 * h)
      ..moveTo(0.54 * w, 0.55 * h)
      ..lineTo(0.64 * w, 0.55 * h);
    canvas.drawPath(pathEquals, paint);

    final path3 = Path()
      ..moveTo(0.7 * w, 0.35 * h)
      ..cubicTo(0.78 * w, 0.25 * h, 0.82 * w, 0.42 * h, 0.76 * w, 0.5 * h)
      ..cubicTo(0.84 * w, 0.58 * h, 0.8 * w, 0.75 * h, 0.7 * w, 0.75 * h);
    canvas.drawPath(path3, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
