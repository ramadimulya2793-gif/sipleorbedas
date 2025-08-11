import 'package:flutter/material.dart';
import '../services/supabase_field_service.dart';

class SearchPage extends StatefulWidget {
  final String? searchQuery;

  const SearchPage({super.key, this.searchQuery});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final SupabaseFieldService _fieldService = SupabaseFieldService();
  List<Map<String, dynamic>> _allFields = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String? _selectedJenisRetribusi;
  String? _selectedKategori;
  List<String> _jenisRetribusiList = [];
  List<String> _kategoriList = [];

  @override
  void initState() {
    super.initState();
    _searchQuery = widget.searchQuery ?? '';
    _loadFields();
  }

  String _getValidImageUrl(String? imageUrl, List<dynamic>? images) {
    print('🔍 _getValidImageUrl called with:');
    print('  - imageUrl: $imageUrl');
    print('  - images: $images');

    // Jika ada images array dan tidak kosong, gunakan gambar pertama dari storage
    if (images != null && images.isNotEmpty) {
      String firstImage = images.first.toString();
      if (firstImage.isNotEmpty && firstImage.startsWith('http')) {
        print('📸 Using first image from storage: $firstImage');
        return firstImage;
      }
    }

    // Jika imageUrl adalah URL dari storage, gunakan imageUrl
    if (imageUrl != null &&
        imageUrl.isNotEmpty &&
        (imageUrl.startsWith('http://') || imageUrl.startsWith('https://'))) {
      print('📸 Using image_url from storage: $imageUrl');
      return imageUrl;
    }

    // Fallback ke asset default jika tidak ada gambar dari storage
    print('📸 Using default asset image');
    return 'assets/images/gdindoor.jpg';
  }

  void _loadFields() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      print('🔄 Memuat data lapangan untuk halaman pencarian...');
      final fields = await _fieldService.getAllFields();
      print('📊 Ditemukan ${fields.length} lapangan dari database');

      if (mounted) {
        // Extract unique jenis retribusi and kategori
        Set<String> jenisRetribusiSet = {};
        Set<String> kategoriSet = {};

        for (var field in fields) {
          if (field['jenis_retribusi'] != null) {
            jenisRetribusiSet.add(field['jenis_retribusi'].toString());
          }
          if (field['category'] != null) {
            kategoriSet.add(field['category'].toString());
          }
        }

        setState(() {
          _jenisRetribusiList = jenisRetribusiSet.toList()..sort();
          _kategoriList = kategoriSet.toList()..sort();

          _allFields = fields.map((field) {
            print(
                '🏟️ Memproses lapangan: ${field['name']} (ID: ${field['id']})');
            print('  - image_url: ${field['image_url']}');
            print('  - images: ${field['images']}');

            // Handle ID parsing safely
            String idStr = field['id']?.toString() ?? '0';
            double rating = 4.0;
            int reviews = 20;

            try {
              if (idStr.contains('-')) {
                // UUID format, use hash of string
                int hash = idStr.hashCode;
                rating = 4.0 + (hash % 10) / 10;
                reviews = 20 + (hash % 50);
              } else {
                // Numeric ID
                int id = int.tryParse(idStr) ?? 0;
                rating = 4.0 + (id % 10) / 10;
                reviews = 20 + (id % 50);
              }
            } catch (e) {
              print('⚠️ Error parsing ID: $e');
              rating = 4.0;
              reviews = 20;
            }

            return {
              'name': field['name'] ?? 'Lapangan ${field['type']}',
              'address': 'Kawasan Sor Si Jalak Harupat',
              'rating': rating,
              'reviews': reviews,
              'price': 'Rp. ${field['price'].toString().replaceAllMapped(
                    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                    (Match match) => '${match[1]}.',
                  )}',
              'image': _getValidImageUrl(field['image_url'], field['images']),
              'id': field['id'],
              'type': field['type'],
              'status': field['status'],
              'jenis_retribusi': field['jenis_retribusi'] ?? 'N/A',
              'kategori': field['category'] ?? 'N/A',
            };
          }).toList();

          _isLoading = false;
        });
      }

      print('✅ Berhasil memuat ${_allFields.length} lapangan');
    } catch (e) {
      print('❌ Error memuat lapangan: $e');
      if (mounted) {
        setState(() {
          _allFields = [];
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get _filteredFields {
    return _allFields.where((field) {
      final matchesQuery = _searchQuery.isEmpty ||
          field['name']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          field['type']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase());

      final matchesJenisRetribusi = _selectedJenisRetribusi == null ||
          _selectedJenisRetribusi == 'Semua' ||
          field['jenis_retribusi'] == _selectedJenisRetribusi;

      final matchesKategori = _selectedKategori == null ||
          _selectedKategori == 'Semua' ||
          field['kategori'] == _selectedKategori;

      return matchesQuery && matchesJenisRetribusi && matchesKategori;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      appBar: AppBar(
        title: const Text(
          'Lapangan',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            fontFamily: 'Mulish',
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.black),
            onPressed: _loadFields,
            tooltip: 'Segarkan',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Dropdowns
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Jenis Retribusi',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                    value: _selectedJenisRetribusi ?? 'Semua',
                    items: ['Semua', ..._jenisRetribusiList].map((jenis) {
                      return DropdownMenuItem(
                        value: jenis,
                        child: Text(jenis),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedJenisRetribusi = value;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Kategori',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                    value: _selectedKategori ?? 'Semua',
                    items: ['Semua', ..._kategoriList].map((kategori) {
                      return DropdownMenuItem(
                        value: kategori,
                        child: Text(kategori),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedKategori = value;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),

          // Search Bar
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Cari lapangan...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF09FF00)),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
              onChanged: (value) {
                if (mounted) {
                  setState(() {
                    _searchQuery = value;
                  });
                }
              },
            ),
          ),

          // Results
          Expanded(
            child: _isLoading
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text(
                          'Memuat lapangan...',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                : _filteredFields.isEmpty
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
                              'Tidak ada lapangan ditemukan',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Coba ubah kata kunci pencarian',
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
                        itemCount: _filteredFields.length,
                        itemBuilder: (context, index) {
                          final field = _filteredFields[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _FieldCard(
                              title: field['name'],
                              address: field['address'],
                              price: field['price'],
                              rating: field['rating'].toString(),
                              reviews: field['reviews'].toString(),
                              imageAsset: field['image'],
                              status: field['status'],
                              jenisRetribusi: field['jenis_retribusi'],
                              kategori: field['kategori'],
                              tipe: field['type'],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _FieldCard extends StatelessWidget {
  final String title;
  final String address;
  final String price;
  final String rating;
  final String reviews;
  final String imageAsset;
  final String? status;
  final String? jenisRetribusi;
  final String? kategori;
  final String? tipe;

  const _FieldCard({
    required this.title,
    required this.address,
    required this.price,
    required this.rating,
    required this.reviews,
    required this.imageAsset,
    this.status,
    this.jenisRetribusi,
    this.kategori,
    this.tipe,
  });

  Widget _buildInfoChip(String text) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
          color: Colors.grey[200], borderRadius: BorderRadius.circular(4)),
      child: Text(text,
          style: TextStyle(fontSize: 10, color: Colors.grey[700]),
          maxLines: 1,
          overflow: TextOverflow.ellipsis),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          '/detail-lapangan',
          arguments: {
            'name': title,
            'address': address,
            'price': price,
            'rating': rating,
            'reviews': reviews,
            'image': imageAsset,
            'status': status,
          },
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Image
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                bottomLeft: Radius.circular(16),
              ),
              child: Stack(
                children: [
                  Image.network(
                    imageAsset,
                    width: 120,
                    height: 120,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            bottomLeft: Radius.circular(16),
                          ),
                        ),
                        child: const Icon(
                          Icons.image,
                          color: Colors.grey,
                          size: 40,
                        ),
                      );
                    },
                  ),
                  if (status != null)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: status == 'Available'
                              ? Colors.green.withValues(alpha: 0.9)
                              : status == 'Maintenance'
                                  ? Colors.orange.withValues(alpha: 0.9)
                                  : Colors.red.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Mulish',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      address,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        fontFamily: 'Mulish',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.star,
                          color: Colors.yellow,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$rating ($reviews)',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Mulish',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: price,
                            style: const TextStyle(
                              color: Color(0xFF211A2C),
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Mulish',
                            ),
                          ),
                          const TextSpan(
                            text: '/jam',
                            style: TextStyle(
                              color: Color(0xFF28293F),
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              fontFamily: 'Mulish',
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (jenisRetribusi != null && jenisRetribusi!.isNotEmpty)
                      _buildInfoChip('Retribusi: $jenisRetribusi'),
                    if (kategori != null && kategori!.isNotEmpty)
                      _buildInfoChip('Kategori: $kategori'),
                    if (tipe != null && tipe!.isNotEmpty)
                      _buildInfoChip('Tipe: $tipe'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
