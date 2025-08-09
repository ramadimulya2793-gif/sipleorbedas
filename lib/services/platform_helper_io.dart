import 'dart:io';
import 'dart:typed_data';
import 'package:open_file/open_file.dart';

class PlatformHelperImpl {
  static Future<String> downloadFile({
    required Uint8List bytes,
    required String fileName,
    required String fileType,
  }) async {
    try {
      // Coba simpan di direktori temporary sistem
      final tempDir = Directory.systemTemp;
      final tempFile = File('${tempDir.path}/$fileName');
      await tempFile.writeAsBytes(bytes);

      final savedPath = tempFile.path;
      print('✅ File berhasil disimpan di temporary: $savedPath');

      // Buka file secara otomatis
      await OpenFile.open(tempFile.path);
      return savedPath;
    } catch (e) {
      print('❌ Error saving file on IO platform: $e');
      return '';
    }
  }
}
