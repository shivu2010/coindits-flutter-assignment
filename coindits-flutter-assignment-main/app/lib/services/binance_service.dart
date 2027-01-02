import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/market_models.dart';

/// Connects directly to Binance Spot REST & WebSocket APIs.
/// No separate backend server is required.
class BinanceService {
  BinanceService({http.Client? client}) : _client = client ?? http.Client();

  static const String _restBase = 'https://api.binance.com/api/v3';
  static const String _wsBase = 'wss://stream.binance.com:9443/stream';
  static const Duration _timeout = Duration(seconds: 12);
  static const List<String> _leveragedSuffixes = [
    'UPUSDT',
    'DOWNUSDT',
    'BULLUSDT',
    'BEARUSDT',
  ];

  static const List<String> _baseStreams = [
    '!ticker@arr',
    'btcusdt@aggTrade',
    'ethusdt@aggTrade',
    'solusdt@aggTrade',
  ];

  final http.Client _client;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  int _requestId = 1;
  bool _disposed = false;

  final _stateController = StreamController<SocketConnectionState>.broadcast();
  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  final Set<String> _activeKlineStreams = {};

  Stream<SocketConnectionState> get connectionState => _stateController.stream;
  Stream<Map<String, dynamic>> get messages => _messageController.stream;

  /// Fetches the top [limit] USDT spot pairs sorted by 24h quote volume.
  Future<List<MarketPair>> fetchTopMarkets({int limit = 30}) async {
    final uri = Uri.parse('$_restBase/ticker/24hr');
    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Binance API error (${res.statusCode})');
    }

    final rawList = jsonDecode(res.body) as List<dynamic>;
    final pairs = <MarketPair>[];

    for (final item in rawList) {
      final map = item as Map<String, dynamic>;
      final symbol = map['symbol'] as String? ?? '';
      if (!symbol.endsWith('USDT')) continue;
      if (_leveragedSuffixes.any((s) => symbol.endsWith(s))) continue;

      final count = (map['count'] as num?)?.toInt() ?? 0;
      if (count <= 0) continue;

      final pair = MarketPair.fromBinance24hr(map);
      if (pair.lastPrice > 0 && pair.quoteVolume > 0) {
        pairs.add(pair);
      }
    }

    pairs.sort((a, b) => b.quoteVolume.compareTo(a.quoteVolume));
    return pairs.take(limit).toList();
  }

  /// Fetches historical candlestick data for [symbol] and [interval].
  Future<List<Candle>> fetchKlines(
    String symbol,
    KlineInterval interval, {
    int limit = 100,
  }) async {
    final uri = Uri.parse(
      '$_restBase/klines?symbol=${symbol.toUpperCase()}&interval=${interval.label}&limit=$limit',
    );
    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Failed to load chart data (${res.statusCode})');
    }

    final rows = jsonDecode(res.body) as List<dynamic>;
    return rows
        .map((row) => Candle.fromBinanceRestRow(row as List<dynamic>))
        .toList();
  }

  /// Opens a persistent combined WebSocket stream to Binance Spot.
  void connectWebSocket() {
    if (_disposed) return;
    _reconnectTimer?.cancel();

    _stateController.add(
      _reconnectAttempts == 0
          ? SocketConnectionState.connecting
          : SocketConnectionState.reconnecting,
    );

    try {
      final streams = [..._baseStreams, ..._activeKlineStreams].join('/');
      final channel = WebSocketChannel.connect(
        Uri.parse('$_wsBase?streams=$streams'),
      );
      _channel = channel;

      channel.ready.then((_) {
        if (_disposed || _channel != channel) return;
        _reconnectAttempts = 0;
        _stateController.add(SocketConnectionState.connected);
      }).catchError((_) {
        if (!_disposed) _scheduleReconnect();
      });

      _subscription?.cancel();
      _subscription = channel.stream.listen(
        (raw) {
          try {
            final decoded = jsonDecode(raw.toString()) as Map<String, dynamic>;
            if (decoded.containsKey('stream') && decoded.containsKey('data')) {
              _messageController.add(decoded);
            }
          } catch (_) {
            // Ignore malformed or control frames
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
    final stream = '${symbol.toLowerCase()}@kline_${interval.label}';
    if (_activeKlineStreams.add(stream)) {
      _send({
        'method': 'SUBSCRIBE',
        'params': [stream],
        'id': _requestId++,
      });
    }
  }

  void unsubscribeKline(String symbol, KlineInterval interval) {
    final stream = '${symbol.toLowerCase()}@kline_${interval.label}';
    if (_activeKlineStreams.remove(stream)) {
      _send({
        'method': 'UNSUBSCRIBE',
        'params': [stream],
        'id': _requestId++,
      });
    }
  }

  void _send(Map<String, dynamic> payload) {
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {
      // Socket may still be connecting; active streams are included on reconnect.
    }
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    if (_reconnectTimer?.isActive ?? false) return;

    _stateController.add(SocketConnectionState.reconnecting);
    final delaySec = min(1 << _reconnectAttempts, 16);
    _reconnectAttempts += 1;

    _reconnectTimer = Timer(Duration(seconds: delaySec), () {
      if (!_disposed) connectWebSocket();
    });
  }

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
    _stateController.close();
    _messageController.close();
    _client.close();
  }
}
