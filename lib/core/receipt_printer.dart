import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Prints a plain-text receipt through Android's print dialog (any printer
/// the phone can use, including thermal printers that have a print service).
///
/// To print straight to a Bluetooth thermal printer instead, replace the body
/// of [print] with calls to a Bluetooth ESC/POS package. The rest of the app
/// does not need to change.
class ReceiptPrinter {
  static Future<void> print(String text) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(8),
        build: (_) => pw.Text(
          text,
          style: pw.TextStyle(font: pw.Font.courier(), fontSize: 9),
        ),
      ),
    );
    await Printing.layoutPdf(
      name: 'receipt',
      onLayout: (_) async => doc.save(),
    );
  }
}
