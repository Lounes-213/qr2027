import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<bool> saveBytesPlatform(Uint8List bytes, String filename, String mimeType) async {
  try {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: mimeType)],
        text: 'Exported from QR Studio',
      ),
    );
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> copyPngPlatform(Uint8List pngBytes) async {
  // Native image clipboard requires platform channels; return false so caller falls back cleanly.
  return false;
}
