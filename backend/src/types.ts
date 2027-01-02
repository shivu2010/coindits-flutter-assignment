export type KlineInterval = '1m' | '15m' | '1h' | '1d';

export interface MarketPair {
  symbol: string;
  baseAsset: string;
  quoteAsset: string;
  lastPrice: number;
  priceChangePercent: number;
  quoteVolume: number;
  highPrice: number;
  lowPrice: number;
}

export interface Candle {
  openTime: number;
  open: number;
  high: number;
  low: number;
  close: number;
  volume: number;
  closeTime: number;
  isFinal: boolean;
}

export interface WhaleTrade {
  id: number;
  symbol: string;
  baseAsset: string;
  side: 'BUY' | 'SELL';
  price: number;
  quantity: number;
  usdValue: number;
  timestamp: number;
}

export type ClientWsOutgoingMessage =
  | { type: 'tickers'; data: MarketPair[] }
  | { type: 'kline'; symbol: string; interval: KlineInterval; data: Candle }
  | { type: 'whale'; data: WhaleTrade }
  | { type: 'status'; binanceConnected: boolean };

export type ClientWsIncomingMessage =
  | { type: 'subscribe_kline'; symbol: string; interval: KlineInterval }
  | { type: 'unsubscribe_kline'; symbol: string; interval: KlineInterval };
