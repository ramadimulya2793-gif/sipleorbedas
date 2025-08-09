import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';

class PermissionService {
  static final PermissionService _instance = PermissionService._internal();
  factory PermissionService() => _instance;
  PermissionService._internal();

  // Request all necessary permissions on app startup
  Future<void> requestAllPermissions(BuildContext context) async {
    try {
      if (Platform.isAndroid) {
        // Request storage permission
        if (context.mounted) {
          await _requestStoragePermission(context);
        }

        // Request additional permissions if needed
        if (context.mounted) {
          await _requestAdditionalPermissions(context);
        }
      }
    } catch (e) {
      print('❌ Error requesting permissions: $e');
    }
  }

  // Request storage permission silently (without dialog)
  Future<bool> requestStoragePermissionSilently() async {
    try {
      final status = await Permission.storage.status;

      if (status.isDenied) {
        // Request permission directly without showing dialog
        final result = await Permission.storage.request();
        return result.isGranted;
      }

      return status.isGranted;
    } catch (e) {
      print('❌ Error requesting storage permission silently: $e');
      return false;
    }
  }

  // Request storage permission with user-friendly dialog
  Future<bool> _requestStoragePermission(BuildContext context) async {
    try {
      final status = await Permission.storage.status;

      if (status.isDenied) {
        // Show custom dialog explaining why we need permission
        if (context.mounted) {
          final shouldRequest = await _showPermissionDialog(
            context,
            'Izin Penyimpanan',
            'Aplikasi membutuhkan izin untuk menyimpan laporan PDF ke penyimpanan perangkat Anda.',
            'Izinkan',
            'Nanti',
          );

          if (shouldRequest) {
            final result = await Permission.storage.request();
            return result.isGranted;
          }
        }
        return false;
      }

      return status.isGranted;
    } catch (e) {
      print('❌ Error requesting storage permission: $e');
      return false;
    }
  }

  // Request additional permissions (camera, etc. if needed in future)
  Future<void> _requestAdditionalPermissions(BuildContext context) async {
    try {
      // Add more permissions here if needed
      // Example: await Permission.camera.request();
    } catch (e) {
      print('❌ Error requesting additional permissions: $e');
    }
  }

  // Show custom permission dialog
  Future<bool> _showPermissionDialog(
    BuildContext context,
    String title,
    String message,
    String allowText,
    String denyText,
  ) async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text(title),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(message),
                  const SizedBox(height: 16),
                  const Text(
                    '• Menyimpan laporan PDF\n'
                    '• Mengakses file yang sudah disimpan\n'
                    '• Membagikan laporan ke aplikasi lain',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(denyText),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(allowText),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  // Check if all required permissions are granted
  Future<bool> checkAllPermissions() async {
    try {
      if (Platform.isAndroid) {
        final storageStatus = await Permission.storage.status;
        return storageStatus.isGranted;
      }
      return true; // iOS doesn't need explicit storage permission
    } catch (e) {
      print('❌ Error checking permissions: $e');
      return false;
    }
  }

  // Open app settings if permission is permanently denied
  Future<void> openAppSettings() async {
    try {
      await openAppSettings();
    } catch (e) {
      print('❌ Error opening app settings: $e');
    }
  }

  // Show settings dialog when permission is permanently denied
  Future<void> showSettingsDialog(BuildContext context) async {
    return await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Izin Diperlukan'),
          content: const Text(
            'Aplikasi membutuhkan izin penyimpanan untuk menyimpan laporan PDF. '
            'Silakan berikan izin di pengaturan aplikasi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                openAppSettings();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: const Text('Buka Pengaturan'),
            ),
          ],
        );
      },
    );
  }
}
