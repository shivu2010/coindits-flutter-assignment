enum SocketConnectionState { connecting, connected, reconnecting, disconnected }

enum PriceFlash { none, up, down }

enum KlineInterval {
  m1('1m'),
  m15('15m'),
  h1('1h'),
  d1('1d');

  const KlineInterval(this.label);
  final String label;

  static KlineInterval fromString(String raw) {
    return KlineInterval.values.firstWhere(
      (e) => e.label == raw,
      orElse: () => KlineInterval.h1,
    );
  }
}

class MarketPair {
  const MarketPair({
    required this.symbol,
    required this.baseAsset,
    required this.quoteAsset,
    required this.lastPrice,
    required this.priceChangePercent,
    required this.quoteVolume,
    required this.highPrice,
    required this.lowPrice,
  });

  final String symbol;
  final String baseAsset;
  final String quoteAsset;
  final double lastPrice;
  final double priceChangePercent;
  final double quoteVolume;
  final double highPrice;
  final double lowPrice;

  MarketPair copyWith({
    double? lastPrice,
    double? priceChangePercent,
    double? quoteVolume,
    double? highPrice,
    double? lowPrice,
  }) {
    return MarketPair(
      symbol: symbol,
      baseAsset: baseAsset,
      quoteAsset: quoteAsset,
      lastPrice: lastPrice ?? this.lastPrice,
      priceChangePercent: priceChangePercent ?? this.priceChangePercent,
      quoteVolume: quoteVolume ?? this.quoteVolume,
      highPrice: highPrice ?? this.highPrice,
      lowPrice: lowPrice ?? this.lowPrice,
    );
  }

  factory MarketPair.fromJson(Map<String, dynamic> json) {
    return MarketPair(
      symbol: json['symbol'] as String,
      baseAsset: json['baseAsset'] as String,
      quoteAsset: json['quoteAsset'] as String,
      lastPrice: (json['lastPrice'] as num).toDouble(),
      priceChangePercent: (json['priceChangePercent'] as num).toDouble(),
      quoteVolume: (json['quoteVolume'] as num).toDouble(),
      highPrice: (json['highPrice'] as num).toDouble(),
      lowPrice: (json['lowPrice'] as num).toDouble(),
    );
  }

  /// Parses Binance REST `/api/v3/ticker/24hr` item.
  factory MarketPair.fromBinance24hr(Map<String, dynamic> json) {
    final symbol = json['symbol'] as String;
    return MarketPair(
      symbol: symbol,
      baseAsset: symbol.replaceAll('USDT', ''),
      quoteAsset: 'USDT',
      lastPrice: double.tryParse(json['lastPrice'].toString()) ?? 0,
      priceChangePercent:
          double.tryParse(json['priceChangePercent'].toString()) ?? 0,
      quoteVolume: double.tryParse(json['quoteVolume'].toString()) ?? 0,
      highPrice: double.tryParse(json['highPrice'].toString()) ?? 0,
      lowPrice: double.tryParse(json['lowPrice'].toString()) ?? 0,
    );
  }
}

class Candle {
  const Candle({
    required this.openTime,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
    required this.closeTime,
    required this.isFinal,
  });

  final int openTime;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;
  final int closeTime;
  final bool isFinal;

  bool get isBullish => close >= open;

  factory Candle.fromJson(Map<String, dynamic> json) {
    return Candle(
      openTime: (json['openTime'] as num).toInt(),
      open: (json['open'] as num).toDouble(),
      high: (json['high'] as num).toDouble(),
      low: (json['low'] as num).toDouble(),
      close: (json['close'] as num).toDouble(),
      volume: (json['volume'] as num).toDouble(),
      closeTime: (json['closeTime'] as num).toInt(),
      isFinal: (json['isFinal'] as bool?) ?? true,
    );
  }

  /// Parses Binance REST `/api/v3/klines` array row.
  factory Candle.fromBinanceRestRow(List<dynamic> row) {
    return Candle(
      openTime: (row[0] as num).toInt(),
      open: double.parse(row[1].toString()),
      high: double.parse(row[2].toString()),
      low: double.parse(row[3].toString()),
      close: double.parse(row[4].toString()),
      volume: double.parse(row[5].toString()),
      closeTime: (row[6] as num).toInt(),
      isFinal: true,
    );
  }

  /// Parses Binance WebSocket `<symbol>@kline_<interval>` `k` payload.
  factory Candle.fromBinanceWs(Map<String, dynamic> k) {
    return Candle(
      openTime: (k['t'] as num).toInt(),
      open: double.parse(k['o'].toString()),
      high: double.parse(k['h'].toString()),
      low: double.parse(k['l'].toString()),
      close: double.parse(k['c'].toString()),
      volume: double.parse(k['v'].toString()),
      closeTime: (k['T'] as num).toInt(),
      isFinal: (k['x'] as bool?) ?? false,
    );
  }
}

class WhaleTrade {
  const WhaleTrade({
    required this.id,
    required this.symbol,
    required this.baseAsset,
    required this.side,
    required this.price,
    required this.quantity,
    required this.usdValue,
    required this.timestamp,
  });

  final int id;
  final String symbol;
  final String baseAsset;
  final String side;
  final double price;
  final double quantity;
  final double usdValue;
  final int timestamp;

  bool get isBuy => side == 'BUY';

  factory WhaleTrade.fromJson(Map<String, dynamic> json) {
    return WhaleTrade(
      id: (json['id'] as num).toInt(),
      symbol: json['symbol'] as String,
      baseAsset: json['baseAsset'] as String,
      side: json['side'] as String,
      price: (json['price'] as num).toDouble(),
      quantity: (json['quantity'] as num).toDouble(),
      usdValue: (json['usdValue'] as num).toDouble(),
      timestamp: (json['timestamp'] as num).toInt(),
    );
  }

  /// Parses Binance WebSocket `<symbol>@aggTrade` event.
  factory WhaleTrade.fromBinanceAggTrade(Map<String, dynamic> json) {
    final symbol = json['s'] as String;
    final price = double.parse(json['p'].toString());
    final quantity = double.parse(json['q'].toString());
    final isBuyerMaker = (json['m'] as bool?) ?? false;

    return WhaleTrade(
      id: (json['a'] as num).toInt(),
      symbol: symbol,
      baseAsset: symbol.replaceAll('USDT', ''),
      side: isBuyerMaker ? 'SELL' : 'BUY',
      price: price,
      quantity: quantity,
      usdValue: price * quantity,
      timestamp: (json['T'] as num).toInt(),
    );
  }
}
