import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:invoice_app/screen/order_detail_screen.dart';
import 'package:invoice_app/utils/pdf_downloader.dart';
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

  Future<void> _downloadPdf(BuildContext context) async {
    try {
      await downloadPdfBytes(pdfBytes, fileName);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invoice downloaded')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to download PDF: $e')),
      );
    }
  }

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
          maxPageWidth: kIsWeb ? 520 : null,
          dpi: kIsWeb ? 216 : null,
          allowPrinting: true,
          allowSharing: !kIsWeb,
          canChangePageFormat: false,
          canChangeOrientation: false,
          canDebug: false,
          actions: kIsWeb
              ? [
                  PdfPreviewAction(
                    icon: const Icon(Icons.download),
                    onPressed: (context, build, pageFormat) =>
                        _downloadPdf(context),
                  ),
                ]
              : null,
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
