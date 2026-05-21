import 'dart:convert';
import 'dart:async';

import 'package:http/http.dart' as http;

import 'api_config.dart';

class AuthApiService {
  AuthApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  // Keep localhost and use USB reverse tunnel for phone:
  // adb reverse tcp:8080 tcp:80
  static const String _baseUrl = ApiConfig.baseUrl;

  Future<String?> register({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('$_baseUrl/register.php');
    try {
      final response = await _client
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 15));

      return _parseError(response);
    } on TimeoutException {
      return 'Сервер не ответил. Проверь WAMP и адрес API.';
    } catch (_) {
      return 'Нет соединения с сервером. Запусти WAMP и выполни: adb reverse tcp:8080 tcp:80';
    }
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('$_baseUrl/login.php');
    try {
      final response = await _client
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 15));

      return _parseError(response);
    } on TimeoutException {
      return 'Сервер не ответил. Проверь WAMP и адрес API.';
    } catch (_) {
      return 'Нет соединения с сервером. Запусти WAMP и выполни: adb reverse tcp:8080 tcp:80';
    }
  }

  String? _parseError(http.Response response) {
    Map<String, dynamic> data = {};
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return null;
      }
      return 'Ошибка сервера (${response.statusCode})';
    }

    final ok = data['ok'] == true;
    if (response.statusCode >= 200 && response.statusCode < 300 && ok) {
      return null;
    }

    final message = data['message']?.toString().trim();
    if (message != null && message.isNotEmpty) {
      return message;
    }
    return 'Ошибка сервера (${response.statusCode})';
  }

}
