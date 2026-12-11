import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/user.dart';
import '../models/course.dart';
import '../models/quiz.dart';
import '../models/question.dart';
import '../models/announcement.dart';
import '../models/gallery_item.dart';
import '../models/student_level.dart';
import '../models/user_model.dart';

class ApiService {
  static const String _baseUrl = 'https://app2.brainbuilderchess.com/api';
  static const String accountDeletionUrl = 'https://app2.brainbuilderchess.com/account-deletion';
  static const String privacyPolicyUrl = 'https://app2.brainbuilderchess.com/privacy-policy';
  // Pass via --dart-define=GOOGLE_WEB_CLIENT_ID=<your-web-client-id>.apps.googleusercontent.com
  // or replace defaultValue below with your Google Cloud Web application OAuth Client ID.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  
  ApiService._internal();

  static String formatUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return '';
    var url = rawUrl.trim();
    if (url.startsWith('/uploads/') || url.startsWith('uploads/')) {
      final baseHost = ApiService().baseUrl.endsWith('/api')
          ? ApiService().baseUrl.substring(0, ApiService().baseUrl.length - 4)
          : ApiService().baseUrl;
      final relative = url.startsWith('/') ? url : '/$url';
      url = '$baseHost$relative';
    }
    return url;
  }

  /// Opens a web URL (e.g., Privacy Policy or Account Deletion page) in an external browser.
  static Future<void> openExternalUrl(BuildContext context, String rawUrl) async {
    final formattedUrl = formatUrl(rawUrl);
    if (formattedUrl.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid URL')),
        );
      }
      return;
    }

    try {
      final uri = Uri.parse(formattedUrl);
      bool launched = false;

      try {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}

      if (!launched) {
        try {
          launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
        } catch (_) {}
      }

      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link: $formattedUrl')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error opening link: $e')),
        );
      }
    }
  }

  String get baseUrl => _baseUrl;

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // --- Auth API ---
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'error': 'Connection failed: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> loginWithGoogle({
    required String idToken,
    String? phone,
    String? level,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/google'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'idToken': idToken,
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
          if (level != null && level.trim().isNotEmpty) 'level': level.trim(),
        }),
      );
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        return data;
      }
      return {'error': 'Invalid response from server'};
    } catch (e) {
      return {'error': 'Google sign-in failed: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String phone,
    required String level,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'full_name': fullName,
          'email': email,
          'phone': phone,
          'level': level,
          'password': password,
          'role': 'student',
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'error': 'Registration failed: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> updateProfile({
    required String fullName,
    required String email,
    required String phone,
    String? profileImage,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await http.put(
        Uri.parse('$baseUrl/auth/profile'),
        headers: headers,
        body: jsonEncode({
          'full_name': fullName,
          'email': email,
          'phone': phone,
          'profile_image': profileImage,
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'error': 'Profile update failed: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> deleteOwnAccount() async {
    try {
      final headers = await _getHeaders();
      final response = await http.delete(
        Uri.parse('$baseUrl/auth/account'),
        headers: headers,
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return data is Map<String, dynamic> ? data : {'message': 'Account deleted'};
      }
      return {
        'error': (data is Map && data['error'] != null)
            ? data['error'].toString()
            : 'Failed to delete account',
      };
    } catch (e) {
      return {'error': 'Account deletion failed: ${e.toString()}'};
    }
  }

  // --- Courses API ---
  Future<List<CourseModel>> getCourses() async {
    final response = await http.get(Uri.parse('$baseUrl/courses'));
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => CourseModel.fromJson(e)).toList();
    }
    throw Exception('Failed to load courses');
  }

  // --- Announcements API ---
  Future<List<AnnouncementModel>> getAnnouncements() async {
    final response = await http.get(Uri.parse('$baseUrl/announcements'));
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) {
        if (e['apk_url'] != null && e['apk_url'].toString().startsWith('/uploads/')) {
          final baseHost = baseUrl.endsWith('/api')
              ? baseUrl.substring(0, baseUrl.length - 4)
              : baseUrl;
          e['apk_url'] = '$baseHost${e['apk_url']}';
        }
        return AnnouncementModel.fromJson(e);
      }).toList();
    }
    throw Exception('Failed to load announcements');
  }

  // --- Quizzes API ---
  Future<List<QuizModel>> getQuizzes({int? courseId, String? type, String? targetLevel}) async {
    final params = <String>[];
    if (courseId != null) params.add('course_id=$courseId');
    if (type != null && type.isNotEmpty) params.add('type=$type');
    if (targetLevel != null && targetLevel.isNotEmpty) params.add('target_level=${Uri.encodeComponent(targetLevel)}');

    String url = '$baseUrl/quizzes';
    if (params.isNotEmpty) {
      url += '?${params.join('&')}';
    }
    final response = await http.get(Uri.parse(url));
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => QuizModel.fromJson(e)).toList();
    }
    throw Exception('Failed to load quizzes');
  }

  Future<List<QuestionModel>> getQuizQuestions(int quizId) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/quizzes/$quizId/questions'),
      headers: headers,
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => QuestionModel.fromJson(e)).toList();
    }
    throw Exception('Failed to load quiz questions');
  }

  // --- Gallery API ---
  Future<List<GalleryItemModel>> getGallery() async {
    final response = await http.get(Uri.parse('$baseUrl/gallery'));
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) {
        if (e['image_url'] != null) {
          String url = e['image_url'].toString();
          if (url.contains('/api/gallery/image/')) {
            final index = url.indexOf('/api/gallery/image/');
            final route = url.substring(index);
            final baseHost = baseUrl.endsWith('/api')
                ? baseUrl.substring(0, baseUrl.length - 4)
                : baseUrl;
            e['image_url'] = '$baseHost$route';
          }
        }
        return GalleryItemModel.fromJson(e);
      }).toList();
    }
    throw Exception('Failed to load gallery');
  }

  // --- Leaderboard API ---
  Future<List<dynamic>> getLeaderboard(String timeframe) async {
    final response = await http.get(Uri.parse('$baseUrl/leaderboard?timeframe=$timeframe'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    }
    throw Exception('Failed to load leaderboard');
  }

  // --- Quiz Attempts API ---
  Future<bool> submitQuizAttempt(int quizId, int score, int totalQuestions) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/quiz-attempts'),
      headers: headers,
      body: jsonEncode({
        'quiz_id': quizId,
        'score': score,
        'total_questions': totalQuestions,
      }),
    );
    return response.statusCode == 201;
  }

  Future<List<dynamic>> getUserAttempts(int userId) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/quiz-attempts/user/$userId'),
      headers: headers,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to load user attempts');
  }

  /// Returns quizzes the user has NOT yet completed.
  Future<List<QuizModel>> getIncompleteQuizzes(int userId, {String? type, String? targetLevel}) async {
    final headers = await _getHeaders();
    final params = <String>[];
    if (type != null && type.isNotEmpty) params.add('type=$type');
    if (targetLevel != null && targetLevel.isNotEmpty) params.add('target_level=${Uri.encodeComponent(targetLevel)}');

    String url = '$baseUrl/quizzes/incomplete/$userId';
    if (params.isNotEmpty) {
      url += '?${params.join('&')}';
    }
    final response = await http.get(
      Uri.parse(url),
      headers: headers,
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => QuizModel.fromJson(e)).toList();
    }
    return []; // Return empty on failure instead of throwing
  }

  /// Returns per-quiz stats (best score, attempts) for a user.
  Future<List<dynamic>> getQuizStats(int userId) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/quizzes/stats/$userId'),
      headers: headers,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return [];
  }


  // --- Admin Course CRUD ---
  Future<bool> createCourse(String name, String description, String iconName, {String? iconUrl, String? iconData}) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/courses'),
      headers: headers,
      body: jsonEncode({
        'name': name,
        'description': description,
        'icon_name': iconName,
        'icon_url': iconUrl,
        'icon_data': iconData,
      }),
    );
    return response.statusCode == 201;
  }

  Future<bool> updateCourse(int id, String name, String description, String iconName, {String? iconUrl, String? iconData}) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/courses/$id'),
      headers: headers,
      body: jsonEncode({
        'name': name,
        'description': description,
        'icon_name': iconName,
        'icon_url': iconUrl,
        'icon_data': iconData,
      }),
    );
    return response.statusCode == 200;
  }

  Future<bool> deleteCourse(int id) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$baseUrl/courses/$id'),
      headers: headers,
    );
    return response.statusCode == 200;
  }

  // --- Admin Announcement CRUD ---

  Future<bool> createAnnouncement(
    String title,
    String content,
    String dateStr, {
    String? apkUrl,
    String? versionName,
  }) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/announcements'),
      headers: headers,
      body: jsonEncode({
        'title': title,
        'content': content,
        'date_str': dateStr,
        'apk_url': apkUrl,
        'version_name': versionName,
      }),
    );
    return response.statusCode == 201;
  }

  Future<bool> updateAnnouncement(
    int id,
    String title,
    String content,
    String dateStr, {
    String? apkUrl,
    String? versionName,
  }) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/announcements/$id'),
      headers: headers,
      body: jsonEncode({
        'title': title,
        'content': content,
        'date_str': dateStr,
        'apk_url': apkUrl,
        'version_name': versionName,
      }),
    );
    return response.statusCode == 200;
  }

  Future<bool> deleteAnnouncement(int id) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$baseUrl/announcements/$id'),
      headers: headers,
    );
    return response.statusCode == 200;
  }

  // --- Admin Quiz CRUD ---
  Future<bool> createQuiz({
    required int courseId,
    required String title,
    required String description,
    required int timeLimit,
    String type = 'practice',
    String targetLevel = 'All Levels',
    bool isActive = true,
  }) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/quizzes'),
      headers: headers,
      body: jsonEncode({
        'course_id': courseId,
        'title': title,
        'description': description,
        'time_limit': timeLimit,
        'type': type,
        'target_level': targetLevel,
        'is_active': isActive,
      }),
    );
    return response.statusCode == 201;
  }

  Future<bool> updateQuiz({
    required int id,
    required int courseId,
    required String title,
    required String description,
    required int timeLimit,
    String type = 'practice',
    String targetLevel = 'All Levels',
    bool isActive = true,
  }) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/quizzes/$id'),
      headers: headers,
      body: jsonEncode({
        'course_id': courseId,
        'title': title,
        'description': description,
        'time_limit': timeLimit,
        'type': type,
        'target_level': targetLevel,
        'is_active': isActive,
      }),
    );
    return response.statusCode == 200;
  }

  Future<bool> deleteQuiz(int id) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$baseUrl/quizzes/$id'),
      headers: headers,
    );
    return response.statusCode == 200;
  }

  Future<bool> togglePublishExamResults(int quizId, bool publish) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/admin/quizzes/$quizId/publish-results'),
      headers: headers,
      body: jsonEncode({'is_results_published': publish ? 1 : 0}),
    );
    return response.statusCode == 200;
  }

  // --- Admin Question CRUD ---
  Future<bool> addQuestion({
    required int quizId,
    required String questionText,
    required String optionA,
    required String optionB,
    required String optionC,
    required String optionD,
    required String correctOption,
  }) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/quizzes/$quizId/questions'),
      headers: headers,
      body: jsonEncode({
        'question_text': questionText,
        'option_a': optionA,
        'option_b': optionB,
        'option_c': optionC,
        'option_d': optionD,
        'correct_option': correctOption,
      }),
    );
    return response.statusCode == 201;
  }

  Future<bool> updateQuestion({
    required int id,
    required String questionText,
    required String optionA,
    required String optionB,
    required String optionC,
    required String optionD,
    required String correctOption,
  }) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/questions/$id'),
      headers: headers,
      body: jsonEncode({
        'question_text': questionText,
        'option_a': optionA,
        'option_b': optionB,
        'option_c': optionC,
        'option_d': optionD,
        'correct_option': correctOption,
      }),
    );
    return response.statusCode == 200;
  }

  Future<bool> deleteQuestion(int id) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$baseUrl/questions/$id'),
      headers: headers,
    );
    return response.statusCode == 200;
  }

  // --- Admin Gallery CRUD ---
  Future<bool> createGalleryItem(
    String imageUrl, 
    String caption, {
    String? imageBase64, 
    String? mimeType,
    void Function(double progress)? onProgress,
  }) async {
    final headers = await _getHeaders();
    final url = Uri.parse('$baseUrl/gallery');
    
    // If not uploading local image bytes, make a standard request
    if (imageBase64 == null) {
      final response = await http.post(
        url,
        headers: headers,
        body: jsonEncode({
          if (imageUrl.isNotEmpty) 'image_url': imageUrl,
          'caption': caption,
        }),
      );
      return response.statusCode == 201;
    }

    final body = {
      'caption': caption,
      'image_base64': imageBase64,
      'mime_type': mimeType,
    };
    
    final bodyBytes = utf8.encode(jsonEncode(body));
    final totalBytes = bodyBytes.length;
    
    final request = http.StreamedRequest('POST', url);
    request.headers.addAll(headers);
    request.contentLength = totalBytes;
    
    // Write body in chunks of 16KB
    const chunkSize = 16 * 1024;
    int bytesSent = 0;
    
    Future.microtask(() async {
      try {
        for (int i = 0; i < totalBytes; i += chunkSize) {
          final end = (i + chunkSize < totalBytes) ? i + chunkSize : totalBytes;
          final chunk = bodyBytes.sublist(i, end);
          request.sink.add(chunk);
          bytesSent += chunk.length;
          if (onProgress != null) {
            onProgress(bytesSent / totalBytes);
          }
          await Future.delayed(const Duration(milliseconds: 10));
        }
      } catch (e) {
        request.sink.addError(e);
      } finally {
        request.sink.close();
      }
    });
    
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    return response.statusCode == 201;
  }

  Future<bool> deleteGalleryItem(int id) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$baseUrl/gallery/$id'),
      headers: headers,
    );
    return response.statusCode == 200;
  }

  // --- Admin Stats and Students ---
  Future<Map<String, dynamic>> getAdminStats() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/admin/stats'),
      headers: headers,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to load admin stats');
  }

  Future<List<UserModel>> getStudents() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/admin/students'),
      headers: headers,
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => UserModel.fromJson(e)).toList();
    }
    throw Exception('Failed to load students list');
  }

  Future<bool> deleteUser(int id) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$baseUrl/admin/users/$id'),
      headers: headers,
    );
    return response.statusCode == 200;
  }

  // --- Student Levels API ---
  Future<List<StudentLevelModel>> getStudentLevels() async {
    final response = await http.get(Uri.parse('$baseUrl/levels'));
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => StudentLevelModel.fromJson(e)).toList();
    }
    return [];
  }

  Future<bool> createStudentLevel(String name, String description) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/admin/levels'),
      headers: headers,
      body: jsonEncode({'name': name, 'description': description}),
    );
    return response.statusCode == 201;
  }

  Future<bool> updateStudentLevel(int id, String name, String description) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/admin/levels/$id'),
      headers: headers,
      body: jsonEncode({'name': name, 'description': description}),
    );
    return response.statusCode == 200;
  }

  Future<bool> deleteStudentLevel(int id) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$baseUrl/admin/levels/$id'),
      headers: headers,
    );
    return response.statusCode == 200;
  }

  // --- Admin User Management CRUD ---
  Future<List<UserAdminModel>> getAdminUsers() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/admin/users'),
      headers: headers,
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => UserAdminModel.fromJson(e)).toList();
    }
    return [];
  }

  Future<bool> createAdminUser({
    required String fullName,
    required String email,
    required String phone,
    required String level,
    required String password,
    required String role,
    String status = 'approved',
  }) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/admin/users'),
      headers: headers,
      body: jsonEncode({
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'level': level,
        'password': password,
        'role': role,
        'status': status,
      }),
    );
    return response.statusCode == 201;
  }

  Future<bool> updateAdminUser({
    required int id,
    required String fullName,
    required String email,
    required String phone,
    required String level,
    required String role,
    String status = 'approved',
    String? password,
  }) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/admin/users/$id'),
      headers: headers,
      body: jsonEncode({
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'level': level,
        'role': role,
        'status': status,
        if (password != null && password.trim().isNotEmpty) 'password': password.trim(),
      }),
    );
    return response.statusCode == 200;
  }

  Future<bool> updateUserStatus(int id, String status) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/admin/users/$id/status'),
      headers: headers,
      body: jsonEncode({'status': status}),
    );
    return response.statusCode == 200;
  }

  // --- Admin Assessment Results ---
  Future<List<Map<String, dynamic>>> getAdminQuizResults() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/admin/quiz-results'),
      headers: headers,
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return List<Map<String, dynamic>>.from(data);
    }
    return [];
  }
}
