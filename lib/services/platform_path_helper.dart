import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class PlatformPathHelper {
  /// Gets the appropriate directory for saving files based on platform
  static Future<String> getSaveDirectory() async {
    try {
      if (kIsWeb) {
        // For web, we don't use path_provider, files are downloaded directly
        throw UnsupportedError('Web platform uses direct download');
      }

      Directory? directory;

      if (Platform.isAndroid || Platform.isIOS) {
        // For mobile platforms, use getApplicationDocumentsDirectory
        directory = await getApplicationDocumentsDirectory();
      } else if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        // For desktop platforms, try downloads directory first
        try {
          directory = await getDownloadsDirectory();
        } catch (e) {
          print('Could not get downloads directory: $e');
          directory = await getApplicationDocumentsDirectory();
        }
      } else {
        // Fallback
        directory = await getApplicationDocumentsDirectory();
      }

      return directory?.path ?? '';
    } catch (e) {
      print('Error getting save directory: $e');
      // Fallback to temporary directory
      try {
        final tempDir = await getTemporaryDirectory();
        return tempDir.path;
      } catch (tempError) {
        print('Error getting temporary directory: $tempError');
        // Last resort: use current directory
        return Directory.current.path;
      }
    }
  }

  /// Gets the temporary directory
  static Future<String> getTempDirectory() async {
    try {
      if (kIsWeb) {
        throw UnsupportedError(
            'Web platform does not use temporary directories');
      }

      final tempDir = await getTemporaryDirectory();
      return tempDir.path;
    } catch (e) {
      print('Error getting temporary directory: $e');
      return Directory.current.path;
    }
  }

  /// Checks if path_provider is available on this platform
  static bool isPathProviderSupported() {
    return !kIsWeb;
  }
}
