import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:invoice_app/models/product_model.dart';

/// Fetches product catalog entries from the Google Apps Script endpoint.
class ProductService {
  ProductService({http.Client? client}) : _client = client;

  static const String apiUrl =
      'https://script.google.com/macros/s/AKfycbzalJPxMfIy4g-zkbrvBG92wHahhEavEkPOgaHd7nuXySC2DOgM-_l6tvQ9Z2yt_gAp/exec';

  final http.Client? _client;

  Future<List<Product>> fetchProducts({
    Duration timeout = const Duration(seconds: 20),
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
