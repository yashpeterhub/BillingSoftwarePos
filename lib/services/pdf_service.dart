import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:intl/intl.dart';
import '../models/bill.dart';

class PdfService {
  static Future<pw.Document> _buildPdf(Bill bill) async {
    final font = await PdfGoogleFonts.interRegular();
    final fontBold = await PdfGoogleFonts.interBold();
    final fontItalic = await PdfGoogleFonts.interItalic();
    
    final pdf = pw.Document();
    final now = DateFormat('d MMM y, h:mm a').format(bill.createdAt);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        theme: pw.ThemeData.withFont(
          base: font,
          bold: fontBold,
          italic: fontItalic,
        ),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text('SHRINGAR MANDIR',
                    style: pw.TextStyle(
                        fontSize: 22, fontWeight: pw.FontWeight.bold)),
              ),
              pw.Center(child: pw.Text('Owner: Yash Singh')),
              pw.SizedBox(height: 10),
              pw.Divider(thickness: 1, color: PdfColors.grey300),
              pw.Text('Bill No: ${bill.billNumber}', style: const pw.TextStyle(fontSize: 10)),
              pw.Text('Date: $now', style: const pw.TextStyle(fontSize: 10)),
              pw.Text('Cashier: ${bill.cashierName}', style: const pw.TextStyle(fontSize: 10)),

              if (bill.customerName != null && bill.customerName!.isNotEmpty)
                pw.Text('Customer: ${bill.customerName}', style: const pw.TextStyle(fontSize: 10)),
              if (bill.paymentMethod != null)
                pw.Text('Payment: ${bill.paymentMethod}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.blue)),
              pw.Divider(thickness: 1, color: PdfColors.grey300),

              pw.SizedBox(height: 5),
              pw.Table(
                children: [
                  pw.TableRow(children: [
                    pw.Text('Item', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                    pw.Text('Qty', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                    pw.Text('Total', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                  ]),
                   ...bill.items.map((item) => pw.TableRow(children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(vertical: 2),
                          child: pw.Text('${item.productName}${item.weight != null ? " - ${item.weight} ${item.unit}" : ""}', style: const pw.TextStyle(fontSize: 9)),
                        ),
                        pw.Text('${item.quantity}', style: const pw.TextStyle(fontSize: 9)),
                        pw.Text('Rs. ${item.subtotal.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 9)),
                      ])),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Divider(thickness: 0.5, color: PdfColors.grey300),

              pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Subtotal:', style: const pw.TextStyle(fontSize: 10)),
                    pw.Text('Rs. ${bill.totalAmount.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 10)),
                  ]),
              if (bill.discount > 0)
                pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Discount:', style: const pw.TextStyle(fontSize: 10)),
                      pw.Text('-Rs. ${bill.discount.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 10)),
                    ]),
              pw.Divider(thickness: 1, color: PdfColors.black),
              pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('GRAND TOTAL:',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                    pw.Text('Rs. ${bill.finalAmount.toStringAsFixed(2)}',

                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                  ]),
              pw.SizedBox(height: 20),
              pw.Center(
                  child: pw.Text('Thank You!',
                      style: pw.TextStyle(fontStyle: pw.FontStyle.italic, fontSize: 10))),
              pw.Center(child: pw.Text('Visit Again', style: const pw.TextStyle(fontSize: 10))),
            ],
          );
        },
      ),
    );
    return pdf;
  }

  static Future<void> printReceipt(Bill bill) async {
    final pdf = await _buildPdf(bill);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Receipt_${bill.billNumber}',
    );
  }

  static Future<Uint8List> generatePdfBytes(Bill bill) async {
    final pdf = await _buildPdf(bill);
    return pdf.save();
  }
}
