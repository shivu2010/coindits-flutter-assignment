import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/market_models.dart';
import '../providers/market_provider.dart';
import '../widgets/candlestick_chart_widget.dart';
import '../widgets/state_views.dart';

class CandlestickScreen extends StatefulWidget {
  const CandlestickScreen({super.key, required this.pair});

  final MarketPair pair;

  @override
  State<CandlestickScreen> createState() => _CandlestickScreenState();
}

class _CandlestickScreenState extends State<CandlestickScreen> {
  KlineInterval _interval = KlineInterval.h1;
  List<Candle> _candles = [];
  bool _loading = true;
  String? _error;
  StreamSubscription<KlineUpdate>? _klineSub;

  @override
  void initState() {
    super.initState();
    final provider = context.read<MarketProvider>();
    _klineSub = provider.klineUpdates.listen(_onKlineUpdate);
    _loadInterval(_interval);
  }

  Future<void> _loadInterval(KlineInterval next) async {
    final provider = context.read<MarketProvider>();
    provider.unsubscribeKline(widget.pair.symbol, _interval);

    setState(() {
      _interval = next;
      _loading = true;
      _error = null;
    });

    try {
      final data = await provider.fetchKlines(widget.pair.symbol, next);
      if (!mounted) return;
      setState(() {
        _candles = data;
        _loading = false;
      });
      provider.subscribeKline(widget.pair.symbol, next);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _onKlineUpdate(KlineUpdate update) {
    if (update.symbol != widget.pair.symbol || update.interval != _interval) {
      return;
    }
    if (!mounted || _candles.isEmpty) return;

    setState(() {
      final updated = List<Candle>.from(_candles);
      final last = updated.last;
      if (last.openTime == update.candle.openTime) {
        updated[updated.length - 1] = update.candle;
      } else if (update.candle.openTime > last.openTime) {
        updated.add(update.candle);
      }
      _candles = updated;
    });
  }

  @override
  void dispose() {
    _klineSub?.cancel();
    context.read<MarketProvider>().unsubscribeKline(widget.pair.symbol, _interval);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final livePair = context.select<MarketProvider, MarketPair>(
      (p) => p.markets.firstWhere(
        (m) => m.symbol == widget.pair.symbol,
        orElse: () => widget.pair,
      ),
    );
    final isUp = livePair.priceChangePercent >= 0;
    final changeColor = isUp ? const Color(0xFF22C55E) : const Color(0xFFEF4444);

    return Scaffold(
      appBar: AppBar(
        title: Text('${livePair.baseAsset}/${livePair.quoteAsset}'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ConnectionBadge(
              state: context.watch<MarketProvider>().socketState,
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatPrice(livePair.lastPrice),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: changeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${isUp ? '+' : ''}${livePair.priceChangePercent.toStringAsFixed(2)}%',
                    style: TextStyle(
                      color: changeColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: KlineInterval.values.map((item) {
                final selected = item == _interval;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(item.label),
                    selected: selected,
                    onSelected: (_) => _loadInterval(item),
                    selectedColor: const Color(0xFFF0B90B),
                    backgroundColor: const Color(0xFF161B26),
                    labelStyle: TextStyle(
                      color: selected ? Colors.black : Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _loading
                  ? const LoadingStateView(message: 'Loading candlestick data...')
                  : _error != null
                      ? ErrorStateView(
                          message: _error!,
                          onRetry: () => _loadInterval(_interval),
                        )
                      : _candles.isEmpty
                          ? const EmptyStateView(
                              title: 'No candles available',
                              subtitle: 'Try another timeframe.',
                            )
                          : CandlestickChartWidget(candles: _candles),
            ),
          ],
        ),
      ),
    );
  }

  String _formatPrice(double price) {
    if (price >= 1000) return '\$${price.toStringAsFixed(2)}';
    if (price >= 1) return '\$${price.toStringAsFixed(4)}';
    return '\$${price.toStringAsFixed(6)}';
  }
}
