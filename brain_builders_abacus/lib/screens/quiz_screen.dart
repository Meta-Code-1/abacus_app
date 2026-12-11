import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/quiz.dart';
import '../models/question.dart';
import '../services/api_service.dart';
import 'quiz_result_screen.dart';

class QuizScreen extends StatefulWidget {
  final QuizModel quiz;

  const QuizScreen({super.key, required this.quiz});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final ApiService _apiService = ApiService();
  List<QuestionModel> _questions = [];
  bool _isLoading = true;
  int _currentQuestionIndex = 0;
  
  // Selection map: questionIndex -> optionChar ('A', 'B', 'C', 'D')
  final Map<int, String> _selectedAnswers = {};
  
  // Timer settings
  Timer? _timer;
  int _secondsRemaining = 120;

  @override
  void initState() {
    super.initState();
    _fetchQuestions();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchQuestions() async {
    try {
      final list = await _apiService.getQuizQuestions(widget.quiz.id);
      setState(() {
        _questions = list;
        _secondsRemaining = widget.quiz.timeLimit;
        _isLoading = false;
      });
      if (list.isNotEmpty) {
        _startTimer();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load questions: ${e.toString()}')),
      );
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        _timer?.cancel();
        _submitQuiz(); // Automatically submit when global time runs out
      }
    });
  }

  void _nextQuestion({bool autoAdvance = false}) {
    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
      });
    } else {
      _submitQuiz();
    }
  }

  void _previousQuestion() {
    if (_currentQuestionIndex > 0) {
      setState(() {
        _currentQuestionIndex--;
      });
    }
  }

  void _selectOption(String option) {
    setState(() {
      _selectedAnswers[_currentQuestionIndex] = option;
    });
  }

  void _submitQuiz() async {
    _timer?.cancel();
    
    // Calculate Score
    int correctCount = 0;
    for (int i = 0; i < _questions.length; i++) {
      final selected = _selectedAnswers[i];
      final correct = _questions[i].correctOption;
      if (selected == correct) {
        correctCount++;
      }
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      await _apiService.submitQuizAttempt(
        widget.quiz.id,
        correctCount,
        _questions.length,
      );
      
      if (!mounted) return;
      Navigator.pop(context); // Pop loading dialog

      // Navigate to full screen QuizResultScreen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => QuizResultScreen(
            quiz: widget.quiz,
            correctCount: correctCount,
            totalQuestions: _questions.length,
            questions: _questions,
            selectedAnswers: _selectedAnswers,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Pop loading
      
      // Navigate anyway even if submit fails, to let student see score
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => QuizResultScreen(
            quiz: widget.quiz,
            correctCount: correctCount,
            totalQuestions: _questions.length,
            questions: _questions,
            selectedAnswers: _selectedAnswers,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF007AFF),
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    if (_questions.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF007AFF),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: const Center(
          child: Text(
            'This quiz does not have any questions yet.',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    final currentQuestion = _questions[_currentQuestionIndex];
    final selectedOption = _selectedAnswers[_currentQuestionIndex];
    final isLastQuestion = _currentQuestionIndex == _questions.length - 1;

    return Scaffold(
      backgroundColor: const Color(0xFF007AFF),
      body: Stack(
        children: [
          // Background Bubbles/Circles
          Positioned(
            left: -50,
            top: 60,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: -30,
            top: 150,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: 40,
            top: 220,
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),

          // Main Foreground Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                children: [
                  // Custom App Bar (Back Arrow)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Quit Practice?'),
                              content: const Text('Your score progress for this practice session will be lost.'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(context); // Pop dialog
                                    Navigator.pop(context); // Pop screen
                                  },
                                  child: const Text('Quit', style: TextStyle(color: Colors.red)),
                                )
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Sliding Question Card with Floating Timer Stack
                  Expanded(
                    child: Stack(
                      alignment: Alignment.topCenter,
                      clipBehavior: Clip.none,
                      children: [
                        // White Question Card Container
                        Container(
                          margin: const EdgeInsets.only(top: 35, bottom: 20),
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
                          padding: const EdgeInsets.only(top: 55, left: 20, right: 20, bottom: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Question Counter
                              Center(
                                child: Text(
                                  'Question ${_currentQuestionIndex + 1}/${_questions.length}',
                                  style: const TextStyle(
                                    color: Color(0xFF007AFF),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Question Text
                              Center(
                                child: Text(
                                  currentQuestion.questionText,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0F172A),
                                    height: 1.4,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Separator Divider
                              Container(
                                width: double.infinity,
                                height: 1.5,
                                color: Colors.grey.shade100,
                              ),
                              const SizedBox(height: 16),

                              // Multiple Choice Option Tiles
                              Expanded(
                                child: ListView(
                                  padding: EdgeInsets.zero,
                                  children: [
                                    _buildMockupOptionTile(currentQuestion, 'A', currentQuestion.optionA, selectedOption),
                                    _buildMockupOptionTile(currentQuestion, 'B', currentQuestion.optionB, selectedOption),
                                    _buildMockupOptionTile(currentQuestion, 'C', currentQuestion.optionC, selectedOption),
                                    _buildMockupOptionTile(currentQuestion, 'D', currentQuestion.optionD, selectedOption),
                                  ],
                                ),
                              ),

                              // Controls Bottom Row (Back & Next)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 14),
                                        side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                      onPressed: _currentQuestionIndex == 0 ? null : _previousQuestion,
                                      child: Text(
                                        'Back',
                                        style: TextStyle(
                                          color: _currentQuestionIndex == 0 ? Colors.grey : const Color(0xFF0F172A),
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF007AFF),
                                        padding: const EdgeInsets.symmetric(vertical: 14),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        elevation: 0,
                                      ),
                                      onPressed: selectedOption == null ? null : _nextQuestion,
                                      child: Text(
                                        isLastQuestion ? 'Submit' : 'Next',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Floating Timer circular progress on the top border
                        Positioned(
                          top: 0,
                          child: Container(
                            width: 70,
                            height: 70,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black12,
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: SizedBox(
                              width: 58,
                              height: 58,
                              child: CircularProgressIndicator(
                                value: _secondsRemaining / widget.quiz.timeLimit,
                                backgroundColor: const Color(0xFFE2E8F0),
                                color: const Color(0xFF007AFF),
                                strokeWidth: 5.5,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 0,
                          child: Container(
                            width: 70,
                            height: 70,
                            alignment: Alignment.center,
                            child: Text(
                              '$_secondsRemaining',
                              style: const TextStyle(
                                color: Color(0xFF007AFF),
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Exact mockup option tile style with instant feedback colors
  Widget _buildMockupOptionTile(
    QuestionModel question,
    String optionChar,
    String optionText,
    String? selectedOption,
  ) {
    final bool isExam = widget.quiz.type == 'exam';
    final isSelected = selectedOption == optionChar;
    final isCorrectOption = optionChar == question.correctOption;
    final isWrongSelected = isSelected && !isCorrectOption;

    Color borderOptionColor = Colors.grey.shade200;
    Color bgOptionColor = Colors.white;
    Widget radioCircleContent = Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey.shade300, width: 1.5),
      ),
    );

    if (isExam) {
      // FOR EXAMS: Hide correct/incorrect answers completely until published by admin!
      if (isSelected) {
        borderOptionColor = const Color(0xFF007AFF);
        bgOptionColor = const Color(0xFFE3F2FD);
        radioCircleContent = const Icon(Icons.check_circle, color: Color(0xFF007AFF), size: 22);
      }
    } else {
      // FOR PRACTICE QUIZZES: Show instant feedback
      final hasAnswered = selectedOption != null;
      if (hasAnswered) {
        if (isCorrectOption) {
          borderOptionColor = const Color(0xFF4CD964); // green
          bgOptionColor = const Color(0xFFE8F5E9);
          radioCircleContent = const Icon(Icons.check_circle, color: Color(0xFF4CD964), size: 22);
        } else if (isWrongSelected) {
          borderOptionColor = const Color(0xFFFF3B30); // red
          bgOptionColor = const Color(0xFFFFEBEE);
          radioCircleContent = const Icon(Icons.cancel, color: Color(0xFFFF3B30), size: 22);
        }
      } else {
        if (isSelected) {
          borderOptionColor = const Color(0xFF007AFF);
          bgOptionColor = const Color(0xFFE3F2FD);
        }
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: bgOptionColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderOptionColor, width: 2),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _selectOption(optionChar),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    optionText,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                radioCircleContent,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
