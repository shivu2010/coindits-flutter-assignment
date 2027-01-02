import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/market_controller.dart';
import '../models/market_models.dart';
import '../widgets/state_views.dart';
import 'candlestick_screen.dart';

class LiveMarketScreen extends GetView<MarketController> {
  const LiveMarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.marketsLoading.value && controller.markets.isEmpty) {
        return const LoadingStateView(message: 'Fetching top 30 USDT pairs...');
      }
      if (controller.marketsError.value != null && controller.markets.isEmpty) {
        return ErrorStateView(
          message: controller.marketsError.value!,
          onRetry: controller.loadMarkets,
        );
      }
      if (controller.markets.isEmpty) {
        return const EmptyStateView(
          title: 'No market pairs found',
          subtitle: 'Pull down to refresh top USDT pairs.',
        );
      }

      final items = controller.filteredMarkets;

      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
            child: TextField(
              onChanged: (val) => controller.searchQuery.value = val,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search coin (BTC, ETH, SOL...)',
                hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF64748B), size: 20),
                filled: true,
                fillColor: const Color(0xFF111827),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF1F2937)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF1F2937)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFF0B90B)),
                ),
              ),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const EmptyStateView(
                    title: 'No matching pairs',
                    subtitle: 'Try another coin symbol.',
                  )
                : RefreshIndicator(
                    onRefresh: controller.loadMarkets,
                    color: const Color(0xFFF0B90B),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final pair = items[index];
                        return Obx(() {
                          final flash = controller.flashFor(pair.symbol);
                          return _MarketPairTile(
                            pair: pair,
                            flash: flash,
                            onTap: () => Get.to(() => CandlestickScreen(pair: pair)),
                          );
                        });
                      },
                    ),
                  ),
          ),
        ],
      );
    });
  }
}

class _MarketPairTile extends StatelessWidget {
  const _MarketPairTile({
    required this.pair,
    required this.flash,
    required this.onTap,
  });

  final MarketPair pair;
  final PriceFlash flash;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isUp = pair.priceChangePercent >= 0;
    final changeColor =
        isUp ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    final bgColor = switch (flash) {
      PriceFlash.up => const Color(0xFF10B981).withValues(alpha: 0.20),
      PriceFlash.down => const Color(0xFFEF4444).withValues(alpha: 0.20),
      PriceFlash.none => const Color(0xFF111827),
    };

    final avatarText = pair.baseAsset.length >= 2
        ? pair.baseAsset.substring(0, 2)
        : pair.baseAsset;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1F2937)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFFF0B90B).withValues(alpha: 0.22),
                      const Color(0xFF1E293B),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: const Color(0xFFF0B90B).withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  avatarText,
                  style: const TextStyle(
                    color: Color(0xFFF0B90B),
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          pair.baseAsset,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          ' / ${pair.quoteAsset}',
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '24h Vol ${_compactUsd(pair.quoteVolume)}',
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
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
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: changeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: changeColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      '${isUp ? '+' : ''}${pair.priceChangePercent.toStringAsFixed(2)}%',
                      style: TextStyle(
                        color: changeColor,
                        fontWeight: FontWeight.w700,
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
