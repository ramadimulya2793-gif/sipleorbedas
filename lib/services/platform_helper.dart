import 'dart:typed_data';

// Conditional import untuk web
import 'platform_helper_web.dart'
    if (dart.library.io) 'platform_helper_io.dart';

abstract class PlatformHelper {
  static Future<String> downloadFile({
    required Uint8List bytes,
    required String fileName,
    required String fileType,
  }) async {
    return await PlatformHelperImpl.downloadFile(
      bytes: bytes,
      fileName: fileName,
      fileType: fileType,
    );
  }
}
