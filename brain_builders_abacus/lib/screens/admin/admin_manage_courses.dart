import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/api_service.dart';
import '../../models/course.dart';

class AdminManageCourses extends StatefulWidget {
  const AdminManageCourses({super.key});

  @override
  State<AdminManageCourses> createState() => _AdminManageCoursesState();
}

class _AdminManageCoursesState extends State<AdminManageCourses> {
  final ApiService _apiService = ApiService();
  final ImagePicker _picker = ImagePicker();
  List<CourseModel> _courses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCourses();
  }

  Future<void> _fetchCourses() async {
    setState(() => _isLoading = true);
    try {
      final list = await _apiService.getCourses();
      if (mounted) {
        setState(() {
          _courses = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showCourseDialog({CourseModel? course}) {
    final nameController = TextEditingController(text: course?.name ?? '');
    final descController = TextEditingController(text: course?.description ?? '');
    String iconName = course?.iconName ?? 'abacus';
    String? customIconBase64 = course?.iconData;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(course == null ? 'Add New Course' : 'Edit Course', style: const TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Course Name',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),

                // Icon selection section
                const Text('Course Icon / Image', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),

                DropdownButtonFormField<String>(
                  initialValue: iconName,
                  decoration: InputDecoration(
                    labelText: 'Preset Icon Template',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'abacus', child: Text('Abacus')),
                    DropdownMenuItem(value: 'vedic_maths', child: Text('Vedic Maths')),
                    DropdownMenuItem(value: 'chess', child: Text('Chess')),
                    DropdownMenuItem(value: 'rubiks_cube', child: Text('Rubik\'s Cube')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() {
                        iconName = val;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),

                // Custom Upload Option
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    minimumSize: const Size(double.infinity, 44),
                  ),
                  icon: const Icon(Icons.upload_file, color: Color(0xFF007AFF)),
                  label: Text(
                    customIconBase64 != null ? 'Change Uploaded Icon Image' : 'Upload Custom Icon Image',
                    style: const TextStyle(color: Color(0xFF007AFF), fontWeight: FontWeight.bold),
                  ),
                  onPressed: () async {
                    final XFile? file = await _picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 512,
                      maxHeight: 512,
                      imageQuality: 85,
                    );
                    if (file != null) {
                      final bytes = await file.readAsBytes();
                      final base64Str = 'data:image/png;base64,${base64Encode(bytes)}';
                      setDialogState(() {
                        customIconBase64 = base64Str;
                      });
                    }
                  },
                ),

                // Live Preview
                if (customIconBase64 != null && customIconBase64!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(
                            base64Decode(customIconBase64!.split(',').last),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text('Custom Icon Uploaded', style: TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red, size: 18),
                        onPressed: () => setDialogState(() => customIconBase64 = null),
                      )
                    ],
                  ),
                ],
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
                if (nameController.text.trim().isEmpty) return;

                Navigator.pop(dialogContext);
                setState(() => _isLoading = true);

                bool success;
                if (course == null) {
                  success = await _apiService.createCourse(
                    nameController.text.trim(),
                    descController.text.trim(),
                    iconName,
                    iconData: customIconBase64,
                  );
                } else {
                  success = await _apiService.updateCourse(
                    course.id,
                    nameController.text.trim(),
                    descController.text.trim(),
                    iconName,
                    iconData: customIconBase64,
                  );
                }

                if (!mounted) return;
                _fetchCourses();

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Saved successfully' : 'Failed to save course'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              },
              child: const Text('Save Course', style: TextStyle(color: Colors.white)),
            )
          ],
        ),
      ),
    );
  }

  void _deleteCourse(int id) async {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Course?'),
        content: const Text('This will delete all quizzes and questions associated with this course. Proceed?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              setState(() => _isLoading = true);

              final success = await _apiService.deleteCourse(id);
              if (!mounted) return;
              _fetchCourses();

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(success ? 'Course deleted' : 'Failed to delete'),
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
        title: const Text('Manage Courses', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _fetchCourses,
            child: _courses.isEmpty
                ? const Center(child: Text('No courses added yet.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _courses.length,
                    itemBuilder: (context, index) {
                      final course = _courses[index];
                      return Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.menu_book, color: Color(0xFF007AFF)),
                          ),
                          title: Text(
                            course.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          subtitle: Text(
                            course.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, color: Colors.green),
                                onPressed: () => _showCourseDialog(course: course),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                onPressed: () => _deleteCourse(course.id),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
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
        onPressed: () => _showCourseDialog(),
      ),
    );
  }
}
