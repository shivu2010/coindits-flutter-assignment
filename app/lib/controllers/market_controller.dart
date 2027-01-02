import 'dart:async';
import 'package:get/get.dart';
import '../models/market_models.dart';
import '../services/binance_service.dart';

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

class MarketController extends GetxController {
  MarketController({BinanceService? service})
      : _service = service ?? BinanceService();

  static const double _whaleThresholdUsd = 100000;

  final BinanceService _service;

  // Navigation & Connection
  final selectedTab = 0.obs;
  final socketState = SocketConnectionState.connecting.obs;

  // Live Market & Heatmap
  final markets = <MarketPair>[].obs;
  final marketsLoading = true.obs;
  final marketsError = RxnString();
  final flashDirections = <String, PriceFlash>{}.obs;
  final searchQuery = ''.obs;

  // Whale Trades (> $100k on BTC, ETH, SOL)
  final whales = <WhaleTrade>[].obs;
  final whaleFilter = 'ALL'.obs;

  List<MarketPair> get filteredMarkets {
    final q = searchQuery.value.trim().toUpperCase();
    if (q.isEmpty) return markets;
    return markets.where((m) => m.baseAsset.contains(q)).toList();
  }

  List<WhaleTrade> get filteredWhales {
    final f = whaleFilter.value;
    if (f == 'ALL') return whales;
    return whales.where((w) => w.baseAsset == f).toList();
  }

  final Map<String, Timer> _flashTimers = {};
  final _klineController = StreamController<KlineUpdate>.broadcast();
  StreamSubscription<SocketConnectionState>? _stateSub;
  StreamSubscription<Map<String, dynamic>>? _msgSub;

  Stream<KlineUpdate> get klineUpdates => _klineController.stream;

  PriceFlash flashFor(String symbol) =>
      flashDirections[symbol] ?? PriceFlash.none;

  @override
  void onInit() {
    super.onInit();
    _stateSub = _service.connectionState.listen((state) {
      socketState.value = state;
    });
    _msgSub = _service.messages.listen(_handleStreamMessage);
    _service.connectWebSocket();
    loadMarkets();
  }

  Future<void> loadMarkets() async {
    marketsLoading.value = true;
    marketsError.value = null;

    try {
      markets.value = await _service.fetchTopMarkets(limit: 30);
    } catch (e) {
      marketsError.value = e.toString();
    } finally {
      marketsLoading.value = false;
    }
  }

  Future<List<Candle>> fetchKlines(String symbol, KlineInterval interval) {
    return _service.fetchKlines(symbol, interval);
  }

  void subscribeKline(String symbol, KlineInterval interval) {
    _service.subscribeKline(symbol, interval);
  }

  void unsubscribeKline(String symbol, KlineInterval interval) {
    _service.unsubscribeKline(symbol, interval);
  }

  void _handleStreamMessage(Map<String, dynamic> envelope) {
    final stream = envelope['stream'] as String? ?? '';
    final data = envelope['data'];

    if (stream == '!ticker@arr' && data is List) {
      _handleTickerArray(data);
    } else if (stream.endsWith('@aggTrade') && data is Map<String, dynamic>) {
      _handleWhaleTrade(data);
    } else if (stream.contains('@kline_') && data is Map<String, dynamic>) {
      _handleKlineEvent(data);
    }
  }

  void _handleTickerArray(List<dynamic> events) {
    if (markets.isEmpty) return;

    // Build quick lookup from incoming WS events
    final incomingBySymbol = <String, Map<String, dynamic>>{};
    for (final item in events) {
      final map = item as Map<String, dynamic>;
      final symbol = map['s'] as String?;
      if (symbol != null) incomingBySymbol[symbol] = map;
    }

    var changed = false;
    final updated = <MarketPair>[];

    for (final current in markets) {
      final ev = incomingBySymbol[current.symbol];
      if (ev == null) {
        updated.add(current);
        continue;
      }

      final nextPrice = double.tryParse(ev['c'].toString()) ?? current.lastPrice;
      final nextChange =
          double.tryParse(ev['P'].toString()) ?? current.priceChangePercent;
      final nextVol = double.tryParse(ev['q'].toString()) ?? current.quoteVolume;
      final nextHigh = double.tryParse(ev['h'].toString()) ?? current.highPrice;
      final nextLow = double.tryParse(ev['l'].toString()) ?? current.lowPrice;

      if (nextPrice != current.lastPrice) {
        _triggerFlash(
          current.symbol,
          nextPrice > current.lastPrice ? PriceFlash.up : PriceFlash.down,
        );
      }

      updated.add(
        current.copyWith(
          lastPrice: nextPrice,
          priceChangePercent: nextChange,
          quoteVolume: nextVol,
          highPrice: nextHigh,
          lowPrice: nextLow,
        ),
      );
      changed = true;
    }

    if (changed) {
      updated.sort((a, b) => b.quoteVolume.compareTo(a.quoteVolume));
      markets.value = updated;
    }
  }

  void _handleWhaleTrade(Map<String, dynamic> data) {
    final trade = WhaleTrade.fromBinanceAggTrade(data);
    if (trade.usdValue <= _whaleThresholdUsd) return;

    whales.insert(0, trade);
    if (whales.length > 100) {
      whales.removeRange(100, whales.length);
    }
  }

  void _handleKlineEvent(Map<String, dynamic> data) {
    final symbol = data['s'] as String?;
    final k = data['k'] as Map<String, dynamic>?;
    if (symbol == null || k == null) return;

    final intervalRaw = k['i'] as String? ?? '1h';
    _klineController.add(
      KlineUpdate(
        symbol: symbol,
        interval: KlineInterval.fromString(intervalRaw),
        candle: Candle.fromBinanceWs(k),
      ),
    );
  }

  void _triggerFlash(String symbol, PriceFlash direction) {
    flashDirections[symbol] = direction;
    _flashTimers[symbol]?.cancel();
    _flashTimers[symbol] = Timer(const Duration(milliseconds: 500), () {
      flashDirections[symbol] = PriceFlash.none;
    });
  }

  @override
  void onClose() {
    for (final timer in _flashTimers.values) {
      timer.cancel();
    }
    _stateSub?.cancel();
    _msgSub?.cancel();
    _klineController.close();
    _service.dispose();
    super.onClose();
  }
}
