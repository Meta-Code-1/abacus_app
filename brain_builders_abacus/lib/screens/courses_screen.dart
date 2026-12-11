import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import '../models/course.dart';
import '../widgets/course_icon_widget.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  final ApiService _apiService = ApiService();
  List<CourseModel> _courses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _courses = [
      CourseModel(id: 1, name: 'Abacus', description: 'Master mental arithmetic using traditional abacus beads.', iconName: 'abacus'),
      CourseModel(id: 2, name: 'Vedic Maths', description: 'Speed math techniques for fast calculations.', iconName: 'vedic_maths'),
      CourseModel(id: 3, name: 'Chess', description: 'Enhance strategic thinking through chess.', iconName: 'chess'),
      CourseModel(id: 4, name: 'Rubik\'s Cube', description: 'Algorithms and cognitive agility solving 3x3 cubes.', iconName: 'rubiks_cube'),
    ];
    _fetchCourses();
  }

  Future<void> _fetchCourses() async {
    try {
      final list = await _apiService.getCourses();
      if (mounted) {
        setState(() {
          if (list.isNotEmpty) _courses = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _getCourseFallbackAsset(CourseModel course, int index) {
    final name = course.name.toLowerCase();
    final icon = course.iconName.toLowerCase();
    if (name.contains('abacus') || icon.contains('abacus')) return 'assets/images/abacus.png';
    if (name.contains('vedic') || icon.contains('vedic')) return 'assets/images/22.png';
    if (name.contains('chess') || icon.contains('chess')) return 'assets/images/30.png';
    if (name.contains('rubik') || icon.contains('rubik')) return 'assets/images/32.png';

    final fallbacks = ['assets/images/abacus.png', 'assets/images/22.png', 'assets/images/30.png', 'assets/images/32.png'];
    return fallbacks[index % fallbacks.length];
  }

  Color _getCourseBgColor(int index) {
    const colors = [
      Color(0xFFE3F2FD), // Soft Blue
      Color(0xFFE8F5E9), // Soft Green
      Color(0xFFFFFDE7), // Soft Yellow/Amber
      Color(0xFFF3E5F5), // Soft Purple
    ];
    return colors[index % colors.length];
  }

  Color _getCourseTextColor(int index) {
    const colors = [
      Color(0xFF007AFF), // Blue
      Color(0xFF43A047), // Green
      Color(0xFFE65100), // Orange/Amber
      Color(0xFF8E24AA), // Purple
    ];
    return colors[index % colors.length];
  }

  Color _getCourseArrowBg(int index) {
    const colors = [
      Color(0xFFBBDEFB),
      Color(0xFFC8E6C9),
      Color(0xFFFFF9C4),
      Color(0xFFE1BEE7),
    ];
    return colors[index % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF007AFF),
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // ── Header Area (Vibrant Blue with Doodles) ──
                Container(
                  color: const Color(0xFF007AFF),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Stack(
                    children: [
                      // Math Arithmetic Doodle in Top Center Background
                      Positioned(
                        left: 100,
                        top: -5,
                        child: CustomPaint(
                          painter: HeaderMathDoodlePainter(),
                          size: const Size(100, 30),
                        ),
                      ),

                      // Stacked blocks doodle on Right Background
                      Positioned(
                        right: 40,
                        top: 0,
                        bottom: 0,
                        child: SizedBox(
                          width: 120,
                          child: CustomPaint(
                            painter: HeaderBlocksDoodlePainter(),
                          ),
                        ),
                      ),

                      // Header Content Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Text(
                                'Courses',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Explore our courses and\nstart your learning journey',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Main White Content Sheet ──
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(28),
                        topRight: Radius.circular(28),
                      ),
                    ),
                    child: RefreshIndicator(
                      onRefresh: _fetchCourses,
                      color: const Color(0xFF007AFF),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(top: 24, bottom: 40, left: 20, right: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Section Header: Our Courses ──
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Our Courses',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF007AFF),
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: 48,
                                  height: 3.5,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF007AFF),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // ── 2x2 Grid of Course Cards ──
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: _courses.length,
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    childAspectRatio: 0.78,
                                    crossAxisSpacing: 14,
                                    mainAxisSpacing: 14,
                                  ),
                                  itemBuilder: (context, index) {
                                    final course = _courses[index];
                                    final fallbackAsset = _getCourseFallbackAsset(course, index);
                                    final cardBg = _getCourseBgColor(index);
                                    final textColor = _getCourseTextColor(index);
                                    final arrowBg = _getCourseArrowBg(index);

                                    return _buildGridCard(
                                      context,
                                      course,
                                      CourseIconWidget(
                                        course: course,
                                        fallbackAsset: fallbackAsset,
                                        size: 105,
                                      ),
                                      cardBg,
                                      textColor,
                                      arrowBg,
                                    );
                                  },
                                ),

                                // Center Graduation Cap Icon Motif
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.school,
                                    size: 16,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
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

  // Helper Grid Card Builder
  Widget _buildGridCard(
    BuildContext context,
    CourseModel course,
    Widget illustration,
    Color bgColor,
    Color textColor,
    Color arrowBgColor,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Graphic Illustration Container (centered top)
          Expanded(
            child: Center(
              child: illustration,
            ),
          ),
          const SizedBox(height: 8),

          // Row with Course Title Text and Arrow Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  course.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: textColor,
                  ),
                ),
              ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: arrowBgColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: textColor,
                  size: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Custom Painter for 3D Building Blocks Doodle (A B C) on Header
class HeaderBlocksDoodlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    // Block 1: Top (A)
    final topRect = Rect.fromLTWH(size.width * 0.38, 0, 32, 32);
    canvas.drawRRect(RRect.fromRectAndRadius(topRect, const Radius.circular(6)), paint);
    textPainter.text = TextSpan(
      text: 'A',
      style: TextStyle(color: Colors.white.withValues(alpha: 0.35), fontSize: 16, fontWeight: FontWeight.bold),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(topRect.left + 9, topRect.top + 6));

    // Block 2: Bottom Left (B)
    final bRect = Rect.fromLTWH(size.width * 0.15, 34, 32, 32);
    canvas.drawRRect(RRect.fromRectAndRadius(bRect, const Radius.circular(6)), paint);
    textPainter.text = TextSpan(
      text: 'B',
      style: TextStyle(color: Colors.white.withValues(alpha: 0.35), fontSize: 16, fontWeight: FontWeight.bold),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(bRect.left + 9, bRect.top + 6));

    // Block 3: Bottom Right (C)
    final cRect = Rect.fromLTWH(size.width * 0.62, 34, 32, 32);
    canvas.drawRRect(RRect.fromRectAndRadius(cRect, const Radius.circular(6)), paint);
    textPainter.text = TextSpan(
      text: 'C',
      style: TextStyle(color: Colors.white.withValues(alpha: 0.35), fontSize: 16, fontWeight: FontWeight.bold),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(cRect.left + 9, cRect.top + 6));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Custom Painter for Math Equation Doodle (1+2=3) on Top Center Header
class HeaderMathDoodlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {

    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    textPainter.text = TextSpan(
      text: '1+2=3',
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.25),
        fontSize: 14,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.5,
      ),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset.zero);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
