import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:invoice_app/models/product_model.dart';

/// Fetches product catalog entries from the Google Apps Script endpoint.
class ProductService {
  ProductService({http.Client? client}) : _client = client;

  static const String apiUrl =
      'https://script.google.com/macros/s/AKfycbzalJPxMfIy4g-zkbrvBG92wHahhEavEkPOgaHd7nuXySC2DOgM-_l6tvQ9Z2yt_gAp/exec';

  static List<Product>? _cachedProducts;
  static Future<List<Product>>? _inFlightRequest;

  final http.Client? _client;

  /// Returns cached products synchronously when already loaded.
  static List<Product>? get cachedProducts => _cachedProducts;

  /// Starts fetching products in the background so they are ready immediately
  /// when the user navigates to the invoice screen.
  static void preloadProducts() {
    if (_cachedProducts != null || _inFlightRequest != null) return;
    ProductService().fetchProducts().ignore();
  }

  Future<List<Product>> fetchProducts({
    bool forceRefresh = false,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final useCache = _client == null;

    if (useCache && !forceRefresh) {
      final cached = _cachedProducts;
      if (cached != null) return cached;

      final inFlight = _inFlightRequest;
      if (inFlight != null) return inFlight;
    }

    final future = _fetchFromNetwork(timeout: timeout);

    if (useCache) {
      _inFlightRequest = future;
      try {
        final products = await future;
        _cachedProducts = products;
        return products;
      } finally {
        if (identical(_inFlightRequest, future)) {
          _inFlightRequest = null;
        }
      }
    }

    return future;
  }

  Future<List<Product>> _fetchFromNetwork({
    required Duration timeout,
  }) async {
    final client = _client ?? http.Client();
    final shouldClose = _client == null;

    try {
      final response = await client.get(Uri.parse(apiUrl)).timeout(timeout);

      if (response.statusCode != 200) {
        throw Exception('Server returned status ${response.statusCode}');
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Unexpected response format');
      }

      if (decoded['success'] != true) {
        throw Exception(decoded['message'] ?? 'API returned success: false');
      }

      final dynamic rawData = decoded['data'];
      if (rawData is! List) {
        throw const FormatException('Missing product list in response');
      }

      return rawData
          .whereType<Map<String, dynamic>>()
          .map(Product.fromJson)
          .where((product) => product.modelName.isNotEmpty)
          .toList();
    } finally {
      if (shouldClose) {
        client.close();
      }
    }
  }
}
