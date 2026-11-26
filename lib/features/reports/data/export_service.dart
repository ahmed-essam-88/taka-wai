import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../../../core/l10n/strings.dart';
import '../domain/report_builder.dart';

class ExportService {
  static String _periodName(L l, ReportPeriod p) => l.t('rep_${p.name}');

  static Future<File> _tmp(String name) async {
    final dir = await getTemporaryDirectory();
    return File('${dir.path}/$name');
  }

  static Future<void> shareCsv(ReportData r, L l, String currency) async {
    final f = await _tmp('taka-wai-${r.period.name}.csv');
    await f.writeAsBytes(ReportBuilder.csvBytes(ReportBuilder.toCsv(r, currency: currency)));
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'text/csv')], subject: l.t('rep_title')));
  }

  /// Builds the PDF bytes (also used by tests).
  static Future<List<int>> buildPdf(ReportData r, L l, String currency, pw.Font font) async {
    final doc = pw.Document();
    final dir = l.ar ? pw.TextDirection.rtl : pw.TextDirection.ltr;
    final base = pw.TextStyle(font: font, fontSize: 11);
    pw.Widget cell(String t, {bool bold = false}) => pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(t, style: base.copyWith(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal), textDirection: dir));
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      textDirection: dir,
      theme: pw.ThemeData.withFont(base: font, bold: font),
      build: (c) => [
        pw.Text(l.t('rep_pdf_title'), style: pw.TextStyle(font: font, fontSize: 20), textDirection: dir),
        pw.Text(_periodName(l, r.period), style: pw.TextStyle(font: font, fontSize: 14), textDirection: dir),
        pw.SizedBox(height: 4),
        pw.Text(l.t('rep_pdf_note'), style: base.copyWith(color: PdfColors.grey700), textDirection: dir),
        pw.SizedBox(height: 14),
        pw.Text('${l.t('rep_total_energy')}: ${l.n(r.kwh, decimals: 1)} ${l.t('kwh')}', style: base, textDirection: dir),
        pw.Text('${l.t('rep_total_cost')}: ${l.n(r.cost, decimals: 2)} $currency', style: base, textDirection: dir),
        pw.SizedBox(height: 14),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey400),
          children: [
            pw.TableRow(decoration: const pw.BoxDecoration(color: PdfColors.blue50), children: [
              cell(l.t('ins_device'), bold: true),
              cell(l.t('kwh'), bold: true),
              cell(currency, bold: true),
              cell('%', bold: true),
            ]),
            for (final u in r.devices)
              pw.TableRow(children: [
                cell(u.device.name),
                cell(l.n(u.monthlyKwh, decimals: 1)),
                cell(l.n(u.monthlyCost, decimals: 2)),
                cell(l.n(u.share * 100, decimals: 0)),
              ]),
          ],
        ),
      ],
    ));
    return doc.save();
  }

  static Future<void> sharePdf(ReportData r, L l, String currency) async {
    final data = await rootBundle.load('assets/fonts/Amiri-Regular.ttf');
    final font = pw.Font.ttf(data);
    final bytes = await buildPdf(r, l, currency, font);
    final f = await _tmp('taka-wai-${r.period.name}.pdf');
    await f.writeAsBytes(bytes);
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'application/pdf')], subject: l.t('rep_title')));
  }
}
