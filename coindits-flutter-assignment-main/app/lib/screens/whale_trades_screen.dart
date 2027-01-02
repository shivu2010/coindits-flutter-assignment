import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/market_controller.dart';
import '../models/market_models.dart';
import '../widgets/state_views.dart';

class WhaleTradesScreen extends GetView<MarketController> {
  const WhaleTradesScreen({super.key});

  static const _filters = ['ALL', 'BTC', 'ETH', 'SOL'];

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final list = controller.filteredWhales;

      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
            child: Row(
              children: _filters.map((coin) {
                final selected = controller.whaleFilter.value == coin;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(coin),
                    selected: selected,
                    onSelected: (_) => controller.whaleFilter.value = coin,
                    selectedColor: const Color(0xFFF0B90B),
                    backgroundColor: const Color(0xFF111827),
                    side: BorderSide(
                      color: selected
                          ? const Color(0xFFF0B90B)
                          : const Color(0xFF1F2937),
                    ),
                    labelStyle: TextStyle(
                      color: selected ? const Color(0xFF090D16) : const Color(0xFF94A3B8),
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const EmptyStateView(
                    icon: Icons.waves_rounded,
                    title: 'Listening for whale trades...',
                    subtitle:
                        'Watching live BTC, ETH, and SOL trades over \$100,000 USD. New trades appear automatically.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) =>
                        _WhaleTradeCard(trade: list[index]),
                  ),
          ),
        ],
      );
    });
  }
}

class _WhaleTradeCard extends StatelessWidget {
  const _WhaleTradeCard({required this.trade});

  final WhaleTrade trade;

  @override
  Widget build(BuildContext context) {
    final sideColor =
        trade.isBuy ? const Color(0xFF10B981) : const Color(0xFFEF4444);
    final usdFormatted = NumberFormat.currency(symbol: '\$', decimalDigits: 0)
        .format(trade.usdValue);
    final timeStr = DateFormat('HH:mm:ss').format(
      DateTime.fromMillisecondsSinceEpoch(trade.timestamp),
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1F2937)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: sideColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: sideColor.withValues(alpha: 0.35)),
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
                const SizedBox(height: 3),
                Text(
                  '${trade.quantity.toStringAsFixed(3)} ${trade.baseAsset} @ \$${trade.price.toStringAsFixed(2)}',
                  style:
                      const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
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
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                timeStr,
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
