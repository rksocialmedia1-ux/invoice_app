import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:invoice_app/models/order_details_model.dart';

/// Represents a single line item payload sent to the Google Sheets API.
class InvoiceItemPayload {
  const InvoiceItemPayload({
    required this.srNo,
    required this.category,
    required this.modelName,
    required this.hsnSac,
    required this.quantity,
    required this.unitPrice,
    required this.taxableAmount,
    required this.gstRate,
    required this.gstAmount,
    required this.lineTotal,
  });

  final int srNo;
  final String category;
  final String modelName;
  final String hsnSac;
  final int quantity;
  final double unitPrice;
  final double taxableAmount;
  final double gstRate;
  final double gstAmount;
  final double lineTotal;

  Map<String, dynamic> toJson() => {
        'sr_no': srNo,
        'category': category,
        'model_name': modelName,
        'hsn_sac': hsnSac,
        'quantity': quantity,
        'unit_price': double.parse(unitPrice.toStringAsFixed(2)),
        'taxable_amount': double.parse(taxableAmount.toStringAsFixed(2)),
        'gst_rate': gstRate,
        'gst_amount': double.parse(gstAmount.toStringAsFixed(2)),
        'line_total': double.parse(lineTotal.toStringAsFixed(2)),
      };
}

/// Saves generated invoice records to Google Sheets via Apps Script.
class InvoiceService {
  InvoiceService({http.Client? client, String? apiUrl})
      : _client = client,
        _apiUrl = apiUrl ?? InvoiceService.apiUrl;

  static const String apiUrl =
      'https://script.google.com/macros/s/AKfycbyTugyqq-qU64tQpbqAwBA80Sxaa8PfLTM60ebRq2Y4-i_-3tDNAuKEBB5u91yhuJdu/exec';

  final http.Client? _client;
  final String _apiUrl;

  /// Generates a fallback invoice ID if the sheet API is unreachable.
  static String generateFallbackInvoiceId(DateTime date) {
    final y = date.year.toString();
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    final ss = date.second.toString().padLeft(2, '0');
    return 'INV-$y$m$d-$hh$mm$ss';
  }

  /// Formats a date as `dd-mm-yyyy`.
  static String formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString();
    return '$d-$m-$y';
  }

  /// Posts invoice details + items to Apps Script and returns the assigned `invoice_id`.
  Future<String> saveInvoice({
    required DateTime date,
    OrderDetails? orderDetails,
    required List<InvoiceItemPayload> items,
    String paymentStatus = 'Pending',
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final client = _client ?? http.Client();
    final shouldClose = _client == null;

    final totalQty = items.fold<int>(0, (sum, i) => sum + i.quantity);
    final taxableTotal =
        items.fold<double>(0, (sum, i) => sum + i.taxableAmount);
    final gstTotal = items.fold<double>(0, (sum, i) => sum + i.gstAmount);
    final grandTotal = items.fold<double>(0, (sum, i) => sum + i.lineTotal);

    final payload = {
      'action': 'save_invoice',
      'invoice_date': formatDate(date),
      'customer_company': orderDetails?.companyName ?? '',
      'customer_address': orderDetails?.address ?? '',
      'customer_phone': orderDetails?.contactNo ?? '',
      'customer_gstin': orderDetails?.gstin ?? '',
      'customer_state': orderDetails?.state ?? '',
      'ship_to_address': orderDetails?.shipToAddress ?? '',
      'total_items': items.length,
      'total_qty': totalQty,
      'taxable_total': double.parse(taxableTotal.toStringAsFixed(2)),
      'gst_total': double.parse(gstTotal.toStringAsFixed(2)),
      'grand_total': double.parse(grandTotal.toStringAsFixed(2)),
      'payment_status': paymentStatus,
      'items': items.map((e) => e.toJson()).toList(),
    };

    try {
      // Use text/plain to avoid CORS preflight OPTIONS requests on Flutter Web.
      var response = await client
          .post(
            Uri.parse(_apiUrl),
            headers: const {'Content-Type': 'text/plain;charset=utf-8'},
            body: jsonEncode(payload),
          )
          .timeout(timeout);

      // Google Apps Script /exec responds with a 302 redirect on POST.
      if (response.statusCode == 301 ||
          response.statusCode == 302 ||
          response.statusCode == 303) {
        final location = response.headers['location'];
        if (location != null && location.isNotEmpty) {
          response = await client.get(Uri.parse(location)).timeout(timeout);
        }
      }

      if (response.statusCode != 200) {
        throw Exception('Server returned status ${response.statusCode}');
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Unexpected response format');
      }

      if (decoded['success'] != true) {
        throw Exception(decoded['message'] ?? 'Failed to save invoice');
      }

      final invoiceId = (decoded['invoice_id'] as String? ?? '').trim();
      if (invoiceId.isEmpty) {
        throw const FormatException('Missing invoice_id in response');
      }
      return invoiceId;
    } finally {
      if (shouldClose) {
        client.close();
      }
    }
  }
}
