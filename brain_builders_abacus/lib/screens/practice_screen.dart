import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../models/quiz.dart';
import 'quiz_screen.dart';
import 'chess_screen.dart';

class PracticeScreen extends StatefulWidget {
  final bool initialFilter;

  const PracticeScreen({super.key, this.initialFilter = false});

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final ApiService _apiService = ApiService();

  List<QuizModel> _quizzes = [];
  List<QuizModel> _incompleteQuizzes = [];
  Map<int, Map<String, dynamic>> _quizStats = {};

  bool _isLoading = true;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final userId = auth.currentUser?.id;

      final quizzesFuture = _apiService.getQuizzes(type: 'practice');
      final incompletesFuture = userId != null
          ? _apiService.getIncompleteQuizzes(userId, type: 'practice')
          : Future.value(<QuizModel>[]);
      final statsFuture = userId != null
          ? _apiService.getQuizStats(userId)
          : Future.value(<dynamic>[]);

      final results = await Future.wait([quizzesFuture, incompletesFuture, statsFuture]);

      final allQuizzes = results[0] as List<QuizModel>;
      final incompletes = results[1] as List<QuizModel>;
      final List statsRaw = results[2];

      final Map<int, Map<String, dynamic>> statsMap = {};
      for (final s in statsRaw) {
        final qid = s['quiz_id'] as int;
        statsMap[qid] = {
          'best_score': s['best_score'] ?? 0,
          'total_questions': s['total_questions'] ?? 1,
          'attempt_count': s['attempt_count'] ?? 0,
        };
      }

      setState(() {
        _quizzes = allQuizzes;
        _incompleteQuizzes = incompletes;
        _quizStats = statsMap;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _quizzes = [];
        _incompleteQuizzes = [];
        _errorMsg = 'Failed to load quizzes. Pull to refresh.';
        _isLoading = false;
      });
    }
  }

  bool _isQuizCompleted(QuizModel quiz) {
    final stats = _quizStats[quiz.id];
    if (stats != null) {
      final attempts = stats['attempt_count'];
      final count = attempts is int ? attempts : int.tryParse(attempts.toString()) ?? 0;
      if (count > 0) return true;
    }
    if (_incompleteQuizzes.isNotEmpty && _quizStats.isNotEmpty) {
      final isIncomplete = _incompleteQuizzes.any((iq) => iq.id == quiz.id);
      if (!isIncomplete) return true;
    }
    return false;
  }

  double _progressFor(QuizModel quiz) {
    if (_isQuizCompleted(quiz)) return 1.0;
    final stats = _quizStats[quiz.id];
    if (stats == null) return 0.0;
    final total = stats['total_questions'] as int;
    if (total <= 0) return 0.0;
    final best = stats['best_score'];
    final bestInt = best is int ? best : int.tryParse(best.toString()) ?? 0;
    return (bestInt / total).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final displayQuizzes = _quizzes.where((q) => q.type == 'practice').toList();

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
                      // Stacked blocks doodle on right background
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
                                'Practice',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Practice daily and improve\nyour skills',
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
                      onRefresh: _loadAll,
                      color: const Color(0xFF007AFF),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(top: 24, bottom: 40),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Error Banner if any
                            if (_errorMsg != null)
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFEEEE),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.error_outline, color: Colors.red, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _errorMsg!,
                                          style: const TextStyle(fontSize: 12, color: Colors.red),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                            // ── SECTION 0: Brain Games (Chess vs AI) ──
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20.0),
                              child: _buildSectionHeader('Brain Games', underlineWidth: 44),
                            ),
                            const SizedBox(height: 14),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20.0),
                              child: _buildChessCard(context),
                            ),
                            const SizedBox(height: 28),

                            // ── SECTION 1: Featured Quizzes ──
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20.0),
                              child: _buildSectionHeader('Featured Quizzes', underlineWidth: 48),
                            ),
                            const SizedBox(height: 16),

                            // Horizontal Quiz List
                            displayQuizzes.isEmpty
                                ? Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12),
                                    child: Text(
                                      'No practice quizzes available at the moment.',
                                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                                    ),
                                  )
                                : SizedBox(
                                    height: 250,
                                    child: ListView.builder(
                                      scrollDirection: Axis.horizontal,
                                      padding: const EdgeInsets.symmetric(horizontal: 20),
                                      itemCount: displayQuizzes.length,
                                      itemBuilder: (context, index) {
                                        final quiz = displayQuizzes[index];
                                        return _buildHorizontalQuizCard(quiz, index);
                                      },
                                    ),
                                  ),

                            const SizedBox(height: 28),

                            // ── SECTION 2: All Practice Quizzes ──
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20.0),
                              child: _buildSectionHeader('All Practice Quizzes', underlineWidth: 54),
                            ),
                            const SizedBox(height: 16),

                            // Vertical All Quizzes List
                            displayQuizzes.isEmpty
                                ? Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12),
                                    child: Text(
                                      'No quizzes registered yet.',
                                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                                    ),
                                  )
                                : Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                                    child: ListView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: displayQuizzes.length,
                                      itemBuilder: (context, index) {
                                        final quiz = displayQuizzes[index];
                                        return _buildQuizTile(quiz, index);
                                      },
                                    ),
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

  // Section Header with stylish thick blue underline accent
  Widget _buildSectionHeader(String title, {double underlineWidth = 38}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Color(0xFF007AFF),
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: underlineWidth,
          height: 3.5,
          decoration: BoxDecoration(
            color: const Color(0xFF007AFF),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  // Horizontal Large Quiz Card
  Widget _buildHorizontalQuizCard(QuizModel quiz, int index) {
    final titleLower = '${quiz.courseName} ${quiz.title}'.toLowerCase();
    String imageAsset = 'assets/images/37.png';
    if (titleLower.contains('abacus')) {
      imageAsset = 'assets/images/36.png';
    } else if (titleLower.contains('chess')) {
      imageAsset = 'assets/images/30.png';
    } else if (titleLower.contains('vedic')) {
      imageAsset = 'assets/images/22.png';
    } else if (titleLower.contains('rubik')) {
      imageAsset = 'assets/images/32.png';
    }
    final isCompleted = _isQuizCompleted(quiz);
    final progress = _progressFor(quiz);

    return Container(
      width: 185,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: isCompleted ? const Color(0xFF34C759).withValues(alpha: 0.4) : Colors.grey.shade100,
          width: isCompleted ? 1.5 : 1,
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => QuizScreen(quiz: quiz)),
            ).then((_) => _loadAll());
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Completed Tag Row if completed
              if (isCompleted)
                Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFA5D6A7)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 12),
                      SizedBox(width: 4),
                      Text(
                        'Completed ✓',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E7D32),
                        ),
                      ),
                    ],
                  ),
                ),

              // Illustration
              Expanded(
                child: Center(
                  child: Image.asset(
                    imageAsset,
                    height: 120,
                    cacheHeight: 250,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.school_outlined,
                      size: 54,
                      color: Colors.blue.shade300,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Title
              Text(
                quiz.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 3),

              // Question Count Subtitle
              Text(
                '${quiz.numQuestions > 0 ? quiz.numQuestions : 10} Questions',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),

              // Bottom Progress Line
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  color: isCompleted ? const Color(0xFF34C759) : const Color(0xFF8B5CF6),
                  backgroundColor: const Color(0xFFE2E8F0),
                  minHeight: 4.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Vertical Quiz Tile
  Widget _buildQuizTile(QuizModel quiz, int index) {
    final titleLower = '${quiz.courseName} ${quiz.title}'.toLowerCase();
    String imageAsset = 'assets/images/37.png';
    if (titleLower.contains('abacus')) {
      imageAsset = 'assets/images/36.png';
    } else if (titleLower.contains('chess')) {
      imageAsset = 'assets/images/30.png';
    } else if (titleLower.contains('vedic')) {
      imageAsset = 'assets/images/22.png';
    } else if (titleLower.contains('rubik')) {
      imageAsset = 'assets/images/32.png';
    }
    final isCompleted = _isQuizCompleted(quiz);
    final double pctVal = _progressFor(quiz);
    final int pctText = (pctVal * 100).toInt();
    final Color ringColor = isCompleted
        ? const Color(0xFF34C759)
        : (index % 2 == 0 ? const Color(0xFF8B5CF6) : const Color(0xFF3B82F6));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isCompleted ? const Color(0xFFF6FBF7) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(
          color: isCompleted ? const Color(0xFF34C759).withValues(alpha: 0.35) : Colors.grey.shade100,
          width: 1.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => QuizScreen(quiz: quiz)),
            ).then((_) => _loadAll());
          },
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Row(
              children: [
                // Avatar image container with optional completion check badge
                Stack(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: ClipOval(
                        child: Image.asset(
                          imageAsset,
                          width: 40,
                          height: 40,
                          cacheWidth: 100,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.school,
                            color: ringColor,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                    if (isCompleted)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_circle,
                            color: Color(0xFF34C759),
                            size: 16,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),

                // Title and Question Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              quiz.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          if (isCompleted) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.check_circle, color: Color(0xFF34C759), size: 16),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${quiz.numQuestions > 0 ? quiz.numQuestions : 10} Questions${isCompleted ? ' • Completed ✓' : ''}',
                        style: TextStyle(
                          fontSize: 11,
                          color: isCompleted ? const Color(0xFF2E7D32) : const Color(0xFF94A3B8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Circular Progress Ring Indicator with % text inside or Checkmark
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: CircularProgressIndicator(
                        value: pctVal,
                        strokeWidth: 3.5,
                        color: ringColor,
                        backgroundColor: ringColor.withValues(alpha: 0.15),
                      ),
                    ),
                    isCompleted
                        ? const Icon(Icons.check_rounded, color: Color(0xFF34C759), size: 22)
                        : Text(
                            '$pctText%',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: ringColor,
                            ),
                          ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChessCard(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ChessScreen()),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF007AFF).withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF007AFF).withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.smart_toy_rounded, size: 13, color: Color(0xFF38BDF8)),
                            SizedBox(width: 4),
                            Text(
                              'AI Strategy Game',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF38BDF8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          const Text(
                            'Chess vs AI ',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          Image.asset(
                            'assets/chess piece/4.png',
                            width: 20,
                            height: 20,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Practice strategy, tactics and checkmate the AI bot!',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade400,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF007AFF),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: const [
                                Text(
                                  'Play Now',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(Icons.arrow_forward_rounded, size: 14, color: Colors.white),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 86,
                  height: 90,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        left: 0,
                        bottom: 4,
                        child: Image.asset(
                          'assets/images/23.png',
                          width: 100,
                          height: 100,
                        ),
                      ),
                      
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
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
