import 'dart:io';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import '../models/announcement.dart';
import '../services/notification_service.dart';

class RealtimeSyncProvider extends ChangeNotifier {
  WebSocket? _socket;
  bool _isConnected = false;

  // Role flag — set by AuthProvider after login/load
  bool _isAdmin = false;

  /// Call this after the user logs in / session is restored to set their role.
  /// Push notifications will be suppressed for admins.
  void setUserRole({required bool isAdmin}) {
    _isAdmin = isAdmin;
  }
  
  // Versions for change tracking
  int _galleryVersion = 0;
  int _announcementsVersion = 0;
  
  // Progress tracking
  double? _uploadProgress;
  double? _downloadProgress;
  String? _statusText;
  
  // Notifications list
  final List<Map<String, dynamic>> _notifications = [];
  int _unreadCount = 0;

  bool get isConnected => _isConnected;
  int get galleryVersion => _galleryVersion;
  int get announcementsVersion => _announcementsVersion;
  double? get uploadProgress => _uploadProgress;
  double? get downloadProgress => _downloadProgress;
  String? get statusText => _statusText;
  List<Map<String, dynamic>> get notifications => _notifications;
  int get unreadCount => _unreadCount;

  RealtimeSyncProvider() {
    _connectWebSocket();
  }

  void _connectWebSocket() async {
    try {
      final wsUrl = _getWsUrl();
      debugPrint("Connecting to WebSocket at: $wsUrl");
      
      // Close existing socket if any
      _socket?.close();
      
      _socket = await WebSocket.connect(wsUrl).timeout(const Duration(seconds: 5));
      _isConnected = true;
      notifyListeners();

      _socket!.listen(
        (message) {
          _handleMessage(message);
        },
        onError: (err) {
          debugPrint("WebSocket error: $err");
          _handleDisconnect();
        },
        onDone: () {
          debugPrint("WebSocket connection closed.");
          _handleDisconnect();
        },
        cancelOnError: true,
      );
    } catch (e) {
      debugPrint("WebSocket connection failed: $e");
      _handleDisconnect();
    }
  }

  void _handleDisconnect() {
    if (_isConnected) {
      _isConnected = false;
      notifyListeners();
    }
    _socket = null;
    
    // Attempt reconnect after 5 seconds
    Future.delayed(const Duration(seconds: 5), () {
      if (_socket == null) {
        _connectWebSocket();
      }
    });
  }

  String _getWsUrl() {
    final baseUrl = ApiService().baseUrl;
    var wsUrl = baseUrl;
    if (wsUrl.startsWith('https://')) {
      wsUrl = wsUrl.replaceFirst('https://', 'wss://');
    } else if (wsUrl.startsWith('http://')) {
      wsUrl = wsUrl.replaceFirst('http://', 'ws://');
    }
    
    if (wsUrl.endsWith('/api')) {
      wsUrl = wsUrl.substring(0, wsUrl.length - 4);
    }
    
    if (wsUrl.endsWith('/')) {
      wsUrl = '${wsUrl}ws';
    } else {
      wsUrl = '$wsUrl/ws';
    }
    
    return wsUrl;
  }

  void _handleMessage(dynamic message) {
    try {
      final payload = jsonDecode(message.toString());
      final type = payload['type'];
      final data = payload['data'];

      if (type == 'announcement_added') {
        final ann = AnnouncementModel.fromJson(data);
        final isAppUpdate = ann.isAppUpdate || (data['apk_url'] != null && data['apk_url'].toString().isNotEmpty);

        final notifTitle = isAppUpdate
            ? "New App Update Available!"
            : "New Announcement";
        final notifBody = isAppUpdate
            ? "${ann.title} - Update available on Google Play Store."
            : ann.title;

        _addNotification(
          title: notifTitle,
          body: notifBody,
          type: isAppUpdate ? "app_update" : "announcement",
          versionName: ann.versionName ?? data['version_name'],
        );
        // Only push system notification to students — not to the admin who created it
        if (!_isAdmin) {
          NotificationService().showNotification(
            id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            title: isAppUpdate ? "New App Update Available!" : "New Announcement 📣",
            body: notifBody,
          );
        }
        _announcementsVersion++;
        notifyListeners();
      } else if (type == 'announcement_updated' || type == 'announcement_deleted') {
        _announcementsVersion++;
        notifyListeners();
      } else if (type == 'gallery_added') {
        _addNotification(
          title: "New Photo Added",
          body: data['caption'] ?? 'A new photo was added to the gallery.',
          type: "gallery",
        );
        _galleryVersion++;
        notifyListeners();
      } else if (type == 'gallery_deleted') {
        _galleryVersion++;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error parsing WebSocket message: $e");
    }
  }

  void _addNotification({
    required String title,
    required String body,
    required String type,
    String? apkUrl,
    String? versionName,
  }) {
    _notifications.insert(0, {
      'title': title,
      'body': body,
      'type': type,
      'apk_url': apkUrl,
      'version_name': versionName,
      'timestamp': DateTime.now(),
    });
    _unreadCount++;
    notifyListeners();
  }

  void clearUnread() {
    _unreadCount = 0;
    notifyListeners();
  }

  void clearAllNotifications() {
    _notifications.clear();
    _unreadCount = 0;
    notifyListeners();
  }

  // Progress Update methods
  void startUpload(String text) {
    _statusText = text;
    _uploadProgress = 0.0;
    notifyListeners();
  }

  void updateUploadProgress(double progress) {
    _uploadProgress = progress;
    notifyListeners();
  }

  void endUpload() {
    _uploadProgress = null;
    _statusText = null;
    notifyListeners();
  }

  void startDownload(String text) {
    _statusText = text;
    _downloadProgress = 0.0;
    notifyListeners();
  }

  void updateDownloadProgress(double progress) {
    _downloadProgress = progress;
    notifyListeners();
  }

  void endDownload() {
    _downloadProgress = null;
    _statusText = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _socket?.close();
    super.dispose();
  }
}
