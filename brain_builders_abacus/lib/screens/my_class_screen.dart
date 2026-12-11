import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../models/quiz.dart';
import 'quiz_screen.dart';

class MyClassScreen extends StatefulWidget {
  const MyClassScreen({super.key});

  @override
  State<MyClassScreen> createState() => _MyClassScreenState();
}

class _MyClassScreenState extends State<MyClassScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  List<QuizModel> _myQuizzes = [];
  Set<int> _completedQuizIds = {};
  double _progressPercent = 0.0;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadClassData();
  }

  Future<void> _loadClassData() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.currentUser;
    if (user == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'User not authenticated';
      });
      return;
    }

    try {
      // 1. Fetch all quizzes and attempts from SQL
      final allQuizzes = await _apiService.getQuizzes();
      final attempts = await _apiService.getUserAttempts(user.id);

      // 2. Filter quizzes that match the user's level/course
      final String userLevel = user.level.toLowerCase();
      final filteredQuizzes = allQuizzes.where((q) {
        final String title = q.title.toLowerCase();
        if (userLevel.contains('abacus') && title.contains('abacus')) return true;
        if (userLevel.contains('vedic') && title.contains('vedic')) return true;
        if (userLevel.contains('chess') && title.contains('chess')) return true;
        if (userLevel.contains('rubik') && title.contains('rubik')) return true;
        return false;
      }).toList();

      // If user's level does not match standard keywords, fall back to showing all quizzes
      final userQuizzes = filteredQuizzes.isNotEmpty ? filteredQuizzes : allQuizzes;

      // 3. Find unique quiz IDs that user has completed (score >= 70% of total questions)
      final completed = <int>{};
      for (final attempt in attempts) {
        final int quizId = attempt['quiz_id'];
        final int score = attempt['score'];
        final int total = attempt['total_questions'];
        if (total > 0 && (score / total) >= 0.7) {
          completed.add(quizId);
        }
      }

      // 4. Calculate progress percentage
      double progress = 0.0;
      if (userQuizzes.isNotEmpty) {
        final completedInCourse = userQuizzes.where((q) => completed.contains(q.id)).length;
        progress = completedInCourse / userQuizzes.length;
      }

      setState(() {
        _myQuizzes = userQuizzes;
        _completedQuizIds = completed;
        _progressPercent = progress;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load class details: ${e.toString()}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;
    final String className = user?.level ?? 'Student Course';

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
          'My Class',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
              ? Center(child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(_errorMessage, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                ))
              : RefreshIndicator(
                  onRefresh: _loadClassData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Current Class Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Abacus Icon
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF7ED),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: const Color(0xFFFFEDD5)),
                                ),
                                padding: const EdgeInsets.all(8),
                                child: Image.asset(
                                  'assets/images/abacus.png',
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) => const Icon(
                                    Icons.calculate_outlined,
                                    size: 40,
                                    color: Colors.orange,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              
                              // Text details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Current Active Level',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748B),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      className,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Complete all exercises and quizzes in this level to progress to the next module.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade500,
                                        height: 1.3,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // 2. Class Progress Card
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Overall Course Progress',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 16),
                              
                              // Progress indicators and values
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Active Level',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF007AFF),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${(_progressPercent * 100).toInt()}%',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF0F172A),
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const Text(
                                    'Next Level',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF64748B),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: _progressPercent,
                                  color: const Color(0xFF007AFF),
                                  backgroundColor: const Color(0xFF007AFF).withValues(alpha: 0.1),
                                  minHeight: 8,
                                ),
                              ),
                              const SizedBox(height: 12),
                              
                              Center(
                                child: Text(
                                  'You have completed ${(_progressPercent * 100).toInt()}% of the level curriculum.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade500,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 3. Syllabus List (Quizzes in this level)
                        const Text(
                          'Syllabus & Quiz Modules',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 12),

                        if (_myQuizzes.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Text('No quiz modules registered for this level.', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                            ),
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _myQuizzes.length,
                            itemBuilder: (context, index) {
                              final quiz = _myQuizzes[index];
                              final isCompleted = _completedQuizIds.contains(quiz.id);

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.01),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    // Status Circle Icon
                                    Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: isCompleted ? const Color(0xFFE8F5E9) : const Color(0xFFEFF6FF),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        isCompleted ? Icons.check : Icons.lock_open_outlined,
                                        color: isCompleted ? const Color(0xFF2E8B3E) : const Color(0xFF007AFF),
                                        size: 16,
                                      ),
                                    ),
                                    const SizedBox(width: 14),

                                    // Quiz details
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            quiz.title,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w900,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            quiz.description,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey.shade400,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // Action Play button
                                    IconButton(
                                      icon: const Icon(Icons.play_circle_outline, color: Color(0xFF007AFF), size: 28),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (context) => QuizScreen(quiz: quiz)),
                                        ).then((_) => _loadClassData()); // reload progress on return
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
