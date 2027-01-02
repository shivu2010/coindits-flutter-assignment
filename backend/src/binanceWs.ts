import { EventEmitter } from 'node:events';
import WebSocket from 'ws';
import type { BinanceRestService } from './binanceRest.js';
import type { Candle, KlineInterval, MarketPair, WhaleTrade } from './types.js';

const BINANCE_WS_URL = 'wss://stream.binance.com:9443/stream';
const WHALE_THRESHOLD_USD = 100_000;
const BASE_STREAMS = [
  '!ticker@arr',
  'btcusdt@aggTrade',
  'ethusdt@aggTrade',
  'solusdt@aggTrade',
];

interface BinanceTickerEvent {
  s: string; // symbol
  c: string; // close/last price
  P: string; // price change percent
  q: string; // quote volume
  h: string; // high price
  l: string; // low price
}

interface BinanceAggTradeEvent {
  e: 'aggTrade';
  E: number; // event time
  s: string; // symbol
  a: number; // aggregate trade ID
  p: string; // price
  q: string; // quantity
  T: number; // trade time
  m: boolean; // is buyer the market maker (true => SELL, false => BUY)
}

interface BinanceKlineEvent {
  e: 'kline';
  s: string;
  k: {
    t: number; // open time
    T: number; // close time
    i: KlineInterval; // interval
    o: string;
    c: string;
    h: string;
    l: string;
    v: string;
    x: boolean; // is closed
  };
}

interface CombinedStreamEnvelope {
  stream?: string;
  data?: unknown;
}

/**
 * Maintains a single persistent WebSocket connection to Binance Spot,
 * multiplexing ticker updates, whale trade detection, and on-demand klines.
 */
export class BinanceWsManager extends EventEmitter {
  private ws: WebSocket | null = null;
  private reconnectAttempts = 0;
  private reconnectTimer: NodeJS.Timeout | null = null;
  private marketRefreshTimer: NodeJS.Timeout | null = null;
  private nextRequestId = 1;
  private isShuttingDown = false;

  private topMarkets = new Map<string, MarketPair>();
  private recentWhales: WhaleTrade[] = [];
  // Reference-counted dynamic kline streams: e.g. "btcusdt@kline_1m" -> count
  private readonly klineRefCounts = new Map<string, number>();

  constructor(private readonly restService: BinanceRestService) {
    super();
  }

  get isConnected(): boolean {
    return this.ws?.readyState === WebSocket.OPEN;
  }

  getMarketsSnapshot(): MarketPair[] {
    return Array.from(this.topMarkets.values()).sort(
      (a, b) => b.quoteVolume - a.quoteVolume,
    );
  }

  getWhalesSnapshot(): WhaleTrade[] {
    return [...this.recentWhales];
  }

  async start(): Promise<void> {
    await this.refreshTopMarkets();
    this.marketRefreshTimer = setInterval(() => {
      void this.refreshTopMarkets();
    }, 60_000);
    this.connect();
  }

  stop(): void {
    this.isShuttingDown = true;
    if (this.reconnectTimer) clearTimeout(this.reconnectTimer);
    if (this.marketRefreshTimer) clearInterval(this.marketRefreshTimer);
    this.ws?.close();
    this.ws = null;
  }

  subscribeKline(symbol: string, interval: KlineInterval): void {
    const stream = `${symbol.toLowerCase()}@kline_${interval}`;
    const count = this.klineRefCounts.get(stream) ?? 0;
    this.klineRefCounts.set(stream, count + 1);
    if (count === 0) {
      this.sendSubscribe([stream]);
    }
  }

  unsubscribeKline(symbol: string, interval: KlineInterval): void {
    const stream = `${symbol.toLowerCase()}@kline_${interval}`;
    const count = this.klineRefCounts.get(stream) ?? 0;
    if (count <= 1) {
      this.klineRefCounts.delete(stream);
      if (count === 1) {
        this.sendUnsubscribe([stream]);
      }
    } else {
      this.klineRefCounts.set(stream, count - 1);
    }
  }

  private async refreshTopMarkets(): Promise<void> {
    try {
      const markets = await this.restService.getTopUsdtMarkets(30);
      const next = new Map<string, MarketPair>();
      for (const market of markets) {
        // Preserve fresher WS price if already tracked
        const existing = this.topMarkets.get(market.symbol);
        next.set(market.symbol, existing ?? market);
      }
      this.topMarkets = next;
    } catch (err) {
      console.error('[BinanceWs] Failed to refresh top 30 markets:', err);
    }
  }

  private connect(): void {
    if (this.isShuttingDown) return;

    const activeDynamic = Array.from(this.klineRefCounts.keys());
    const initialStreams = [...BASE_STREAMS, ...activeDynamic].join('/');
    const url = `${BINANCE_WS_URL}?streams=${initialStreams}`;

    const socket = new WebSocket(url);
    this.ws = socket;

    socket.on('open', () => {
      console.log('[BinanceWs] Connected to Binance Spot WebSocket');
      this.reconnectAttempts = 0;
      this.emit('status', true);
    });

    socket.on('message', (raw) => {
      try {
        const msg = JSON.parse(raw.toString()) as CombinedStreamEnvelope;
        if (!msg.stream || !msg.data) return;
        this.handleStreamMessage(msg.stream, msg.data);
      } catch (err) {
        console.error('[BinanceWs] Parse error:', err);
      }
    });

    socket.on('ping', (data) => {
      socket.pong(data);
    });

    socket.on('close', () => {
      console.warn('[BinanceWs] Disconnected from Binance');
      this.emit('status', false);
      this.scheduleReconnect();
    });

    socket.on('error', (err) => {
      console.error('[BinanceWs] Socket error:', err.message);
      socket.close();
    });
  }

  private scheduleReconnect(): void {
    if (this.isShuttingDown || this.reconnectTimer) return;
    const delayMs = Math.min(1000 * 2 ** this.reconnectAttempts, 30_000);
    this.reconnectAttempts += 1;
    console.log(`[BinanceWs] Reconnecting in ${delayMs}ms...`);
    this.reconnectTimer = setTimeout(() => {
      this.reconnectTimer = null;
      this.connect();
    }, delayMs);
  }

  private sendSubscribe(streams: string[]): void {
    if (!this.isConnected || streams.length === 0) return;
    this.ws?.send(
      JSON.stringify({
        method: 'SUBSCRIBE',
        params: streams,
        id: this.nextRequestId++,
      }),
    );
  }

  private sendUnsubscribe(streams: string[]): void {
    if (!this.isConnected || streams.length === 0) return;
    this.ws?.send(
      JSON.stringify({
        method: 'UNSUBSCRIBE',
        params: streams,
        id: this.nextRequestId++,
      }),
    );
  }

  private handleStreamMessage(stream: string, data: unknown): void {
    if (stream === '!ticker@arr' && Array.isArray(data)) {
      this.handleTickerArray(data as BinanceTickerEvent[]);
      return;
    }

    if (stream.endsWith('@aggTrade')) {
      this.handleAggTrade(data as BinanceAggTradeEvent);
      return;
    }

    if (stream.includes('@kline_')) {
      this.handleKline(data as BinanceKlineEvent);
    }
  }

  private handleTickerArray(events: BinanceTickerEvent[]): void {
    let updated = false;
    for (const ev of events) {
      const existing = this.topMarkets.get(ev.s);
      if (!existing) continue;

      this.topMarkets.set(ev.s, {
        ...existing,
        lastPrice: Number(ev.c),
        priceChangePercent: Number(ev.P),
        quoteVolume: Number(ev.q),
        highPrice: Number(ev.h),
        lowPrice: Number(ev.l),
      });
      updated = true;
    }

    if (updated) {
      this.emit('tickers', this.getMarketsSnapshot());
    }
  }

  private handleAggTrade(ev: BinanceAggTradeEvent): void {
    const price = Number(ev.p);
    const quantity = Number(ev.q);
    const usdValue = price * quantity;
    if (!Number.isFinite(usdValue) || usdValue <= WHALE_THRESHOLD_USD) {
      return;
    }

    const trade: WhaleTrade = {
      id: ev.a,
      symbol: ev.s,
      baseAsset: ev.s.replace('USDT', ''),
      side: ev.m ? 'SELL' : 'BUY',
      price,
      quantity,
      usdValue,
      timestamp: ev.T,
    };

    this.recentWhales = [trade, ...this.recentWhales].slice(0, 50);
    this.emit('whale', trade);
  }

  private handleKline(ev: BinanceKlineEvent): void {
    const k = ev.k;
    const candle: Candle = {
      openTime: k.t,
      open: Number(k.o),
      high: Number(k.h),
      low: Number(k.l),
      close: Number(k.c),
      volume: Number(k.v),
      closeTime: k.T,
      isFinal: k.x,
    };

    this.emit('kline', {
      symbol: ev.s,
      interval: k.i,
      data: candle,
    });
  }
}
