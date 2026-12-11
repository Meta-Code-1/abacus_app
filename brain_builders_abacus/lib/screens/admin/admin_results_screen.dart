import 'package:material_ui/material_ui.dart';
import '../../services/api_service.dart';

class AdminResultsScreen extends StatefulWidget {
  const AdminResultsScreen({super.key});

  @override
  State<AdminResultsScreen> createState() => _AdminResultsScreenState();
}

class _AdminResultsScreenState extends State<AdminResultsScreen> {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _results = [];
  bool _isLoading = true;
  String _selectedFilterType = 'all'; // 'all', 'practice', 'exam'
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchResults();
  }

  Future<void> _fetchResults() async {
    try {
      final list = await _apiService.getAdminQuizResults();
      if (mounted) {
        setState(() {
          _results = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredResults = _results.where((r) {
      final type = r['quiz_type']?.toString().toLowerCase() ?? 'practice';
      final matchesType = _selectedFilterType == 'all' || type == _selectedFilterType;
      
      final studentName = r['student_name']?.toString().toLowerCase() ?? '';
      final quizTitle = r['quiz_title']?.toString().toLowerCase() ?? '';
      final matchesSearch = _searchQuery.isEmpty ||
          studentName.contains(_searchQuery.toLowerCase()) ||
          quizTitle.contains(_searchQuery.toLowerCase());
          
      return matchesType && matchesSearch;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF2F6FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF007AFF),
        title: const Text('Practice & Exam Results', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Search & Filter Header
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      onChanged: (val) => setState(() => _searchQuery = val),
                      decoration: InputDecoration(
                        hintText: 'Search by student name or exam title...',
                        prefixIcon: const Icon(Icons.search, color: Color(0xFF007AFF)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildFilterChip('all', 'All Submissions (${_results.length})'),
                        const SizedBox(width: 8),
                        _buildFilterChip('practice', 'Practice'),
                        const SizedBox(width: 8),
                        _buildFilterChip('exam', 'Exams'),
                      ],
                    ),
                  ],
                ),
              ),

              // Results List
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _fetchResults,
                  child: filteredResults.isEmpty
                      ? const Center(child: Text('No assessment results found.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredResults.length,
                          itemBuilder: (context, index) {
                            final res = filteredResults[index];
                            final isExam = res['quiz_type'] == 'exam';
                            final score = res['score'] as int? ?? 0;
                            final total = res['total_questions'] as int? ?? 1;
                            final pct = (score * 100) ~/ (total > 0 ? total : 1);
                            final isPassed = pct >= 70;
                            final completedAt = res['completed_at']?.toString() ?? '';

                            return Card(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 0,
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Row 1: Student Name & Assessment Type Badge
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 18,
                                              backgroundColor: isExam ? Colors.blue.shade50 : Colors.orange.shade50,
                                              child: Icon(
                                                isExam ? Icons.assignment_outlined : Icons.quiz_outlined,
                                                color: isExam ? const Color(0xFF007AFF) : Colors.orange,
                                                size: 20,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  res['student_name'] ?? 'Student',
                                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                                ),
                                                Text(
                                                  res['student_level'] ?? 'All Levels',
                                                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: isExam ? Colors.blue.shade100 : Colors.orange.shade100,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            isExam ? 'EXAM' : 'PRACTICE',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: isExam ? Colors.blue.shade900 : Colors.orange.shade900,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Divider(height: 20),

                                    // Row 2: Quiz Title & Score
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                res['quiz_title'] ?? 'Assessment Title',
                                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Course: ${res['course_name'] ?? 'General'}',
                                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: isPassed ? const Color(0xFFE8F5E9) : const Color(0xFFFFF0F0),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: isPassed ? const Color(0xFF4CD964) : const Color(0xFFFF4D00),
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                '$score / $total ($pct%)',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 14,
                                                  color: isPassed ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                                                ),
                                              ),
                                              Text(
                                                isPassed ? 'PASSED' : 'NEEDS WORK',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.bold,
                                                  color: isPassed ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (completedAt.isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      Text(
                                        'Submitted: ${_formatDate(completedAt)}',
                                        style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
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

  Widget _buildFilterChip(String key, String label) {
    final isSelected = _selectedFilterType == key;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) setState(() => _selectedFilterType = key);
      },
      selectedColor: const Color(0xFF007AFF),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
    );
  }

  String _formatDate(String str) {
    try {
      final dt = DateTime.parse(str);
      return '${dt.day}/${dt.month}/${dt.year} at ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return str;
    }
  }
}
