import 'dart:typed_data';

import 'package:invoice_app/screen/order_detail_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

class InvoicePreviewScreen extends StatelessWidget {
  const InvoicePreviewScreen({
    super.key,
    required this.pdfBytes,
    required this.fileName,
  });

  final Uint8List pdfBytes;
  final String fileName;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(
            builder: (_) => const OrderDetailScreen(),
          ),
          (route) => false,
        );
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Invoice Preview'),
          backgroundColor: colorScheme.inversePrimary,
        ),
        body: PdfPreview(
          build: (PdfPageFormat format) async => pdfBytes,
          pdfFileName: fileName,
          allowPrinting: true,
          allowSharing: true,
          canChangePageFormat: false,
          canChangeOrientation: false,
          canDebug: false,
          shareActionExtraSubject: 'Invoice',
          shareActionExtraBody: 'Please find the attached invoice.',
          onShared: (context) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Invoice shared')),
            );
          },
          onError: (context, error) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Could not display PDF preview: $error',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
