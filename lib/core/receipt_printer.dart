import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'receipt_content.dart';

/// Prints a receipt, or shares it as a PDF. Printing goes through Android's print dialog (any printer the phone can
/// use, including thermal printers that have a print service). It has the
/// layout of the receipt on teenti.com, on a paper roll of 80 mm.
///
/// Everything is black: thermal printers make grey text hard to read.
class ReceiptPrinter {
  static Future<void> print(ReceiptContent receipt) async {
    final bytes = await pdf(receipt);
    await Printing.layoutPdf(
      name: 'receipt',
      format: PdfPageFormat.roll80,
      onLayout: (_) => bytes,
    );
  }

  /// Opens the phone's share menu with the receipt as a PDF file.
  static Future<void> share(
    ReceiptContent receipt, {
    required String fileName,
  }) async {
    await Printing.sharePdf(
      bytes: await pdf(receipt),
      // A slash would make it a folder.
      filename: fileName.replaceAll(RegExp(r'[/\\]'), '-'),
    );
  }

  static Future<Uint8List> pdf(ReceiptContent r) async {
    // The fonts of the receipt on teenti.com.
    Future<pw.Font> font(String name) async =>
        pw.Font.ttf(await rootBundle.load('Assets/fonts/$name.ttf'));
    final mono = await font('GeistMono-Regular');
    final monoBold = await font('GeistMono-SemiBold');
    final sans = await font('Geist-Bold');
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: mono, bold: monoBold),
    );
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80.copyWith(
          marginLeft: 4 * PdfPageFormat.mm,
          marginRight: 4 * PdfPageFormat.mm,
          marginTop: 4 * PdfPageFormat.mm,
          marginBottom: 8 * PdfPageFormat.mm,
        ),
        build: (_) => _receipt(r, sans, monoBold),
      ),
    );
    return doc.save();
  }

  static pw.Widget _receipt(ReceiptContent r, pw.Font sans, pw.Font monoBold) {
    // 42 characters fit on a line, the usual number for 80 mm paper.
    const body = pw.TextStyle(fontSize: 8, lineSpacing: 2);
    final header = pw.TextStyle(fontSize: 8, font: monoBold);
    pw.TextStyle big(double size, {double spacing = 0}) => pw.TextStyle(
          fontSize: size,
          font: sans,
          fontFallback: [monoBold],
          letterSpacing: spacing,
        );

    pw.Widget center(String text, pw.TextStyle style) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
          child:
              pw.Text(text, textAlign: pw.TextAlign.center, style: style),
        );

    // The label keeps its width; a long value goes on to the next line.
    pw.Widget row(String label, String value) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(label, style: body),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: pw.Text(value,
                    textAlign: pw.TextAlign.right, style: body),
              ),
            ],
          ),
        );

    // The amount keeps its width; a long name goes on to the next line.
    pw.Widget amountRow(String label, String amount, pw.TextStyle style) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(child: pw.Text(label, style: style)),
              pw.SizedBox(width: 8),
              pw.Text(amount, style: style),
            ],
          ),
        );

    pw.Widget line() => pw.Divider(
          height: 11,
          thickness: 0.6,
          borderStyle: pw.BorderStyle.dashed,
        );

    return pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        if (r.voided) ...[
          pw.Container(
            padding: const pw.EdgeInsets.all(5),
            decoration: pw.BoxDecoration(border: pw.Border.all(width: 1.2)),
            child: pw.Column(
              children: [
                center(ReceiptContent.voidedTitle, big(13)),
                if (r.voidedReason != null) center(r.voidedReason!, body),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
        ],
        center(r.business, big(11)),
        if (r.shop.isNotEmpty) center(r.shop, body),
        for (final t in r.tax) center(t, body),
        pw.SizedBox(height: 4),
        center(ReceiptContent.title, big(9.5, spacing: 0.9)),
        line(),
        for (final (label, value) in r.details) row(label, value),
        line(),
        amountRow(ReceiptContent.itemLabel, ReceiptContent.amountLabel, header),
        for (final i in r.items) ...[
          amountRow(i.name, i.total, body),
          pw.Text(i.details, style: body),
          pw.SizedBox(height: 2),
        ],
        line(),
        amountRow(ReceiptContent.totalLabel, r.total, big(9.5)),
        for (final (label, value) in r.vat) row(label, value),
        for (final (label, value) in r.payment) row(label, value),
        if (r.hasExempt) pw.Text(ReceiptContent.exemptNote, style: body),
        if (r.note != null) pw.Text(r.note!, style: body),
        line(),
        center(r.footer, body),
      ],
    );
  }
}
