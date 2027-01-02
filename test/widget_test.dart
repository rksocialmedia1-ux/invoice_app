import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:invoice_app/models/order_details_model.dart';
import 'package:invoice_app/screen/invoice_detail_screen.dart';
import 'package:invoice_app/screen/invoice_preview_screen.dart';
import 'package:invoice_app/screen/order_detail_screen.dart';
import 'package:invoice_app/services/invoice_service.dart';
import 'package:invoice_app/services/product_service.dart';
import 'package:material_ui/material_ui.dart';

String _sampleApiResponse() {
  return jsonEncode({
    'success': true,
    'total': 3,
    'data': [
      {
        'sr_no': 1,
        'category': 'POWER WEEDER',
        'model_name': 'RK-PW-95P PREMIUM',
        'hsn_sac': '84322990',
        'gst': 5,
      },
      {
        'sr_no': 59,
        'category': 'REAPER',
        'model_name': 'RK-SRP-1000',
        'hsn_sac': '84335900',
        'gst': 12,
      },
      {
        'sr_no': 75,
        'category': 'RICE MILL',
        'model_name': '6N40 RICE MILL',
        'hsn_sac': '84378020',
        'gst': 18,
      },
    ],
  });
}

void main() {
  test('ProductService parses products including hsn_sac and gst', () async {
    final mockClient = MockClient(
      (request) async => http.Response(_sampleApiResponse(), 200),
    );
    final service = ProductService(client: mockClient);

    final products = await service.fetchProducts();

    expect(products, hasLength(3));
    expect(products[0].srNo, 1);
    expect(products[0].category, 'POWER WEEDER');
    expect(products[0].modelName, 'RK-PW-95P PREMIUM');
    expect(products[0].hsnSac, '84322990');
    expect(products[0].gst, 5.0);
    expect(products[2].hsnSac, '84378020');
    expect(products[2].gst, 18.0);
  });

  testWidgets(
      'Dropdown hides HSN/GST while items calculate taxable, GST, and total',
      (WidgetTester tester) async {
    final mockClient = MockClient(
      (request) async => http.Response(_sampleApiResponse(), 200),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: InvoiceDetailScreen(
          productService: ProductService(client: mockClient),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3 products'), findsOneWidget);
    expect(find.text('Invoice Items (0)'), findsOneWidget);

    // Search by model name; verify HSN/SAC and GST are not displayed in dropdown.
    final productField = find.byType(TextField).first;
    await tester.ensureVisible(productField);
    await tester.pumpAndSettle();
    await tester.tap(productField);
    await tester.pumpAndSettle();
    await tester.enterText(productField, 'RK-PW-95');
    await tester.pumpAndSettle();
    expect(find.textContaining('84322990'), findsNothing);
    expect(find.textContaining('5%'), findsNothing);
    expect(find.text('RK-PW-95P PREMIUM'), findsWidgets);
    await tester.tap(find.text('RK-PW-95P PREMIUM').last);
    await tester.pumpAndSettle();

    // Qty 2 * 500 = 1000 taxable, 5% GST = 50, total = 1050.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Quantity'),
      '2',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Price'),
      '500',
    );
    final addButton = find.widgetWithText(FilledButton, 'Add Product');
    await tester.ensureVisible(addButton);
    await tester.pumpAndSettle();
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    expect(find.text('Invoice Items (1)'), findsOneWidget);
    expect(find.textContaining('GST: 5% (50.00)'), findsOneWidget);
    expect(find.text('Total GST'), findsNothing);
    expect(find.text('Taxable Amount'), findsNothing);
    expect(find.text('1050.00'), findsWidgets);

    // Search by category name ("RICE MILL"); Qty 1 * 100 = 100, 18% GST = 18, total = 118.
    await tester.ensureVisible(productField);
    await tester.pumpAndSettle();
    await tester.tap(productField);
    await tester.pumpAndSettle();
    await tester.enterText(productField, 'RICE MILL');
    await tester.pumpAndSettle();
    expect(find.textContaining('84378020'), findsNothing);
    expect(find.textContaining('18%'), findsNothing);
    expect(find.text('6N40 RICE MILL'), findsWidgets);
    await tester.tap(find.text('6N40 RICE MILL').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Quantity'),
      '1',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Price'),
      '100',
    );
    await tester.ensureVisible(addButton);
    await tester.pumpAndSettle();
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    expect(find.text('Invoice Items (2)'), findsOneWidget);
    expect(find.textContaining('GST: 18% (18.00)'), findsOneWidget);
    expect(find.text('Total GST'), findsNothing);
    expect(find.text('Taxable Amount'), findsNothing);
    expect(find.text('1168.00'), findsOneWidget);

    // Removing the second item updates taxable, GST, and grand total.
    final removeButton = find.byTooltip('Remove item').last;
    await tester.ensureVisible(removeButton);
    await tester.pumpAndSettle();
    await tester.tap(removeButton);
    await tester.pumpAndSettle();

    expect(find.text('Invoice Items (1)'), findsOneWidget);
    expect(find.text('1168.00'), findsNothing);
    expect(find.text('1050.00'), findsWidgets);
  });

  testWidgets('Shows error and retry button when API call fails',
      (WidgetTester tester) async {
    var shouldFail = true;
    final mockClient = MockClient((request) async {
      if (shouldFail) {
        return http.Response('Internal Server Error', 500);
      }
      return http.Response(_sampleApiResponse(), 200);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: InvoiceDetailScreen(
          productService: ProductService(client: mockClient),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Failed to load products. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('3 products'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets(
      'OrderDetailScreen copies address when checked and navigates to invoice',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: OrderDetailScreen()),
    );

    expect(find.text('Order Details'), findsOneWidget);
    expect(find.text('Order From'), findsOneWidget);
    expect(find.text('Ship To'), findsOneWidget);
    expect(find.text('Same as company address'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Company Name'),
      'Acme Traders',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Address'),
      '123 Market Road, Rajkot',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Contact No'),
      '9876543210',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'GSTIN (Optional)'),
      '24abcde1234f1z5',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'State'),
      'Gujarat',
    );

    // Check "Same as company address" and verify it copies & tracks edits.
    final sameCheckbox = find.text('Same as company address');
    await tester.ensureVisible(sameCheckbox);
    await tester.pumpAndSettle();
    await tester.tap(sameCheckbox);
    await tester.pumpAndSettle();

    final shipFieldWidget = tester.widget<TextFormField>(
      find.widgetWithText(TextFormField, 'Shipping Address'),
    );
    expect(shipFieldWidget.controller?.text, '123 Market Road, Rajkot');
    expect(shipFieldWidget.enabled, isFalse);

    // Editing company address keeps shipping address synced.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Address'),
      '456 Industrial Area, Rajkot',
    );
    await tester.pump();
    expect(shipFieldWidget.controller?.text, '456 Industrial Area, Rajkot');

    // Navigate to Create Invoice screen.
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    final nextButton = find.widgetWithText(
      FilledButton,
      'Next: Create Invoice',
    );
    await tester.tap(nextButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Create Invoice'), findsOneWidget);
    final invoiceScreen = tester.widget<InvoiceDetailScreen>(
      find.byType(InvoiceDetailScreen),
    );
    expect(invoiceScreen.orderDetails?.companyName, 'Acme Traders');
    expect(
      invoiceScreen.orderDetails?.shipToAddress,
      '456 Industrial Area, Rajkot',
    );
    expect(invoiceScreen.orderDetails?.gstin, '24ABCDE1234F1Z5');
  });

  testWidgets(
      'OrderDetailScreen validates 10-digit contact, 15-char GSTIN, and state autocomplete',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: OrderDetailScreen()),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Company Name'),
      'Acme Traders',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Address'),
      '123 Market Road',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Contact No'),
      '98765',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'GSTIN (Optional)'),
      '123456789012345',
    );

    // Trigger autocomplete suggestions for Indian states.
    final stateField = find.widgetWithText(TextFormField, 'State');
    await tester.tap(stateField);
    await tester.pumpAndSettle();
    await tester.enterText(stateField, 'guj');
    await tester.pumpAndSettle();
    expect(find.text('Gujarat'), findsOneWidget);
    await tester.tap(find.text('Gujarat'));
    await tester.pumpAndSettle();

    final sameCheckbox = find.text('Same as company address');
    await tester.ensureVisible(sameCheckbox);
    await tester.pumpAndSettle();
    await tester.tap(sameCheckbox);
    await tester.pumpAndSettle();

    // Submit with invalid contact number & numbers-only GSTIN.
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Next: Create Invoice'),
    );
    await tester.pump();

    expect(find.text('Contact number must be 10 digits'), findsOneWidget);
    expect(find.text('GSTIN must be 15 letters & numbers'), findsOneWidget);
  });

  test('buildUpiPaymentUri includes UPI ID, payee name, and formatted amount',
      () {
    final uri = buildUpiPaymentUri(1168.5);
    expect(
      uri,
      'upi://pay?pa=9911952057@KKBK0002791.ifsc.npci&pn=R.K.Manufactures&am=1168.50&cu=INR',
    );
  });

  test('InvoiceService posts invoice payload and handles 302 redirect',
      () async {
    String? capturedContentType;
    Uri? capturedUrl;
    Map<String, dynamic>? capturedBody;

    final mockClient = MockClient((request) async {
      if (request.method == 'POST') {
        capturedUrl = request.url;
        capturedContentType = request.headers['content-type'];
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          '',
          302,
          headers: {'location': 'https://script.googleusercontent.com/result'},
        );
      }
      return http.Response(
        jsonEncode({'success': true, 'invoice_id': 'INV-20270102-001'}),
        200,
      );
    });

    final service = InvoiceService(client: mockClient);
    final invoiceId = await service.saveInvoice(
      date: DateTime(2027, 1, 2),
      orderDetails: const OrderDetails(
        companyName: 'Acme Traders',
        address: '123 Market Rd',
        contactNo: '9876543210',
        gstin: '24ABCDE1234F1Z5',
        state: 'Gujarat',
        shipToAddress: '123 Market Rd',
      ),
      items: const [
        InvoiceItemPayload(
          srNo: 1,
          category: 'POWER WEEDER',
          modelName: 'RK-PW-95P PREMIUM',
          hsnSac: '84322990',
          quantity: 2,
          unitPrice: 750.0,
          taxableAmount: 1500.0,
          gstRate: 5,
          gstAmount: 75.0,
          lineTotal: 1575.0,
        ),
      ],
    );

    expect(invoiceId, 'INV-20270102-001');
    expect(capturedUrl.toString(), InvoiceService.apiUrl);
    expect(capturedContentType, contains('text/plain'));
    expect(capturedBody?['invoice_date'], '02-01-2027');
    expect(capturedBody?['customer_company'], 'Acme Traders');
    expect(capturedBody?['total_items'], 1);
    expect(capturedBody?['total_qty'], 2);
    expect(capturedBody?['taxable_total'], 1500.0);
    expect(capturedBody?['gst_total'], 75.0);
    expect(capturedBody?['grand_total'], 1575.0);
    expect((capturedBody?['items'] as List).length, 1);
  });

  test('buildInvoicePdf generates valid PDF bytes with order details and GST',
      () async {
    final bytes = await buildInvoicePdf(
      invoiceId: 'INV-20270102-001',
      orderDetails: const OrderDetails(
        companyName: 'Acme Traders',
        address: '123 Market Road, Rajkot',
        contactNo: '9876543210',
        gstin: '24ABCDE1234F1Z5',
        state: 'Gujarat',
        shipToAddress: '789 Warehouse Rd, Ahmedabad',
      ),
      items: const [
        InvoiceItem(
          productName: 'RK-PW-95P PREMIUM',
          category: 'POWER WEEDER',
          hsnSac: '84322990',
          gst: 5,
          quantity: 2,
          price: 750.0,
        ),
        InvoiceItem(
          productName: '6N40 RICE MILL',
          category: 'RICE MILL',
          hsnSac: '84378020',
          gst: 18,
          quantity: 1,
          price: 500.0,
        ),
      ],
      date: DateTime(2027, 1, 1),
    );

    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  testWidgets('InvoicePreviewScreen hides header share/print and shows PdfPreview',
      (WidgetTester tester) async {
    final bytes = await buildInvoicePdf(
      items: const [
        InvoiceItem(
          productName: 'RK-PW-95P PREMIUM',
          category: 'POWER WEEDER',
          hsnSac: '84322990',
          gst: 5,
          quantity: 1,
          price: 999.0,
        ),
      ],
      date: DateTime(2027, 1, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: InvoicePreviewScreen(
          pdfBytes: bytes,
          fileName: 'invoice_test.pdf',
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Invoice Preview'), findsOneWidget);
    expect(find.byTooltip('Share PDF'), findsNothing);
    expect(find.byTooltip('Print PDF'), findsNothing);
  });

  testWidgets(
      'Pressing back from InvoicePreviewScreen returns directly to first screen',
      (WidgetTester tester) async {
    final bytes = await buildInvoicePdf(
      items: const [
        InvoiceItem(
          productName: 'RK-PW-95P PREMIUM',
          category: 'POWER WEEDER',
          hsnSac: '84322990',
          gst: 5,
          quantity: 1,
          price: 999.0,
        ),
      ],
      date: DateTime(2027, 1, 1),
    );

    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: const OrderDetailScreen(),
      ),
    );

    // Fill fields on OrderDetailScreen before navigating away.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Company Name'),
      'Acme Traders',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Address'),
      '123 Market Rd',
    );

    // Push InvoiceDetailScreen (mock API) and then InvoicePreviewScreen.
    final mockClient = MockClient(
      (request) async => http.Response(_sampleApiResponse(), 200),
    );
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => InvoiceDetailScreen(
          productService: ProductService(client: mockClient),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Create Invoice'), findsOneWidget);

    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => InvoicePreviewScreen(
          pdfBytes: bytes,
          fileName: 'invoice_test.pdf',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Invoice Preview'), findsOneWidget);

    // Tapping back navigates to a fresh, empty OrderDetailScreen.
    await tester.tap(
      find.descendant(
        of: find.byType(InvoicePreviewScreen),
        matching: find.byType(BackButton),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Order Details'), findsOneWidget);
    expect(find.text('Create Invoice'), findsNothing);
    expect(find.text('Invoice Preview'), findsNothing);
    expect(
      tester
          .widget<TextFormField>(
            find.widgetWithText(TextFormField, 'Company Name'),
          )
          .controller
          ?.text,
      isEmpty,
    );
    expect(
      tester
          .widget<TextFormField>(
            find.widgetWithText(TextFormField, 'Address'),
          )
          .controller
          ?.text,
      isEmpty,
    );
  });
}
