import 'dart:convert';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/qr_models.dart';
import 'export_platform_stub.dart'
    if (dart.library.js_interop) 'export_platform_web.dart'
    if (dart.library.io) 'export_platform_io.dart';
import 'qr_engine.dart';

abstract final class QrExporter {
  static String _stamp() => DateTime.now().millisecondsSinceEpoch.toString();

  static Future<bool> exportQr({
    required QrMatrixData matrix,
    required QrConfig config,
    required List<String> infoTexts,
    ui.Image? logoImage,
    ui.Image? bgImage,
  }) async {
    final stamp = _stamp();
    switch (config.exportFormat) {
      case QrExportFormat.svg:
        final svg = QrEngine.buildSvg(
          data: matrix,
          config: config,
          infoTexts: infoTexts,
        );
        return saveBytesPlatform(
          Uint8List.fromList(utf8.encode(svg)),
          'qr-$stamp.svg',
          'image/svg+xml',
        );

      case QrExportFormat.png:
        final png = await QrEngine.renderPngBytes(
          data: matrix,
          config: config,
          infoTexts: infoTexts,
          logoImage: logoImage,
          bgImage: bgImage,
        );
        if (png == null) return false;
        return saveBytesPlatform(png, 'qr-$stamp.png', 'image/png');

      case QrExportFormat.jpg:
        final png = await QrEngine.renderPngBytes(
          data: matrix,
          config: config,
          infoTexts: infoTexts,
          logoImage: logoImage,
          bgImage: bgImage,
          forceOpaqueBackground: true,
        );
        if (png == null) return false;
        final decoded = img.decodePng(png);
        if (decoded == null) return false;
        final jpg = Uint8List.fromList(img.encodeJpg(decoded, quality: 94));
        return saveBytesPlatform(jpg, 'qr-$stamp.jpg', 'image/jpeg');

      case QrExportFormat.pdf:
        final png = await QrEngine.renderPngBytes(
          data: matrix,
          config: config,
          infoTexts: infoTexts,
          logoImage: logoImage,
          bgImage: bgImage,
          scaleOverride: 4,
        );
        if (png == null) return false;
        final doc = pw.Document(title: 'QR Code');
        final memImage = pw.MemoryImage(png);
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(48),
            build: (ctx) => pw.Center(
              child: pw.Column(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Image(memImage, width: 340),
                  pw.SizedBox(height: 18),
                  pw.Text(
                    'Generated offline with QR Studio',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        final pdfBytes = await doc.save();
        return saveBytesPlatform(pdfBytes, 'qr-$stamp.pdf', 'application/pdf');
    }
  }

  /// Copies SVG markup as text or PNG image to clipboard.
  /// Returns `'svg'`, `'png'`, `'text'` (fallback), or `null` on failure.
  static Future<String?> copyQr({
    required QrMatrixData matrix,
    required QrConfig config,
    required List<String> infoTexts,
    ui.Image? logoImage,
    ui.Image? bgImage,
  }) async {
    if (config.exportFormat == QrExportFormat.svg) {
      final svg = QrEngine.buildSvg(
        data: matrix,
        config: config,
        infoTexts: infoTexts,
      );
      await Clipboard.setData(ClipboardData(text: svg));
      return 'svg';
    }
    final png = await QrEngine.renderPngBytes(
      data: matrix,
      config: config,
      infoTexts: infoTexts,
      logoImage: logoImage,
      bgImage: bgImage,
    );
    if (png != null) {
      final ok = await copyPngPlatform(png);
      if (ok) return 'png';
    }
    // Fallback: copy payload text
    final payload = config.resolvePayload();
    if (payload.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: payload));
      return 'text';
    }
    return null;
  }

  /// Exports all valid batch items into a single offline ZIP file.
  static Future<bool> exportBatchZip({
    required List<BatchItem> items,
    required QrConfig config,
    required ui.Image? logoImage,
    required ui.Image? bgImage,
    required void Function() onProgress,
  }) async {
    final archive = Archive();
    final isSvg = config.exportFormat == QrExportFormat.svg;
    var index = 0;

    for (final item in items) {
      final text = item.content.trim();
      if (text.isEmpty) continue;
      index++;
      item.status = BatchStatus.generating;
      onProgress();

      final matrix = QrEngine.buildMatrix(text, config.errorLevel);
      if (matrix == null) {
        item.status = BatchStatus.error;
        onProgress();
        continue;
      }

      final safeName = text
          .substring(0, text.length > 28 ? 28 : text.length)
          .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
          .replaceAll(RegExp(r'^_|_$'), '');
      final prefix = index.toString().padLeft(3, '0');
      final base = safeName.isEmpty ? 'code' : safeName;

      try {
        // Always generate thumbnail preview PNG
        final thumbPng = await QrEngine.renderPngBytes(
          data: matrix,
          config: config.copyWith(showInfo: false),
          infoTexts: const [],
          logoImage: logoImage,
          bgImage: bgImage,
          scaleOverride: 1,
        );
        item.pngBytes = thumbPng;

        if (isSvg) {
          final svg = QrEngine.buildSvg(
            data: matrix,
            config: config.copyWith(showInfo: false),
            infoTexts: const [],
          );
          final bytes = utf8.encode(svg);
          archive.addFile(ArchiveFile('qr_${prefix}_$base.svg', bytes.length, bytes));
        } else {
          final png = await QrEngine.renderPngBytes(
            data: matrix,
            config: config.copyWith(showInfo: false),
            infoTexts: const [],
            logoImage: logoImage,
            bgImage: bgImage,
          );
          if (png == null) {
            item.status = BatchStatus.error;
            onProgress();
            continue;
          }
          archive.addFile(ArchiveFile('qr_${prefix}_$base.png', png.length, png));
        }
        item.status = BatchStatus.done;
      } catch (_) {
        item.status = BatchStatus.error;
      }
      onProgress();
    }

    if (archive.isEmpty) return false;
    final zipBytes = ZipEncoder().encode(archive);
    return saveBytesPlatform(
      Uint8List.fromList(zipBytes),
      'qr-batch-${_stamp()}.zip',
      'application/zip',
    );
  }
}
