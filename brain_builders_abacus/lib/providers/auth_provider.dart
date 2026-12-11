import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../services/api_service.dart';

class AuthProvider with ChangeNotifier {
  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser != null && _currentUser!.role == 'admin';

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

      if (result.containsKey('token') && result.containsKey('user')) {
        final token = result['token'];
        final userMap = result['user'];
        
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', token);
        await prefs.setString('user_data', jsonEncode(userMap));

        _currentUser = UserModel.fromJson(userMap);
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
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_data');
    
    _currentUser = null;
    _isLoading = false;
    notifyListeners();
  }
}
