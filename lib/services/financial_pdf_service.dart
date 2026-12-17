import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/student.dart';

class FinancialPdfService {
  static String _formatMoney(double val) {
    return val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(1);
  }

  /// توليد ملف PDF لتقرير المدفوعات باللغة العربية (RTL)
  static Future<Uint8List> generatePaymentsReport({
    required String courseTitle,
    required List<Student> students,
    required double totalRequired,
    required double totalCollected,
    required double totalRemaining,
    required int paidCount,
    required int partialCount,
    required int unpaidCount,
    required int exemptCount,
  }) async {
    final regularFont = await PdfGoogleFonts.cairoRegular();
    final boldFont = await PdfGoogleFonts.cairoBold();

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: regularFont,
        bold: boldFont,
      ),
    );

    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}';
    final rate = totalRequired > 0
        ? ((totalCollected / totalRequired) * 100).clamp(0, 100).toStringAsFixed(0)
        : '0';

    const tealColor = PdfColor.fromInt(0xFF00796B);
    const tealLight = PdfColor.fromInt(0xFFD7F5F0);
    const goldColor = PdfColor.fromInt(0xFFC89336);
    const borderColor = PdfColor.fromInt(0xFFE0E0E0);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        textDirection: pw.TextDirection.rtl,
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: pw.BoxDecoration(
                color: tealColor,
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'ساداتنا أهل بدر الكرام',
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 16,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.Text(
                        'تقرير المدفوعات والرسوم المالية',
                        style: pw.TextStyle(
                          font: regularFont,
                          fontSize: 11,
                          color: const PdfColor.fromInt(0xFFE8C882),
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'الدورة: $courseTitle',
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 11,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.Text(
                        'التاريخ: $dateStr',
                        style: pw.TextStyle(
                          font: regularFont,
                          fontSize: 10,
                          color: PdfColors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 12),
          ],
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.center,
          margin: const pw.EdgeInsets.only(top: 8),
          child: pw.Text(
            'صفحة ${context.pageNumber} من ${context.pagesCount}  •  نظام إدارة المعهد',
            style: pw.TextStyle(
              font: regularFont,
              fontSize: 9,
              color: PdfColors.grey600,
            ),
          ),
        ),
        build: (context) => [
          // Summary Cards Row
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: tealLight,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: tealColor, width: 0.8),
            ),
            child: pw.Column(
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    _summaryCell('إجمالي المطلوب', _formatMoney(totalRequired), tealColor, boldFont, regularFont),
                    _summaryCell('إجمالي المحصّل', '${_formatMoney(totalCollected)} ($rate%)', PdfColors.green800, boldFont, regularFont),
                    _summaryCell('إجمالي المتبقي', _formatMoney(totalRemaining), PdfColors.red800, boldFont, regularFont),
                    _summaryCell('عدد الطلاب', '${students.length}', goldColor, boldFont, regularFont),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Divider(color: tealColor, thickness: 0.4),
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    pw.Text('مسدد: $paidCount', style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: PdfColors.green800)),
                    pw.Text('جزئي: $partialCount', style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: PdfColors.orange800)),
                    pw.Text('غير مسدد: $unpaidCount', style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: PdfColors.red800)),
                    pw.Text('معفى: $exemptCount', style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: tealColor)),
                  ],
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 14),

          // Students Financial Table
          pw.Table(
            border: pw.TableBorder.all(color: borderColor, width: 0.7),
            columnWidths: {
              0: const pw.FlexColumnWidth(1.5), // الحالة
              1: const pw.FlexColumnWidth(1.1), // المتبقي
              2: const pw.FlexColumnWidth(1.1), // المدفوع
              3: const pw.FlexColumnWidth(1.1), // المطلوب
              4: const pw.FlexColumnWidth(1.8), // الآنسة
              5: const pw.FlexColumnWidth(2.4), // الطالب
              6: const pw.FixedColumnWidth(26), // #
            },
            children: [
              // Table Header (reversed order for RTL column alignment)
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: tealColor),
                children: [
                  _headerCell('الحالة', boldFont),
                  _headerCell('المتبقي', boldFont),
                  _headerCell('المدفوع', boldFont),
                  _headerCell('المطلوب', boldFont),
                  _headerCell('الآنسة', boldFont),
                  _headerCell('اسم الطالب', boldFont),
                  _headerCell('#', boldFont),
                ],
              ),
              // Data Rows
              ...List.generate(students.length, (index) {
                final s = students[index];
                final isEven = index % 2 == 0;
                final fullName = '${s.name} ${s.surname}'.trim();
                final teacher = s.teacherName.isEmpty ? '-' : s.teacherName;
                final remainingText = s.paymentStatus == 'exempt'
                    ? '0'
                    : _formatMoney(s.remainingFee);

                PdfColor statusColor;
                switch (s.paymentStatus) {
                  case 'paid':
                    statusColor = PdfColors.green800;
                    break;
                  case 'partial':
                    statusColor = PdfColors.orange800;
                    break;
                  case 'exempt':
                    statusColor = tealColor;
                    break;
                  default:
                    statusColor = PdfColors.red800;
                }

                return pw.TableRow(
                  decoration: pw.BoxDecoration(
                    color: isEven ? PdfColors.white : const PdfColor.fromInt(0xFFF8FAFA),
                  ),
                  children: [
                    _bodyCell(s.paymentStatusArabic, boldFont, color: statusColor),
                    _bodyCell(
                      remainingText,
                      regularFont,
                      color: (s.paymentStatus != 'exempt' && s.remainingFee > 0)
                          ? PdfColors.red800
                          : PdfColors.grey700,
                    ),
                    _bodyCell(_formatMoney(s.paidAmount), regularFont, color: PdfColors.green800),
                    _bodyCell(_formatMoney(s.requiredFee), regularFont),
                    _bodyCell(teacher, regularFont),
                    _bodyCell(fullName, boldFont, alignRight: true),
                    _bodyCell('${index + 1}', regularFont),
                  ],
                );
              }),
            ],
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _summaryCell(
    String label,
    String value,
    PdfColor color,
    pw.Font boldFont,
    pw.Font regularFont,
  ) {
    return pw.Column(
      children: [
        pw.Text(
          value,
          style: pw.TextStyle(font: boldFont, fontSize: 13, color: color),
        ),
        pw.Text(
          label,
          style: pw.TextStyle(font: regularFont, fontSize: 9, color: PdfColors.grey700),
        ),
      ],
    );
  }

  static pw.Widget _headerCell(String text, pw.Font boldFont) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 7),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(font: boldFont, fontSize: 10, color: PdfColors.white),
      ),
    );
  }

  static pw.Widget _bodyCell(
    String text,
    pw.Font font, {
    PdfColor color = PdfColors.black,
    bool alignRight = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.center,
        style: pw.TextStyle(font: font, fontSize: 9.5, color: color),
      ),
    );
  }

  /// فتح نافذة معاينة وطباعة ومشاركة ملف الـ PDF
  static Future<void> previewAndPrintPaymentsReport({
    required String courseTitle,
    required List<Student> students,
    required double totalRequired,
    required double totalCollected,
    required double totalRemaining,
    required int paidCount,
    required int partialCount,
    required int unpaidCount,
    required int exemptCount,
  }) async {
    await Printing.layoutPdf(
      name: 'تقرير_المدفوعات_${courseTitle.replaceAll(' ', '_')}.pdf',
      onLayout: (format) => generatePaymentsReport(
        courseTitle: courseTitle,
        students: students,
        totalRequired: totalRequired,
        totalCollected: totalCollected,
        totalRemaining: totalRemaining,
        paidCount: paidCount,
        partialCount: partialCount,
        unpaidCount: unpaidCount,
        exemptCount: exemptCount,
      ),
    );
  }
}
