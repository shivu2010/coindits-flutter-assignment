import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/market_models.dart';

class MarketApiService {
  MarketApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 10);

  Future<List<MarketPair>> fetchMarkets() async {
    final uri = Uri.parse('${ApiConfig.httpBaseUrl}/api/markets');
    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Failed to load markets (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (decoded['data'] as List<dynamic>? ?? []);
    return list
        .map((e) => MarketPair.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Candle>> fetchKlines(
    String symbol,
    KlineInterval interval, {
    int limit = 100,
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.httpBaseUrl}/api/klines/$symbol?interval=${interval.label}&limit=$limit',
    );
    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Failed to load chart data (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (decoded['data'] as List<dynamic>? ?? []);
    return list
        .map((e) => Candle.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<WhaleTrade>> fetchWhales() async {
    final uri = Uri.parse('${ApiConfig.httpBaseUrl}/api/whales');
    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Failed to load whale trades (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (decoded['data'] as List<dynamic>? ?? []);
    return list
        .map((e) => WhaleTrade.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SecretPayload> fetchSecret() async {
    final uri = Uri.parse('${ApiConfig.httpBaseUrl}/secret');
    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Failed to load secret endpoint (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return SecretPayload.fromJson(decoded);
  }
}
