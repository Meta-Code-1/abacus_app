import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../services/api_service.dart';

enum GoogleAuthOutcome {
  success,
  needsRegistration,
  pendingApproval,
  canceled,
  error,
}

class AuthProvider with ChangeNotifier {
  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _googleInitialized = false;
  String? _pendingGoogleIdToken;
  Map<String, dynamic>? _pendingGoogleProfile;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser != null && _currentUser!.role == 'admin';
  Map<String, dynamic>? get pendingGoogleProfile => _pendingGoogleProfile;

  final ApiService _apiService = ApiService();

  AuthProvider() {
    tryAutoLogin();
  }

  Future<void> tryAutoLogin() async {
    _isLoading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey('auth_token') && prefs.containsKey('user_data')) {
        final userDataString = prefs.getString('user_data');
        if (userDataString != null) {
          final Map<String, dynamic> userData = jsonDecode(userDataString);
          _currentUser = UserModel.fromJson(userData);
        }
      }
    } catch (e) {
      _errorMessage = 'Auto login failed';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> _persistAuthSession(Map<String, dynamic> result) async {
    if (!result.containsKey('token') || !result.containsKey('user')) {
      return false;
    }
    final token = result['token'];
    final userMap = result['user'];

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('user_data', jsonEncode(userMap));

    _currentUser = UserModel.fromJson(userMap);
    return true;
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _apiService.login(email, password);
      if (result.containsKey('error')) {
        _errorMessage = result['error'];
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (await _persistAuthSession(result)) {
        _isLoading = false;
        notifyListeners();
        return true;
      }

      _errorMessage = 'Invalid response from server';
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'An unexpected error occurred: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: ApiService.googleServerClientId,
    );
    _googleInitialized = true;
  }

  Future<GoogleAuthOutcome> signInWithGoogle() async {
    if (ApiService.googleServerClientId.isEmpty) {
      _errorMessage =
          'Google OAuth is not configured yet. Set GOOGLE_WEB_CLIENT_ID when building.';
      notifyListeners();
      return GoogleAuthOutcome.error;
    }

    _isLoading = true;
    _errorMessage = null;
    _pendingGoogleIdToken = null;
    _pendingGoogleProfile = null;
    notifyListeners();

    try {
      await _ensureGoogleInitialized();

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        _errorMessage = 'Google Sign-In is not supported on this platform.';
        _isLoading = false;
        notifyListeners();
        return GoogleAuthOutcome.error;
      }

      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        _errorMessage =
            'Google did not return an ID token. Check your Web OAuth Client ID and SHA-1 fingerprint.';
        _isLoading = false;
        notifyListeners();
        return GoogleAuthOutcome.error;
      }

      final result = await _apiService.loginWithGoogle(idToken: idToken);
      return await _handleGoogleBackendResult(result, idToken);
    } on GoogleSignInException catch (e) {
      _isLoading = false;
      if (e.code == GoogleSignInExceptionCode.canceled) {
        notifyListeners();
        return GoogleAuthOutcome.canceled;
      }
      _errorMessage = e.description ?? 'Google Sign-In failed (${e.code.name})';
      notifyListeners();
      return GoogleAuthOutcome.error;
    } catch (e) {
      _errorMessage = 'Google Sign-In error: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return GoogleAuthOutcome.error;
    }
  }

  Future<GoogleAuthOutcome> completeGoogleRegistration({
    required String phone,
    required String level,
  }) async {
    final idToken = _pendingGoogleIdToken;
    if (idToken == null || idToken.isEmpty) {
      _errorMessage = 'Google session expired. Please tap Continue with Google again.';
      notifyListeners();
      return GoogleAuthOutcome.error;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _apiService.loginWithGoogle(
        idToken: idToken,
        phone: phone,
        level: level,
      );
      return await _handleGoogleBackendResult(result, idToken);
    } catch (e) {
      _errorMessage = 'Registration failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return GoogleAuthOutcome.error;
    }
  }

  Future<GoogleAuthOutcome> _handleGoogleBackendResult(
    Map<String, dynamic> result,
    String idToken,
  ) async {
    if (result.containsKey('error')) {
      _errorMessage = result['error'].toString();
      _isLoading = false;
      notifyListeners();
      return GoogleAuthOutcome.error;
    }

    if (result['needsRegistration'] == true) {
      _pendingGoogleIdToken = idToken;
      final profile = result['googleProfile'];
      _pendingGoogleProfile =
          profile is Map ? Map<String, dynamic>.from(profile) : null;
      _isLoading = false;
      notifyListeners();
      return GoogleAuthOutcome.needsRegistration;
    }

    if (result['status'] == 'pending') {
      _pendingGoogleIdToken = null;
      _pendingGoogleProfile = null;
      _errorMessage = result['message']?.toString() ??
          'Account registered with Google. Pending administrator approval.';
      _isLoading = false;
      notifyListeners();
      return GoogleAuthOutcome.pendingApproval;
    }

    if (await _persistAuthSession(result)) {
      _pendingGoogleIdToken = null;
      _pendingGoogleProfile = null;
      _isLoading = false;
      notifyListeners();
      return GoogleAuthOutcome.success;
    }

    _errorMessage = 'Invalid Google authentication response from server';
    _isLoading = false;
    notifyListeners();
    return GoogleAuthOutcome.error;
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String phone,
    required String level,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _apiService.register(
        fullName: fullName,
        email: email,
        phone: phone,
        level: level,
        password: password,
      );

      if (result.containsKey('error')) {
        _errorMessage = result['error'];
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Automatically log in the user after successful registration
      _isLoading = false;
      notifyListeners();
      return await login(email, password);
    } catch (e) {
      _errorMessage = 'Registration failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required String email,
    required String phone,
    String? profileImage,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _apiService.updateProfile(
        fullName: fullName,
        email: email,
        phone: phone,
        profileImage: profileImage ?? _currentUser?.profileImage,
      );

      if (result.containsKey('error')) {
        _errorMessage = result['error'];
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (result.containsKey('user')) {
        final userMap = result['user'];
        _currentUser = UserModel.fromJson(userMap);
        
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_data', jsonEncode(userMap));
        
        _isLoading = false;
        notifyListeners();
        return true;
      }

      _errorMessage = 'Invalid profile update response';
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Profile update failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _signOutGoogleSafely() async {
    if (_googleInitialized) {
      await GoogleSignIn.instance.signOut().catchError((_) {});
    }
  }

  Future<bool> deleteAccount() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _apiService.deleteOwnAccount();
      if (result.containsKey('error')) {
        _errorMessage = result['error'];
        _isLoading = false;
        notifyListeners();
        return false;
      }

      await _signOutGoogleSafely();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_data');

      _currentUser = null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Account deletion failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    await _signOutGoogleSafely();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_data');

    _currentUser = null;
    _isLoading = false;
    notifyListeners();
  }
}
