import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:invoice_app/models/order_details_model.dart';
import 'package:invoice_app/models/product_model.dart';
import 'package:invoice_app/screen/invoice_preview_screen.dart';
import 'package:invoice_app/services/invoice_service.dart';
import 'package:invoice_app/services/product_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Company details printed in the invoice header.
class CompanyDetails {
  const CompanyDetails._();

  static const String name = 'R.K.Manufactures';
  static const String address =
      'OPP-neptune cast plot no-11,shed no-2 nirmal ind. area st no-30 gondal road, vavdi rajkot';
  static const String phone = '9426061894';
  static const String email = 'rkmanufactures@gmail.com';
  static const String gstin = '24BNBPP5742B1ZC';
  static const String state = 'Gujarat';
}

/// Bank and UPI payment details printed on the invoice footer section.
class BankDetails {
  const BankDetails._();

  static const String bankName =
      'Kotak Mahindra Bank Limited, Bhakti Nagar Branch';
  static const String accountNo = '9911952057';
  static const String ifscCode = 'KKBK0002791';
  static const String accountHolderName = 'R.K.Manufactures';
  static const String upiId = '9911952057@KKBK0002791.ifsc.npci';
}

/// Builds a standard NPCI UPI payment URI for the QR code scanner.
String buildUpiPaymentUri(double amount) {
  return 'upi://pay?pa=${BankDetails.upiId}'
      '&pn=${Uri.encodeComponent(BankDetails.accountHolderName)}'
      '&am=${amount.toStringAsFixed(2)}'
      '&cu=INR';
}

/// Represents a single product line item on an invoice.
class InvoiceItem {
  const InvoiceItem({
    required this.productName,
    this.category,
    this.hsnSac = '',
    this.gst = 0,
    required this.quantity,
    required this.price,
  });

  final String productName;
  final String? category;
  final String hsnSac;
  final double gst;
  final int quantity;
  final double price;

  double get taxableAmount => quantity * price;
  double get gstAmount => taxableAmount * (gst / 100);
  double get total => taxableAmount + gstAmount;
}

String _formatGstRate(double gst) {
  if (gst == gst.roundToDouble()) {
    return '${gst.toInt()}%';
  }
  return '${gst.toStringAsFixed(2)}%';
}

/// Builds a formatted invoice PDF document containing one or more line items.
Future<Uint8List> buildInvoicePdf({
  required List<InvoiceItem> items,
  OrderDetails? orderDetails,
  String? invoiceId,
  DateTime? date,
  pw.ThemeData? theme,
}) async {
  final doc = pw.Document(theme: theme);
  final invoiceDate = date ?? DateTime.now();
  final grandTotal = items.fold<double>(0, (sum, item) => sum + item.total);
  final totalQuantity = items.fold<int>(0, (sum, item) => sum + item.quantity);
  final formattedDate = InvoiceService.formatDate(invoiceDate);

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      footer: (pw.Context context) {
        if (context.pageNumber != context.pagesCount) {
          return pw.SizedBox.shrink();
        }
        return pw.Padding(
          padding: const pw.EdgeInsets.only(top: 12),
          child: _buildPaymentDetailsSection(grandTotal),
        );
      },
      build: (pw.Context context) => [
        pw.Center(
          child: pw.Text(
            'INVOICE',
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.deepPurple800,
            ),
          ),
        ),
        pw.SizedBox(height: 14),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    CompanyDetails.name,
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.deepPurple800,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    CompanyDetails.address,
                    style: const pw.TextStyle(
                      fontSize: 9.5,
                      color: PdfColors.grey800,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Phone: ${CompanyDetails.phone}  |  Email: ${CompanyDetails.email}',
                    style: const pw.TextStyle(
                      fontSize: 9.5,
                      color: PdfColors.grey800,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'GSTIN: ${CompanyDetails.gstin}  |  State: ${CompanyDetails.state}',
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.grey900,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(width: 24),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                if (invoiceId != null && invoiceId.isNotEmpty) ...[
                  pw.Text(
                    'Invoice ID: $invoiceId',
                    style: pw.TextStyle(
                      fontSize: 10.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                ],
                pw.Text(
                  'Date: $formattedDate',
                  style: const pw.TextStyle(fontSize: 10.5),
                ),
              ],
            ),
          ],
        ),
        if (orderDetails != null) ...[
          pw.SizedBox(height: 14),
          _buildOrderDetailsSection(orderDetails),
        ],
        pw.SizedBox(height: 16),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300),
          columnWidths: const {
            0: pw.FixedColumnWidth(26),
            1: pw.FlexColumnWidth(2.6),
            2: pw.FlexColumnWidth(1.2),
            3: pw.FlexColumnWidth(0.8),
            4: pw.FlexColumnWidth(1.2),
            5: pw.FlexColumnWidth(0.9),
            6: pw.FlexColumnWidth(1.1),
            7: pw.FlexColumnWidth(1.3),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(
                color: PdfColors.deepPurple50,
              ),
              children: [
                _tableHeaderCell('#', align: pw.TextAlign.center),
                _tableHeaderCell('Product Name'),
                _tableHeaderCell('HSN/SAC', align: pw.TextAlign.center),
                _tableHeaderCell('Qty', align: pw.TextAlign.right),
                _tableHeaderCell('Rate', align: pw.TextAlign.right),
                _tableHeaderCell('GST', align: pw.TextAlign.right),
                _tableHeaderCell('GST Amt', align: pw.TextAlign.right),
                _tableHeaderCell('Total', align: pw.TextAlign.right),
              ],
            ),
            for (var i = 0; i < items.length; i++)
              pw.TableRow(
                decoration: i.isOdd
                    ? const pw.BoxDecoration(color: PdfColors.grey50)
                    : null,
                children: [
                  _tableBodyCell('${i + 1}', align: pw.TextAlign.center),
                  _productCell(items[i]),
                  _tableBodyCell(
                    items[i].hsnSac.isEmpty ? '-' : items[i].hsnSac,
                    align: pw.TextAlign.center,
                  ),
                  _tableBodyCell(
                    '${items[i].quantity}',
                    align: pw.TextAlign.right,
                  ),
                  _tableBodyCell(
                    items[i].price.toStringAsFixed(2),
                    align: pw.TextAlign.right,
                  ),
                  _tableBodyCell(
                    _formatGstRate(items[i].gst),
                    align: pw.TextAlign.right,
                  ),
                  _tableBodyCell(
                    items[i].gstAmount.toStringAsFixed(2),
                    align: pw.TextAlign.right,
                  ),
                  _tableBodyCell(
                    items[i].total.toStringAsFixed(2),
                    align: pw.TextAlign.right,
                  ),
                ],
              ),
          ],
        ),
        pw.SizedBox(height: 20),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Container(
            width: 260,
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: PdfColors.deepPurple50,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Total Items:',
                      style: const pw.TextStyle(fontSize: 10.5),
                    ),
                    pw.Text(
                      '${items.length} ($totalQuantity qty)',
                      style: const pw.TextStyle(fontSize: 10.5),
                    ),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Divider(color: PdfColors.deepPurple200),
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Grand Total:',
                      style: pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      grandTotal.toStringAsFixed(2),
                      style: pw.TextStyle(
                        fontSize: 15,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.deepPurple800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  return doc.save();
}

pw.Widget _buildPaymentDetailsSection(double grandTotal) {
  final upiData = buildUpiPaymentUri(grandTotal);

  return pw.Container(
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey300),
      borderRadius: pw.BorderRadius.circular(4),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'BANK DETAILS',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.deepPurple800,
                ),
              ),
              pw.SizedBox(height: 5),
              _detailRow('Bank Name', BankDetails.bankName),
              _detailRow("A/C Holder's Name", BankDetails.accountHolderName),
              _detailRow('Account No', BankDetails.accountNo),
              _detailRow('IFSC Code', BankDetails.ifscCode),
            ],
          ),
        ),
        pw.SizedBox(width: 14),
        pw.Container(
          padding: const pw.EdgeInsets.all(6),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey50,
            border: pw.Border.all(color: PdfColors.grey300),
            borderRadius: pw.BorderRadius.circular(4),
          ),
          child: pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text(
                'SCAN TO PAY',
                style: pw.TextStyle(
                  fontSize: 7.5,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.deepPurple800,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: upiData,
                width: 64,
                height: 64,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

pw.Widget _detailRow(String label, String value) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 3),
    child: pw.RichText(
      text: pw.TextSpan(
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey900),
        children: [
          pw.TextSpan(
            text: '$label: ',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.TextSpan(text: value),
        ],
      ),
    ),
  );
}

pw.Widget _buildOrderDetailsSection(OrderDetails details) {
  return pw.Container(
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey300),
      borderRadius: pw.BorderRadius.circular(4),
    ),
    child: pw.Table(
      border: const pw.TableBorder(
        verticalInside: pw.BorderSide(color: PdfColors.grey300),
      ),
      columnWidths: const {
        0: pw.FlexColumnWidth(1),
        1: pw.FlexColumnWidth(1),
      },
      children: [
        pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(10),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'ORDER FROM',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.deepPurple800,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    details.companyName,
                    style: pw.TextStyle(
                      fontSize: 10.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    details.address,
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'Contact No: ${details.contactNo}',
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                  if (details.gstin.isNotEmpty) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'GSTIN: ${details.gstin}',
                      style: const pw.TextStyle(fontSize: 9.5),
                    ),
                  ],
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'State: ${details.state}',
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                ],
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(10),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'SHIP TO',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.deepPurple800,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    details.shipToAddress,
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

pw.Widget _productCell(InvoiceItem item) {
  final category = item.category;
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          item.productName,
          style: const pw.TextStyle(fontSize: 9.5),
        ),
        if (category != null && category.isNotEmpty) ...[
          pw.SizedBox(height: 2),
          pw.Text(
            category,
            style: const pw.TextStyle(
              fontSize: 7.5,
              color: PdfColors.grey600,
            ),
          ),
        ],
      ],
    ),
  );
}

pw.Widget _tableHeaderCell(
  String text, {
  pw.TextAlign align = pw.TextAlign.left,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: 9.5,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.deepPurple900,
      ),
    ),
  );
}

pw.Widget _tableBodyCell(
  String text, {
  pw.TextAlign align = pw.TextAlign.left,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    child: pw.Text(
      text,
      textAlign: align,
      style: const pw.TextStyle(fontSize: 9.5),
    ),
  );
}

class InvoiceDetailScreen extends StatefulWidget {
  const InvoiceDetailScreen({
    super.key,
    this.orderDetails,
    this.productService,
    this.invoiceService,
  });

  final OrderDetails? orderDetails;
  final ProductService? productService;
  final InvoiceService? invoiceService;

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _productController = TextEditingController();
  final _quantityController = TextEditingController();
  final _priceController = TextEditingController();

  late final ProductService _productService;
  late final InvoiceService _invoiceService;
  final List<InvoiceItem> _items = [];

  List<Product> _products = const [];
  List<DropdownMenuEntry<Product>> _menuEntries = const [];
  bool _isLoadingProducts = true;
  String? _loadProductsError;

  Product? _selectedProduct;
  String? _productError;
  bool _isGenerating = false;
  pw.ThemeData? _pdfTheme;

  double get _grandTotal =>
      _items.fold<double>(0, (sum, item) => sum + item.total);

  @override
  void initState() {
    super.initState();
    _productService = widget.productService ?? ProductService();
    _invoiceService = widget.invoiceService ?? InvoiceService();
    _loadProducts();
  }

  @override
  void dispose() {
    _productController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts({bool forceRefresh = false}) async {
    if (!_isLoadingProducts || _loadProductsError != null) {
      setState(() {
        _isLoadingProducts = true;
        _loadProductsError = null;
      });
    }

    try {
      final products = await _productService.fetchProducts(
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;

      final entries = products
          .map(
            (product) => DropdownMenuEntry<Product>(
              value: product,
              label: product.modelName,
              labelWidget: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    product.modelName,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  if (product.category.isNotEmpty)
                    Text(
                      product.category,
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          )
          .toList();

      setState(() {
        _products = products;
        _menuEntries = entries;
        _isLoadingProducts = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingProducts = false;
        _loadProductsError = 'Failed to load products. Please try again.';
      });
    }
  }

  Future<pw.ThemeData?> _loadUnicodePdfTheme() async {
    if (_pdfTheme != null) return _pdfTheme;
    try {
      final base = await PdfGoogleFonts.openSansRegular();
      final bold = await PdfGoogleFonts.openSansBold();
      _pdfTheme = pw.ThemeData.withFont(base: base, bold: bold);
    } catch (_) {
      // Fall back to default built-in fonts when offline.
      return null;
    }
    return _pdfTheme;
  }

  Product? _resolveSelectedProduct() {
    final text = _productController.text.trim();
    if (_selectedProduct != null && _selectedProduct!.modelName == text) {
      return _selectedProduct;
    }
    for (final product in _products) {
      if (product.modelName.toLowerCase() == text.toLowerCase()) {
        return product;
      }
    }
    return null;
  }

  void _addItem() {
    final product = _resolveSelectedProduct();
    final isFormValid = _formKey.currentState?.validate() ?? false;

    if (product == null) {
      setState(() {
        _productError = _isLoadingProducts
            ? 'Please wait for products to finish loading'
            : 'Please select a valid product';
      });
      return;
    }

    if (!isFormValid) {
      setState(() {
        _productError = null;
      });
      return;
    }

    final quantity = int.parse(_quantityController.text.trim());
    final price = double.parse(_priceController.text.trim());

    FocusScope.of(context).unfocus();

    setState(() {
      _items.add(
        InvoiceItem(
          productName: product.modelName,
          category: product.category,
          hsnSac: product.hsnSac,
          gst: product.gst,
          quantity: quantity,
          price: price,
        ),
      );
      _selectedProduct = null;
      _productError = null;
      _productController.clear();
      _quantityController.clear();
      _priceController.clear();
    });
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
    });
  }

  Future<void> _generatePdf() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one product before generating PDF'),
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isGenerating = true;
    });

    try {
      final now = DateTime.now();
      final itemPayloads = [
        for (var i = 0; i < _items.length; i++)
          InvoiceItemPayload(
            srNo: i + 1,
            category: _items[i].category ?? '',
            modelName: _items[i].productName,
            hsnSac: _items[i].hsnSac,
            quantity: _items[i].quantity,
            unitPrice: _items[i].price,
            taxableAmount: _items[i].taxableAmount,
            gstRate: _items[i].gst,
            gstAmount: _items[i].gstAmount,
            lineTotal: _items[i].total,
          ),
      ];

      String invoiceId;
      bool savedToSheet = true;
      try {
        invoiceId = await _invoiceService.saveInvoice(
          date: now,
          orderDetails: widget.orderDetails,
          items: itemPayloads,
        );
      } catch (e) {
        savedToSheet = false;
        invoiceId = InvoiceService.generateFallbackInvoiceId(now);
      }

      final theme = await _loadUnicodePdfTheme();
      final pdfBytes = await buildInvoicePdf(
        items: List.unmodifiable(_items),
        orderDetails: widget.orderDetails,
        invoiceId: invoiceId,
        date: now,
        theme: theme,
      );
      if (!mounted) return;
      if (!savedToSheet) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not save to Google Sheet; generated PDF with local ID.',
            ),
          ),
        );
      }
      final safeFileName =
          invoiceId.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_-]'), '_');
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => InvoicePreviewScreen(
            pdfBytes: pdfBytes,
            fileName: '$safeFileName.pdf',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to generate PDF: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Invoice'),
        backgroundColor: colorScheme.inversePrimary,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Add Product',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (_products.isNotEmpty)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${_products.length} products',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.refresh,
                                      size: 18,
                                    ),
                                    tooltip: 'Refresh products',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => _loadProducts(
                                      forceRefresh: true,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        DropdownMenu<Product>(
                          controller: _productController,
                          enabled: !_isLoadingProducts &&
                              _loadProductsError == null,
                          expandedInsets: EdgeInsets.zero,
                          enableFilter: true,
                          enableSearch: true,
                          requestFocusOnTap: true,
                          label: const Text('Product Name'),
                          hintText: _isLoadingProducts
                              ? 'Loading products...'
                              : 'Search by model or category',
                          leadingIcon: const Icon(
                            Icons.inventory_2_outlined,
                          ),
                          trailingIcon: _isLoadingProducts
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : null,
                          errorText: _productError,
                          menuHeight: 300,
                          dropdownMenuEntries: _menuEntries,
                          filterCallback: (entries, filter) {
                            final query = filter.trim().toLowerCase();
                            if (query.isEmpty) return entries;
                            return entries.where((entry) {
                              return entry.value.modelName
                                      .toLowerCase()
                                      .contains(query) ||
                                  entry.value.category
                                      .toLowerCase()
                                      .contains(query);
                            }).toList();
                          },
                          onSelected: (value) {
                            setState(() {
                              _selectedProduct = value;
                              _productError = null;
                            });
                          },
                        ),
                        if (_loadProductsError != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _loadProductsError!,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.error,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _loadProducts(
                                  forceRefresh: true,
                                ),
                                icon: const Icon(Icons.refresh, size: 18),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _quantityController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Quantity',
                                  hintText: 'Qty',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.numbers),
                                ),
                                validator: (value) {
                                  final text = value?.trim() ?? '';
                                  if (text.isEmpty) {
                                    return 'Enter quantity';
                                  }
                                  final qty = int.tryParse(text);
                                  if (qty == null || qty <= 0) {
                                    return 'Must be > 0';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _priceController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d*\.?\d{0,2}'),
                                  ),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Price',
                                  hintText: 'Unit price',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.payments_outlined),
                                ),
                                validator: (value) {
                                  final text = value?.trim() ?? '';
                                  if (text.isEmpty) {
                                    return 'Enter price';
                                  }
                                  final price = double.tryParse(text);
                                  if (price == null || price <= 0) {
                                    return 'Must be > 0';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        FilledButton.tonalIcon(
                          onPressed: _addItem,
                          icon: const Icon(Icons.add),
                          label: const Text('Add Product'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 36),
                  Text(
                    'Invoice Items (${_items.length})',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 24,
                        horizontal: 12,
                      ),
                      child: Text(
                        'No products added yet. Search a product, enter quantity and price, then tap Add Product.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _items.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        final category = item.category;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            item.productName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '${category != null && category.isNotEmpty ? '$category • ' : ''}Qty: ${item.quantity} × ${item.price.toStringAsFixed(2)}\n'
                            'GST: ${_formatGstRate(item.gst)} (${item.gstAmount.toStringAsFixed(2)})',
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item.total.toStringAsFixed(2),
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                tooltip: 'Remove item',
                                onPressed: () => _removeItem(index),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  const Divider(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Grand Total',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          _grandTotal.toStringAsFixed(2),
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _isGenerating ? null : _generatePdf,
                    icon: _isGenerating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(
                      _isGenerating
                          ? 'Generating PDF...'
                          : 'Submit & Generate PDF',
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
