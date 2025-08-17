import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

class PlatformHelperImpl {
  static Future<String> downloadFile({
    required Uint8List bytes,
    required String fileName,
    required String fileType,
  }) async {
    try {
      final String? outputFile = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan Laporan PDF Anda',
        fileName: fileName,
      );

      if (outputFile != null) {
        final file = File(outputFile);
        await file.writeAsBytes(bytes);
        return outputFile;
      } else {
        // User canceled the picker
        return '';
      }
    } catch (e) {
      print('❌ Error saving file with FilePicker: $e');
      return '';
    }
  }
}