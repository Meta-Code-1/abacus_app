import 'package:material_ui/material_ui.dart';
import '../models/question.dart';

class QuizReviewScreen extends StatelessWidget {
  final List<QuestionModel> questions;
  final Map<int, String> selectedAnswers;

  const QuizReviewScreen({
    super.key,
    required this.questions,
    required this.selectedAnswers,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F6FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF007AFF),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Review Answers',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: questions.length,
        itemBuilder: (context, index) {
          final question = questions[index];
          final String? userAnswer = selectedAnswers[index];
          final String correctAnswer = question.correctOption;
          final bool isCorrect = userAnswer == correctAnswer;

          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header: Question index and status
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Question ${index + 1} of ${questions.length}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade400,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isCorrect ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isCorrect ? 'Correct' : 'Incorrect',
                          style: TextStyle(
                            color: isCorrect ? const Color(0xFF2E8B3E) : const Color(0xFFFF3B30),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Question Text
                  Text(
                    question.questionText,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Options
                  _buildOptionRow(context, 'A', question.optionA, userAnswer, correctAnswer),
                  const SizedBox(height: 8),
                  _buildOptionRow(context, 'B', question.optionB, userAnswer, correctAnswer),
                  const SizedBox(height: 8),
                  _buildOptionRow(context, 'C', question.optionC, userAnswer, correctAnswer),
                  const SizedBox(height: 8),
                  _buildOptionRow(context, 'D', question.optionD, userAnswer, correctAnswer),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildOptionRow(
    BuildContext context,
    String optionKey,
    String optionValue,
    String? userAnswer,
    String correctAnswer,
  ) {
    final bool isUserSelected = userAnswer == optionKey;
    final bool isCorrectOption = correctAnswer == optionKey;

    Color borderClr = Colors.grey.shade200;
    Color bgClr = Colors.white;
    Color textClr = const Color(0xFF0F172A);
    IconData? suffixIcon;
    Color? iconColor;

    if (isCorrectOption) {
      borderClr = const Color(0xFF4CD964);
      bgClr = const Color(0xFFE8F5E9);
      textClr = const Color(0xFF2E8B3E);
      suffixIcon = Icons.check_circle_outline;
      iconColor = const Color(0xFF2E8B3E);
    } else if (isUserSelected) {
      // User selected it, but it was incorrect (since isCorrectOption is false)
      borderClr = const Color(0xFFFF3B30);
      bgClr = const Color(0xFFFFEBEE);
      textClr = const Color(0xFFFF3B30);
      suffixIcon = Icons.cancel_outlined;
      iconColor = const Color(0xFFFF3B30);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgClr,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderClr, width: 1.5),
      ),
      child: Row(
        children: [
          // Option Label Indicator
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: isCorrectOption
                  ? const Color(0xFF2E8B3E)
                  : (isUserSelected ? const Color(0xFFFF3B30) : Colors.grey.shade100),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              optionKey,
              style: TextStyle(
                color: isCorrectOption || isUserSelected ? Colors.white : const Color(0xFF64748B),
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Option Text Value
          Expanded(
            child: Text(
              optionValue,
              style: TextStyle(
                color: textClr,
                fontSize: 13,
                fontWeight: isCorrectOption || isUserSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),

          if (suffixIcon != null) ...[
            const SizedBox(width: 8),
            Icon(suffixIcon, color: iconColor, size: 18),
          ],
        ],
      ),
    );
  }
}
