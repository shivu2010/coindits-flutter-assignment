import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/market_provider.dart';
import 'screens/heatmap_screen.dart';
import 'screens/live_market_screen.dart';
import 'screens/secret_screen.dart';
import 'screens/whale_trades_screen.dart';
import 'services/market_socket_service.dart';
import 'widgets/state_views.dart';

void main() {
  runApp(const CoinditsApp());
}

class CoinditsApp extends StatelessWidget {
  const CoinditsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MarketProvider()..init(),
      child: MaterialApp(
        title: 'Coindits',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: const Color(0xFF0D1117),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFF0B90B),
            surface: Color(0xFF161B26),
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF0D1117),
            elevation: 0,
            centerTitle: false,
          ),
          navigationBarTheme: const NavigationBarThemeData(
            backgroundColor: Color(0xFF161B26),
            indicatorColor: Color(0x33F0B90B),
          ),
        ),
        home: const HomeShell(),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  static const _titles = [
    'Live Market',
    'Market Heatmap',
    'Whale Trades',
    'Secret Feature',
  ];

  static const _screens = [
    LiveMarketScreen(),
    HeatmapScreen(),
    WhaleTradesScreen(),
    SecretScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final socketState = context.select<MarketProvider, SocketConnectionState>(
      (p) => p.socketState,
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.currency_bitcoin_rounded, color: Color(0xFFF0B90B)),
            const SizedBox(width: 8),
            Text(
              _titles[_selectedIndex],
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ConnectionBadge(state: socketState),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.show_chart_rounded),
            label: 'Markets',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Heatmap',
          ),
          NavigationDestination(
            icon: Icon(Icons.waves_rounded),
            label: 'Whales',
          ),
          NavigationDestination(
            icon: Icon(Icons.vpn_key_outlined),
            label: 'Secret',
          ),
        ],
      ),
    );
  }
}
