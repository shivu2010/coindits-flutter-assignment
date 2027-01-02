import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/market_models.dart';
import '../providers/market_provider.dart';
import '../widgets/state_views.dart';

class WhaleTradesScreen extends StatelessWidget {
  const WhaleTradesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketProvider>();

    if (provider.whalesLoading && provider.whales.isEmpty) {
      return const LoadingStateView(message: 'Listening for whale trades (> \$100k)...');
    }
    if (provider.whalesError != null && provider.whales.isEmpty) {
      return ErrorStateView(
        message: provider.whalesError!,
        onRetry: provider.loadWhales,
      );
    }
    if (provider.whales.isEmpty) {
      return const EmptyStateView(
        icon: Icons.waves_rounded,
        title: 'No whale trades yet',
        subtitle:
            'Watching live BTC, ETH, and SOL trades over \$100,000 USD. New trades will appear here automatically.',
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadWhales,
      color: const Color(0xFFF0B90B),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: provider.whales.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) => _WhaleTradeCard(trade: provider.whales[index]),
      ),
    );
  }
}

class _WhaleTradeCard extends StatelessWidget {
  const _WhaleTradeCard({required this.trade});

  final WhaleTrade trade;

  @override
  Widget build(BuildContext context) {
    final sideColor = trade.isBuy ? const Color(0xFF22C55E) : const Color(0xFFEF4444);
    final usdFormatted = NumberFormat.currency(symbol: '\$', decimalDigits: 0)
        .format(trade.usdValue);
    final timeStr = DateFormat('HH:mm:ss').format(
      DateTime.fromMillisecondsSinceEpoch(trade.timestamp),
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF161B26),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF242B3D)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: sideColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              trade.side,
              style: TextStyle(
                color: sideColor,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${trade.baseAsset}/USDT',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${trade.quantity.toStringAsFixed(3)} ${trade.baseAsset} @ \$${trade.price.toStringAsFixed(2)}',
                  style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                usdFormatted,
                style: TextStyle(
                  color: sideColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                timeStr,
                style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
