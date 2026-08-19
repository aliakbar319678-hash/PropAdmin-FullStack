import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:tenant_and_landlord_application/core/api_constants.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  io.Socket? _socket;
  final _storage = const FlutterSecureStorage();

  io.Socket? get socket => _socket;
  bool get isConnected => _socket?.connected == true;

  Future<void> connect() async {
    // If already connected, skip
    if (_socket != null && _socket!.connected) return;

    final token = await _storage.read(key: 'auth_token');
    if (token == null) return;

    // Disconnect any stale socket before creating new one
    if (_socket != null) {
      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
    }

    _socket = io.io(
      ApiConstants.socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling']) // fallback to polling if websocket fails
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(10)
          .setReconnectionDelay(2000)
          .setAuth({'token': token})
          .build(),
    );

    _socket!.connect();

    _socket!.onConnect((_) {
      debugPrint('[Socket] Connected to ${ApiConstants.socketUrl}');
    });

    _socket!.onReconnect((_) {
      debugPrint('[Socket] Reconnected');
    });

    _socket!.onDisconnect((_) {
      debugPrint('[Socket] Disconnected');
    });

    _socket!.onConnectError((err) {
      debugPrint('[Socket] Connection error: $err');
    });

    _socket!.onError((err) {
      debugPrint('[Socket] Error: $err');
    });
  }

  /// Listen to a specific event. Re-connects automatically if needed.
  Future<void> on(String event, Function(dynamic) handler) async {
    await connect();
    _socket?.on(event, handler);
  }

  /// Remove a specific event listener.
  void off(String event, Function(dynamic) handler) {
    _socket?.off(event, handler);
  }

  void disconnect() {
    if (_socket != null) {
      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
    }
  }

  /// Force a fresh reconnect (e.g., after login with new token).
  Future<void> reconnect() async {
    disconnect();
    await connect();
  }
}
