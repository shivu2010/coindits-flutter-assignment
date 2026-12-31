import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config/api_config.dart';
import '../models/market_models.dart';

enum SocketConnectionState { connecting, connected, reconnecting, disconnected }

class MarketSocketService {
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  bool _disposed = false;

  final _stateController = StreamController<SocketConnectionState>.broadcast();
  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  final Set<String> _activeKlineSubs = {};

  Stream<SocketConnectionState> get connectionState => _stateController.stream;
  Stream<Map<String, dynamic>> get messages => _messageController.stream;

  void connect() {
    if (_disposed) return;
    _reconnectTimer?.cancel();
    _stateController.add(
      _reconnectAttempts == 0
          ? SocketConnectionState.connecting
          : SocketConnectionState.reconnecting,
    );

    try {
      final channel = WebSocketChannel.connect(Uri.parse(ApiConfig.wsBaseUrl));
      _channel = channel;

      channel.ready.then((_) {
        if (_disposed || _channel != channel) return;
        _reconnectAttempts = 0;
        _stateController.add(SocketConnectionState.connected);
        // Re-subscribe any active chart streams after reconnect
        for (final key in _activeKlineSubs) {
          final parts = key.split(':');
          if (parts.length == 2) {
            _sendJson({
              'type': 'subscribe_kline',
              'symbol': parts[0],
              'interval': parts[1],
            });
          }
        }
      }).catchError((_) {
        if (!_disposed) _scheduleReconnect();
      });

      _subscription?.cancel();
      _subscription = channel.stream.listen(
        (raw) {
          try {
            final parsed = jsonDecode(raw.toString()) as Map<String, dynamic>;
            _messageController.add(parsed);
          } catch (_) {
            // Ignore malformed JSON frames
          }
        },
        onError: (_) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
        cancelOnError: true,
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void subscribeKline(String symbol, KlineInterval interval) {
    final key = '${symbol.toUpperCase()}:${interval.label}';
    _activeKlineSubs.add(key);
    _sendJson({
      'type': 'subscribe_kline',
      'symbol': symbol.toUpperCase(),
      'interval': interval.label,
    });
  }

  void unsubscribeKline(String symbol, KlineInterval interval) {
    final key = '${symbol.toUpperCase()}:${interval.label}';
    _activeKlineSubs.remove(key);
    _sendJson({
      'type': 'unsubscribe_kline',
      'symbol': symbol.toUpperCase(),
      'interval': interval.label,
    });
  }

  void _sendJson(Map<String, dynamic> payload) {
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {
      // Sink may not be ready yet; active subs will be sent on ready
    }
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    if (_reconnectTimer?.isActive ?? false) return;

    _stateController.add(SocketConnectionState.reconnecting);
    final seconds = min(1 << _reconnectAttempts, 16);
    _reconnectAttempts += 1;

    _reconnectTimer = Timer(Duration(seconds: seconds), () {
      if (!_disposed) connect();
    });
  }

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
    _stateController.close();
    _messageController.close();
  }
}
