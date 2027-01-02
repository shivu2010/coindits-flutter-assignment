import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/market_models.dart';
import '../providers/market_provider.dart';
import '../widgets/state_views.dart';
import 'candlestick_screen.dart';

class LiveMarketScreen extends StatelessWidget {
  const LiveMarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketProvider>();

    if (provider.marketsLoading && provider.markets.isEmpty) {
      return const LoadingStateView(message: 'Fetching top 30 USDT pairs...');
    }
    if (provider.marketsError != null && provider.markets.isEmpty) {
      return ErrorStateView(
        message: provider.marketsError!,
        onRetry: provider.loadMarkets,
      );
    }
    if (provider.markets.isEmpty) {
      return const EmptyStateView(
        title: 'No market pairs found',
        subtitle: 'Pull down to refresh top USDT pairs.',
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadMarkets,
      color: const Color(0xFFF0B90B),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: provider.markets.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final pair = provider.markets[index];
          final flash = provider.flashFor(pair.symbol);
          return _MarketPairTile(
            rank: index + 1,
            pair: pair,
            flash: flash,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CandlestickScreen(pair: pair),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _MarketPairTile extends StatelessWidget {
  const _MarketPairTile({
    required this.rank,
    required this.pair,
    required this.flash,
    required this.onTap,
  });

  final int rank;
  final MarketPair pair;
  final PriceFlash flash;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isUp = pair.priceChangePercent >= 0;
    final changeColor = isUp ? const Color(0xFF22C55E) : const Color(0xFFEF4444);

    final bgColor = switch (flash) {
      PriceFlash.up => const Color(0xFF22C55E).withValues(alpha: 0.22),
      PriceFlash.down => const Color(0xFFEF4444).withValues(alpha: 0.22),
      PriceFlash.none => const Color(0xFF161B26),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF242B3D)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: 26,
                child: Text(
                  '$rank',
                  style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${pair.baseAsset}/${pair.quoteAsset}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Vol ${_compactUsd(pair.quoteVolume)}',
                      style: const TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatPrice(pair.lastPrice),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: changeColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${isUp ? '+' : ''}${pair.priceChangePercent.toStringAsFixed(2)}%',
                      style: TextStyle(
                        color: changeColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatPrice(double price) {
    if (price >= 1000) return '\$${NumberFormat('#,##0.00').format(price)}';
    if (price >= 1) return '\$${price.toStringAsFixed(4)}';
    return '\$${price.toStringAsFixed(6)}';
  }

  String _compactUsd(double value) {
    if (value >= 1e9) return '\$${(value / 1e9).toStringAsFixed(2)}B';
    if (value >= 1e6) return '\$${(value / 1e6).toStringAsFixed(1)}M';
    if (value >= 1e3) return '\$${(value / 1e3).toStringAsFixed(1)}K';
    return '\$${value.toStringAsFixed(0)}';
  }
}
