import 'package:material_ui/material_ui.dart';
import '../../services/api_service.dart';
import '../../models/quiz.dart';
import '../../models/question.dart';
import '../../models/course.dart';
import '../../models/student_level.dart';

class AdminManageQuizzes extends StatefulWidget {
  const AdminManageQuizzes({super.key});

  @override
  State<AdminManageQuizzes> createState() => _AdminManageQuizzesState();
}

class _AdminManageQuizzesState extends State<AdminManageQuizzes> {
  final ApiService _apiService = ApiService();
  List<QuizModel> _quizzes = [];
  List<CourseModel> _courses = [];
  List<StudentLevelModel> _levels = [];
  bool _isLoading = true;
  String _selectedFilterType = 'all'; // 'all', 'practice', 'exam'

  @override
  void initState() {
    super.initState();
    _fetchQuizzesAndCourses();
  }

  Future<void> _fetchQuizzesAndCourses() async {
    setState(() => _isLoading = true);
    try {
      final qList = await _apiService.getQuizzes();
      final cList = await _apiService.getCourses();
      final lList = await _apiService.getStudentLevels();
      if (mounted) {
        setState(() {
          _quizzes = qList;
          _courses = cList;
          _levels = lList;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showQuizDialog({QuizModel? quiz}) {
    final titleController = TextEditingController(text: quiz?.title ?? '');
    final descController = TextEditingController(text: quiz?.description ?? '');
    final timeLimitController = TextEditingController(text: (quiz?.timeLimit ?? 120).toString());
    
    int selectedCourseId = quiz?.courseId ?? (_courses.isNotEmpty ? _courses.first.id : 1);
    String selectedType = quiz?.type ?? 'practice'; // 'practice' or 'exam'
    
    List<String> levelNames = _levels.map((l) => l.name).toList();
    if (levelNames.isEmpty) {
      levelNames = ['Level 1 (Junior)', 'Level 2 (Basic)', 'Level 3 (Intermediate)', 'Level 4 (Advanced)', 'All Levels'];
    }
    String selectedLevel = quiz?.targetLevel ?? levelNames.first;
    if (!levelNames.contains(selectedLevel)) {
      selectedLevel = levelNames.first;
    }
    
    bool isActive = quiz?.isActive ?? true;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            quiz == null ? 'Add Assessment' : 'Edit Assessment',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: titleController,
                  decoration: InputDecoration(
                    labelText: 'Assessment Title',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: InputDecoration(
                    labelText: 'Description (optional)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 14),

                // Assessment Type (Practice vs Exam)
                const Text('Assessment Type', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Practice'),
                      selected: selectedType == 'practice',
                      selectedColor: Colors.orange,
                      labelStyle: TextStyle(
                        color: selectedType == 'practice' ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (val) {
                        if (val) setDialogState(() => selectedType = 'practice');
                      },
                    ),
                    const SizedBox(width: 10),
                    ChoiceChip(
                      label: const Text('Exam'),
                      selected: selectedType == 'exam',
                      selectedColor: const Color(0xFF007AFF),
                      labelStyle: TextStyle(
                        color: selectedType == 'exam' ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (val) {
                        if (val) setDialogState(() => selectedType = 'exam');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Course Dropdown
                const Text('Associated Course', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 4),
                DropdownButtonFormField<int>(
                  initialValue: _courses.any((c) => c.id == selectedCourseId)
                      ? selectedCourseId
                      : (_courses.isNotEmpty ? _courses.first.id : null),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _courses.map((c) {
                    return DropdownMenuItem<int>(
                      value: c.id,
                      child: Text(c.name),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedCourseId = val);
                  },
                ),
                const SizedBox(height: 12),

                // Target Level Dropdown
                const Text('Target Student Level', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: selectedLevel,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: levelNames.map((lvl) {
                    return DropdownMenuItem<String>(
                      value: lvl,
                      child: Text(lvl),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedLevel = val);
                  },
                ),
                const SizedBox(height: 12),

                // Time limit field
                TextField(
                  controller: timeLimitController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Time Limit (seconds)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 14),

                // Active status switch
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: isActive ? Colors.green.shade50 : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isActive ? Colors.green.shade200 : Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isActive ? Icons.check_circle_outline : Icons.pause_circle_outline,
                            color: isActive ? Colors.green.shade700 : Colors.grey.shade600,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isActive ? 'Status: Active' : 'Status: Inactive (Greyscale)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: isActive ? Colors.green.shade900 : Colors.grey.shade800,
                            ),
                          ),
                        ],
                      ),
                      Switch(
                        value: isActive,
                        activeThumbColor: const Color(0xFF007AFF),
                        onChanged: (val) {
                          setDialogState(() => isActive = val);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF007AFF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                if (titleController.text.trim().isEmpty) return;
                
                final timeLimit = int.tryParse(timeLimitController.text.trim()) ?? 120;
                Navigator.pop(dialogContext);
                setState(() => _isLoading = true);

                bool success;
                if (quiz == null) {
                  success = await _apiService.createQuiz(
                    courseId: selectedCourseId,
                    title: titleController.text.trim(),
                    description: descController.text.trim(),
                    timeLimit: timeLimit,
                    type: selectedType,
                    targetLevel: selectedLevel,
                    isActive: isActive,
                  );
                } else {
                  success = await _apiService.updateQuiz(
                    id: quiz.id,
                    courseId: selectedCourseId,
                    title: titleController.text.trim(),
                    description: descController.text.trim(),
                    timeLimit: timeLimit,
                    type: selectedType,
                    targetLevel: selectedLevel,
                    isActive: isActive,
                  );
                }

                if (!mounted) return;
                _fetchQuizzesAndCourses(); // Refresh
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Saved successfully' : 'Failed to save'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              },
              child: const Text('Save', style: TextStyle(color: Colors.white)),
            )
          ],
        ),
      ),
    );
  }

  void _deleteQuiz(int id) async {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Assessment?'),
        content: const Text('This will delete all questions and history for this item. Proceed?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              setState(() => _isLoading = true);

              final success = await _apiService.deleteQuiz(id);
              if (!mounted) return;
              _fetchQuizzesAndCourses(); // Refresh

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(success ? 'Assessment deleted' : 'Failed to delete'),
                  backgroundColor: success ? Colors.green : Colors.red,
                ),
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          )
        ],
      ),
    );
  }

  void _toggleQuizStatus(QuizModel quiz) async {
    setState(() => _isLoading = true);
    final newStatus = !quiz.isActive;
    final success = await _apiService.updateQuiz(
      id: quiz.id,
      courseId: quiz.courseId,
      title: quiz.title,
      description: quiz.description,
      timeLimit: quiz.timeLimit,
      type: quiz.type,
      targetLevel: quiz.targetLevel,
      isActive: newStatus,
    );

    if (!mounted) return;
    _fetchQuizzesAndCourses();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? 'Assessment status set to ${newStatus ? "ACTIVE" : "INACTIVE"}' : 'Failed to update status'),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  Future<void> _togglePublishResults(QuizModel quiz) async {
    final newStatus = !quiz.isResultsPublished;
    final success = await _apiService.togglePublishExamResults(quiz.id, newStatus);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(newStatus ? 'Exam results PUBLISHED to students!' : 'Exam results set to UNPUBLISHED.'),
          backgroundColor: newStatus ? Colors.green : Colors.orange,
        ),
      );
      _fetchQuizzesAndCourses();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update result publication status'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _quizzes.where((q) {
      if (_selectedFilterType == 'practice') return q.type == 'practice';
      if (_selectedFilterType == 'exam') return q.type == 'exam';
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF2F6FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF007AFF),
        title: const Text('Manage Quizzes & Exams', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Filter Segment (All, Practice, Exam)
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    _buildFilterChip('all', 'All Items'),
                    const SizedBox(width: 8),
                    _buildFilterChip('practice', 'Practice'),
                    const SizedBox(width: 8),
                    _buildFilterChip('exam', 'Exams'),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _fetchQuizzesAndCourses,
                  child: filteredList.isEmpty
                      ? const Center(child: Text('No items found.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredList.length,
                          itemBuilder: (context, index) {
                            final quiz = filteredList[index];
                            final isExam = quiz.type == 'exam';

                            return Card(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 0,
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Top Header Row: Icon + Title & Badges + Edit/Delete Buttons
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: isExam ? Colors.blue.shade50 : Colors.orange.shade50,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            isExam ? Icons.assignment_outlined : Icons.quiz_outlined,
                                            color: isExam ? const Color(0xFF007AFF) : Colors.orange,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                quiz.title,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                  color: quiz.isActive ? const Color(0xFF1E293B) : Colors.grey.shade500,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 4,
                                                children: [
                                                  _buildBadgeChip(
                                                    label: quiz.type.toUpperCase(),
                                                    bgColor: isExam ? Colors.blue.shade100 : Colors.orange.shade100,
                                                    textColor: isExam ? Colors.blue.shade900 : Colors.orange.shade900,
                                                  ),
                                                  _buildBadgeChip(
                                                    label: quiz.isActive ? 'ACTIVE' : 'INACTIVE',
                                                    bgColor: quiz.isActive ? Colors.green.shade100 : Colors.grey.shade200,
                                                    textColor: quiz.isActive ? Colors.green.shade900 : Colors.grey.shade700,
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Edit & Delete Icons
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.edit_outlined, color: Colors.green, size: 20),
                                              onPressed: () => _showQuizDialog(quiz: quiz),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                            ),
                                            const SizedBox(width: 12),
                                            IconButton(
                                              icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                              onPressed: () => _deleteQuiz(quiz.id),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    
                                    if (quiz.description.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        quiz.description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                      ),
                                    ],

                                    const SizedBox(height: 10),
                                    
                                    // Metadata Row: Target Level & Time Limit
                                    Row(
                                      children: [
                                        Icon(Icons.stars_outlined, size: 14, color: Colors.amber.shade700),
                                        const SizedBox(width: 4),
                                        Text(
                                          quiz.targetLevel,
                                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                                        ),
                                        const SizedBox(width: 16),
                                        Icon(Icons.timer_outlined, size: 14, color: Colors.grey.shade500),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${quiz.timeLimit}s limit',
                                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 12),
                                    const Divider(height: 1),
                                    const SizedBox(height: 12),

                                    // Action Toolbar Row: Toggle Active Switch & Manage Questions Button
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        InkWell(
                                          onTap: () => _toggleQuizStatus(quiz),
                                          borderRadius: BorderRadius.circular(8),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  quiz.isActive ? Icons.toggle_on : Icons.toggle_off,
                                                  color: quiz.isActive ? Colors.green : Colors.grey,
                                                  size: 32,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  quiz.isActive ? 'Active' : 'Disabled',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                    color: quiz.isActive ? Colors.green.shade800 : Colors.grey.shade700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            side: const BorderSide(color: Color(0xFF007AFF)),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                          ),
                                          icon: const Icon(Icons.list_alt, size: 16, color: Color(0xFF007AFF)),
                                          label: const Text(
                                            'Manage Questions',
                                            style: TextStyle(color: Color(0xFF007AFF), fontWeight: FontWeight.bold, fontSize: 12),
                                          ),
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => AdminManageQuestionsScreen(quiz: quiz),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),

                                    // Publish Exam Results Button (ONLY FOR EXAMS)
                                    if (isExam) ...[
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: quiz.isResultsPublished ? const Color(0xFF2E7D32) : Colors.amber.shade800,
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                          ),
                                          icon: Icon(
                                            quiz.isResultsPublished ? Icons.verified_user : Icons.publish,
                                            color: Colors.white,
                                            size: 18,
                                          ),
                                          label: Text(
                                            quiz.isResultsPublished ? 'RESULTS PUBLISHED (Tap to Hide)' : 'PUBLISH EXAM RESULTS',
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                          ),
                                          onPressed: () => _togglePublishResults(quiz),
                                        ),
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
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF007AFF),
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => _showQuizDialog(),
      ),
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final isSelected = _selectedFilterType == key;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : const Color(0xFF1E293B),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 12,
        ),
      ),
      selected: isSelected,
      selectedColor: const Color(0xFF007AFF),
      backgroundColor: const Color(0xFFF1F5F9),
      onSelected: (val) {
        if (val) setState(() => _selectedFilterType = key);
      },
    );
  }

  Widget _buildBadgeChip({required String label, required Color bgColor, required Color textColor}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textColor),
      ),
    );
  }
}

// ==========================================
// SUB-SCREEN: QUESTIONS MANAGEMENT
// ==========================================

class AdminManageQuestionsScreen extends StatefulWidget {
  final QuizModel quiz;

  const AdminManageQuestionsScreen({super.key, required this.quiz});

  @override
  State<AdminManageQuestionsScreen> createState() => _AdminManageQuestionsScreenState();
}

class _AdminManageQuestionsScreenState extends State<AdminManageQuestionsScreen> {
  final ApiService _apiService = ApiService();
  List<QuestionModel> _questions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchQuestions();
  }

  Future<void> _fetchQuestions() async {
    setState(() => _isLoading = true);
    try {
      final list = await _apiService.getQuizQuestions(widget.quiz.id);
      if (mounted) {
        setState(() {
          _questions = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showQuestionDialog({QuestionModel? q}) {
    final textController = TextEditingController(text: q?.questionText ?? '');
    final optAController = TextEditingController(text: q?.optionA ?? '');
    final optBController = TextEditingController(text: q?.optionB ?? '');
    final optCController = TextEditingController(text: q?.optionC ?? '');
    final optDController = TextEditingController(text: q?.optionD ?? '');
    String correctOpt = q?.correctOption ?? 'A';

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(q == null ? 'Add Question' : 'Edit Question', style: const TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: textController,
                  decoration: InputDecoration(
                    labelText: 'Question Text (e.g. 5 + 3)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: optAController,
                  decoration: InputDecoration(
                    labelText: 'Option A',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: optBController,
                  decoration: InputDecoration(
                    labelText: 'Option B',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: optCController,
                  decoration: InputDecoration(
                    labelText: 'Option C',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: optDController,
                  decoration: InputDecoration(
                    labelText: 'Option D',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),

                // Correct option selector
                const Text('Correct Option', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: correctOpt,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'A', child: Text('Option A')),
                    DropdownMenuItem(value: 'B', child: Text('Option B')),
                    DropdownMenuItem(value: 'C', child: Text('Option C')),
                    DropdownMenuItem(value: 'D', child: Text('Option D')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => correctOpt = val);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF007AFF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                if (textController.text.trim().isEmpty ||
                    optAController.text.trim().isEmpty ||
                    optBController.text.trim().isEmpty) {
                  return;
                }

                Navigator.pop(dialogContext);
                setState(() => _isLoading = true);

                bool success;
                if (q == null) {
                  success = await _apiService.addQuestion(
                    quizId: widget.quiz.id,
                    questionText: textController.text.trim(),
                    optionA: optAController.text.trim(),
                    optionB: optBController.text.trim(),
                    optionC: optCController.text.trim(),
                    optionD: optDController.text.trim(),
                    correctOption: correctOpt,
                  );
                } else {
                  success = await _apiService.updateQuestion(
                    id: q.id,
                    questionText: textController.text.trim(),
                    optionA: optAController.text.trim(),
                    optionB: optBController.text.trim(),
                    optionC: optCController.text.trim(),
                    optionD: optDController.text.trim(),
                    correctOption: correctOpt,
                  );
                }

                if (!mounted) return;
                _fetchQuestions(); // Refresh

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Question saved' : 'Failed to save'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              },
              child: const Text('Save', style: TextStyle(color: Colors.white)),
            )
          ],
        ),
      ),
    );
  }

  void _deleteQuestion(int id) async {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Question?'),
        content: const Text('Are you sure you want to delete this question?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              setState(() => _isLoading = true);

              final success = await _apiService.deleteQuestion(id);
              if (!mounted) return;
              _fetchQuestions(); // Refresh

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(success ? 'Question deleted' : 'Failed to delete'),
                  backgroundColor: success ? Colors.green : Colors.red,
                ),
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F6FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF007AFF),
        title: Text(widget.quiz.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Stack(
        children: [
          _questions.isEmpty
              ? const Center(child: Text('No questions added yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _questions.length,
                  itemBuilder: (context, index) {
                    final question = _questions[index];
                    return Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Q${index + 1}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF007AFF)),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, color: Colors.green, size: 20),
                                      onPressed: () => _showQuestionDialog(q: question),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                      onPressed: () => _deleteQuestion(question.id),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Text(
                              question.questionText,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            const SizedBox(height: 8),
                            _buildOptionSummary('A', question.optionA, question.correctOption == 'A'),
                            _buildOptionSummary('B', question.optionB, question.correctOption == 'B'),
                            _buildOptionSummary('C', question.optionC, question.correctOption == 'C'),
                            _buildOptionSummary('D', question.optionD, question.correctOption == 'D'),
                          ],
                        ),
                      ),
                    );
                  },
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
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF007AFF),
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => _showQuestionDialog(),
      ),
    );
  }

  Widget _buildOptionSummary(String char, String text, bool isCorrect) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: isCorrect ? Colors.green : Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              char,
              style: TextStyle(
                color: isCorrect ? Colors.white : Colors.grey.shade600,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isCorrect ? FontWeight.bold : FontWeight.normal,
                color: isCorrect ? Colors.green.shade800 : const Color(0xFF1E293B),
              ),
            ),
          )
        ],
      ),
    );
  }
}
