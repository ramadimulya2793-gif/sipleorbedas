import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import 'full_screen_image_page.dart';

class DetailLapanganPage extends StatefulWidget {
  final Map<String, dynamic> field;

  const DetailLapanganPage({super.key, required this.field});

  @override
  State<DetailLapanganPage> createState() => _DetailLapanganPageState();
}

class _DetailLapanganPageState extends State<DetailLapanganPage> {
  int _selectedTabIndex = 0;
  List<Map<String, dynamic>> _reviews = [];
  bool _isLoadingReviews = true;
  double _averageRating = 0.0;
  int _totalReviews = 0;
  Map<int, int> _ratingDistribution = {};
  Timer? _autoRefreshTimer;

  // Gallery variables
  List<String> _galleryImages = [];
  bool _isLoadingGallery = true;

  @override
  void initState() {
    super.initState();
    _loadReviews();
    _loadGalleryImages();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  void _startAutoRefresh() {
    // Auto refresh reviews every 30 seconds
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted && _selectedTabIndex == 1) {
        _loadReviews();
      }
    });
  }

  Future<void> _loadReviews() async {
    try {
      setState(() {
        _isLoadingReviews = true;
      });

      // Get reviews for this field with user email
      final fieldId = widget.field['id'];
      print('🔍 Loading reviews for field ID: $fieldId');
      print('🔍 Field data: ${widget.field}');

      // Check if field ID is null or empty
      if (fieldId == null || fieldId.toString().isEmpty) {
        print('⚠️ Field ID is null or empty, skipping review loading');
        setState(() {
          _reviews = [];
          _totalReviews = 0;
          _averageRating = 0.0;
          _ratingDistribution = {};
          _isLoadingReviews = false;
        });
        return;
      }

      // Get reviews with user names using a custom query
      print('🔍 Calling RPC function with field_id: $fieldId');
      final response = await Supabase.instance.client.rpc(
          'get_reviews_with_user_names',
          params: {'field_id_param': fieldId});
      print('📊 RPC Response: $response');

      print('📊 Reviews response: $response');

      // Handle null response
      if (response == null) {
        print('⚠️ Reviews response is null');
        setState(() {
          _reviews = [];
          _totalReviews = 0;
          _averageRating = 0.0;
          _ratingDistribution = {};
          _isLoadingReviews = false;
        });
        return;
      }

      // Safe type casting
      List<dynamic> reviewsList;
      try {
        if (response is List) {
          reviewsList = response;
        } else {
          print(
              '⚠️ Reviews response is not a List, type: ${response.runtimeType}');
          setState(() {
            _reviews = [];
            _totalReviews = 0;
            _averageRating = 0.0;
            _ratingDistribution = {};
            _isLoadingReviews = false;
          });
          return;
        }
      } catch (e) {
        print('❌ Error casting response to List: $e');
        setState(() {
          _reviews = [];
          _totalReviews = 0;
          _averageRating = 0.0;
          _ratingDistribution = {};
          _isLoadingReviews = false;
        });
        return;
      }

      final reviews = reviewsList
          .map((review) {
            try {
              if (review == null) {
                print('⚠️ Review item is null, skipping...');
                return null;
              }

              final reviewData = review as Map<String, dynamic>?;
              if (reviewData == null) {
                print('⚠️ Review data is null, skipping...');
                return null;
              }

              print('🔍 Processing review: $reviewData');

              // Safe extraction of user name from RPC response
              String userName = 'User';
              try {
                // RPC function returns user_name directly
                final userNameFromRPC = reviewData['user_name'];
                if (userNameFromRPC != null) {
                  userName = userNameFromRPC.toString();
                  print('✅ Using user name from RPC: $userName');
                } else {
                  // Fallback to user ID if user_name is null
                  final userId = reviewData['user_id'];
                  if (userId != null) {
                    userName = 'User_${userId.toString().substring(0, 8)}';
                    print('⚠️ user_name is null, using fallback: $userName');
                  } else {
                    print('⚠️ user_id is null');
                  }
                }
              } catch (e) {
                print('⚠️ Error extracting user name: $e');
                // Fallback to user ID if all else fails
                final userId = reviewData['user_id'];
                if (userId != null) {
                  userName = 'User_${userId.toString().substring(0, 8)}';
                }
              }

              return {
                'id': reviewData['id']?.toString() ?? '',
                'rating': reviewData['rating'] ?? 0,
                'review': reviewData['review']?.toString() ?? '',
                'user_name': userName,
                'created_at': reviewData['created_at']?.toString() ?? '',
              };
            } catch (e) {
              print('❌ Error processing review item: $e');
              return null;
            }
          })
          .where((review) => review != null)
          .cast<Map<String, dynamic>>()
          .toList();

      // Sort reviews by created_at in Dart code
      reviews.sort((a, b) {
        try {
          final dateAStr = a['created_at']?.toString() ?? '';
          final dateBStr = b['created_at']?.toString() ?? '';

          if (dateAStr.isEmpty || dateBStr.isEmpty) {
            return 0; // Keep original order if dates are invalid
          }

          final dateA = DateTime.parse(dateAStr);
          final dateB = DateTime.parse(dateBStr);
          return dateB.compareTo(dateA); // Descending order
        } catch (e) {
          print('⚠️ Error parsing review date: $e');
          return 0; // Keep original order if parsing fails
        }
      });

      // Calculate average rating and rating distribution
      double totalRating = 0.0;
      Map<int, int> ratingDistribution = {};

      // Initialize rating distribution
      for (int i = 1; i <= 5; i++) {
        ratingDistribution[i] = 0;
      }

      for (final review in reviews) {
        try {
          final rating = review['rating'];
          if (rating == null) {
            print('⚠️ Review rating is null, skipping...');
            continue;
          }

          final ratingInt =
              rating is int ? rating : (rating is double ? rating.toInt() : 0);
          totalRating += ratingInt.toDouble();

          // Count rating distribution
          if (ratingInt >= 1 && ratingInt <= 5) {
            ratingDistribution[ratingInt] =
                (ratingDistribution[ratingInt] ?? 0) + 1;
          } else {
            print('⚠️ Invalid rating value: $ratingInt');
          }
        } catch (e) {
          print('⚠️ Error processing review rating: $e');
        }
      }

      setState(() {
        _reviews = reviews;
        _totalReviews = reviews.length;
        _averageRating =
            reviews.isNotEmpty ? totalRating / reviews.length : 0.0;
        _ratingDistribution = ratingDistribution;
        _isLoadingReviews = false;
      });

      print('✅ Loaded ${reviews.length} reviews');
      print(
          '📊 Detail Page - Total rating: $totalRating, Reviews: ${reviews.length}, Average: $_averageRating');
      print(
          '📊 Detail Page - Reviews data: ${reviews.map((r) => r['rating']).toList()}');
    } catch (e) {
      print('❌ Error loading reviews: $e');
      setState(() {
        _isLoadingReviews = false;
      });
    }
  }

  Future<void> _loadGalleryImages() async {
    try {
      setState(() {
        _isLoadingGallery = true;
      });

      print('🔍 Loading gallery images for field: ${widget.field['name']}');
      print('🔍 Field ID: ${widget.field['id']}');
      print('🔍 Field image_url: ${widget.field['image_url']}');
      print('🔍 Field images: ${widget.field['images']}');

      // First, try to get images from the field's images array
      if (widget.field['images'] != null &&
          widget.field['images'] is List &&
          widget.field['images'].isNotEmpty) {
        List<String> fieldImages = [];
        for (var img in widget.field['images']) {
          print('🔍 Processing image: $img');
          if (img.toString().startsWith('http')) {
            fieldImages.add(img.toString());
            print('✅ Added image: $img');
          } else {
            print('❌ Skipped image (not HTTP): $img');
          }
        }

        if (fieldImages.isNotEmpty) {
          print('📸 Found ${fieldImages.length} images from field data');
          setState(() {
            _galleryImages = fieldImages;
            _isLoadingGallery = false;
          });
          return;
        }
      }

      // If no images in field data, try to use image_url
      if (widget.field['image_url'] != null &&
          widget.field['image_url'].toString().startsWith('http')) {
        print(
            '📸 Using image_url as gallery image: ${widget.field['image_url']}');
        setState(() {
          _galleryImages = [widget.field['image_url']];
          _isLoadingGallery = false;
        });
        return;
      }

      // If no images found, show empty state
      print('📸 No images found for this field');
      setState(() {
        _galleryImages = [];
        _isLoadingGallery = false;
      });
    } catch (e) {
      print('❌ Error loading gallery images: $e');
      setState(() {
        _galleryImages = [];
        _isLoadingGallery = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final padding = MediaQuery.of(context).padding;

    // Responsive dimensions - adjusted to prevent overflow
    final imageHeight = screenHeight * 0.32; // Reduced from 0.35
    final cardTopRadius = screenWidth * 0.06;

    final contentPadding = screenWidth * 0.05;
    const bottomBarHeight = 100.0; // Fixed height for bottom bar

    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Container(
        width: screenWidth,
        height: screenHeight,
        decoration: const BoxDecoration(color: Colors.white),
        child: Stack(
          children: [
            // Gambar utama
            Positioned(
              left: 0,
              top: -6,
              child: SizedBox(
                width: screenWidth,
                height: imageHeight,
                child: widget.field['image'].startsWith('http')
                    ? Image.network(
                        widget.field['image'],
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: double.infinity,
                            height: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                            ),
                            child: const Icon(
                              Icons.image,
                              color: Colors.grey,
                              size: 60,
                            ),
                          );
                        },
                      )
                    : Image.asset(
                        widget.field['image'],
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: double.infinity,
                            height: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                            ),
                            child: const Icon(
                              Icons.image,
                              color: Colors.grey,
                              size: 60,
                            ),
                          );
                        },
                      ),
              ),
            ),

            // Status bar area
            Positioned(
              left: 0,
              top: 0,
              child: SizedBox(
                width: screenWidth,
                height: padding.top + 42,
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      child: SizedBox(
                          width: screenWidth, height: padding.top + 42),
                    ),
                    Positioned(
                      left: screenWidth * 0.044,
                      top: padding.top + 12,
                      child: SizedBox(width: screenWidth * 0.161, height: 18),
                    ),
                    Positioned(
                      left: screenWidth * 0.736,
                      top: padding.top + 12,
                      child: SizedBox(width: screenWidth * 0.05, height: 18),
                    ),
                    Positioned(
                      left: screenWidth * 0.78,
                      top: padding.top + 12,
                      child: SizedBox(width: screenWidth * 0.05, height: 18),
                    ),
                    Positioned(
                      left: screenWidth * 0.83,
                      top: padding.top + 12,
                      child: SizedBox(width: screenWidth * 0.05, height: 18),
                    ),
                    Positioned(
                      left: screenWidth * 0.869,
                      top: padding.top + 12,
                      child: SizedBox(width: screenWidth * 0.092, height: 18),
                    ),
                  ],
                ),
              ),
            ),

            // Tombol back di kiri atas
            Positioned(
              left: screenWidth * 0.05,
              top: padding.top + 10,
              child: GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ),

            // Kartu konten utama - adjusted to prevent overflow
            Positioned(
              left: 0,
              top: imageHeight - 60, // Moved up from -43 to -60
              bottom: bottomBarHeight, // Ensure it ends above bottom bar
              child: Container(
                width: screenWidth,
                decoration: ShapeDecoration(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(cardTopRadius),
                      topRight: Radius.circular(cardTopRadius),
                    ),
                  ),
                  shadows: const [
                    BoxShadow(
                      color: Color(0x3F000000),
                      blurRadius: 1.60,
                      offset: Offset(0, -2),
                      spreadRadius: 0,
                    )
                  ],
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(contentPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nama lapangan dan rating
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              widget.field['name'],
                              style: TextStyle(
                                color: const Color(0xFF211A2C),
                                fontSize: screenWidth * 0.055,
                                fontFamily: 'Mulish',
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          // Status badge
                          if (widget.field['status'] != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: widget.field['status'] == 'Available'
                                    ? Colors.green.withOpacity(0.9)
                                    : widget.field['status'] == 'Maintenance'
                                        ? Colors.orange.withOpacity(0.9)
                                        : Colors.red.withOpacity(0.9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                widget.field['status'],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const SizedBox(
                            width: 12,
                            height: 12,
                            child: Icon(Icons.star,
                                color: Colors.yellow, size: 12),
                          ),
                          const SizedBox(width: 3.12),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: _totalReviews > 0
                                      ? _averageRating.toStringAsFixed(1)
                                      : '0.0',
                                  style: TextStyle(
                                    color: const Color(0xFF28293F),
                                    fontSize: screenWidth * 0.032,
                                    fontFamily: 'Mulish',
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                TextSpan(
                                  text: ' ($_totalReviews)',
                                  style: TextStyle(
                                    color: const Color(0xFF28293F),
                                    fontSize: screenWidth * 0.032,
                                    fontFamily: 'Mulish',
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15), // Reduced from 20

                      // Jenis lapangan
                      if (widget.field['type'] != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF09FF00).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFF09FF00).withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.sports_soccer,
                                color: Color(0xFF09FF00),
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Jenis: ${widget.field['type']}',
                                style: TextStyle(
                                  color: const Color(0xFF09FF00),
                                  fontSize: screenWidth * 0.032,
                                  fontFamily: 'Mulish',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 15),

                      // Alamat dengan peta
                      Container(
                        width: screenWidth - (contentPadding * 2),
                        padding: const EdgeInsets.symmetric(
                            vertical: 3), // Reduced from 10
                        decoration: const ShapeDecoration(
                          shape: RoundedRectangleBorder(
                            side: BorderSide(
                              width: 1,
                              color: Color(0xFFDFDFDF),
                            ),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 90,
                              height: 90,
                              decoration: const BoxDecoration(
                                image: DecorationImage(
                                  image: AssetImage('assets/images/ndx.jpg'),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.field['address'] ??
                                        'Kawasan Sor Si Jalak Harupat',
                                    style: TextStyle(
                                      color: const Color(0xFF28293F),
                                      fontSize: screenWidth * 0.035,
                                      fontFamily: 'Mulish',
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Buka di Google Maps',
                                    style: TextStyle(
                                      color: const Color(0xFF0B3DEE),
                                      fontSize: screenWidth * 0.028,
                                      fontFamily: 'Mulish',
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 15), // Reduced from 20

                      // Tab text
                      SizedBox(
                        width: screenWidth - (contentPadding * 1),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Tab Fasilitas
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      _selectedTabIndex = 0;
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    child: Text(
                                      'Fasilitas',
                                      style: TextStyle(
                                        color: _selectedTabIndex == 0
                                            ? const Color(0xFF211A2C)
                                            : const Color(0x7F211A2C),
                                        fontSize: screenWidth * 0.035,
                                        fontFamily: 'Mulish',
                                        fontWeight: _selectedTabIndex == 0
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: screenWidth * 0.15),
                                // Tab Gallery
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      _selectedTabIndex = 1;
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    child: Text(
                                      'Galeri',
                                      style: TextStyle(
                                        color: _selectedTabIndex == 1
                                            ? const Color(0xFF211A2C)
                                            : const Color(0x7F211A2C),
                                        fontSize: screenWidth * 0.035,
                                        fontFamily: 'Mulish',
                                        fontWeight: _selectedTabIndex == 1
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: screenWidth * 0.15),
                                // Tab Review
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      _selectedTabIndex = 2;
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    child: Text(
                                      'Review',
                                      style: TextStyle(
                                        color: _selectedTabIndex == 2
                                            ? const Color(0xFF211A2C)
                                            : const Color(0x7F211A2C),
                                        fontSize: screenWidth * 0.035,
                                        fontFamily: 'Mulish',
                                        fontWeight: _selectedTabIndex == 2
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            // Garis hitam 3px di bawah tab
                            Container(
                              width: screenWidth - (contentPadding * 2),
                              height: 1,
                              color: const Color.fromARGB(99, 0, 0, 0),
                            ),
                            // Tab indicator yang mengikuti posisi - REMOVED
                          ],
                        ),
                      ),
                      const SizedBox(height: 15), // Reduced from 20

                      // Fasilitas content - 2 columns layout
                      if (_selectedTabIndex == 0) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Kolom kiri
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildFacilityItem('Ukuran : 16.5m x 40.32m'),
                                  _buildFacilityItem('Kapasitas : 27200 orang'),
                                  _buildFacilityItem('Tempat Parkir'),
                                  _buildFacilityItem('Mushola'),
                                ],
                              ),
                            ),
                            const SizedBox(width: 100),
                            // Kolom kanan
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildFacilityItem('Full CCTV'),
                                  _buildFacilityItem('Ruang Tunggu'),
                                  _buildFacilityItem('Ruang Ganti'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ] else if (_selectedTabIndex == 1) ...[
                        // Gallery content
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Gallery header
                            const Row(
                              children: [
                                Icon(Icons.photo_library,
                                    color: Colors.blue, size: 20),
                                SizedBox(width: 8),
                                Text(
                                  'Galeri Foto',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 15), // Reduced from 20

                            // Gallery images
                            if (_isLoadingGallery)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(20),
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (_galleryImages.isEmpty)
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    children: [
                                      const Icon(Icons.photo_library,
                                          size: 48, color: Colors.grey),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Belum ada foto galeri',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                      Text(
                                        'Foto akan muncul di sini.',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey[500],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextButton.icon(
                                        onPressed: _loadGalleryImages,
                                        icon:
                                            const Icon(Icons.refresh, size: 16),
                                        label: const Text('Refresh'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              GridView.builder(
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 150.0,
                                  mainAxisSpacing: 10.0,
                                  crossAxisSpacing: 10.0,
                                ),
                                itemCount: _galleryImages.length,
                                itemBuilder: (context, index) {
                                  return GestureDetector(
                                    onTap: () {
                                      // Show full screen image
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              FullScreenImagePage(
                                            imageUrl: _galleryImages[index],
                                            title: 'Galeri Foto',
                                          ),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        boxShadow: [
                                          BoxShadow(
                                            color:
                                                Colors.black.withOpacity(0.1),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          _galleryImages[index],
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                            return Container(
                                              color: Colors.grey.shade200,
                                              child: const Icon(
                                                Icons.error,
                                                color: Colors.grey,
                                                size: 40,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ] else if (_selectedTabIndex == 2) ...[
                        // Review content
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Review header
                            Row(
                              children: [
                                const Icon(Icons.star,
                                    color: Colors.yellow, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  _totalReviews > 0
                                      ? _averageRating.toStringAsFixed(1)
                                      : '0.0',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '($_totalReviews ulasan)',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 15), // Reduced from 20

                            // Review items
                            if (_isLoadingReviews)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(20),
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (_reviews.isEmpty)
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    children: [
                                      const Icon(Icons.star_border,
                                          size: 48, color: Colors.grey),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Belum ada review',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                      Text(
                                        'Jadilah yang pertama memberikan review!',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey[500],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextButton.icon(
                                        onPressed: _loadReviews,
                                        icon:
                                            const Icon(Icons.refresh, size: 16),
                                        label: const Text('Refresh'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              Column(
                                children: [
                                  // Rating Progress Bar
                                  if (_totalReviews > 0) ...[
                                    _buildRatingProgressBar(),
                                    const SizedBox(height: 20),
                                  ],
                                  Text(
                                    'Review Terbaru',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey[800],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  ..._reviews.map((review) {
                                    return Column(
                                      children: [
                                        _buildReviewItem(
                                          review['user_name'] ?? 'User',
                                          review['review'] ?? '',
                                          review['rating'] ?? 0,
                                          _formatReviewDate(
                                              review['created_at'] ?? ''),
                                        ),
                                        const SizedBox(height: 12),
                                      ],
                                    );
                                  }),
                                ],
                              ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 10), // Reduced from 20
                    ],
                  ),
                ),
              ),
            ),

            // Tombol booking di bawah - fixed position
            Positioned(
              left: 0,
              bottom: 0,
              child: Container(
                width: screenWidth,
                height: 150, // Increased height to make it more visible
                padding: EdgeInsets.symmetric(
                    horizontal: contentPadding,
                    vertical:
                        1), // Increased vertical padding for better visibility
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                  border: Border.all(
                    color: Colors.grey.withOpacity(0.2),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, -3),
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Handle bar
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Harga lapangan per jam',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF211A2C),
                          ),
                        ),
                        Text(
                          widget.field['price'] ?? 'Rp 0',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF211A2C),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: widget.field['status'] == 'Available'
                            ? () {
                                // Debug: Check field data before navigation
                                print('🔍 Detail page field data:');
                                print('  - Field: ${widget.field}');
                                print('  - Field ID: ${widget.field['id']}');
                                print(
                                    '  - Field ID type: ${widget.field['id']?.runtimeType}');

                                // Navigasi ke halaman booking dengan data lapangan
                                Navigator.pushNamed(
                                  context,
                                  '/booking',
                                  arguments: widget.field,
                                );
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: widget.field['status'] == 'Available'
                              ? const Color.fromARGB(255, 0, 129, 0)
                              : widget.field['status'] == 'Maintenance'
                                  ? Colors.orange
                                  : Colors.grey,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          widget.field['status'] == 'Available'
                              ? 'Sewa Sekarang'
                              : widget.field['status'] == 'Maintenance'
                                  ? 'Sedang Maintenance'
                                  : 'Tidak Tersedia',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Status bar overlay
            Positioned(
              left: 0,
              top: 0,
              child: Opacity(
                opacity: 0.11,
                child: SizedBox(
                  width: screenWidth,
                  height: padding.top + 42,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        top: 0,
                        child: SizedBox(
                            width: screenWidth, height: padding.top + 42),
                      ),
                      Positioned(
                        left: screenWidth * 0.044,
                        top: padding.top + 12,
                        child: SizedBox(width: screenWidth * 0.161, height: 18),
                      ),
                      Positioned(
                        left: screenWidth * 0.736,
                        top: padding.top + 12,
                        child: SizedBox(width: screenWidth * 0.05, height: 18),
                      ),
                      Positioned(
                        left: screenWidth * 0.78,
                        top: padding.top + 12,
                        child: SizedBox(width: screenWidth * 0.05, height: 18),
                      ),
                      Positioned(
                        left: screenWidth * 0.83,
                        top: padding.top + 12,
                        child: SizedBox(width: screenWidth * 0.05, height: 18),
                      ),
                      Positioned(
                        left: screenWidth * 0.869,
                        top: padding.top + 12,
                        child: SizedBox(width: screenWidth * 0.092, height: 18),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFacilityItem(String text) {
    final screenWidth = MediaQuery.of(context).size.width;

    // Function to get icon and color based on facility name
    IconData getIcon(String facilityName) {
      if (facilityName.contains('Ukuran')) return Icons.aspect_ratio;
      if (facilityName.contains('Kapasitas')) return Icons.people;
      if (facilityName.contains('Parkir')) return Icons.local_parking;
      if (facilityName.contains('Mushola')) return Icons.mosque;
      if (facilityName.contains('CCTV')) return Icons.videocam;
      if (facilityName.contains('Tunggu')) return Icons.weekend;
      if (facilityName.contains('Ganti')) return Icons.checkroom;
      return Icons.check; // Default icon
    }

    Color getIconColor(String facilityName) {
      if (facilityName.contains('Ukuran')) return Colors.blue;
      if (facilityName.contains('Kapasitas')) return Colors.green;
      if (facilityName.contains('Parkir')) return Colors.orange;
      if (facilityName.contains('Mushola')) return Colors.teal;
      if (facilityName.contains('CCTV')) return Colors.red;
      if (facilityName.contains('Tunggu')) return Colors.purple;
      if (facilityName.contains('Ganti')) return Colors.indigo;
      return Colors.grey; // Default color
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: getIconColor(text).withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              getIcon(text),
              color: getIconColor(text),
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: const Color(0xFF211A2C),
                fontSize: screenWidth * 0.035, // Increased from 0.033
                fontFamily: 'Mulish',
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewItem(String name, String review, int rating, String date) {
    final screenWidth = MediaQuery.of(context).size.width;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              name,
              style: TextStyle(
                fontSize: screenWidth * 0.035, // Increased from 0.028
                fontWeight: FontWeight.w700,
                color: const Color(0xFF211A2C),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              date,
              style: TextStyle(
                fontSize: screenWidth * 0.028, // Increased from 0.023
                color: const Color(0xFF28293F),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          review,
          style: TextStyle(
            fontSize: screenWidth * 0.032, // Increased from 0.028
            color: const Color(0xFF28293F),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: List.generate(5, (index) {
            return Icon(
              index < rating ? Icons.star : Icons.star_border,
              color: Colors.yellow,
              size: 16,
            );
          }),
        ),
      ],
    );
  }

  String _formatReviewDate(String dateString) {
    try {
      if (dateString.isEmpty) {
        return 'Tanggal tidak diketahui';
      }

      final DateTime date = DateTime.parse(dateString);
      final DateTime now = DateTime.now();

      final difference = now.difference(date);

      if (difference.inDays < 1) {
        return 'Hari ini';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} hari yang lalu';
      } else if (difference.inDays < 30) {
        return '${difference.inDays ~/ 7} minggu yang lalu';
      } else if (difference.inDays < 365) {
        return '${difference.inDays ~/ 30} bulan yang lalu';
      } else {
        return '${difference.inDays ~/ 365} tahun yang lalu';
      }
    } catch (e) {
      print('⚠️ Error formatting review date: $e');
      return 'Tanggal tidak diketahui';
    }
  }

  Widget _buildRatingProgressBar() {
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.star, color: Colors.amber, size: 20),
              const SizedBox(width: 8),
              Text(
                'Distribusi Rating',
                style: TextStyle(
                  fontSize: screenWidth * 0.04,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF211A2C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...List.generate(5, (index) {
            final rating = 5 - index; // 5, 4, 3, 2, 1
            final count = _ratingDistribution[rating] ?? 0;
            final percentage =
                _totalReviews > 0 ? (count / _totalReviews) : 0.0;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  // Rating label
                  SizedBox(
                    width: 30,
                    child: Row(
                      children: [
                        Text(
                          '$rating',
                          style: TextStyle(
                            fontSize: screenWidth * 0.032,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF211A2C),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.star,
                          color: Colors.amber,
                          size: 14,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Progress bar
                  Expanded(
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: percentage,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.amber,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Count
                  SizedBox(
                    width: 30,
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: screenWidth * 0.032,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF28293F),
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
