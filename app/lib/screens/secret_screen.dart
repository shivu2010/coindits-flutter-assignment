import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/market_provider.dart';
import '../widgets/state_views.dart';

class SecretScreen extends StatefulWidget {
  const SecretScreen({super.key});

  @override
  State<SecretScreen> createState() => _SecretScreenState();
}

class _SecretScreenState extends State<SecretScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MarketProvider>().loadSecret();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketProvider>();
    final payload = provider.secret;

    if (provider.secretLoading && payload == null) {
      return const LoadingStateView(message: 'Fetching /secret from backend...');
    }
    if (provider.secretError != null && payload == null) {
      return ErrorStateView(
        message: provider.secretError!,
        onRetry: provider.loadSecret,
      );
    }
    if (payload == null) {
      return const EmptyStateView(
        title: 'No secret payload',
        subtitle: 'Tap refresh to query GET /secret.',
      );
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF161B26),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF242B3D)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                payload.configured ? Icons.lock_open_rounded : Icons.vpn_key_outlined,
                size: 44,
                color: const Color(0xFFF0B90B),
              ),
              const SizedBox(height: 14),
              Text(
                payload.configured ? 'Decoded Secret Feature' : 'XOR Key Required',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                payload.configured ? (payload.decoded ?? '') : payload.message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFD1D5DB),
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: provider.loadSecret,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh /secret'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFF0B90B),
                  foregroundColor: Colors.black,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
