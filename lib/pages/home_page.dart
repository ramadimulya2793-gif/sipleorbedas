import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:carousel_slider/carousel_slider.dart'; // Added
import 'package:cached_network_image/cached_network_image.dart'; // Added
import 'package:intl/intl.dart'; // Added for date formatting
import 'package:url_launcher/url_launcher.dart'; // Added for launching URLs
import '../services/supabase_field_service.dart';
import '../services/event_service.dart'; // Added

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();

  // Static method untuk refresh booking count dari halaman lain
  static Future<void> refreshBookingCount() async {
    await _HomePageState.refreshBookingCount();
  }

  // Static method untuk refresh chat count dari halaman lain
  static Future<void> refreshChatCount() async {
    await _HomePageState.refreshChatCount();
  }
}

class _HomePageState extends State<HomePage> {
  static _HomePageState? _instance;
  int _selectedIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchFocused = false;
  List<Map<String, dynamic>> _searchResults = [];
  final SupabaseFieldService _fieldService = SupabaseFieldService();
  final EventService _eventService = EventService(); // Added
  List<Map<String, dynamic>> _allFields = [];
  List<Map<String, dynamic>> _activeEvents = []; // Added
  bool _isLoading = true;
  String _userName = 'Admin'; // Default value sebelum nama pengguna dimuat
  String? _userPhotoUrl; // URL foto profile user
  int _bookingCount = 0; // Count untuk badge di navbar Pemesanan
  int _chatCount = 0; // Count untuk badge di navbar Chat
  int _currentEventIndex = 0;
  final CarouselSliderController _carouselController =
      CarouselSliderController();

  // Debounce timer for search
  Timer? _searchDebounceTimer;

  @override
  void initState() {
    super.initState();
    _instance = this;
    _loadFields();
    _fetchUserName();
    _loadBookingCount();
    _loadChatCount();
    _loadActiveEvents(); // Added
    _setupSearchListener();
    _startChatListener(); // Start real-time chat listener
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh booking count when page becomes active
    _loadBookingCount();
  }

  Future<void> _loadBookingCount() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        // Hitung booking yang pending, confirmed, dan completed yang belum di-review
        final response = await Supabase.instance.client
            .from('bookings')
            .select('id, status')
            .eq('user_id', user.id)
            .or('status.eq.pending,status.eq.confirmed,status.eq.completed');

        int count = 0;

        for (final booking in response) {
          if (booking['status'] == 'pending' ||
              booking['status'] == 'confirmed') {
            // Booking pending dan confirmed selalu dihitung
            count++;
          } else if (booking['status'] == 'completed') {
            // Untuk booking completed, cek apakah sudah di-review
            final reviewResponse = await Supabase.instance.client
                .from('reviews')
                .select('id')
                .eq('booking_id', booking['id'])
                .eq('user_id', user.id);

            // Jika belum ada review, hitung sebagai notifikasi
            if ((reviewResponse as List).isEmpty) {
              count++;
            }
          }
        }

        setState(() {
          _bookingCount = count;
        });
        print(
            '🔍 Booking count loaded: $_bookingCount (pending + confirmed + completed without review)');
      }
    } catch (e) {
      print('❌ Error loading booking count: $e');
    }
  }

  // Static method untuk refresh booking count dari halaman lain
  static Future<void> refreshBookingCount() async {
    if (_instance != null && _instance!.mounted) {
      await _instance!._loadBookingCount();
      print('✅ Booking count refreshed');
    }
  }

  // Static method untuk refresh user profile dari halaman lain
  static Future<void> refreshUserProfile() async {
    if (_instance != null && _instance!.mounted) {
      await _instance!._fetchUserName();
      print('✅ User profile refreshed');
    }
  }

  // Load chat count (unread messages)
  Future<void> _loadChatCount() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        try {
          final response = await Supabase.instance.client
              .rpc('get_unread_message_count', params: {
            'user_id_param': user.id,
          });

          setState(() {
            _chatCount = response ?? 0;
          });
          print('🔍 Chat count loaded: $_chatCount unread messages');
        } catch (functionError) {
          print('⚠️ Function not found, using direct query: $functionError');
          // Fallback to direct query
          final response = await Supabase.instance.client
              .from('chat_messages')
              .select('id')
              .eq('to_user_id', user.id)
              .eq('is_read', false);

          setState(() {
            _chatCount = (response as List).length;
          });
          print('🔍 Chat count loaded (fallback): $_chatCount unread messages');
        }
      }
    } catch (e) {
      print('❌ Error loading chat count: $e');
    }
  }

  // Static method untuk refresh chat count dari halaman lain
  static Future<void> refreshChatCount() async {
    if (_instance != null && _instance!.mounted) {
      await _instance!._loadChatCount();
      print('✅ Chat count refreshed');
    }
  }

  // Start real-time chat listener
  void _startChatListener() {
    Supabase.instance.client
        .channel('chat_messages')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'chat_messages',
          callback: (payload) {
            print('🔔 New chat message received in home page: $payload');

            // Check if message is from admin to current user
            final fromUserId = payload.newRecord['from_user_id'];
            final toUserId = payload.newRecord['to_user_id'];
            final currentUser = Supabase.instance.client.auth.currentUser;

            if (fromUserId == 'admin' && toUserId == currentUser?.id) {
              // Update chat count immediately for admin messages
              _loadChatCount();
              print('🔔 Admin message received, updating chat count');
            }
          },
        )
        .subscribe();
  }

  Future<void> _fetchUserName() async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user != null) {
      print('🔍 User logged in. User ID: ${user.id}');
      print('🔍 User Email: ${user.email}');

      try {
        // Fetch user profile data including photo
        final response = await Supabase.instance.client
            .from('profiles')
            .select('name, avatar_url')
            .eq('id', user.id)
            .maybeSingle();

        if (response != null) {
          setState(() {
            _userName = response['name'] ?? user.email?.split('@')[0] ?? 'User';
            _userPhotoUrl = response['avatar_url'];
          });
          print('✅ User profile loaded: $_userName, photo: $_userPhotoUrl');
        } else {
          setState(() {
            _userName = user.email?.split('@')[0] ?? 'User';
            _userPhotoUrl = null;
          });
          print('⚠️ No profile found, using default name: $_userName');
        }
      } catch (e) {
        print('❌ Error fetching user profile: $e');
        setState(() {
          _userName = user.email?.split('@')[0] ?? 'User';
          _userPhotoUrl = null;
        });
      }

      try {
        // Coba ambil data dari table profiles
        print('🔍 Mencoba mengambil data dari table profiles...');
        print('🔍 User ID (UUID): ${user.id}');

        final response = await Supabase.instance.client
            .from('profiles')
            .select('name, email')
            .eq('id', user.id)
            .maybeSingle();

        print('🔍 Response dari Supabase: $response');

        if (response != null && response['name'] != null) {
          print('✅ Nama user ditemukan: ${response['name']}');
          setState(() {
            _userName = response['name'] as String;
            _isLoading = false;
          });
          print('✅ User name updated to: $_userName');
        } else {
          print(
              '❌ User tidak ditemukan di table profiles, mencoba cari dengan email...');

          // Fallback: cari dengan email
          final emailResponse = await Supabase.instance.client
              .from('profiles')
              .select('name')
              .eq('email', user.email ?? '')
              .maybeSingle();

          if (emailResponse != null && emailResponse['name'] != null) {
            print('✅ Nama user ditemukan via email: ${emailResponse['name']}');
            setState(() {
              _userName = emailResponse['name'] as String;
              _isLoading = false;
            });
            print('✅ User name updated to: $_userName');
          } else {
            print('❌ User tidak ditemukan di table profiles');
            // Coba ambil dari user metadata
            final userMetadata = user.userMetadata;
            if (userMetadata != null && userMetadata['name'] != null) {
              print('✅ Nama user dari metadata: ${userMetadata['name']}');
              setState(() {
                _userName = userMetadata['name'] as String;
                _isLoading = false;
              });
            } else {
              print('❌ Tidak ada nama di metadata, menggunakan email');
              setState(() {
                _userName = user.email?.split('@')[0] ?? 'User';
                _isLoading = false;
              });
            }
            print('✅ Final user name: $_userName');
          }
        }
      } catch (e) {
        print('❌ Error fetching user name: $e');
        // Fallback ke email username
        final emailUsername = user.email?.split('@')[0] ?? 'User';
        setState(() {
          _userName = emailUsername;
          _isLoading = false;
        });
        print('✅ Fallback user name: $_userName');
      }
    } else {
      print('❌ No user logged in.');
      setState(() {
        _userName = 'User';
        _isLoading = false;
      });
    }
  }

  Future<void> _signOut() async {
    try {
      await Supabase.instance.client.auth.signOut();
      // Setelah logout, arahkan kembali ke halaman login
      Navigator.of(context).pushReplacementNamed('/');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal logout: $e')),
      );
    }
  }

  void _loadFields() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      print('🔄 Loading fields from Supabase...');
      final fields = await _fieldService.getAllFields();
      print('📊 Found ${fields.length} fields from database');

      if (!mounted) return;

      final processedFields = await Future.wait(fields.map((field) async {
        print('🏟️ Processing field: ${field['name']}');
        print('  - image_url: ${field['image_url']}');
        print('  - images: ${field['images']}');

        // Get review count for this field
        int reviewCount = 0;
        double averageRating = 0.0;
        try {
          final reviewsResponse = await Supabase.instance.client
              .from('reviews')
              .select('rating')
              .eq('field_id', field['id']);

          if (reviewsResponse.isNotEmpty) {
            reviewCount = reviewsResponse.length;

            // Calculate average rating
            double totalRating = 0.0;
            for (final review in reviewsResponse) {
              final rating = review['rating'];
              if (rating != null) {
                totalRating += rating is int
                    ? rating.toDouble()
                    : (rating is double ? rating : 0.0);
              }
            }
            averageRating = reviewCount > 0 ? totalRating / reviewCount : 0.0;
          }
        } catch (e) {
          print('⚠️ Error getting reviews for field ${field['id']}: $e');
        }

        double rawPrice = (field['price'] ?? 0).toDouble();
        return {
          'name': field['name'] ?? 'Lapangan ${field['type']}',
          'address': 'Kawasan Sor Si Jalak Harupat',
          'rating': averageRating > 0
              ? averageRating
              : (4.0 + (field['id'].hashCode % 10) / 10),
          'reviews': reviewCount,
          'priceFormatted': 'Rp ${rawPrice.toInt().toString().replaceAllMapped(
                RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                (Match match) => '${match[1]}.',
              )}',
          'image': _getValidImageUrl(field['image_url'], field['images']),
          'id': field['id'],
          'type': field['type'],
          'status': field['status'],
        };
      }));

      if (mounted) {
        setState(() {
          _allFields = processedFields;
          _isLoading = false;
        });
      }

      print('✅ Successfully loaded ${_allFields.length} fields');
    } catch (e) {
      print('❌ Error loading fields: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // New method to load active events
  Future<void> _loadActiveEvents() async {
    if (!mounted) return;
    try {
      print('🔄 Loading active events from Supabase...');
      final events = await _eventService.getActiveEvents();
      print('📊 Found ${events.length} active events from database');
      if (mounted) {
        setState(() {
          _activeEvents = events;
        });
      }
      print('✅ Successfully loaded ${_activeEvents.length} active events');
    } catch (e) {
      print('❌ Error loading active events: $e');
    }
  }

  void _setupSearchListener() {
    _searchFocusNode.addListener(() {
      if (!_searchFocusNode.hasFocus && mounted) {
        setState(() {
          _isSearchFocused = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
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

  void _performSearch(String query) {
    // Cancel previous debounce timer
    _searchDebounceTimer?.cancel();

    // Set new debounce timer
    _searchDebounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;

      if (query.isEmpty) {
        setState(() {
          _searchResults = [];
        });
        return;
      }

      setState(() {
        _searchResults = _allFields.where((field) {
          return field['name']
                  .toString()
                  .toLowerCase()
                  .contains(query.toLowerCase()) ||
              field['address']
                  .toString()
                  .toLowerCase()
                  .contains(query.toLowerCase()) ||
              field['type']
                  .toString()
                  .toLowerCase()
                  .contains(query.toLowerCase());
        }).toList();
      });
    });
  }

  void _onNavTap(int index) {
    if (!mounted) return;

    setState(() {
      _selectedIndex = index;
    });

    // Navigasi ke search page ketika tab "Lapangan" diklik
    if (index == 1) {
      Navigator.pushNamed(
        context,
        '/cari-lapangan',
        arguments: '',
      );
    }

    // Navigasi ke booking history ketika tab "Pemesanan" diklik
    if (index == 2) {
      Navigator.pushNamed(context, '/booking-history');
    }

    // Navigasi ke chat page ketika tab "Chat" diklik
    if (index == 3) {
      Navigator.pushNamed(context, '/chat');
    }

    // Navigasi ke profile page ketika tab "Profil" diklik
    if (index == 4) {
      Navigator.pushNamed(context, '/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      bottomNavigationBar: _BottomNavBar(
        selectedIndex: _selectedIndex,
        onTap: _onNavTap,
        bookingCount: _bookingCount,
        chatCount: _chatCount,
      ),
      body: SafeArea(
        child: GestureDetector(
          onTap: () {
            // Tutup search dropdown ketika klik di luar
            if (_isSearchFocused) {
              setState(() {
                _isSearchFocused = false;
              });
              _searchFocusNode.unfocus();
            }
          },
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Black Card
                Builder(
                  builder: (context) {
                    final width = MediaQuery.of(context).size.width;
                    return Stack(
                      children: [
                        Container(
                          width: width,
                          decoration: const BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.only(
                              bottomLeft: Radius.circular(40),
                              bottomRight: Radius.circular(40),
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(0, 24, 0, 40),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        color: _userPhotoUrl != null
                                            ? Colors.transparent
                                            : const Color(0xFFB3E0FF),
                                        shape: BoxShape.circle,
                                        border: _userPhotoUrl != null
                                            ? Border.all(
                                                color: Colors.white, width: 2)
                                            : null,
                                      ),
                                      child: ClipOval(
                                        child: _userPhotoUrl != null
                                            ? Image.network(
                                                _userPhotoUrl!,
                                                fit: BoxFit.cover,
                                                errorBuilder: (context, error,
                                                    stackTrace) {
                                                  return Container(
                                                    color:
                                                        const Color(0xFFB3E0FF),
                                                    child: const Icon(
                                                      Icons.person,
                                                      color: Colors.white,
                                                      size: 30,
                                                    ),
                                                  );
                                                },
                                              )
                                            : Container(
                                                color: Colors.transparent,
                                                child: const Icon(
                                                  Icons.person,
                                                  color: Colors.white,
                                                  size: 30,
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Halo, $_userName',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 20,
                                                fontWeight: FontWeight.w600,
                                                fontFamily: 'Mulish',
                                              ),
                                            ),
                                            // Debug text untuk cek nilai _userName
                                            const SizedBox(height: 2),
                                            const Text(
                                              'Selamat datang di Sipelor Bedas',
                                              style: TextStyle(
                                                color: Colors.white70,
                                                fontSize: 14,
                                                fontFamily: 'Mulish',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color:
                                                Colors.white.withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                          ),
                                          child: const Icon(
                                              Icons.notifications_none,
                                              color: Colors.white,
                                              size: 28),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 20),
                                child: Text(
                                  'Fine Your Venue \nIn Here ?',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    fontFamily: 'Mulish',
                                    height: 1.1,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                child: Stack(
                                  children: [
                                    Container(
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        children: [
                                          const SizedBox(width: 16),
                                          const Icon(Icons.search,
                                              color: Colors.black38, size: 26),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: TextField(
                                              controller: _searchController,
                                              focusNode: _searchFocusNode,
                                              decoration: const InputDecoration(
                                                border: InputBorder.none,
                                                hintText: 'Cari Lapangan.....',
                                                hintStyle: TextStyle(
                                                  color: Colors.black38,
                                                  fontSize: 16,
                                                  fontFamily: 'Mulish',
                                                  fontWeight: FontWeight.w400,
                                                ),
                                              ),
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontFamily: 'Mulish',
                                              ),
                                              onChanged: _performSearch,
                                              onTap: () {
                                                setState(() {
                                                  _isSearchFocused = true;
                                                });
                                              },
                                              onSubmitted: (query) {
                                                if (query.isNotEmpty) {
                                                  Navigator.pushNamed(
                                                    context,
                                                    '/cari-lapangan',
                                                    arguments: query,
                                                  );
                                                } else {
                                                  // Jika search kosong, tampilkan semua lapangan
                                                  Navigator.pushNamed(
                                                    context,
                                                    '/cari-lapangan',
                                                    arguments: '',
                                                  );
                                                }
                                              },
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.mic_none,
                                                color: Colors.black38,
                                                size: 26),
                                            onPressed: () {},
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Dropdown hasil pencarian
                                    if (_isSearchFocused &&
                                        _searchResults.isNotEmpty)
                                      Positioned(
                                        top: 48,
                                        left: 0,
                                        right: 0,
                                        child: Container(
                                          constraints: const BoxConstraints(
                                            maxHeight: 300,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withOpacity(0.1),
                                                blurRadius: 8,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: Column(
                                            children: [
                                              Expanded(
                                                child: ListView.builder(
                                                  shrinkWrap: true,
                                                  itemCount:
                                                      _searchResults.length,
                                                  itemBuilder:
                                                      (context, index) {
                                                    final field =
                                                        _searchResults[index];
                                                    return InkWell(
                                                      onTap: () {
                                                        Navigator.pushNamed(
                                                          context,
                                                          '/detail-lapangan',
                                                          arguments: field,
                                                        );
                                                        setState(() {
                                                          _isSearchFocused =
                                                              false;
                                                          _searchController
                                                              .clear();
                                                          _searchResults = [];
                                                        });
                                                      },
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .all(12),
                                                        decoration:
                                                            BoxDecoration(
                                                          border: Border(
                                                            bottom: BorderSide(
                                                              color: Colors
                                                                  .grey[200]!,
                                                              width: 0.5,
                                                            ),
                                                          ),
                                                        ),
                                                        child: Row(
                                                          children: [
                                                            ClipRRect(
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                          6),
                                                              child: field[
                                                                          'image']
                                                                      .startsWith(
                                                                          'http')
                                                                  ? Image
                                                                      .network(
                                                                      field[
                                                                          'image'],
                                                                      width: 50,
                                                                      height:
                                                                          50,
                                                                      fit: BoxFit
                                                                          .cover,
                                                                      errorBuilder: (context,
                                                                          error,
                                                                          stackTrace) {
                                                                        return Container(
                                                                          width:
                                                                              50,
                                                                          height:
                                                                              50,
                                                                          decoration:
                                                                              BoxDecoration(
                                                                            color:
                                                                                Colors.grey.shade300,
                                                                            borderRadius:
                                                                                BorderRadius.circular(6),
                                                                          ),
                                                                          child:
                                                                              const Icon(
                                                                            Icons.image,
                                                                            color:
                                                                                Colors.grey,
                                                                            size:
                                                                                24,
                                                                          ),
                                                                        );
                                                                      },
                                                                    )
                                                                  : Image.asset(
                                                                      field[
                                                                          'image'],
                                                                      width: 50,
                                                                      height:
                                                                          50,
                                                                      fit: BoxFit
                                                                          .cover,
                                                                      errorBuilder: (context,
                                                                          error,
                                                                          stackTrace) {
                                                                        return Container(
                                                                          width:
                                                                              50,
                                                                          height:
                                                                              50,
                                                                          decoration:
                                                                              BoxDecoration(
                                                                            color:
                                                                                Colors.grey.shade300,
                                                                            borderRadius:
                                                                                BorderRadius.circular(6),
                                                                          ),
                                                                          child:
                                                                              const Icon(
                                                                            Icons.image,
                                                                            color:
                                                                                Colors.grey,
                                                                            size:
                                                                                24,
                                                                          ),
                                                                        );
                                                                      },
                                                                    ),
                                                            ),
                                                            const SizedBox(
                                                                width: 12),
                                                            Expanded(
                                                              child: Column(
                                                                crossAxisAlignment:
                                                                    CrossAxisAlignment
                                                                        .start,
                                                                children: [
                                                                  Text(
                                                                    field[
                                                                        'name'],
                                                                    style:
                                                                        const TextStyle(
                                                                      fontSize:
                                                                          14,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .bold,
                                                                    ),
                                                                    maxLines: 1,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis,
                                                                  ),
                                                                  const SizedBox(
                                                                      height:
                                                                          2),
                                                                  Text(
                                                                    field[
                                                                        'address'],
                                                                    style:
                                                                        TextStyle(
                                                                      fontSize:
                                                                          12,
                                                                      color: Colors
                                                                              .grey[
                                                                          600],
                                                                    ),
                                                                    maxLines: 1,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis,
                                                                  ),
                                                                  const SizedBox(
                                                                      height:
                                                                          2),
                                                                  Row(
                                                                    children: [
                                                                      const Icon(
                                                                        Icons
                                                                            .star,
                                                                        color: Colors
                                                                            .yellow,
                                                                        size:
                                                                            12,
                                                                      ),
                                                                      const SizedBox(
                                                                          width:
                                                                              2),
                                                                      Text(
                                                                        '${field['rating']} (${field['reviews']})',
                                                                        style:
                                                                            const TextStyle(
                                                                          fontSize:
                                                                              11,
                                                                          fontWeight:
                                                                              FontWeight.w500,
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                            Text(
                                                              field['priceFormatted'] ??
                                                                  'Rp 0',
                                                              style:
                                                                  const TextStyle(
                                                                fontSize: 14,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color: Color
                                                                    .fromARGB(
                                                                        255,
                                                                        9,
                                                                        255,
                                                                        0),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ),
                                              Padding(
                                                padding:
                                                    const EdgeInsets.all(12),
                                                child: ElevatedButton(
                                                  onPressed: () {
                                                    Navigator.pushNamed(
                                                      context,
                                                      '/cari-lapangan',
                                                      arguments:
                                                          _searchController
                                                              .text,
                                                    );
                                                    setState(() {
                                                      _isSearchFocused = false;
                                                      _searchController.clear();
                                                      _searchResults = [];
                                                    });
                                                  },
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        const Color.fromARGB(
                                                            255, 9, 255, 0),
                                                    foregroundColor:
                                                        Colors.white,
                                                    shape:
                                                        RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              20),
                                                    ),
                                                  ),
                                                  child:
                                                      const Text('Lihat Semua'),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),

                // Kategori Grid
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kategori',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Mulish',
                        ),
                      ),
                      SizedBox(height: 16),
                      _KategoriGrid(),
                    ],
                  ),
                ),

                // Event Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Event',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Mulish',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _activeEvents.isEmpty
                          ? Container(
                              height: 200,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Text(
                                  'Tidak ada event aktif saat ini.',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            )
                          : Column(
                              children: [
                                CarouselSlider.builder(
                                  carouselController: _carouselController,
                                  options: CarouselOptions(
                                    height: 200,
                                    autoPlay: true,
                                    enlargeCenterPage: true,
                                    aspectRatio: 16 / 9,
                                    viewportFraction: 1,
                                    onPageChanged: (index, reason) {
                                      setState(() {
                                        _currentEventIndex = index;
                                      });
                                    },
                                  ),
                                  itemCount: _activeEvents.length,
                                  itemBuilder: (context, index, realIndex) {
                                    final event = _activeEvents[index];
                                    return GestureDetector(
                                      onTap: () {
                                        // Handle tap on event, e.g., navigate to event detail page
                                        // Navigator.pushNamed(context, '/event-detail', arguments: event);
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                                'Event: ${event['title']}'),
                                          ),
                                        );
                                      },
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          color: Colors.grey,
                                        ),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              child: CachedNetworkImage(
                                                imageUrl:
                                                    event['image_url'] ?? '',
                                                fit: BoxFit.cover,
                                                placeholder: (context, url) =>
                                                    const Center(
                                                        child:
                                                            CircularProgressIndicator()),
                                                errorWidget: (context, url,
                                                        error) =>
                                                    Image.asset(
                                                        'assets/images/gdindoor.jpg',
                                                        fit: BoxFit
                                                            .cover), // Fallback to local asset
                                              ),
                                            ),
                                            Positioned(
                                              bottom: 16,
                                              left: 16,
                                              right: 16,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: Colors.black
                                                      .withOpacity(0.5),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      event['title'],
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 18,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    if (event['description'] !=
                                                            null &&
                                                        event['description']
                                                            .isNotEmpty)
                                                      Text(
                                                        event['description'],
                                                        style: const TextStyle(
                                                          color: Colors.white70,
                                                          fontSize: 12,
                                                        ),
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    // Add button to launch URL if event_url is present
                                                    if (event['event_url'] !=
                                                            null &&
                                                        event['event_url']
                                                            .isNotEmpty)
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .only(top: 8.0),
                                                        child: ElevatedButton(
                                                          onPressed: () async {
                                                            String url = event[
                                                                    'event_url'] ??
                                                                '';
                                                            if (url.isNotEmpty &&
                                                                !url.startsWith(
                                                                    'http://') &&
                                                                !url.startsWith(
                                                                    'https://')) {
                                                              url =
                                                                  'https://$url';
                                                            }
                                                            print(
                                                                'Attempting to launch URL: $url'); // Debug print
                                                            if (await canLaunchUrl(
                                                                Uri.parse(
                                                                    url))) {
                                                              await launchUrl(
                                                                  Uri.parse(
                                                                      url));
                                                            } else {
                                                              ScaffoldMessenger
                                                                      .of(context)
                                                                  .showSnackBar(
                                                                SnackBar(
                                                                    content: Text(
                                                                        'Could not launch $url')),
                                                              );
                                                            }
                                                          },
                                                          style: ElevatedButton
                                                              .styleFrom(
                                                            backgroundColor:
                                                                const Color
                                                                    .fromARGB(
                                                                    255,
                                                                    9,
                                                                    255,
                                                                    0),
                                                            foregroundColor:
                                                                Colors.white,
                                                            shape:
                                                                RoundedRectangleBorder(
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                          8),
                                                            ),
                                                          ),
                                                          child: const Text(
                                                              'Lihat Detail Event'),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: _activeEvents
                                      .asMap()
                                      .entries
                                      .map((entry) {
                                    return GestureDetector(
                                      onTap: () => _carouselController
                                          .animateToPage(entry.key),
                                      child: Container(
                                        width: 8.0,
                                        height: 8.0,
                                        margin: const EdgeInsets.symmetric(
                                            vertical: 8.0, horizontal: 4.0),
                                        decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color:
                                                (Theme.of(context).brightness ==
                                                            Brightness.dark
                                                        ? Colors.white
                                                        : Colors.black)
                                                    .withOpacity(
                                                        _currentEventIndex ==
                                                                entry.key
                                                            ? 0.9
                                                            : 0.4)),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                    ],
                  ),
                ),

                // Rekomendasi Section
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Rekomendasi',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Mulish',
                        ),
                      ),
                      const SizedBox(height: 16),
                      _isLoading
                          ? Container(
                              height: 200,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Center(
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
                              ),
                            )
                          : _allFields.isEmpty
                              ? Container(
                                  height: 200,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.1),
                                        blurRadius: 8,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.sports_soccer,
                                          size: 64,
                                          color: Colors.grey,
                                        ),
                                        SizedBox(height: 16),
                                        Text(
                                          'Belum ada lapangan tersedia',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'Admin akan menambahkan lapangan segera',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${_allFields.length} lapangan tersedia',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey[600],
                                            fontFamily: 'Mulish',
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: _loadFields,
                                          icon: const Icon(Icons.refresh),
                                          tooltip: 'Refresh',
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      height: 280,
                                      child: ListView.builder(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: _allFields.length,
                                        itemBuilder: (context, index) {
                                          final field = _allFields[index];
                                          return Padding(
                                            padding: EdgeInsets.only(
                                              right:
                                                  index < _allFields.length - 1
                                                      ? 16
                                                      : 0,
                                            ),
                                            child: _RekomendasiCard(
                                              title: field['name'],
                                              address: field['address'],
                                              price: field['priceFormatted'] ??
                                                  'Rp 0',
                                              rating:
                                                  field['rating'].toString(),
                                              reviews:
                                                  field['reviews'].toString(),
                                              imageAsset: field['image'],
                                              status: field['status'],
                                              id: field['id'], // Add field ID
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KategoriGrid extends StatelessWidget {
  final List<_KategoriItem> kategori = const [
    _KategoriItem(
        label: 'Venue SJH',
        icon: Icons.stadium,
        color: Colors.green,
        route: '/venue-sjh'),
    _KategoriItem(
        label: 'Bupati Cup',
        icon: Icons.emoji_events,
        color: Colors.orange,
        route: '/bupati-cup'),
    _KategoriItem(
        label: 'Multi Event',
        icon: Icons.event,
        color: Colors.blue,
        route: '/multi-event'),
    _KategoriItem(
        label: 'Tiket',
        icon: Icons.confirmation_num,
        color: Colors.purple,
        route: '/tiket'),
    _KategoriItem(
        label: 'Moment',
        icon: Icons.camera_alt,
        color: Colors.pink,
        route: '/moment'),
    _KategoriItem(
        label: 'Kegiatan',
        icon: Icons.sports_soccer,
        color: Colors.teal,
        route: '/kegiatan'),
    _KategoriItem(
        label: 'Festival',
        icon: Icons.festival,
        color: Colors.red,
        route: '/festival'),
    _KategoriItem(
        label: 'Lainnya',
        icon: Icons.more_horiz,
        color: Colors.grey,
        route: '/lainnya'),
  ];

  const _KategoriGrid();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final itemSize = (width - 150) / 4;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 20,
        childAspectRatio: 0.80,
      ),
      itemCount: kategori.length,
      itemBuilder: (context, i) {
        final item = kategori[i];
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            Navigator.pushNamed(context, item.route);
          },
          child: Column(
            children: [
              Container(
                width: itemSize,
                height: itemSize,
                decoration: BoxDecoration(
                  color: item.color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(item.icon, color: item.color, size: itemSize * 0.5),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: itemSize,
                child: Text(
                  item.label,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Mulish',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _KategoriItem {
  final String label;
  final IconData icon;
  final Color color;
  final String route;
  const _KategoriItem({
    required this.label,
    required this.icon,
    required this.color,
    required this.route,
  });
}

class _RekomendasiCard extends StatelessWidget {
  final String title;
  final String address;
  final dynamic price; // Changed from String to dynamic
  final String rating;
  final String reviews;
  final String imageAsset;
  final String? status;
  final String? id; // Add field ID

  const _RekomendasiCard({
    required this.title,
    required this.address,
    required this.price,
    required this.rating,
    required this.reviews,
    required this.imageAsset,
    this.status,
    this.id, // Add field ID parameter
  });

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
            'id': id, // Add field ID to arguments
          },
        );
      },
      child: Container(
        width: 200,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                  child: imageAsset.startsWith('http')
                      ? Image.network(
                          imageAsset,
                          width: double.infinity,
                          height: 120,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: double.infinity,
                              height: 120,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade300,
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                ),
                              ),
                              child: const Icon(
                                Icons.image,
                                color: Colors.grey,
                                size: 40,
                              ),
                            );
                          },
                        )
                      : Image.asset(
                          imageAsset,
                          width: double.infinity,
                          height: 120,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: double.infinity,
                              height: 120,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade300,
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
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
                ),
                if (status != null)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: status == 'Available'
                            ? Colors.green.withOpacity(0.9)
                            : status == 'Maintenance'
                                ? Colors.orange.withOpacity(0.9)
                                : Colors.red.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        status!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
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
                      fontSize: 12,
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
                          fontSize: 12,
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
                          text: price is String ? price : price.toString(),
                          style: const TextStyle(
                            color: Color(0xFF211A2C),
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Mulish',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onTap;
  final int bookingCount;
  final int chatCount;
  const _BottomNavBar({
    required this.selectedIndex,
    required this.onTap,
    required this.bookingCount,
    required this.chatCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 90, // Dinaikkan dari 80 menjadi 120
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, -3),
            spreadRadius: 0,
          ),
        ],
        border: Border(
          top: BorderSide(
            color: const Color(0xFF4CAF50).withOpacity(0.2),
            width: 1,
          ),
        ),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _SpotlightNavItem(
                  icon: Icons.home_rounded,
                  label: 'Beranda',
                  active: selectedIndex == 0,
                  onTap: () => onTap(0),
                ),
                _SpotlightNavItem(
                  icon: Icons.sports_soccer_rounded,
                  label: 'Lapangan',
                  active: selectedIndex == 1,
                  onTap: () => onTap(1),
                ),
                _SpotlightNavItem(
                  icon: Icons.receipt_long_rounded,
                  label: 'Pemesanan',
                  active: selectedIndex == 2,
                  onTap: () => onTap(2),
                  showBadge: bookingCount > 0,
                  badgeCount: bookingCount,
                ),
                _SpotlightNavItem(
                  icon: Icons.chat_rounded,
                  label: 'Chat',
                  active: selectedIndex == 3,
                  onTap: () => onTap(3),
                  showBadge: chatCount > 0,
                  badgeCount: chatCount,
                ),
                _SpotlightNavItem(
                  icon: Icons.person_rounded,
                  label: 'Profil',
                  active: selectedIndex == 4,
                  onTap: () => onTap(4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotlightNavItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;
  final bool showBadge;
  final int badgeCount;

  const _SpotlightNavItem({
    required this.icon,
    required this.label,
    this.active = false,
    this.onTap,
    this.showBadge = false,
    this.badgeCount = 0,
  });

  @override
  State<_SpotlightNavItem> createState() => _SpotlightNavItemState();
}

class _SpotlightNavItemState extends State<_SpotlightNavItem>
    with TickerProviderStateMixin {
  late AnimationController _spotlightController;
  late AnimationController _pulseController;
  late AnimationController _scaleController;
  late AnimationController _badgePulseController;

  late Animation<double> _spotlightAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _badgePulseAnimation;
  late Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();

    _spotlightController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _badgePulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _spotlightAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _spotlightController,
      curve: Curves.elasticOut,
    ));

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.15,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.9,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.easeInOut,
    ));

    _badgePulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _badgePulseController,
      curve: Curves.easeInOut,
    ));

    _colorAnimation = ColorTween(
      begin: Colors.white.withOpacity(0.6),
      end: const Color.fromARGB(255, 255, 255, 255),
    ).animate(CurvedAnimation(
      parent: _spotlightController,
      curve: Curves.easeInOut,
    ));

    // Delay initialization to avoid assertion error
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.active) {
        _spotlightController.forward();
        _pulseController.repeat(reverse: true);
      }
      // Start badge pulse animation if badge is shown
      if (mounted && widget.showBadge && widget.badgeCount > 0) {
        _badgePulseController.repeat(reverse: true);
      }
    });
  }

  @override
  void didUpdateWidget(_SpotlightNavItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) {
      if (widget.active) {
        if (mounted) {
          _spotlightController.forward();
          _pulseController.repeat(reverse: true);
        }
      } else {
        if (mounted) {
          _spotlightController.reverse();
          _pulseController.stop();
        }
      }
    }

    // Update badge pulse animation
    if (widget.showBadge != oldWidget.showBadge ||
        widget.badgeCount != oldWidget.badgeCount) {
      if (widget.showBadge && widget.badgeCount > 0) {
        if (mounted) {
          _badgePulseController.repeat(reverse: true);
        }
      } else {
        if (mounted) {
          _badgePulseController.stop();
        }
      }
    }
  }

  @override
  void dispose() {
    _spotlightController.dispose();
    _pulseController.dispose();
    _scaleController.dispose();
    _badgePulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) {
        if (mounted) _scaleController.forward();
      },
      onTapUp: (_) {
        if (mounted) _scaleController.reverse();
      },
      onTapCancel: () {
        if (mounted) _scaleController.reverse();
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _spotlightController,
          _pulseController,
          _scaleController,
          _badgePulseController,
        ]),
        builder: (context, child) {
          // Add safety checks for animation values
          final spotlightValue = _spotlightAnimation.value.isFinite
              ? _spotlightAnimation.value.clamp(0.0, 1.0)
              : 0.0;
          final pulseValue = _pulseAnimation.value.isFinite
              ? _pulseAnimation.value.clamp(0.8, 1.2)
              : 1.0;
          final scaleValue = _scaleAnimation.value.isFinite
              ? _scaleAnimation.value.clamp(0.8, 1.1)
              : 1.0;
          final badgePulseValue = _badgePulseAnimation.value.isFinite
              ? _badgePulseAnimation.value.clamp(0.8, 1.3)
              : 1.0;

          return Transform.scale(
            scale: scaleValue,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 4), // Ukuran tetap
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    children: [
                      // Spotlight background effect with circle blur
                      if (widget.active)
                        SizedBox(
                          width: 50, // Ukuran tetap
                          height: 50, // Ukuran tetap
                          child: ClipOval(
                            child: BackdropFilter(
                              filter: ImageFilter.blur(
                                sigmaX: 15 * spotlightValue,
                                sigmaY: 15 * spotlightValue,
                              ),
                              child: Container(
                                width: 50, // Ukuran tetap
                                height: 50, // Ukuran tetap
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      const Color(0xFF4CAF50)
                                          .withOpacity(spotlightValue * 0.9),
                                      const Color(0xFF4CAF50)
                                          .withOpacity(spotlightValue * 0.6),
                                      const Color(0xFF4CAF50)
                                          .withOpacity(spotlightValue * 0.3),
                                      Colors.transparent,
                                    ],
                                    stops: const [0.0, 0.4, 0.7, 1.0],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                      // Icon container with circle glow effect
                      Container(
                        width: 50, // Ukuran tetap
                        height: 50, // Ukuran tetap
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.active
                              ? Colors.white.withOpacity(0.95)
                              : Colors.white.withOpacity(0.9),
                          boxShadow: widget.active
                              ? [
                                  BoxShadow(
                                    color:
                                        const Color.fromARGB(255, 102, 255, 0)
                                            .withOpacity(0.8),
                                    blurRadius: 25 * spotlightValue,
                                    spreadRadius: 5 * spotlightValue,
                                  ),
                                  BoxShadow(
                                    color: const Color.fromARGB(255, 0, 255, 0)
                                        .withOpacity(0.4),
                                    blurRadius: 15 * spotlightValue,
                                    spreadRadius: 2 * spotlightValue,
                                  ),
                                ]
                              : [
                                  BoxShadow(
                                    color: const Color.fromARGB(255, 0, 255, 0)
                                        .withOpacity(0.3),
                                    blurRadius: 8,
                                    spreadRadius: 1,
                                  ),
                                ],
                        ),
                        child: Transform.scale(
                          scale: widget.active ? pulseValue : 1.0,
                          child: Icon(
                            widget.icon,
                            color: widget.active
                                ? const Color(0xFF4CAF50)
                                : const Color.fromARGB(255, 0, 0, 0),
                            size: 24, // Ukuran tetap
                          ),
                        ),
                      ),
                      // Simple badge indicator without container
                      if (widget.showBadge && widget.badgeCount > 0)
                        Positioned(
                          right: 4, // Ukuran tetap
                          top: 4, // Ukuran tetap
                          child: Transform.scale(
                            scale: badgePulseValue,
                            child: Container(
                              width: widget.badgeCount > 9
                                  ? 16
                                  : 14, // Ukuran tetap
                              height: widget.badgeCount > 9
                                  ? 16
                                  : 14, // Ukuran tetap
                              decoration: const BoxDecoration(
                                color: Color.fromARGB(255, 194, 13, 0),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  widget.badgeCount > 99
                                      ? '+99'
                                      : widget.badgeCount.toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 8, // Ukuran tetap
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4), // Ukuran tetap
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 300),
                    style: TextStyle(
                      color: widget.active
                          ? const Color(0xFF4CAF50)
                          : Colors.black.withOpacity(0.7),
                      fontSize: 10, // Ukuran tetap
                      fontWeight:
                          widget.active ? FontWeight.w600 : FontWeight.w500,
                    ),
                    child: Text(widget.label),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
