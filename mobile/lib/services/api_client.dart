import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'api_config.dart';

/// REST + Socket.IO client connected to the Node.js/Express + MongoDB backend.
class ApiClient {
  static const _tokenPrefKey = 'visa_assist_jwt_token';
  final ApiConfig config;
  String? _jwtToken;
  io.Socket? _socket;

  ApiClient({required this.config});

  String? get jwtToken => _jwtToken;

  Future<void> initToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_tokenPrefKey);
      if (saved != null && saved.isNotEmpty) {
        _jwtToken = saved;
      }
    } catch (_) {}
  }

  void setAuthToken(String? token) {
    _jwtToken = token;
    _persistToken(token);
  }

  void _persistToken(String? token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (token != null && token.isNotEmpty) {
        await prefs.setString(_tokenPrefKey, token);
      } else {
        await prefs.remove(_tokenPrefKey);
      }
    } catch (_) {}
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_jwtToken != null) 'Authorization': 'Bearer $_jwtToken',
      };

  Future<bool> checkBackendHealth() async {
    try {
      final res = await http
          .get(Uri.parse('${config.backendBaseUrl}/api/health'), headers: _headers)
          .timeout(const Duration(seconds: 3));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final res = await http
          .post(
            Uri.parse('${config.backendBaseUrl}$path'),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      decoded['statusCode'] = res.statusCode;
      return decoded;
    } catch (e) {
      return {
        'success': false,
        'message': 'Cannot connect to backend server: $e',
        'networkError': true,
      };
    }
  }

  Future<Map<String, dynamic>> getJson(String path) async {
    try {
      final res = await http
          .get(
            Uri.parse('${config.backendBaseUrl}$path'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 10));

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      decoded['statusCode'] = res.statusCode;
      return decoded;
    } catch (e) {
      return {
        'success': false,
        'message': 'Cannot connect to backend server: $e',
        'networkError': true,
      };
    }
  }

  void connectSocket({
    required String applicationId,
    required void Function(dynamic data) onNewMessage,
    required void Function(dynamic data) onNotification,
  }) {
    if (!config.useLiveBackend) return;
    _socket?.dispose();
    _socket = io.io(
      config.backendBaseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .setExtraHeaders(_jwtToken != null ? {'Authorization': 'Bearer $_jwtToken'} : {})
          .build(),
    );
    _socket!.connect();
    _socket!.onConnect((_) {
      _socket!.emit('join_application', applicationId);
    });
    _socket!.on('new_message', onNewMessage);
    _socket!.on('notification', onNotification);
  }

  void emitSocketMessage(Map<String, dynamic> payload) {
    if (config.useLiveBackend && _socket != null && _socket!.connected) {
      _socket!.emit('send_message', payload);
    }
  }

  void disposeSocket() {
    _socket?.dispose();
    _socket = null;
  }
}
