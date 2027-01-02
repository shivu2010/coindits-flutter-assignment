import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_task/models/market_models.dart';

void main() {
  test('MarketPair.fromJson parses valid payload', () {
    final pair = MarketPair.fromJson({
      'symbol': 'BTCUSDT',
      'baseAsset': 'BTC',
      'quoteAsset': 'USDT',
      'lastPrice': 95000.5,
      'priceChangePercent': 2.35,
      'quoteVolume': 1500000000,
      'highPrice': 96000.0,
      'lowPrice': 92000.0,
    });

    expect(pair.symbol, 'BTCUSDT');
    expect(pair.baseAsset, 'BTC');
    expect(pair.lastPrice, 95000.5);
    expect(pair.priceChangePercent, 2.35);
  });

  test('Candle.fromJson computes bullish state', () {
    final candle = Candle.fromJson({
      'openTime': 1700000000000,
      'open': 100.0,
      'high': 110.0,
      'low': 98.0,
      'close': 105.0,
      'volume': 500.0,
      'closeTime': 1700000060000,
      'isFinal': true,
    });

    expect(candle.isBullish, isTrue);
    expect(candle.isFinal, isTrue);
  });

  test('WhaleTrade.fromJson parses side and USD value', () {
    final trade = WhaleTrade.fromJson({
      'id': 42,
      'symbol': 'ETHUSDT',
      'baseAsset': 'ETH',
      'side': 'BUY',
      'price': 3400.0,
      'quantity': 50.0,
      'usdValue': 170000.0,
      'timestamp': 1700000000000,
    });

    expect(trade.isBuy, isTrue);
    expect(trade.usdValue, 170000.0);
  });
}
