import 'package:material_ui/material_ui.dart';
import '../models/quiz.dart';
import '../models/question.dart';
import 'quiz_screen.dart';
import 'home_container.dart';
import 'leaderboard_screen.dart';
import 'quiz_review_screen.dart';

class QuizResultScreen extends StatelessWidget {
  final QuizModel quiz;
  final int correctCount;
  final int totalQuestions;
  final List<QuestionModel> questions;
  final Map<int, String> selectedAnswers;

  const QuizResultScreen({
    super.key,
    required this.quiz,
    required this.correctCount,
    required this.totalQuestions,
    required this.questions,
    required this.selectedAnswers,
  });

  @override
  Widget build(BuildContext context) {
    final double completionPercent = totalQuestions > 0 ? 100 : 0;
    final int wrongCount = totalQuestions - correctCount;
    final bool isExamPendingPublish = quiz.type == 'exam' && !quiz.isResultsPublished;

    return Scaffold(
      backgroundColor: const Color(0xFF007AFF),
      body: Stack(
        children: [
          // Background Bubbles
          Positioned(
            left: -30,
            top: 50,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: -40,
            top: 140,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),

          // Content Wrapper
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                children: [
                  // App Bar (Back Arrow)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
                        onPressed: () {
                          // Go back to the main container
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(builder: (context) => const HomeContainer()),
                            (route) => false,
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Large score card centered in the header
                  Center(
                    child: Container(
                      width: 170,
                      height: 170,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 146,
                        height: 146,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          width: 132,
                          height: 132,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF007AFF).withValues(alpha: 0.08), width: 6),
                          ),
                          alignment: Alignment.center,
                          child: isExamPendingPublish
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    Icon(Icons.hourglass_top_rounded, color: Color(0xFF007AFF), size: 32),
                                    SizedBox(height: 4),
                                    Text(
                                      'SUBMITTED',
                                      style: TextStyle(
                                        color: Color(0xFF007AFF),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text(
                                      'Your Score',
                                      style: TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${correctCount * 10} pt', // 10 points per right answer (e.g. 100 pt)
                                      style: const TextStyle(
                                        color: Color(0xFF007AFF),
                                        fontSize: 32,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Main White Content Container
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.all(Radius.circular(24)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(24),
                      child: isExamPendingPublish
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.verified_outlined, color: Colors.amber.shade800, size: 56),
                                const SizedBox(height: 16),
                                const Text(
                                  'Exam Submitted!',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.shade100,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'RESULTS PENDING ADMIN PUBLICATION',
                                    style: TextStyle(
                                      color: Colors.amber.shade900,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Your official exam responses have been securely recorded in the database. Scores will be published on the Exam Results screen once approved by the administrator.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                                ),
                                const SizedBox(height: 30),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF007AFF),
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    ),
                                    onPressed: () {
                                      Navigator.pushAndRemoveUntil(
                                        context,
                                        MaterialPageRoute(builder: (context) => const HomeContainer()),
                                        (route) => false,
                                      );
                                    },
                                    child: const Text(
                                      'Return to Home',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // 2x2 Statistics Block
                                Column(
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildStatCell(
                                            const Color(0xFF007AFF),
                                            '${completionPercent.toInt()}%',
                                            'Completion',
                                          ),
                                        ),
                                        Expanded(
                                          child: _buildStatCell(
                                            const Color(0xFF007AFF),
                                            '$totalQuestions',
                                            'Total Question',
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 24),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildStatCell(
                                            const Color(0xFF4CD964),
                                            '$correctCount',
                                            'Right',
                                          ),
                                        ),
                                        Expanded(
                                          child: _buildStatCell(
                                            const Color(0xFFFF3B30),
                                            '$wrongCount',
                                            'Wrong',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),

                          // Action Buttons
                          Column(
                            children: [
                              // Play Again, Review, Share Score Row
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  _buildCircleActionButton(
                                    icon: Icons.refresh,
                                    label: 'Play Again',
                                    bgColor: const Color(0xFFE2F0FD),
                                    iconColor: const Color(0xFF007AFF),
                                    onTap: () {
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(builder: (context) => QuizScreen(quiz: quiz)),
                                      );
                                    },
                                  ),
                                  _buildCircleActionButton(
                                    icon: Icons.visibility,
                                    label: 'Review Answer',
                                    bgColor: const Color(0xFFFDF0E2),
                                    iconColor: const Color(0xFFD67D3E),
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => QuizReviewScreen(
                                            questions: questions,
                                            selectedAnswers: selectedAnswers,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  _buildCircleActionButton(
                                    icon: Icons.share,
                                    label: 'Share Score',
                                    bgColor: const Color(0xFFE2F0FD),
                                    iconColor: const Color(0xFF007AFF),
                                    onTap: () {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Score shared successfully!')),
                                      );
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),

                              // Home and Leaderboard Row
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _buildCircleActionButton(
                                    icon: Icons.home,
                                    label: 'Home',
                                    bgColor: const Color(0xFFECE6FD),
                                    iconColor: const Color(0xFF5856D6),
                                    onTap: () {
                                      Navigator.pushAndRemoveUntil(
                                        context,
                                        MaterialPageRoute(builder: (context) => const HomeContainer()),
                                        (route) => false,
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 45),
                                  _buildCircleActionButton(
                                    icon: Icons.bar_chart,
                                    label: 'Leaderboard',
                                    bgColor: const Color(0xFFF1F5F9),
                                    iconColor: const Color(0xFF64748B),
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (context) => const LeaderboardScreen()),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Statistics helper cell builder
  Widget _buildStatCell(Color dotColor, String value, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Circular action button builder
  Widget _buildCircleActionButton({
    required IconData icon,
    required String label,
    required Color bgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: iconColor.withValues(alpha: 0.15),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}
