import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../curriculum/curriculum_models.dart';
import 'file_export.dart';

class PdfExporter {
  PdfExporter._();

  static Future<void> shareChapter({
    required CurriculumSubject subject,
    required CurriculumChapter chapter,
  }) async {
    final bytes = await buildChapter(subject: subject, chapter: chapter);
    await downloadFile(
      'SHIKHAR-${_safeName(subject.name)}-${_safeName(chapter.title)}.pdf',
      'application/pdf',
      bytes,
    );
  }

  /// Build the same chapter PDF that is exported, without platform file I/O.
  static Future<Uint8List> buildChapter({
    required CurriculumSubject subject,
    required CurriculumChapter chapter,
  }) async {
    final font = await _loadFont();
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        margin: const pw.EdgeInsets.all(36),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 12),
          child: pw.Text(
            'SHIKHAR · ${subject.name} · Page ${context.pageNumber}',
            style: pw.TextStyle(font: font, fontSize: 8, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          pw.Text(
            'SHIKHAR',
            style: pw.TextStyle(font: font, fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF087F5B), letterSpacing: 2),
          ),
          pw.SizedBox(height: 10),
          pw.Text(subject.name, style: pw.TextStyle(font: font, fontSize: 12, color: PdfColors.grey700)),
          pw.SizedBox(height: 4),
          pw.Text(
            chapter.title,
            style: pw.TextStyle(font: font, fontSize: 23, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF0D1B16)),
          ),
          pw.SizedBox(height: 12),
          pw.Text(chapter.summary, style: pw.TextStyle(font: font, fontSize: 10.5, color: PdfColors.grey700, height: 1.4)),
          pw.Divider(color: PdfColor.fromInt(0xFFDDF7EC), height: 24),
          for (final section in chapter.sections) ...[
            pw.Text(
              section.heading,
              style: pw.TextStyle(font: font, fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF087F5B)),
            ),
            pw.SizedBox(height: 6),
            pw.Text(section.body, style: pw.TextStyle(font: font, fontSize: 10.5, height: 1.55)),
            pw.SizedBox(height: 18),
          ],
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(0xFFF1F8F4),
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Text(
              'Practice tip: attempt the chapter test after revising these notes, then review every explanation.',
              style: pw.TextStyle(font: font, fontSize: 10, color: PdfColor.fromInt(0xFF065F46)),
            ),
          ),
        ],
      ),
    );
    return document.save();
  }

  static Future<void> shareProgressReport({
    required String learnerName,
    required String programmeTitle,
    required List<Attempt> attempts,
    required double averageAccuracy,
    required int streak,
  }) async {
    final font = await _loadFont();
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          pw.Text('SHIKHAR · Progress report', style: pw.TextStyle(font: font, fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF087F5B))),
          pw.SizedBox(height: 12),
          pw.Text(learnerName, style: pw.TextStyle(font: font, fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.Text(programmeTitle, style: pw.TextStyle(font: font, fontSize: 11, color: PdfColors.grey700)),
          pw.SizedBox(height: 20),
          pw.Row(
            children: [
              _reportMetric(font, 'Tests', attempts.length.toString()),
              pw.SizedBox(width: 10),
              _reportMetric(font, 'Accuracy', '${(averageAccuracy * 100).round()}%'),
              pw.SizedBox(width: 10),
              _reportMetric(font, 'Streak', '$streak days'),
            ],
          ),
          pw.SizedBox(height: 24),
          pw.Text('Recent attempts', style: pw.TextStyle(font: font, fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          if (attempts.isEmpty)
            pw.Text('No attempts yet. Complete a practice test to build your report.', style: pw.TextStyle(font: font, fontSize: 10))
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFDDF7EC)),
                  children: [
                    _cell(font, 'Test', bold: true),
                    _cell(font, 'Score', bold: true),
                    _cell(font, 'Date', bold: true),
                  ],
                ),
                ...attempts.take(25).map(
                      (attempt) => pw.TableRow(
                        children: [
                          _cell(font, attempt.testTitle),
                          _cell(font, '${attempt.score}/${attempt.total}'),
                          _cell(font, '${attempt.completedAt.day}/${attempt.completedAt.month}/${attempt.completedAt.year}'),
                        ],
                      ),
                    ),
              ],
            ),
        ],
      ),
    );
    await downloadFile('SHIKHAR-progress-report.pdf', 'application/pdf', await document.save());
  }

  static pw.Widget _reportMetric(pw.Font font, String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: PdfColor.fromInt(0xFFF1F8F4),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(value, style: pw.TextStyle(font: font, fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF087F5B))),
            pw.Text(label, style: pw.TextStyle(font: font, fontSize: 9, color: PdfColors.grey700)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _cell(pw.Font font, String value, {bool bold = false}) => pw.Padding(
        padding: const pw.EdgeInsets.all(7),
        child: pw.Text(value, style: pw.TextStyle(font: font, fontSize: 9, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
      );

  static Future<pw.Font> _loadFont() async {
    final data = await rootBundle.load('assets/fonts/NotoSansDevanagari.ttf');
    return pw.Font.ttf(ByteData.sublistView(data));
  }

  static String _safeName(String value) => value.replaceAll(RegExp(r'[^a-zA-Z0-9\u0900-\u097F]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
}
