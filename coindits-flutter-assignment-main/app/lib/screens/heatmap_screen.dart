import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/market_controller.dart';
import '../models/market_models.dart';
import '../widgets/state_views.dart';
import 'candlestick_screen.dart';

class HeatmapScreen extends GetView<MarketController> {
  const HeatmapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.marketsLoading.value && controller.markets.isEmpty) {
        return const LoadingStateView(message: 'Building market heatmap...');
      }
      if (controller.marketsError.value != null && controller.markets.isEmpty) {
        return ErrorStateView(
          message: controller.marketsError.value!,
          onRetry: controller.loadMarkets,
        );
      }
      if (controller.markets.isEmpty) {
        return const EmptyStateView(
          title: 'No heatmap data',
          subtitle: 'Waiting for top 30 USDT pairs.',
        );
      }

      final all = controller.markets.toList();
      final gainers = all.where((m) => m.priceChangePercent >= 0).length;
      final losers = all.length - gainers;
      final topTreemap = all.take(10).toList();
      final restPairs = all.skip(10).toList();

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SentimentHeader(gainers: gainers, losers: losers),
            const SizedBox(height: 12),
            const Text(
              'TOP 10 BY 24H VOLUME',
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 360,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final tiles = _computeTreemap(
                    topTreemap,
                    Rect.fromLTWH(
                      0,
                      0,
                      constraints.maxWidth,
                      constraints.maxHeight,
                    ),
                  );

                  return Stack(
                    children: tiles.map((tile) {
                      final isUp = tile.pair.priceChangePercent >= 0;
                      final baseColor = _colorForChange(tile.pair.priceChangePercent);
                      final showPrice =
                          tile.rect.width >= 95 && tile.rect.height >= 72;

                      return Positioned(
                        left: tile.rect.left + 3,
                        top: tile.rect.top + 3,
                        width: max(0, tile.rect.width - 6),
                        height: max(0, tile.rect.height - 6),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                baseColor,
                                baseColor.withValues(alpha: 0.78),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.10),
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => Get.to(
                                () => CandlestickScreen(pair: tile.pair),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          tile.pair.baseAsset,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${isUp ? '+' : ''}${tile.pair.priceChangePercent.toStringAsFixed(2)}%',
                                          style: TextStyle(
                                            color: Colors.white.withValues(alpha: 0.92),
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                        if (showPrice) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            _shortPrice(tile.pair.lastPrice),
                                            style: TextStyle(
                                              color: Colors.white.withValues(alpha: 0.72),
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ),
            if (restPairs.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text(
                'OTHER TOP PAIRS',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: restPairs.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.75,
                ),
                itemBuilder: (context, index) {
                  final pair = restPairs[index];
                  final isUp = pair.priceChangePercent >= 0;
                  final tileColor = _colorForChange(pair.priceChangePercent);

                  return Material(
                    color: tileColor.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Get.to(() => CandlestickScreen(pair: pair)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              pair.baseAsset,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${isUp ? '+' : ''}${pair.priceChangePercent.toStringAsFixed(2)}%',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      );
    });
  }

  String _shortPrice(double price) {
    if (price >= 1000) return '\$${price.toStringAsFixed(0)}';
    if (price >= 1) return '\$${price.toStringAsFixed(2)}';
    return '\$${price.toStringAsFixed(4)}';
  }

  Color _colorForChange(double pct) {
    final intensity = (pct.abs() / 8.0).clamp(0.25, 1.0);
    if (pct >= 0) {
      return Color.lerp(
        const Color(0xFF065F46),
        const Color(0xFF10B981),
        intensity,
      )!;
    }
    return Color.lerp(
      const Color(0xFF7F1D1D),
      const Color(0xFFEF4444),
      intensity,
    )!;
  }

  List<_TreemapTile> _computeTreemap(List<MarketPair> items, Rect bounds) {
    if (items.isEmpty || bounds.width <= 0 || bounds.height <= 0) return [];
    if (items.length == 1) {
      return [_TreemapTile(pair: items.first, rect: bounds)];
    }

    final sorted = List<MarketPair>.from(items)
      ..sort((a, b) => b.quoteVolume.compareTo(a.quoteVolume));

    final totalVol =
        sorted.fold<double>(0, (sum, e) => sum + max(e.quoteVolume, 1));
    double running = 0;
    int splitIndex = 1;
    for (int i = 0; i < sorted.length - 1; i++) {
      running += max(sorted[i].quoteVolume, 1);
      splitIndex = i + 1;
      if (running >= totalVol / 2) break;
    }

    final leftItems = sorted.sublist(0, splitIndex);
    final rightItems = sorted.sublist(splitIndex);
    final ratio = (running / totalVol).clamp(0.18, 0.82);

    if (bounds.width >= bounds.height) {
      final splitX = bounds.width * ratio;
      return [
        ..._computeTreemap(
          leftItems,
          Rect.fromLTWH(bounds.left, bounds.top, splitX, bounds.height),
        ),
        ..._computeTreemap(
          rightItems,
          Rect.fromLTWH(
            bounds.left + splitX,
            bounds.top,
            bounds.width - splitX,
            bounds.height,
          ),
        ),
      ];
    } else {
      final splitY = bounds.height * ratio;
      return [
        ..._computeTreemap(
          leftItems,
          Rect.fromLTWH(bounds.left, bounds.top, bounds.width, splitY),
        ),
        ..._computeTreemap(
          rightItems,
          Rect.fromLTWH(
            bounds.left,
            bounds.top + splitY,
            bounds.width,
            bounds.height - splitY,
          ),
        ),
      ];
    }
  }
}

class _SentimentHeader extends StatelessWidget {
  const _SentimentHeader({required this.gainers, required this.losers});

  final int gainers;
  final int losers;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1F2937)),
      ),
      child: Row(
        children: [
          const Text(
            '24h Mood',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const Spacer(),
          _moodPill('Gainers: $gainers', const Color(0xFF10B981)),
          const SizedBox(width: 8),
          _moodPill('Losers: $losers', const Color(0xFFEF4444)),
        ],
      ),
    );
  }

  Widget _moodPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _TreemapTile {
  const _TreemapTile({required this.pair, required this.rect});

  final MarketPair pair;
  final Rect rect;
}
