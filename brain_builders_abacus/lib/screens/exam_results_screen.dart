import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';

class ExamResultsScreen extends StatefulWidget {
  const ExamResultsScreen({super.key});

  @override
  State<ExamResultsScreen> createState() => _ExamResultsScreenState();
}

class _ExamResultsScreenState extends State<ExamResultsScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  List<dynamic> _attempts = [];
  String _errorMessage = '';

  // Stats variables
  int _examsTaken = 0;
  int _passedCount = 0;
  int _averageScorePct = 0;
  int _topScoresCount = 0; // Attempts with >= 90% score

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  Future<void> _loadResults() async {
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
      final rawList = await _apiService.getUserAttempts(user.id);

      // EXCLUSIVE FOR EXAMS: Filter out practice quizzes completely!
      final list = rawList.where((a) => (a['quiz_type'] ?? 'practice') == 'exam').toList();

      int taken = list.length;
      int passed = 0;
      double sumPct = 0.0;
      int topScores = 0;
      int publishedCount = 0;

      for (final a in list) {
        final bool isPublished = (a['is_results_published'] ?? 0) == 1;
        if (!isPublished) continue; // Only compute performance metrics for published exams!

        publishedCount++;
        final int score = a['score'] ?? 0;
        final int total = a['total_questions'] ?? 10;
        if (total > 0) {
          final double pct = score / total;
          sumPct += pct;
          if (pct >= 0.7) passed++; // 70% passing score
          if (pct >= 0.9) topScores++; // 90% or above is a Top Score
        }
      }

      int avg = publishedCount > 0 ? ((sumPct / publishedCount) * 100).toInt() : 0;

      setState(() {
        _attempts = list;
        _examsTaken = taken;
        _passedCount = passed;
        _averageScorePct = avg;
        _topScoresCount = topScores;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load exam results: ${e.toString()}';
      });
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr).toLocal();
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final String period = date.hour >= 12 ? 'PM' : 'AM';
      final int hour12 = date.hour > 12 ? date.hour - 12 : (date.hour == 0 ? 12 : date.hour);
      return '${date.day} ${months[date.month - 1]} ${date.year}, ${hour12.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')} $period';
    } catch (_) {
      // In case date is already formatted string from DB
      return dateStr;
    }
  }

  IconData _getCourseIcon(String courseName) {
    final name = courseName.toLowerCase();
    if (name.contains('abacus')) return Icons.calculate_outlined;
    if (name.contains('vedic')) return Icons.add_circle_outline;
    if (name.contains('chess')) return Icons.extension_outlined;
    if (name.contains('rubik')) return Icons.grid_view;
    return Icons.assignment_outlined;
  }

  Color _getCourseColor(String courseName) {
    final name = courseName.toLowerCase();
    if (name.contains('abacus')) return const Color(0xFFFF9500); // orange
    if (name.contains('vedic')) return const Color(0xFF4CD964); // green
    if (name.contains('chess')) return const Color(0xFF8E24AA); // purple
    if (name.contains('rubik')) return const Color(0xFF007AFF); // blue
    return Colors.grey;
  }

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
          'Exam Results',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.emoji_events, color: Color(0xFFFFCC00), size: 24),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
              ? Center(child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(_errorMessage, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                ))
              : RefreshIndicator(
                  onRefresh: _loadResults,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Overall Performance Card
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
                                'Overall Performance',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Real performance metrics queried from database attempts.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade400,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 18),
                              
                              // 2x2 Grid of performance metrics
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildMetricBox(
                                      icon: Icons.assignment_outlined,
                                      value: _examsTaken.toString(),
                                      label: 'Exams Taken',
                                      color: const Color(0xFF007AFF),
                                      bgColor: const Color(0xFFEFF6FF),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: _buildMetricBox(
                                      icon: Icons.check_circle_outline,
                                      value: _passedCount.toString(),
                                      label: 'Passed',
                                      color: const Color(0xFF4CD964),
                                      bgColor: const Color(0xFFECFDF5),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildMetricBox(
                                      icon: Icons.analytics_outlined,
                                      value: '$_averageScorePct%',
                                      label: 'Avg Score',
                                      color: const Color(0xFF8E24AA),
                                      bgColor: const Color(0xFFFDF4FF),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: _buildMetricBox(
                                      icon: Icons.emoji_events_outlined,
                                      value: _topScoresCount.toString(),
                                      label: 'Top Scores (>=90%)',
                                      color: const Color(0xFFFF9500),
                                      bgColor: const Color(0xFFFFFBEB),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 2. Recent Exam Results Section
                        const Text(
                          'SQL Database Attempt History',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // List of Exam Results
                        if (_attempts.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Text(
                                'No exam attempts found in the SQL database yet.',
                                style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _attempts.length,
                              separatorBuilder: (context, index) => _buildDivider(),
                              itemBuilder: (context, index) {
                                final attempt = _attempts[index];
                                final int score = attempt['score'] ?? 0;
                                final int total = attempt['total_questions'] ?? 10;
                                final double pct = total > 0 ? (score / total) : 0.0;
                                final int pctInt = (pct * 100).toInt();
                                final bool isPassed = pct >= 0.7; // 70% passing threshold
                                
                                final String quizTitle = attempt['quiz_title'] ?? 'Quiz';
                                final String courseName = attempt['course_name'] ?? 'General';
                                final String completedAt = attempt['completed_at'] ?? '';
                                final String quizType = attempt['quiz_type'] ?? 'practice';
                                final bool isPublished = (attempt['is_results_published'] ?? 0) == 1 || quizType == 'practice';

                                return _buildExamResultTile(
                                  title: quizTitle,
                                  subtitle: '$courseName | ${quizType == 'exam' ? 'Official Exam' : 'Practice Quiz'}',
                                  date: completedAt.isNotEmpty ? _formatDate(completedAt) : 'Date N/A',
                                  score: isPublished ? '$pctInt%' : '🔒 Pending',
                                  scoreDetail: isPublished ? 'Score: $score/$total' : 'Pending Admin Publish',
                                  isPassed: isPassed,
                                  isPublished: isPublished,
                                  isExam: quizType == 'exam',
                                  icon: _getCourseIcon(courseName),
                                  iconColor: _getCourseColor(courseName),
                                  iconBg: _getCourseColor(courseName).withValues(alpha: 0.1),
                                );
                              },
                            ),
                          ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildMetricBox({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.1), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExamResultTile({
    required String title,
    required String subtitle,
    required String date,
    required String score,
    required String scoreDetail,
    required bool isPassed,
    required bool isPublished,
    required bool isExam,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
  }) {
    final statusText = !isPublished
        ? 'Pending Admin Publish'
        : (isPassed ? 'Passed' : 'Needs Work');
    final statusColor = !isPublished
        ? Colors.amber.shade800
        : (isPassed ? const Color(0xFF4CD964) : const Color(0xFFFF3B30));
    final statusBg = !isPublished
        ? Colors.amber.shade50
        : (isPassed ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        children: [
          // Icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$subtitle • $scoreDetail',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  date,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade400,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Score and Status
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                score,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: statusColor,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 1,
      color: Colors.grey.shade100,
    );
  }
}
