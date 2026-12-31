import { TtlCache } from './cache.js';
import type { Candle, KlineInterval, MarketPair } from './types.js';

const BINANCE_REST_BASE = 'https://api.binance.com/api/v3';
const VALID_INTERVALS = new Set<KlineInterval>(['1m', '15m', '1h', '1d']);

interface Binance24hrTicker {
  symbol: string;
  lastPrice: string;
  priceChangePercent: string;
  quoteVolume: string;
  highPrice: string;
  lowPrice: string;
  count: number;
}

type BinanceKlineRow = [
  number, // openTime
  string, // open
  string, // high
  string, // low
  string, // close
  string, // volume
  number, // closeTime
  ...unknown[],
];

// Exclude leveraged tokens (e.g., BTCUPUSDT, ETHDOWNUSDT) from spot market list
const LEVERAGED_SUFFIXES = ['UPUSDT', 'DOWNUSDT', 'BULLUSDT', 'BEARUSDT'];

export class BinanceRestService {
  private readonly marketsCache = new TtlCache<MarketPair[]>(15_000);
  private readonly klinesCache = new TtlCache<Candle[]>(10_000);

  async getTopUsdtMarkets(limit = 30): Promise<MarketPair[]> {
    const cacheKey = `top_usdt_${limit}`;
    const cached = this.marketsCache.get(cacheKey);
    if (cached) return cached;

    const response = await fetch(`${BINANCE_REST_BASE}/ticker/24hr`);
    if (!response.ok) {
      throw new Error(`Binance REST /ticker/24hr failed: ${response.status}`);
    }

    const raw = (await response.json()) as Binance24hrTicker[];

    const pairs: MarketPair[] = raw
      .filter((item) => {
        if (!item.symbol.endsWith('USDT')) return false;
        if (LEVERAGED_SUFFIXES.some((s) => item.symbol.endsWith(s))) return false;
        const vol = Number(item.quoteVolume);
        const price = Number(item.lastPrice);
        return Number.isFinite(vol) && vol > 0 && Number.isFinite(price) && price > 0 && item.count > 0;
      })
      .sort((a, b) => Number(b.quoteVolume) - Number(a.quoteVolume))
      .slice(0, limit)
      .map((item) => ({
        symbol: item.symbol,
        baseAsset: item.symbol.slice(0, -4),
        quoteAsset: 'USDT',
        lastPrice: Number(item.lastPrice),
        priceChangePercent: Number(item.priceChangePercent),
        quoteVolume: Number(item.quoteVolume),
        highPrice: Number(item.highPrice),
        lowPrice: Number(item.lowPrice),
      }));

    this.marketsCache.set(cacheKey, pairs);
    return pairs;
  }

  async getKlines(
    symbol: string,
    interval: KlineInterval,
    limit = 100,
  ): Promise<Candle[]> {
    const upperSymbol = symbol.toUpperCase();
    if (!VALID_INTERVALS.has(interval)) {
      throw new Error(`Unsupported interval: ${interval}`);
    }

    const safeLimit = Math.min(Math.max(limit, 10), 500);
    const cacheKey = `${upperSymbol}_${interval}_${safeLimit}`;
    const cached = this.klinesCache.get(cacheKey);
    if (cached) return cached;

    const url = new URL(`${BINANCE_REST_BASE}/klines`);
    url.searchParams.set('symbol', upperSymbol);
    url.searchParams.set('interval', interval);
    url.searchParams.set('limit', String(safeLimit));

    const response = await fetch(url);
    if (!response.ok) {
      throw new Error(`Binance REST /klines failed: ${response.status}`);
    }

    const raw = (await response.json()) as BinanceKlineRow[];
    const candles: Candle[] = raw.map((row) => ({
      openTime: row[0],
      open: Number(row[1]),
      high: Number(row[2]),
      low: Number(row[3]),
      close: Number(row[4]),
      volume: Number(row[5]),
      closeTime: row[6],
      isFinal: true,
    }));

    this.klinesCache.set(cacheKey, candles);
    return candles;
  }
}
