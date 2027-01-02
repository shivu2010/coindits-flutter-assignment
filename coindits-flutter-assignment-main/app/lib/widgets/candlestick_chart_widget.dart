import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../models/market_models.dart';

class CandlestickChartWidget extends StatefulWidget {
  const CandlestickChartWidget({super.key, required this.candles});

  final List<Candle> candles;

  @override
  State<CandlestickChartWidget> createState() => _CandlestickChartWidgetState();
}

class _CandlestickChartWidgetState extends State<CandlestickChartWidget> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final visible = widget.candles.length > 60
        ? widget.candles.sublist(widget.candles.length - 60)
        : widget.candles;

    final selected = (_selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < visible.length)
        ? visible[_selectedIndex!]
        : visible.last;

    return Column(
      children: [
        _OhlcBanner(candle: selected),
        const SizedBox(height: 8),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                onTapDown: (d) => _selectAt(d.localPosition.dx, constraints.maxWidth, visible.length),
                onHorizontalDragUpdate: (d) => _selectAt(d.localPosition.dx, constraints.maxWidth, visible.length),
                onTapUp: (_) {},
                child: CustomPaint(
                  size: Size(constraints.maxWidth, constraints.maxHeight),
                  painter: _CandlestickPainter(
                    candles: visible,
                    selectedIndex: _selectedIndex,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _selectAt(double dx, double width, int count) {
    if (count == 0 || width <= 0) return;
    final chartWidth = max(1.0, width - 64);
    final idx = ((dx / chartWidth) * count).floor().clamp(0, count - 1);
    setState(() => _selectedIndex = idx);
  }
}

class _OhlcBanner extends StatelessWidget {
  const _OhlcBanner({required this.candle});

  final Candle candle;

  @override
  Widget build(BuildContext context) {
    final timeStr = DateFormat('MMM d HH:mm').format(
      DateTime.fromMillisecondsSinceEpoch(candle.openTime),
    );
    final color = candle.isBullish
        ? const Color(0xFF22C55E)
        : const Color(0xFFEF4444);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF161B26),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF242B3D)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          Text(timeStr, style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12)),
          _kv('O', candle.open, color),
          _kv('H', candle.high, color),
          _kv('L', candle.low, color),
          _kv('C', candle.close, color),
        ],
      ),
    );
  }

  Widget _kv(String label, double value, Color color) {
    final formatted = value >= 100
        ? value.toStringAsFixed(2)
        : value >= 1
            ? value.toStringAsFixed(4)
            : value.toStringAsFixed(6);
    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 12),
        children: [
          TextSpan(text: '$label ', style: const TextStyle(color: Color(0xFF9CA3AF))),
          TextSpan(
            text: formatted,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _CandlestickPainter extends CustomPainter {
  _CandlestickPainter({required this.candles, this.selectedIndex});

  final List<Candle> candles;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;

    const rightAxisWidth = 64.0;
    const topPad = 12.0;
    const bottomPad = 16.0;
    final chartWidth = max(1.0, size.width - rightAxisWidth);
    final chartHeight = max(1.0, size.height - topPad - bottomPad);

    double minLow = double.infinity;
    double maxHigh = double.negativeInfinity;
    for (final c in candles) {
      if (c.low < minLow) minLow = c.low;
      if (c.high > maxHigh) maxHigh = c.high;
    }

    final range = max(maxHigh - minLow, 1e-8);
    final paddedMin = minLow - range * 0.05;
    final paddedMax = maxHigh + range * 0.05;
    final totalRange = paddedMax - paddedMin;

    double yForPrice(double price) {
      return topPad + chartHeight * (1 - (price - paddedMin) / totalRange);
    }

    final gridPaint = Paint()
      ..color = const Color(0xFF1F2636)
      ..strokeWidth = 1;

    const gridLines = 4;
    for (int i = 0; i <= gridLines; i++) {
      final y = topPad + (chartHeight / gridLines) * i;
      canvas.drawLine(Offset(0, y), Offset(chartWidth, y), gridPaint);

      final price = paddedMax - (totalRange / gridLines) * i;
      final textPainter = TextPainter(
        text: TextSpan(
          text: price >= 100
              ? price.toStringAsFixed(1)
              : price >= 1
                  ? price.toStringAsFixed(3)
                  : price.toStringAsFixed(5),
          style: const TextStyle(color: Color(0xFF6B7280), fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: rightAxisWidth - 6);
      textPainter.paint(canvas, Offset(chartWidth + 6, y - 6));
    }

    final step = chartWidth / candles.length;
    final bodyWidth = max(2.0, step * 0.62);

    for (int i = 0; i < candles.length; i++) {
      final c = candles[i];
      final xCenter = i * step + step / 2;
      final color = c.isBullish
          ? const Color(0xFF22C55E)
          : const Color(0xFFEF4444);

      final wickPaint = Paint()
        ..color = color
        ..strokeWidth = 1.3;

      final yHigh = yForPrice(c.high);
      final yLow = yForPrice(c.low);
      canvas.drawLine(Offset(xCenter, yHigh), Offset(xCenter, yLow), wickPaint);

      final yOpen = yForPrice(c.open);
      final yClose = yForPrice(c.close);
      final top = min(yOpen, yClose);
      final bottom = max(max(yOpen, yClose), top + 1.5);

      final bodyPaint = Paint()..color = color;
      canvas.drawRect(
        Rect.fromLTRB(
          xCenter - bodyWidth / 2,
          top,
          xCenter + bodyWidth / 2,
          bottom,
        ),
        bodyPaint,
      );

      if (selectedIndex == i) {
        final selPaint = Paint()
          ..color = const Color(0xFFF0B90B).withValues(alpha: 0.45)
          ..strokeWidth = 1;
        canvas.drawLine(
          Offset(xCenter, topPad),
          Offset(xCenter, topPad + chartHeight),
          selPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CandlestickPainter oldDelegate) {
    return oldDelegate.candles != candles ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
