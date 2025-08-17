import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DocumentUploadWidget extends StatefulWidget {
  final Function(List<String>) onDocumentsUploaded;
  final List<String>? existingDocuments;

  const DocumentUploadWidget({
    super.key,
    required this.onDocumentsUploaded,
    this.existingDocuments,
  });

  @override
  State<DocumentUploadWidget> createState() => _DocumentUploadWidgetState();
}

class _DocumentUploadWidgetState extends State<DocumentUploadWidget> {
  final List<PlatformFile> _selectedFiles = [];
  final List<String> _uploadedUrls = [];
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingDocuments != null) {
      _uploadedUrls.addAll(widget.existingDocuments!);
    }
  }

  Future<void> _pickDocuments() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          _selectedFiles.addAll(result.files);
        });
        await _uploadDocuments();
      }
    } catch (e) {
      _showError('Gagal memilih dokumen: ${e.toString()}');
    }
  }

  Future<void> _uploadDocuments() async {
    if (_selectedFiles.isEmpty) return;

    setState(() {
      _isUploading = true;
    });

    final supabase = Supabase.instance.client;
    final newUrls = <String>[];
    final successfullyUploadedFiles = <PlatformFile>[];

    for (var file in _selectedFiles) {
      final fileName =
          'booking_doc_${DateTime.now().millisecondsSinceEpoch}_${file.name}';
      final filePath = 'documents/$fileName';

      try {
        if (kIsWeb) {
          await supabase.storage.from('documents').uploadBinary(
                filePath,
                file.bytes!,
                fileOptions:
                    const FileOptions(cacheControl: '3600', upsert: false),
              );
        } else {
          await supabase.storage.from('documents').upload(
                filePath,
                File(file.path!),
                fileOptions:
                    const FileOptions(cacheControl: '3600', upsert: false),
              );
        }

        final publicUrl =
            supabase.storage.from('documents').getPublicUrl(filePath);
        newUrls.add(publicUrl);
        successfullyUploadedFiles.add(file);
      } catch (error) {
        _showError('Gagal upload ${file.name}: ${error.toString()}');
      }
    }

    if (mounted) {
      setState(() {
        _uploadedUrls.addAll(newUrls);
        _selectedFiles
            .removeWhere((file) => successfullyUploadedFiles.contains(file));
        _isUploading = false;
      });

      widget.onDocumentsUploaded(_uploadedUrls);

      if (newUrls.isNotEmpty) {
        _showSuccess('${newUrls.length} dokumen berhasil diupload');
      }
    }
  }

  void _removeSelectedDocument(int index) {
    setState(() {
      _selectedFiles.removeAt(index);
    });
  }

  void _removeUploadedDocument(int index) async {
    final url = _uploadedUrls[index];
    final pathStartIndex = url.indexOf('/documents/');
    if (pathStartIndex == -1) {
      _showError('URL tidak valid atau tidak dapat menemukan path file.');
      return;
    }
    final filePath = url.substring(pathStartIndex + 1);

    try {
      await Supabase.instance.client.storage.from('documents').remove([filePath]);
      setState(() {
        _uploadedUrls.removeAt(index);
      });
      widget.onDocumentsUploaded(_uploadedUrls);
      _showSuccess('Dokumen berhasil dihapus');
    } catch (e) {
      _showError('Gagal menghapus dokumen: ${e.toString()}');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Upload Dokumen',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF211A2C),
              ),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message:
                  'File Dokumen Rekomendasi Yang Sudah Di Tanda Tangan Kepala Dinas Pemuda dan Olahraga Kabupaten Bandung',
              child: Icon(
                Icons.info_outline,
                size: 20,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Upload dokument Rekomendasi yang telah\n di Tanda Tangan Kepala Dinas',
          style: TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
        ),
        const SizedBox(height: 12),

        // Upload Button
        GestureDetector(
          onTap: _isUploading ? null : _pickDocuments,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Icon(
                  _isUploading
                      ? Icons.hourglass_empty
                      : Icons.cloud_upload_outlined,
                  size: 48,
                  color: _isUploading ? Colors.grey : const Color(0xFF008100),
                ),
                const SizedBox(height: 8),
                Text(
                  _isUploading ? 'Mengupload...' : 'Pilih Dokumen',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color:
                        _isUploading ? Colors.grey : const Color(0xFF211A2C),
                  ),
                ),
                if (_isUploading) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Center(
          child: Text(
            'Catatan: Dokumen harus di-upload dalam waktu 1x24 jam.',
            style: TextStyle(
              fontSize: 12,
              color: Colors.red,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),

        // "To be uploaded" list
        if (_selectedFiles.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Akan diupload:',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _selectedFiles.length,
            itemBuilder: (context, index) {
              final file = _selectedFiles[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.description),
                  title: Text(file.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle:
                      Text('${(file.size / 1024).toStringAsFixed(2)} KB'),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () => _removeSelectedDocument(index),
                  ),
                ),
              );
            },
          ),
        ],

        // "Uploaded" list
        if (_uploadedUrls.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Dokumen Terupload:',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _uploadedUrls.length,
            itemBuilder: (context, index) {
              final url = _uploadedUrls[index];
              final Uri uri = Uri.parse(url);
              final fileName = uri.pathSegments.last;

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading:
                      const Icon(Icons.check_circle, color: Colors.green),
                  title: Text(Uri.decodeComponent(fileName),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(
                    icon:
                        const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _removeUploadedDocument(index),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
