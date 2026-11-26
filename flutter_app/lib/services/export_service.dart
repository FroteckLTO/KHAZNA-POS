import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/pos_models.dart';
import '../l10n/app_strings.dart';
import 'pos_store.dart';

class ExportService {
  static Future<void> printBill58mm(Bill bill, ShopConfig shop, AppLanguage lang) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(58 * PdfPageFormat.mm, 200 * PdfPageFormat.mm, marginAll: 3 * PdfPageFormat.mm),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(shop.name, textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
            if (shop.address.isNotEmpty)
              pw.Text(shop.address, textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 7)),
            if (shop.phone.isNotEmpty)
              pw.Text(shop.phone, textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 7)),
            pw.Divider(),
            pw.Text('N°: ${bill.billNumber}', style: const pw.TextStyle(fontSize: 7)),
            pw.Text('Date: ${bill.date.substring(0, 16)}', style: const pw.TextStyle(fontSize: 7)),
            pw.Text('Caissier: ${bill.cashierName}', style: const pw.TextStyle(fontSize: 7)),
            pw.Divider(),
            ...bill.items.map((it) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 3),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(it.name, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('${it.quantity} x ${formatDA(it.unitPrice, lang)}', style: const pw.TextStyle(fontSize: 7)),
                          pw.Text(formatDA(it.total, lang), style: const pw.TextStyle(fontSize: 7)),
                        ],
                      ),
                    ],
                  ),
                )),
            pw.Divider(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('TOTAL', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                pw.Text(formatDA(bill.total, lang), style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
              ],
            ),
            pw.SizedBox(height: 6),
            pw.Text('Merci de votre visite', textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 8)),
          ],
        ),
      ),
    );
    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }

  static Future<String> exportDailyXlsx(PosStore store) async {
    final excel = Excel.createExcel();
    final stockSheet = excel['Stock'];
    stockSheet.appendRow([
      TextCellValue('Barcode'),
      TextCellValue('Name'),
      TextCellValue('Variant'),
      TextCellValue('CategoryID'),
      TextCellValue('SubCategoryID'),
      TextCellValue('Quantity'),
      TextCellValue('SellingPrice_DA'),
    ]);
    for (final prod in store.products) {
      stockSheet.appendRow([
        TextCellValue(prod.barcode),
        TextCellValue(prod.name),
        TextCellValue(prod.variantLabel ?? ''),
        TextCellValue(prod.categoryId),
        TextCellValue(prod.subCategoryId ?? ''),
        DoubleCellValue(prod.quantity),
        DoubleCellValue(prod.sellingPrice),
      ]);
    }

    final billsSheet = excel['Bills'];
    billsSheet.appendRow([
      TextCellValue('BillNumber'),
      TextCellValue('Date'),
      TextCellValue('Cashier'),
      TextCellValue('Type'),
      TextCellValue('Total_DA'),
    ]);
    for (final b in store.bills) {
      billsSheet.appendRow([
        TextCellValue(b.billNumber),
        TextCellValue(b.date),
        TextCellValue(b.cashierName),
        TextCellValue(b.isCredit ? 'CREDIT' : 'CASH'),
        DoubleCellValue(b.total),
      ]);
    }

    final dir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(dir.path, 'backups'));
    if (!await backupDir.exists()) await backupDir.create(recursive: true);

    final prefix = PosStore.sanitizeShopPrefix(store.shop?.name ?? 'KHAZNA');
    final filePath = p.join(backupDir.path, '${prefix}_Backup_${PosStore.dayKeyOf()}.xlsx');
    final bytes = excel.encode();
    if (bytes != null) {
      await File(filePath).writeAsBytes(bytes, flush: true);
    }
    return filePath;
  }

  static Future<String> exportMonthlyZip(PosStore store) async {
    final dir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(dir.path, 'backups'));
    if (!await backupDir.exists()) await backupDir.create(recursive: true);

    final archive = Archive();
    final jsonBytes = utf8.encode(jsonEncode(store.toJsonMap()));
    archive.addFile(ArchiveFile('khazna_backup.json', jsonBytes.length, jsonBytes));

    final zipBytes = ZipEncoder().encode(archive);
    final prefix = PosStore.sanitizeShopPrefix(store.shop?.name ?? 'KHAZNA');
    final outPath = p.join(backupDir.path, '${prefix}_Archive_${PosStore.monthKeyOf()}.zip');
    if (zipBytes != null) {
      await File(outPath).writeAsBytes(zipBytes, flush: true);
    }
    return outPath;
  }
}
