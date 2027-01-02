import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/candlestick_controller.dart';
import '../models/market_models.dart';
import '../widgets/candlestick_chart_widget.dart';
import '../widgets/state_views.dart';

class CandlestickScreen extends StatelessWidget {
  const CandlestickScreen({super.key, required this.pair});

  final MarketPair pair;

  @override
  Widget build(BuildContext context) {
    return GetX<CandlestickController>(
      init: CandlestickController(pair),
      builder: (c) {
        final livePair = c.livePair;
        final isUp = livePair.priceChangePercent >= 0;
        final changeColor =
            isUp ? const Color(0xFF22C55E) : const Color(0xFFEF4444);

        return Scaffold(
          appBar: AppBar(
            title: Text('${livePair.baseAsset}/${livePair.quoteAsset}'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ConnectionBadge(state: c.socketState),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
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
                    final selected = item == c.interval.value;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(item.label),
                        selected: selected,
                        onSelected: (_) => c.loadInterval(item),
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
                  child: c.isLoading.value
                      ? const LoadingStateView(
                          message: 'Loading candlestick data...',
                        )
                      : c.error.value != null
                          ? ErrorStateView(
                              message: c.error.value!,
                              onRetry: () => c.loadInterval(c.interval.value),
                            )
                          : c.candles.isEmpty
                              ? const EmptyStateView(
                                  title: 'No candles available',
                                  subtitle: 'Try another timeframe.',
                                )
                              : CandlestickChartWidget(
                                  candles: c.candles.toList(),
                                ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatPrice(double price) {
    if (price >= 1000) return '\$${price.toStringAsFixed(2)}';
    if (price >= 1) return '\$${price.toStringAsFixed(4)}';
    return '\$${price.toStringAsFixed(6)}';
  }
}
