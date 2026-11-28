import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'api_config.dart';

/// REST + Socket.IO client ready to connect to the Node.js/Express + FastAPI backend.
class ApiClient {
  final ApiConfig config;
  String? _jwtToken;
  io.Socket? _socket;

  ApiClient({required this.config});

  void setAuthToken(String? token) {
    _jwtToken = token;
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

  Future<Map<String, dynamic>?> postJson(String path, Map<String, dynamic> body) async {
    try {
      final res = await http
          .post(
            Uri.parse('${config.backendBaseUrl}$path'),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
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
