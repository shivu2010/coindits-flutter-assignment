# Coindits — Live Crypto Market Data Platform

Coindits is a Flutter mobile/desktop application backed by a Node.js + TypeScript relay server that streams live Binance Spot market data. The Flutter app never communicates with Binance directly—all REST and WebSocket traffic goes through `/backend`.

## Repository Structure

```
.
├── app/        # Flutter application
└── backend/    # Node.js + TypeScript REST cache & WebSocket relay
```

---

## Setup & Running Locally

### 1. Backend (`/backend`)

```bash
cd backend
cp .env.example .env
# (Optional) Add SECRET_XOR_KEY=<your-key> to .env for GET /secret
npm install
npm run dev
```

The backend listens on `http://localhost:3000` (REST) and `ws://localhost:3000/ws` (WebSocket).

#### Backend Endpoints
- `GET /health` — Server and Binance WebSocket connection status
- `GET /api/markets` — Top 30 USDT pairs by 24h quote volume (REST cached for 15s + live WS updates)
- `GET /api/klines/:symbol?interval=1m|15m|1h|1d&limit=100` — Historical candlestick data (REST cached for 10s)
- `GET /api/whales` — Recent single trades > $100,000 USD on BTCUSDT, ETHUSDT, and SOLUSDT
- `GET /secret` — Base64 + repeating XOR decoder using `SECRET_XOR_KEY`
- `WS /ws` — Pushes `tickers`, `kline`, `whale`, and `status` events to connected clients

### 2. Flutter App (`/app`)

```bash
cd app
fvm flutter pub get   # or `flutter pub get`
fvm flutter run       # or `flutter run`
```

> **Note on Host Networking:**
> - Android Emulator automatically connects to `10.0.2.2:3000`.
> - iOS Simulator, macOS, and Web connect to `localhost:3000`.
> - For a physical device on the same LAN, pass `--dart-define=BACKEND_HOST=<your-lan-ip>:3000`.

---

## Packages Used & Why

### Backend (`/backend`)
- **`express`** — Minimal, battle-tested HTTP framework for REST endpoints (`/api/markets`, `/api/klines`, `/api/whales`, `/secret`).
- **`ws`** — Lightweight WebSocket client/server used both for the single upstream Binance Spot connection and the downstream client broadcast server.
- **`cors`** — Enables cross-origin requests when running the Flutter app on Web or different local ports.
- **`dotenv`** — Loads `PORT` and `SECRET_XOR_KEY` from `.env` without hardcoding secrets.
- **`typescript` / `tsx`** — Strong typing across market/candle/whale payloads and fast local dev reloading.

### Flutter (`/app`)
- **`provider`** — Clean, low-boilerplate state management (`MarketProvider`) for sharing live tickers, price-flash timers, whale trades, and WebSocket connection state across tabs.
- **`web_socket_channel`** — Cross-platform WebSocket client wrapped in `MarketSocketService` with exponential-backoff auto-reconnect and automatic kline stream re-subscription.
- **`http`** — Standard, reliable HTTP client for initial REST fetches and pull-to-refresh.
- **`intl`** — Locale-aware currency, compact volume, and timestamp formatting.
- **Custom `CustomPainter` (Candlestick) & Binary-Partition Treemap (Heatmap)** — Built directly in Flutter for zero dependency conflicts, smooth 60fps live candle updates, and interactive touch crosshairs.

---

## What I Would Improve With More Time

1. **Multi-instance Backend Scaling:** Replace the in-memory `TtlCache` and whale ring buffer with Redis + Redis Pub/Sub so multiple backend instances can share state while still keeping a single Binance WebSocket ingester.
2. **Chart Zoom & Volume Bars:** Add pinch-to-zoom, horizontal pan across 500+ historical candles, and a synced volume histogram below the candlesticks.
3. **Search & Watchlist Persistence:** Add instant pair filtering on Live Market and local favorites persistence (`shared_preferences`).
4. **Automated Integration Tests:** Add backend unit tests for the XOR decoder and treemap/provider widget tests with mocked WebSocket streams.
