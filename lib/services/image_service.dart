import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as path;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

class ImageService {
  static const String _assetsImagesPath = 'assets/images';
  static const String _storageBucket =
      'field-images'; // Supabase storage bucket name

  // Upload image to Supabase storage
  static Future<String?> uploadImageToStorage(FilePickerResult result) async {
    try {
      if (result.files.isEmpty) return null;

      final supabase = Supabase.instance.client;
      String? uploadedUrl;

      for (var file in result.files) {
        String fileName = file.name;
        String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
        String extension = path.extension(fileName).toLowerCase();
        String newFileName = 'field_$timestamp$extension';

        Uint8List fileBytes;

        if (kIsWeb) {
          // For web platform
          fileBytes = file.bytes!;
        } else {
          // For mobile/desktop platform
          File sourceFile = File(file.path!);
          fileBytes = await sourceFile.readAsBytes();
        }

        print('📤 Uploading file: $fileName to Supabase storage...');

        // Upload to Supabase storage in images folder
        await supabase.storage
            .from(_storageBucket)
            .uploadBinary('images/$newFileName', fileBytes);

        // Get public URL
        final publicUrl = supabase.storage
            .from(_storageBucket)
            .getPublicUrl('images/$newFileName');

        uploadedUrl = publicUrl;
        print('✅ File uploaded successfully: $publicUrl');
      }

      return uploadedUrl;
    } catch (e) {
      print('❌ Error uploading image to storage: $e');
      return null;
    }
  }

  // Upload multiple images to Supabase storage
  static Future<List<String>> uploadMultipleImagesToStorage(
      FilePickerResult result) async {
    try {
      if (result.files.isEmpty) return [];

      print('🔍 Checking Supabase connection...');
      final supabase = Supabase.instance.client;

      // Test connection first
      try {
        await supabase.storage.from(_storageBucket).list();
        print('✅ Supabase connection successful');
      } catch (connectionError) {
        print('❌ Supabase connection failed: $connectionError');
        throw Exception(
            'Koneksi ke Supabase gagal. Silakan cek koneksi internet.');
      }

      List<String> uploadedUrls = [];

      print('📤 Starting upload of ${result.files.length} images...');

      for (int i = 0; i < result.files.length; i++) {
        var file = result.files[i];
        String fileName = file.name;
        String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
        String extension = path.extension(fileName).toLowerCase();
        String newFileName = 'field_$timestamp$extension';

        Uint8List fileBytes;

        try {
          print(
              '📁 Processing file ${i + 1}/${result.files.length}: $fileName');

          if (kIsWeb) {
            // For web platform
            if (file.bytes == null) {
              print('❌ File bytes is null for web platform');
              continue;
            }
            fileBytes = file.bytes!;
          } else {
            // For mobile/desktop platform
            if (file.path == null) {
              print('❌ File path is null for mobile platform');
              continue;
            }
            File sourceFile = File(file.path!);
            if (!await sourceFile.exists()) {
              print('❌ File does not exist: ${file.path}');
              continue;
            }
            fileBytes = await sourceFile.readAsBytes();
          }

          print(
              '📤 Uploading file ${i + 1}/${result.files.length}: $fileName (${fileBytes.length} bytes)');

          // Upload to Supabase storage in images folder
          await supabase.storage
              .from(_storageBucket)
              .uploadBinary('images/$newFileName', fileBytes);

          // Get public URL
          final publicUrl = supabase.storage
              .from(_storageBucket)
              .getPublicUrl('images/$newFileName');

          uploadedUrls.add(publicUrl);
          print('✅ File ${i + 1} uploaded successfully: $publicUrl');
        } catch (fileError) {
          print('❌ Error uploading file $fileName: $fileError');
          // Continue with next file instead of failing completely
        }
      }

      print(
          '📊 Upload completed. ${uploadedUrls.length}/${result.files.length} files uploaded successfully.');
      return uploadedUrls;
    } catch (e) {
      print('❌ Error uploading multiple images to storage: $e');
      return [];
    }
  }

  // Delete image from Supabase storage
  static Future<bool> deleteImageFromStorage(String imageUrl) async {
    try {
      final supabase = Supabase.instance.client;

      // Extract filename from URL
      String fileName = imageUrl.split('/').last;

      await supabase.storage.from(_storageBucket).remove([fileName]);

      return true;
    } catch (e) {
      print('Error deleting image from storage: $e');
      return false;
    }
  }

  // Pick image from device
  static Future<FilePickerResult?> pickImage() async {
    try {
      return await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'gif', 'webp'],
      );
    } catch (e) {
      print('Error picking image: $e');
      return null;
    }
  }

  // Pick multiple images from device
  static Future<FilePickerResult?> pickMultipleImages() async {
    try {
      print('📁 ImageService: Starting file picker...');

      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: true,
      );

      print('📁 ImageService: File picker completed');
      print('📁 ImageService: Result is null: ${result == null}');
      if (result != null) {
        print('📁 ImageService: Files selected: ${result.files.length}');
        for (var file in result.files) {
          print(
              '📁 ImageService: File: ${file.name}, Path: ${file.path}, Size: ${file.size}');
        }
      }

      return result;
    } catch (e) {
      print('❌ ImageService: Error picking multiple images: $e');
      return null;
    }
  }

  // Save image to assets/images directory
  static Future<String?> saveImageToAssets(FilePickerResult result) async {
    try {
      if (result.files.isEmpty) return null;

      File sourceFile = File(result.files.single.path!);
      String fileName = result.files.single.name;

      // Generate unique filename
      String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      String extension = path.extension(fileName).toLowerCase();
      String newFileName = 'field_$timestamp$extension';

      // For now, just return the original path as a fallback
      // In production, you would want to copy to a proper storage location
      // For demo purposes, we'll use the original file path
      return sourceFile.path;

      // Note: The following code would work in a real production environment
      // where you have write access to assets directory
      /*
      // Create assets/images directory if it doesn't exist
      Directory assetsDir = Directory(_assetsImagesPath);
      if (!await assetsDir.exists()) {
        await assetsDir.create(recursive: true);
      }
      
      // Copy file to assets/images directory
      String destinationPath = '$_assetsImagesPath/$newFileName';
      await sourceFile.copy(destinationPath);
      
      return destinationPath;
      */
    } catch (e) {
      print('Error saving image: $e');
      return null;
    }
  }

  // Get list of available images in assets/images
  static Future<List<String>> getAvailableImages() async {
    try {
      Directory assetsDir = Directory(_assetsImagesPath);
      if (!await assetsDir.exists()) {
        return [];
      }

      List<FileSystemEntity> files = await assetsDir.list().toList();
      List<String> imageFiles = [];

      for (FileSystemEntity file in files) {
        if (file is File) {
          String extension = path.extension(file.path).toLowerCase();
          if (['.jpg', '.jpeg', '.png', '.gif', '.webp'].contains(extension)) {
            imageFiles.add(file.path);
          }
        }
      }

      return imageFiles;
    } catch (e) {
      print('Error getting available images: $e');
      return [];
    }
  }

  // Delete image from assets/images
  static Future<bool> deleteImage(String imagePath) async {
    try {
      File file = File(imagePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      print('Error deleting image: $e');
      return false;
    }
  }

  // Validate image file
  static bool isValidImageFile(String filePath) {
    String extension = path.extension(filePath).toLowerCase();
    return ['.jpg', '.jpeg', '.png', '.gif', '.webp'].contains(extension);
  }

  // Get file size in MB
  static double getFileSizeInMB(String filePath) {
    try {
      File file = File(filePath);
      if (file.existsSync()) {
        int bytes = file.lengthSync();
        return bytes / (1024 * 1024); // Convert to MB
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  // Check if file size is within limit (default 5MB)
  static bool isFileSizeValid(String filePath, {double maxSizeMB = 5.0}) {
    double fileSize = getFileSizeInMB(filePath);
    return fileSize <= maxSizeMB;
  }

  // Get gallery images from field-images/images folder
  static Future<List<String>> getGalleryImageUrls() async {
    try {
      final supabase = Supabase.instance.client;

      // List all files in the field-images/images folder
      final List<FileObject> files =
          await supabase.storage.from(_storageBucket).list(path: 'images');

      final List<String> imageUrls = [];
      for (var file in files) {
        // Filter only image files
        if (file.name.isNotEmpty && _isImageFile(file.name)) {
          final String publicUrl = supabase.storage
              .from(_storageBucket)
              .getPublicUrl('images/${file.name}');
          imageUrls.add(publicUrl);
        }
      }

      print('📁 Found ${imageUrls.length} images in gallery');
      return imageUrls;
    } catch (e) {
      print('❌ Error fetching gallery images: $e');
      return [];
    }
  }

  // Check if file is an image
  static bool _isImageFile(String fileName) {
    String extension = path.extension(fileName).toLowerCase();
    return ['.jpg', '.jpeg', '.png', '.gif', '.webp'].contains(extension);
  }
}
