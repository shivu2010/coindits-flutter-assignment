import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'controllers/market_controller.dart';
import 'screens/heatmap_screen.dart';
import 'screens/live_market_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/whale_trades_screen.dart';
import 'widgets/state_views.dart';

void main() {
  Get.put(MarketController());
  runApp(const CoinditsApp());
}

class CoinditsApp extends StatelessWidget {
  const CoinditsApp({super.key});

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF090D16);
    const surface = Color(0xFF111827);
    const gold = Color(0xFFF0B90B);

    return GetMaterialApp(
      title: 'Coindits',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(
          primary: gold,
          surface: surface,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: bg,
          elevation: 0,
          centerTitle: false,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: surface,
          elevation: 0,
          height: 68,
          indicatorColor: gold.withValues(alpha: 0.16),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: gold, size: 24);
            }
            return const IconThemeData(color: Color(0xFF64748B), size: 22);
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                color: gold,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              );
            }
            return const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            );
          }),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class HomeShell extends GetView<MarketController> {
  const HomeShell({super.key});

  static const _titles = [
    'Live Market',
    'Market Heatmap',
    'Whale Trades',
  ];

  static const _screens = [
    LiveMarketScreen(),
    HeatmapScreen(),
    WhaleTradesScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0B90B).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.currency_bitcoin_rounded,
                  color: Color(0xFFF0B90B),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                _titles[controller.selectedTab.value],
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: ConnectionBadge(state: controller.socketState.value),
            ),
          ],
        ),
        body: IndexedStack(
          index: controller.selectedTab.value,
          children: _screens,
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: Color(0xFF1F2937), width: 1),
            ),
          ),
          child: NavigationBar(
            selectedIndex: controller.selectedTab.value,
            onDestinationSelected: (idx) => controller.selectedTab.value = idx,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.show_chart_rounded),
                selectedIcon: Icon(Icons.show_chart_rounded),
                label: 'Markets',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_rounded),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: 'Heatmap',
              ),
              NavigationDestination(
                icon: Icon(Icons.waves_rounded),
                selectedIcon: Icon(Icons.waves_rounded),
                label: 'Whales',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
