import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/market_models.dart';
import '../providers/market_provider.dart';
import '../widgets/state_views.dart';
import 'candlestick_screen.dart';

class HeatmapScreen extends StatelessWidget {
  const HeatmapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketProvider>();

    if (provider.marketsLoading && provider.markets.isEmpty) {
      return const LoadingStateView(message: 'Building market heatmap...');
    }
    if (provider.marketsError != null && provider.markets.isEmpty) {
      return ErrorStateView(
        message: provider.marketsError!,
        onRetry: provider.loadMarkets,
      );
    }
    if (provider.markets.isEmpty) {
      return const EmptyStateView(
        title: 'No heatmap data',
        subtitle: 'Waiting for top 30 USDT pairs.',
      );
    }

    return Padding(
      padding: const EdgeInsets.all(10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tiles = _computeTreemap(
            provider.markets,
            Rect.fromLTWH(0, 0, constraints.maxWidth, constraints.maxHeight),
          );

          return Stack(
            children: tiles.map((tile) {
              final color = _colorForChange(tile.pair.priceChangePercent);
              final isCompact = tile.rect.width < 68 || tile.rect.height < 48;

              return Positioned(
                left: tile.rect.left + 2,
                top: tile.rect.top + 2,
                width: max(0, tile.rect.width - 4),
                height: max(0, tile.rect.height - 4),
                child: Material(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CandlestickScreen(pair: tile.pair),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(4),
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
                                  fontSize: 13,
                                ),
                              ),
                              if (!isCompact)
                                Text(
                                  '${tile.pair.priceChangePercent >= 0 ? '+' : ''}${tile.pair.priceChangePercent.toStringAsFixed(2)}%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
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
    );
  }

  Color _colorForChange(double pct) {
    final intensity = (pct.abs() / 8.0).clamp(0.25, 1.0);
    if (pct >= 0) {
      return Color.lerp(
        const Color(0xFF14532D),
        const Color(0xFF16A34A),
        intensity,
      )!;
    }
    return Color.lerp(
      const Color(0xFF7F1D1D),
      const Color(0xFFDC2626),
      intensity,
    )!;
  }

  /// Binary-partition treemap: splits items into two balanced volume halves
  /// along the longer axis so tile area is proportional to 24h quote volume.
  List<_TreemapTile> _computeTreemap(List<MarketPair> items, Rect bounds) {
    if (items.isEmpty || bounds.width <= 0 || bounds.height <= 0) return [];
    if (items.length == 1) {
      return [_TreemapTile(pair: items.first, rect: bounds)];
    }

    final sorted = List<MarketPair>.from(items)
      ..sort((a, b) => b.quoteVolume.compareTo(a.quoteVolume));

    final totalVol = sorted.fold<double>(0, (sum, e) => sum + max(e.quoteVolume, 1));
    double running = 0;
    int splitIndex = 1;
    for (int i = 0; i < sorted.length - 1; i++) {
      running += max(sorted[i].quoteVolume, 1);
      splitIndex = i + 1;
      if (running >= totalVol / 2) break;
    }

    final leftItems = sorted.sublist(0, splitIndex);
    final rightItems = sorted.sublist(splitIndex);
    final ratio = (running / totalVol).clamp(0.1, 0.9);

    if (bounds.width >= bounds.height) {
      final splitX = bounds.width * ratio;
      return [
        ..._computeTreemap(
          leftItems,
          Rect.fromLTWH(bounds.left, bounds.top, splitX, bounds.height),
        ),
        ..._computeTreemap(
          rightItems,
          Rect.fromLTWH(bounds.left + splitX, bounds.top, bounds.width - splitX, bounds.height),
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
          Rect.fromLTWH(bounds.left, bounds.top + splitY, bounds.width, bounds.height - splitY),
        ),
      ];
    }
  }
}

class _TreemapTile {
  const _TreemapTile({required this.pair, required this.rect});

  final MarketPair pair;
  final Rect rect;
}
