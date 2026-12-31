import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/market_models.dart';
import '../services/market_api_service.dart';
import '../services/market_socket_service.dart';

enum PriceFlash { none, up, down }

class KlineUpdate {
  const KlineUpdate({
    required this.symbol,
    required this.interval,
    required this.candle,
  });

  final String symbol;
  final KlineInterval interval;
  final Candle candle;
}

class MarketProvider extends ChangeNotifier {
  MarketProvider({
    MarketApiService? apiService,
    MarketSocketService? socketService,
  })  : _api = apiService ?? MarketApiService(),
        _socket = socketService ?? MarketSocketService();

  final MarketApiService _api;
  final MarketSocketService _socket;

  StreamSubscription<SocketConnectionState>? _stateSub;
  StreamSubscription<Map<String, dynamic>>? _msgSub;
  final Map<String, Timer> _flashTimers = {};
  final _klineController = StreamController<KlineUpdate>.broadcast();

  List<MarketPair> _markets = [];
  bool _marketsLoading = true;
  String? _marketsError;

  final Map<String, PriceFlash> _flashDirections = {};

  List<WhaleTrade> _whales = [];
  bool _whalesLoading = true;
  String? _whalesError;

  SecretPayload? _secret;
  bool _secretLoading = false;
  String? _secretError;

  SocketConnectionState _socketState = SocketConnectionState.connecting;

  List<MarketPair> get markets => _markets;
  bool get marketsLoading => _marketsLoading;
  String? get marketsError => _marketsError;

  List<WhaleTrade> get whales => _whales;
  bool get whalesLoading => _whalesLoading;
  String? get whalesError => _whalesError;

  SecretPayload? get secret => _secret;
  bool get secretLoading => _secretLoading;
  String? get secretError => _secretError;

  SocketConnectionState get socketState => _socketState;
  Stream<KlineUpdate> get klineUpdates => _klineController.stream;

  PriceFlash flashFor(String symbol) =>
      _flashDirections[symbol] ?? PriceFlash.none;

  void init() {
    _stateSub = _socket.connectionState.listen((state) {
      _socketState = state;
      notifyListeners();
    });

    _msgSub = _socket.messages.listen(_handleSocketMessage);
    _socket.connect();

    loadMarkets();
    loadWhales();
  }

  Future<void> loadMarkets() async {
    _marketsLoading = true;
    _marketsError = null;
    notifyListeners();

    try {
      final result = await _api.fetchMarkets();
      _markets = result;
    } catch (e) {
      _marketsError = e.toString();
    } finally {
      _marketsLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadWhales() async {
    _whalesLoading = true;
    _whalesError = null;
    notifyListeners();

    try {
      _whales = await _api.fetchWhales();
    } catch (e) {
      _whalesError = e.toString();
    } finally {
      _whalesLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadSecret() async {
    _secretLoading = true;
    _secretError = null;
    notifyListeners();

    try {
      _secret = await _api.fetchSecret();
    } catch (e) {
      _secretError = e.toString();
    } finally {
      _secretLoading = false;
      notifyListeners();
    }
  }

  Future<List<Candle>> fetchKlines(String symbol, KlineInterval interval) {
    return _api.fetchKlines(symbol, interval);
  }

  void subscribeKline(String symbol, KlineInterval interval) {
    _socket.subscribeKline(symbol, interval);
  }

  void unsubscribeKline(String symbol, KlineInterval interval) {
    _socket.unsubscribeKline(symbol, interval);
  }

  void _handleSocketMessage(Map<String, dynamic> msg) {
    final type = msg['type'] as String?;
    if (type == 'tickers') {
      final rawList = (msg['data'] as List<dynamic>? ?? []);
      final incoming = rawList
          .map((e) => MarketPair.fromJson(e as Map<String, dynamic>))
          .toList();
      _applyTickerUpdates(incoming);
    } else if (type == 'whale') {
      final raw = msg['data'] as Map<String, dynamic>?;
      if (raw != null) {
        final trade = WhaleTrade.fromJson(raw);
        _whales = [trade, ..._whales].take(100).toList();
        _whalesLoading = false;
        _whalesError = null;
        notifyListeners();
      }
    } else if (type == 'kline') {
      final symbol = msg['symbol'] as String?;
      final intervalRaw = msg['interval'] as String?;
      final rawCandle = msg['data'] as Map<String, dynamic>?;
      if (symbol != null && intervalRaw != null && rawCandle != null) {
        _klineController.add(
          KlineUpdate(
            symbol: symbol,
            interval: KlineInterval.fromString(intervalRaw),
            candle: Candle.fromJson(rawCandle),
          ),
        );
      }
    }
  }

  void _applyTickerUpdates(List<MarketPair> incoming) {
    final previousPrices = {
      for (final m in _markets) m.symbol: m.lastPrice,
    };

    for (final next in incoming) {
      final prev = previousPrices[next.symbol];
      if (prev != null && next.lastPrice != prev) {
        _triggerFlash(
          next.symbol,
          next.lastPrice > prev ? PriceFlash.up : PriceFlash.down,
        );
      }
    }

    _markets = incoming;
    _marketsLoading = false;
    _marketsError = null;
    notifyListeners();
  }

  void _triggerFlash(String symbol, PriceFlash direction) {
    _flashDirections[symbol] = direction;
    _flashTimers[symbol]?.cancel();
    _flashTimers[symbol] = Timer(const Duration(milliseconds: 500), () {
      _flashDirections[symbol] = PriceFlash.none;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    for (final timer in _flashTimers.values) {
      timer.cancel();
    }
    _stateSub?.cancel();
    _msgSub?.cancel();
    _klineController.close();
    _socket.dispose();
    super.dispose();
  }
}
