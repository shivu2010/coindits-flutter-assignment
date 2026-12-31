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
}

class SecretPayload {
  const SecretPayload({
    required this.configured,
    required this.decoded,
    required this.message,
  });

  final bool configured;
  final String? decoded;
  final String message;

  factory SecretPayload.fromJson(Map<String, dynamic> json) {
    return SecretPayload(
      configured: (json['configured'] as bool?) ?? false,
      decoded: json['decoded'] as String?,
      message: (json['message'] as String?) ?? '',
    );
  }
}
