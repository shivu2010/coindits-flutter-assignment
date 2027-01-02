import 'dotenv/config';
import http from 'node:http';
import cors from 'cors';
import express from 'express';
import { WebSocket, WebSocketServer } from 'ws';
import { BinanceRestService } from './binanceRest.js';
import { BinanceWsManager } from './binanceWs.js';
import { decodeSecret } from './secret.js';
import type {
  ClientWsIncomingMessage,
  ClientWsOutgoingMessage,
  KlineInterval,
} from './types.js';

const PORT = Number(process.env.PORT || 3000);
const VALID_INTERVALS = new Set<KlineInterval>(['1m', '15m', '1h', '1d']);

const app = express();
app.use(cors());
app.use(express.json());

const restService = new BinanceRestService();
const binanceWs = new BinanceWsManager(restService);

app.get('/health', (_req, res) => {
  res.json({
    ok: true,
    binanceConnected: binanceWs.isConnected,
  });
});

app.get('/api/markets', async (_req, res) => {
  try {
    const snapshot = binanceWs.getMarketsSnapshot();
    if (snapshot.length > 0) {
      res.json({ data: snapshot });
      return;
    }
    const fresh = await restService.getTopUsdtMarkets(30);
    res.json({ data: fresh });
  } catch (err) {
    const message = err instanceof Error ? err.message : 'Failed to load markets';
    res.status(502).json({ error: message });
  }
});

app.get('/api/klines/:symbol', async (req, res) => {
  try {
    const symbol = req.params.symbol.toUpperCase();
    const interval = (req.query.interval as KlineInterval) || '1h';
    const limit = Number(req.query.limit || 100);

    if (!VALID_INTERVALS.has(interval)) {
      res.status(400).json({ error: 'Invalid interval. Use 1m, 15m, 1h, or 1d.' });
      return;
    }

    const candles = await restService.getKlines(symbol, interval, limit);
    res.json({ data: candles });
  } catch (err) {
    const message = err instanceof Error ? err.message : 'Failed to load klines';
    res.status(502).json({ error: message });
  }
});

app.get('/api/whales', (_req, res) => {
  res.json({ data: binanceWs.getWhalesSnapshot() });
});

app.get('/secret', (_req, res) => {
  const result = decodeSecret(process.env.SECRET_XOR_KEY);
  res.json(result);
});

const server = http.createServer(app);
const wss = new WebSocketServer({ server, path: '/ws' });

// Track each client's active kline subscriptions so we clean up on disconnect
const clientSubscriptions = new Map<WebSocket, Set<string>>();

function sendToClient(client: WebSocket, payload: ClientWsOutgoingMessage): void {
  if (client.readyState === WebSocket.OPEN) {
    client.send(JSON.stringify(payload));
  }
}

function broadcast(payload: ClientWsOutgoingMessage): void {
  const encoded = JSON.stringify(payload);
  for (const client of wss.clients) {
    if (client.readyState === WebSocket.OPEN) {
      client.send(encoded);
    }
  }
}

wss.on('connection', (client) => {
  clientSubscriptions.set(client, new Set());
  sendToClient(client, {
    type: 'status',
    binanceConnected: binanceWs.isConnected,
  });

  const markets = binanceWs.getMarketsSnapshot();
  if (markets.length > 0) {
    sendToClient(client, { type: 'tickers', data: markets });
  }

  client.on('message', (raw) => {
    try {
      const msg = JSON.parse(raw.toString()) as ClientWsIncomingMessage;
      const subs = clientSubscriptions.get(client);
      if (!subs) return;

      if (msg.type === 'subscribe_kline' && VALID_INTERVALS.has(msg.interval)) {
        const key = `${msg.symbol.toUpperCase()}:${msg.interval}`;
        if (!subs.has(key)) {
          subs.add(key);
          binanceWs.subscribeKline(msg.symbol, msg.interval);
        }
      } else if (
        msg.type === 'unsubscribe_kline' &&
        VALID_INTERVALS.has(msg.interval)
      ) {
        const key = `${msg.symbol.toUpperCase()}:${msg.interval}`;
        if (subs.delete(key)) {
          binanceWs.unsubscribeKline(msg.symbol, msg.interval);
        }
      }
    } catch {
      // Ignore malformed client messages
    }
  });

  client.on('close', () => {
    const subs = clientSubscriptions.get(client);
    if (subs) {
      for (const key of subs) {
        const [symbol, interval] = key.split(':') as [string, KlineInterval];
        binanceWs.unsubscribeKline(symbol, interval);
      }
      clientSubscriptions.delete(client);
    }
  });
});

binanceWs.on('status', (binanceConnected: boolean) => {
  broadcast({ type: 'status', binanceConnected });
});

binanceWs.on('tickers', (data) => {
  broadcast({ type: 'tickers', data });
});

binanceWs.on('whale', (data) => {
  broadcast({ type: 'whale', data });
});

binanceWs.on('kline', (payload: { symbol: string; interval: KlineInterval; data: unknown }) => {
  const key = `${payload.symbol.toUpperCase()}:${payload.interval}`;
  const message = JSON.stringify({
    type: 'kline',
    symbol: payload.symbol,
    interval: payload.interval,
    data: payload.data,
  });

  for (const [client, subs] of clientSubscriptions.entries()) {
    if (subs.has(key) && client.readyState === WebSocket.OPEN) {
      client.send(message);
    }
  }
});

async function main(): Promise<void> {
  await binanceWs.start();
  server.listen(PORT, () => {
    console.log(`Coindits backend listening on http://localhost:${PORT}`);
  });
}

void main();
