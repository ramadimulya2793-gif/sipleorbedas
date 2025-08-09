import 'dart:html' as html;
import 'dart:typed_data';

class PlatformHelperImpl {
  static Future<String> downloadFile({
    required Uint8List bytes,
    required String fileName,
    required String fileType,
  }) async {
    try {
      final blob = html.Blob([bytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute('download', fileName)
        ..click();
      html.Url.revokeObjectUrl(url);
      return 'downloaded';
    } catch (e) {
      print('❌ Error downloading file on web: $e');
      return '';
    }
  }
} 