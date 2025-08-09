import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/supabase_field_service.dart';
import '../../services/image_service.dart';
import '../detail_lapangan_page.dart';

class KelolaLapanganPage extends StatefulWidget {
  const KelolaLapanganPage({super.key});

  @override
  State<KelolaLapanganPage> createState() => _KelolaLapanganPageState();
}

class _KelolaLapanganPageState extends State<KelolaLapanganPage> {
  final SupabaseFieldService _fieldService = SupabaseFieldService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _typeController =
      TextEditingController(); // This will be 'Jenis Venue'
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  // New state variables for dropdowns
  String? _selectedJenisRetribusi;
  String? _selectedCategory;
  String _selectedStatus = 'Available'; // Default value

  final List<String> _uploadedImagePaths = [];
  bool _isUploading = false;

  // Options for dropdowns
  final List<String> _statusOptions = ['Available', 'Maintenance', 'Booked'];
  final List<String> _jenisRetribusiOptions = [
    'Satu Pertandingan Siang Hari',
    'Satu Pertandingan Malam Hari',
    'Siang',
    'Malam',
    'Per Hari 8 Jam',
    'Per Hari 18 Jam',
    'Umum',
    'Pelajar/Anak',
    'Olahraga',
    'Konser',
    'Bouldering',
    'Lead Climbing',
    'Speed World Record',
    '1/3 Kawasan',
    '1/2 Kawasan',
    'Full Kawasan',
    'Weekday',
    'Weekend',
    'Event Tk. Kabupaten',
    'Event Tk. Provinsi',
    'Event Tk. Nasional',
    'Paket/2jam',
  ];
  final List<String> _categoryOptions = [
    'Internasional',
    'Liga 1',
    'Liga 2',
    'Liga 3 / Liga Wanita / Amatir',
    'Per Jam',
    'Keseluruhan Gedung',
    'Per Orang',
    'Per Pertandingan',
    'Per Hari',
    'Per Orang/Hari',
    'Paket/2 Jam',
  ];

  @override
  void initState() {
    super.initState();
    _selectedJenisRetribusi = _jenisRetribusiOptions[0];
    _selectedCategory = _categoryOptions[0];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _typeController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImages(StateSetter setDialogState) async {
    try {
      print('🔄 Starting image picker...');
      setDialogState(() {
        _isUploading = true;
      });

      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: true,
      );

      if (result != null && result.files.isNotEmpty) {
        print('📁 Files selected: ${result.files.length}');

        if ((_uploadedImagePaths.length + result.files.length) > 10) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('You can only upload a maximum of 10 images.'),
                backgroundColor: Colors.red,
              ),
            );
          }
          setDialogState(() {
            _isUploading = false;
          });
          return;
        }

        List<String> uploadedUrls =
            await ImageService.uploadMultipleImagesToStorage(result);

        if (uploadedUrls.isNotEmpty) {
          setDialogState(() {
            _uploadedImagePaths.addAll(uploadedUrls);
            _isUploading = false;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content:
                    Text('${uploadedUrls.length} images uploaded successfully.'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          setDialogState(() {
            _isUploading = false;
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to upload images. Please try again.'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } else {
        setDialogState(() {
          _isUploading = false;
        });
      }
    } catch (e) {
      print('❌ Error in _pickImages: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking images: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      setDialogState(() {
        _isUploading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Lapangan'),
        backgroundColor: const Color(0xFF09FF00),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _fieldService.getFieldsStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          List<Map<String, dynamic>> fields = snapshot.data!;

          return Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF09FF00), Color(0xFF00B4D8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Kelola Lapangan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Total: ${fields.length} lapangan',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: fields.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.sports_soccer,
                              size: 64,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Belum ada lapangan',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Tambahkan lapangan pertama Anda',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: fields.length,
                        itemBuilder: (context, index) {
                          Map<String, dynamic> field = fields[index];
                          return GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      DetailLapanganPage(field: field),
                                ),
                              );
                            },
                            child: Card(
                              margin: const EdgeInsets.only(bottom: 16),
                              elevation: 4,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    height: 200,
                                    width: double.infinity,
                                    decoration: const BoxDecoration(
                                      borderRadius: BorderRadius.only(
                                        topLeft: Radius.circular(12),
                                        topRight: Radius.circular(12),
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: const BorderRadius.only(
                                        topLeft: Radius.circular(12),
                                        topRight: Radius.circular(12),
                                      ),
                                      child: _getFieldImage(field),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                field['name'] ??
                                                    'Nama tidak tersedia',
                                                style: const TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 4),
                                              decoration: BoxDecoration(
                                                color: _getStatusColor(
                                                    field['status']),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                field['status'] ?? 'Unknown',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Tipe: ${field['type'] ?? 'Tidak tersedia'}',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Harga: Rp ${_formatPrice(field['price'])}',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                        if (field['jenis_retribusi'] != null) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            'Jenis Retribusi: ${field['jenis_retribusi']}',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                        if (field['category'] != null) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            'Category: ${field['category']}',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 16),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () =>
                                                    _showEditFieldDialog(field),
                                                icon: const Icon(Icons.edit),
                                                label: const Text('Edit'),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor: Colors.blue,
                                                  side: const BorderSide(
                                                      color: Colors.blue),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () =>
                                                    _showDeleteConfirmation(
                                                        field),
                                                icon: const Icon(Icons.delete),
                                                label: const Text('Hapus'),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor: Colors.red,
                                                  side: const BorderSide(
                                                      color: Colors.red),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddFieldDialog,
        backgroundColor: const Color(0xFF09FF00),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'Available':
        return Colors.green;
      case 'Maintenance':
        return Colors.orange;
      case 'Booked':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatPrice(dynamic price) {
    if (price == null) return '0';
    double priceValue = price is int ? price.toDouble() : price;
    return priceValue.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match match) => '${match[1]}.',
        );
  }

  Widget _getFieldImage(Map<String, dynamic> field) {
    if (field['image_url'] != null &&
        field['image_url'] is String &&
        field['image_url'].toString().startsWith('http')) {
      return Image.network(
        field['image_url'],
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _getDefaultImage();
        },
      );
    }

    if (field['images'] != null &&
        field['images'] is List &&
        field['images'].isNotEmpty) {
      String firstImage = field['images'][0].toString();
      if (firstImage.startsWith('http')) {
        return Image.network(
          firstImage,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _getDefaultImage();
          },
        );
      }
    }
    return _getDefaultImage();
  }

  Widget _getDefaultImage() {
    return Image.asset(
      'assets/images/gdindoor.jpg',
      fit: BoxFit.cover,
    );
  }

  void _showAddFieldDialog() {
    // Reset form
    _nameController.clear();
    _typeController.clear();
    _priceController.clear();
    _descriptionController.clear();
    _selectedJenisRetribusi = _jenisRetribusiOptions[0];
    _selectedCategory = _categoryOptions[0];
    _selectedStatus = 'Available';
    _uploadedImagePaths.clear();
    _isUploading = false;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              child: Container(
                width: MediaQuery.of(context).size.width * 0.9,
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.8,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        color: Color(0xFF09FF00),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(8),
                          topRight: Radius.circular(8),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.add, color: Colors.white),
                          const SizedBox(width: 8),
                          const Text(
                            'Tambah Lapangan Baru',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close, color: Colors.white),
                          ),
                        ],
                      ),
                    ),

                    // Content
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Nama Venue
                              TextFormField(
                                controller: _nameController,
                                decoration: const InputDecoration(
                                  labelText: 'Nama Venue',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.sports),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Nama venue harus diisi';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Jenis Venue
                              TextFormField(
                                controller: _typeController,
                                decoration: const InputDecoration(
                                  labelText: 'Jenis Venue',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.category),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Jenis venue harus diisi';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Jenis Retribusi
                              DropdownButtonFormField<String>(
                                value: _selectedJenisRetribusi,
                                decoration: const InputDecoration(
                                  labelText: 'Jenis Retribusi',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.receipt_long),
                                ),
                                items:
                                    _jenisRetribusiOptions.map((String value) {
                                  return DropdownMenuItem<String>(
                                    value: value,
                                    child: Text(value,
                                        overflow: TextOverflow.ellipsis),
                                  );
                                }).toList(),
                                onChanged: (String? newValue) {
                                  setDialogState(() {
                                    _selectedJenisRetribusi = newValue!;
                                  });
                                },
                                isExpanded: true,
                              ),
                              const SizedBox(height: 16),

                              // Harga Venue
                              TextFormField(
                                controller: _priceController,
                                decoration: const InputDecoration(
                                  labelText: 'Harga Venue',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.attach_money),
                                ),
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Harga harus diisi';
                                  }
                                  if (double.tryParse(value) == null) {
                                    return 'Harga harus berupa angka';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Category
                              DropdownButtonFormField<String>(
                                value: _selectedCategory,
                                decoration: const InputDecoration(
                                  labelText: 'Category',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.class_),
                                ),
                                items: _categoryOptions.map((String value) {
                                  return DropdownMenuItem<String>(
                                    value: value,
                                    child: Text(value,
                                        overflow: TextOverflow.ellipsis),
                                  );
                                }).toList(),
                                onChanged: (String? newValue) {
                                  setDialogState(() {
                                    _selectedCategory = newValue!;
                                  });
                                },
                                isExpanded: true,
                              ),
                              const SizedBox(height: 16),

                              // Status Lapangan
                              DropdownButtonFormField<String>(
                                value: _selectedStatus,
                                decoration: const InputDecoration(
                                  labelText: 'Status Lapangan',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.toggle_on),
                                ),
                                items: _statusOptions.map((String status) {
                                  return DropdownMenuItem<String>(
                                    value: status,
                                    child: Text(status),
                                  );
                                }).toList(),
                                onChanged: (String? newValue) {
                                  setDialogState(() {
                                    _selectedStatus = newValue!;
                                  });
                                },
                              ),
                              const SizedBox(height: 16),

                              // Deskripsi
                              TextFormField(
                                controller: _descriptionController,
                                decoration: const InputDecoration(
                                  labelText: 'Deskripsi',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.description),
                                ),
                                maxLines: 3,
                              ),
                              const SizedBox(height: 16),

                              // Upload Gambar Venue
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.image,
                                            color: Colors.blue),
                                        const SizedBox(width: 8),
                                        const Text(
                                          'Upload Gambar Venue',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '${_uploadedImagePaths.length}/10',
                                          style: TextStyle(
                                            color:
                                                _uploadedImagePaths.length >= 10
                                                    ? Colors.red
                                                    : Colors.grey,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Minimal 1 gambar, maksimal 10 gambar.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed:
                                            _uploadedImagePaths.length >= 10 ||
                                                    _isUploading
                                                ? null
                                                : () =>
                                                    _pickImages(setDialogState),
                                        icon: _isUploading
                                            ? const SizedBox(
                                                width: 16,
                                                height: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : const Icon(Icons.upload_file),
                                        label: Text(_isUploading
                                            ? 'Uploading...'
                                            : 'Pilih Gambar'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF09FF00),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 12),
                                        ),
                                      ),
                                    ),
                                    if (_uploadedImagePaths.isNotEmpty) ...[
                                      const SizedBox(height: 16),
                                      SizedBox(
                                        height: 100,
                                        child: ListView.builder(
                                          scrollDirection: Axis.horizontal,
                                          itemCount: _uploadedImagePaths.length,
                                          itemBuilder: (context, index) {
                                            return Container(
                                              margin: const EdgeInsets.only(
                                                  right: 8),
                                              child: Stack(
                                                children: [
                                                  ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                    child: Image.network(
                                                      _uploadedImagePaths[
                                                          index],
                                                      width: 80,
                                                      height: 100,
                                                      fit: BoxFit.cover,
                                                    ),
                                                  ),
                                                  Positioned(
                                                    top: 4,
                                                    right: 4,
                                                    child: GestureDetector(
                                                      onTap: () {
                                                        setDialogState(() {
                                                          _uploadedImagePaths
                                                              .removeAt(index);
                                                        });
                                                      },
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .all(2),
                                                        decoration:
                                                            const BoxDecoration(
                                                          color: Colors.red,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                        child: const Icon(
                                                          Icons.close,
                                                          color: Colors.white,
                                                          size: 16,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Actions
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(8),
                          bottomRight: Radius.circular(8),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                if (_formKey.currentState!.validate()) {
                                  if (_uploadedImagePaths.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Silakan upload minimal satu gambar.'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                    return;
                                  }

                                  try {
                                    await _fieldService.addField(
                                      name: _nameController.text,
                                      type: _typeController
                                          .text, // Jenis Venue
                                      price: double.parse(
                                          _priceController.text),
                                      description:
                                          _descriptionController.text,
                                      status: _selectedStatus,
                                      imageUrls: _uploadedImagePaths,
                                      // Pass new fields to service
                                      jenisRetribusi:
                                          _selectedJenisRetribusi,
                                      category: _selectedCategory,
                                    );

                                    Navigator.of(context).pop();
                                    setState(() {}); // Refresh list
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Lapangan berhasil ditambahkan!'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Error: $e'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF09FF00),
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Tambah'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showEditFieldDialog(Map<String, dynamic> field) {
    // Pre-fill controllers and variables
    _nameController.text = field['name'] ?? '';
    _typeController.text = field['type'] ?? '';
    _priceController.text = (field['price'] ?? 0).toString();
    _descriptionController.text = field['description'] ?? '';
    _selectedStatus = field['status'] ?? 'Available';
    _selectedJenisRetribusi =
        field['jenis_retribusi'] ?? _jenisRetribusiOptions[0];
    _selectedCategory = field['category'] ?? _categoryOptions[0];

    _uploadedImagePaths.clear();
    if (field['images'] != null && field['images'] is List) {
      _uploadedImagePaths.addAll(List<String>.from(field['images']));
    }
    _isUploading = false;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              child: Container(
                width: MediaQuery.of(context).size.width * 0.9,
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.8,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(8),
                          topRight: Radius.circular(8),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.edit, color: Colors.blue),
                          const SizedBox(width: 8),
                          const Text(
                            'Edit Lapangan',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),

                    // Content
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Nama Venue
                              TextFormField(
                                controller: _nameController,
                                decoration: const InputDecoration(
                                  labelText: 'Nama Venue',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.sports),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Nama venue harus diisi';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Jenis Venue
                              TextFormField(
                                controller: _typeController,
                                decoration: const InputDecoration(
                                  labelText: 'Jenis Venue',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.category),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Jenis venue harus diisi';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Jenis Retribusi
                              DropdownButtonFormField<String>(
                                value: _selectedJenisRetribusi,
                                decoration: const InputDecoration(
                                  labelText: 'Jenis Retribusi',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.receipt_long),
                                ),
                                items:
                                    _jenisRetribusiOptions.map((String value) {
                                  return DropdownMenuItem<String>(
                                    value: value,
                                    child: Text(value,
                                        overflow: TextOverflow.ellipsis),
                                  );
                                }).toList(),
                                onChanged: (String? newValue) {
                                  setDialogState(() {
                                    _selectedJenisRetribusi = newValue!;
                                  });
                                },
                                isExpanded: true,
                              ),
                              const SizedBox(height: 16),

                              // Harga Venue
                              TextFormField(
                                controller: _priceController,
                                decoration: const InputDecoration(
                                  labelText: 'Harga Venue',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.attach_money),
                                ),
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Harga harus diisi';
                                  }
                                  if (double.tryParse(value) == null) {
                                    return 'Harga harus berupa angka';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Category
                              DropdownButtonFormField<String>(
                                value: _selectedCategory,
                                decoration: const InputDecoration(
                                  labelText: 'Category',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.class_),
                                ),
                                items: _categoryOptions.map((String value) {
                                  return DropdownMenuItem<String>(
                                    value: value,
                                    child: Text(value,
                                        overflow: TextOverflow.ellipsis),
                                  );
                                }).toList(),
                                onChanged: (String? newValue) {
                                  setDialogState(() {
                                    _selectedCategory = newValue!;
                                  });
                                },
                                isExpanded: true,
                              ),
                              const SizedBox(height: 16),

                              // Status Lapangan
                              DropdownButtonFormField<String>(
                                value: _selectedStatus,
                                decoration: const InputDecoration(
                                  labelText: 'Status Lapangan',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.toggle_on),
                                ),
                                items: _statusOptions.map((String status) {
                                  return DropdownMenuItem<String>(
                                    value: status,
                                    child: Text(status),
                                  );
                                }).toList(),
                                onChanged: (String? newValue) {
                                  setDialogState(() {
                                    _selectedStatus = newValue!;
                                  });
                                },
                              ),
                              const SizedBox(height: 16),

                              // Deskripsi
                              TextFormField(
                                controller: _descriptionController,
                                decoration: const InputDecoration(
                                  labelText: 'Deskripsi',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.description),
                                ),
                                maxLines: 3,
                              ),
                              const SizedBox(height: 16),

                              // Upload Gambar Venue
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.image,
                                            color: Colors.blue),
                                        const SizedBox(width: 8),
                                        const Text(
                                          'Upload Gambar Venue',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '${_uploadedImagePaths.length}/10',
                                          style: TextStyle(
                                            color:
                                                _uploadedImagePaths.length >= 10
                                                    ? Colors.red
                                                    : Colors.grey,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Minimal 1 gambar, maksimal 10 gambar.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed:
                                            _uploadedImagePaths.length >= 10 ||
                                                    _isUploading
                                                ? null
                                                : () =>
                                                    _pickImages(setDialogState),
                                        icon: _isUploading
                                            ? const SizedBox(
                                                width: 16,
                                                height: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : const Icon(Icons.upload_file),
                                        label: Text(_isUploading
                                            ? 'Uploading...'
                                            : 'Pilih Gambar'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF09FF00),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 12),
                                        ),
                                      ),
                                    ),
                                    if (_uploadedImagePaths.isNotEmpty) ...[
                                      const SizedBox(height: 16),
                                      SizedBox(
                                        height: 100,
                                        child: ListView.builder(
                                          scrollDirection: Axis.horizontal,
                                          itemCount: _uploadedImagePaths.length,
                                          itemBuilder: (context, index) {
                                            return Container(
                                              margin: const EdgeInsets.only(
                                                  right: 8),
                                              child: Stack(
                                                children: [
                                                  ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                    child: Image.network(
                                                      _uploadedImagePaths[
                                                          index],
                                                      width: 80,
                                                      height: 100,
                                                      fit: BoxFit.cover,
                                                    ),
                                                  ),
                                                  Positioned(
                                                    top: 4,
                                                    right: 4,
                                                    child: GestureDetector(
                                                      onTap: () {
                                                        setDialogState(() {
                                                          _uploadedImagePaths
                                                              .removeAt(index);
                                                        });
                                                      },
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .all(2),
                                                        decoration:
                                                            const BoxDecoration(
                                                          color: Colors.red,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                        child: const Icon(
                                                          Icons.close,
                                                          color: Colors.white,
                                                          size: 16,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Footer
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(8),
                          bottomRight: Radius.circular(8),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Batal'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () async {
                              if (_formKey.currentState!.validate()) {
                                try {
                                  await _fieldService.updateField(
                                    id: field['id'],
                                    name: _nameController.text,
                                    type: _typeController.text,
                                    price: double.parse(
                                        _priceController.text),
                                    description:
                                        _descriptionController.text,
                                    status: _selectedStatus,
                                    imageUrls: _uploadedImagePaths,
                                    // Pass new fields to service
                                    jenisRetribusi:
                                        _selectedJenisRetribusi,
                                    category: _selectedCategory,
                                  );

                                  Navigator.of(context).pop();
                                  setState(() {}); // Refresh list
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          'Lapangan berhasil diperbarui!'),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Error: $e'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Simpan'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showDeleteConfirmation(Map<String, dynamic> field) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Konfirmasi Hapus'),
          content: Text(
              'Apakah Anda yakin ingin menghapus lapangan "${field['name']}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () async {
                try {
                  await _fieldService.deleteField(field['id'].toString());
                  if (mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Lapangan berhasil dihapus!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                    setState(() {}); // Refresh list
                  }
                } catch (e) {
                  if (mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }
}
