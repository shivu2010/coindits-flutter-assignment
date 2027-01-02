import 'dart:async';
import 'package:get/get.dart';
import '../models/market_models.dart';
import 'market_controller.dart';

class CandlestickController extends GetxController {
  CandlestickController(this.initialPair);

  final MarketPair initialPair;
  final MarketController _market = Get.find<MarketController>();

  final interval = KlineInterval.h1.obs;
  final candles = <Candle>[].obs;
  final isLoading = true.obs;
  final error = RxnString();

  StreamSubscription<KlineUpdate>? _klineSub;

  MarketPair get livePair => _market.markets.firstWhere(
        (m) => m.symbol == initialPair.symbol,
        orElse: () => initialPair,
      );

  SocketConnectionState get socketState => _market.socketState.value;

  @override
  void onInit() {
    super.onInit();
    _klineSub = _market.klineUpdates.listen(_onKlineUpdate);
    loadInterval(interval.value);
  }

  Future<void> loadInterval(KlineInterval next) async {
    _market.unsubscribeKline(initialPair.symbol, interval.value);
    interval.value = next;
    isLoading.value = true;
    error.value = null;

    try {
      candles.value = await _market.fetchKlines(initialPair.symbol, next);
      _market.subscribeKline(initialPair.symbol, next);
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  void _onKlineUpdate(KlineUpdate update) {
    if (update.symbol != initialPair.symbol ||
        update.interval != interval.value ||
        candles.isEmpty) {
      return;
    }

    final last = candles.last;
    if (last.openTime == update.candle.openTime) {
      candles[candles.length - 1] = update.candle;
    } else if (update.candle.openTime > last.openTime) {
      candles.add(update.candle);
    }
  }

  @override
  void onClose() {
    _klineSub?.cancel();
    _market.unsubscribeKline(initialPair.symbol, interval.value);
    super.onClose();
  }
}
