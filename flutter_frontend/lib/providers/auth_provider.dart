import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService api;
  Map<String, dynamic>? _user;
  bool _loading = true;
  String? _token;

  AuthProvider(this.api) {
    _init();
  }

  Map<String, dynamic>? get user => _user;
  bool get loading => _loading;
  bool get isAuthenticated => _user != null;

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('dev_token');
    if (_token != null) {
      api.setToken(_token);
      try {
        _user = await api.getMe();
      } catch (_) {
        _token = null;
        api.setToken(null);
        await prefs.remove('dev_token');
      }
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    final token = 'dev-$email';
    api.setToken(token);
    try {
      _user = await api.getMe();
    } catch (_) {
      try {
        await api.register({
          'email': email,
          'name': email.split('@').first,
          'company_name': 'My Marina',
          'firebase_uid': token,
        });
      } catch (_) {}
      _user = await api.getMe();
    }
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('dev_token', token);
    notifyListeners();
  }

  Future<void> signUp(
      String email, String password, String name, String companyName) async {
    final token = 'dev-$email';
    api.setToken(token);
    await api.register({
      'email': email,
      'name': name,
      'company_name': companyName,
      'firebase_uid': token,
    });
    _user = await api.getMe();
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('dev_token', token);
    notifyListeners();
  }

  Future<void> signOut() async {
    _user = null;
    _token = null;
    api.setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('dev_token');
    notifyListeners();
  }
}
