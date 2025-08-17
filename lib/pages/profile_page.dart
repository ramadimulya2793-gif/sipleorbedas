import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../services/supabase_auth_service.dart';
import '../services/supabase_user_service.dart';
import 'home_page_refresh.dart';
import '../providers/user_profile_provider.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final SupabaseAuthService _authService = SupabaseAuthService();
  final SupabaseUserService _userService = SupabaseUserService();
  final ImagePicker _picker = ImagePicker();

  Map<String, dynamic> _userProfile = {};
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isUploadingPhoto = false;

  // Controllers for editing
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  String? _selectedImagePath;
  String? _currentPhotoUrl;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();

    // Tambahkan listener untuk refresh profile saat halaman kembali aktif
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ModalRoute.of(context)?.addScopedWillPopCallback(() async {
        await _loadUserProfile();
        return true;
      });
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        print('❌ Error: No authenticated user found in _loadUserProfile');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      print('🔍 Loading profile for user: ${user.id}');
      print('📧 User email: ${user.email}');

      // Load profile data from profiles table
      final profileData = await _userService.getUserProfile(user.id);

      print('📋 Raw profile data: $profileData');
      print('📊 Profile data is empty: ${profileData.isEmpty}');

      // Ensure we have valid data
      final validProfileData = profileData.isNotEmpty
          ? profileData
          : {
              'id': user.id,
              'name': user.email?.split('@')[0] ?? 'User',
              'email': user.email ?? '',
              'phone': '',
              'avatar_url': null,
            };

      print('✅ Valid profile data: $validProfileData');

      setState(() {
        _userProfile = validProfileData;
        _nameController.text = validProfileData['name'] ?? '';
        _emailController.text = validProfileData['email'] ?? user.email ?? '';
        _phoneController.text = validProfileData['phone'] ?? '';
        _addressController.text = validProfileData['address'] ?? '';
        _currentPhotoUrl = validProfileData['avatar_url'];
        _isLoading = false;
      });

      print('✅ Profile loaded successfully: $validProfileData');
      print('📝 Controller values:');
      print('  - Name: ${_nameController.text}');
      print('  - Email: ${_emailController.text}');
      print('  - Phone: ${_phoneController.text}');
      print('  - Address: ${_addressController.text}');
    } catch (e) {
      print('❌ Error loading user profile: $e');
      print('🔍 Error type: ${e.runtimeType}');
      print('🔍 Error details: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      setState(() {
        _isUploadingPhoto = true;
      });

      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );

      if (image != null) {
        setState(() {
          _selectedImagePath = image.path;
        });

        // Upload image to Supabase Storage
        await _uploadProfilePhoto(image.path);
      }
    } catch (e) {
      print('❌ Error picking image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memilih foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isUploadingPhoto = false;
      });
    }
  }

  Future<void> _uploadProfilePhoto(String imagePath) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      // For Flutter Web, use XFile bytes instead of File
      Uint8List? fileBytes;
      String fileName =
          'profile_${user.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';

      if (kIsWeb) {
        // Use the provided imagePath directly for web
        final XFile xfile = XFile(imagePath);
        fileBytes = await xfile.readAsBytes();
      } else {
        // For mobile platforms, use File
        final file = File(imagePath);
        fileBytes = await file.readAsBytes();
      }

      if (fileBytes == null) {
        throw Exception('File bytes are null');
      }

      // Upload to Supabase Storage
      final response = await Supabase.instance.client.storage
          .from('avatars')
          .uploadBinary(fileName, fileBytes);

      // Get public URL
      final imageUrl = Supabase.instance.client.storage
          .from('avatars')
          .getPublicUrl(fileName);

      // Update profile with new photo URL
      await _userService.updateUserProfile(user.id, {
        'avatar_url': imageUrl,
      });

      // Force reload profile data immediately
      await _loadUserProfile();

      // Also update the provider for global state
      if (mounted) {
        final provider =
            Provider.of<UserProfileProvider>(context, listen: false);
        provider.setAvatarUrl(imageUrl);
      }

      setState(() {
        // Tambahkan timestamp query parameter untuk memaksa reload gambar terbaru
        _currentPhotoUrl =
            imageUrl + '?t=' + DateTime.now().millisecondsSinceEpoch.toString();
        _selectedImagePath = null;
      });

      // Refresh foto profile di home page dengan event
      try {
        await HomePageRefreshHelper.refreshUserProfile(context);
        print('✅ Memanggil refresh user profile di home page');
      } catch (e) {
        print('⚠️ Error refreshing home page: $e');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto profile berhasil diubah'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('❌ Error uploading profile photo: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengupload foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _saveProfile() async {
    try {
      print('🚀 Starting _saveProfile method');

      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        print('❌ No authenticated user found');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tidak ada user yang terautentikasi'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Validasi input dengan ketat
      final name = _nameController.text.trim();
      final email = _emailController.text.trim();
      final phone = _phoneController.text.trim();
      final address = _addressController.text.trim();

      // Validasi nama
      if (name.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nama tidak boleh kosong'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (name.length < 2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nama minimal 2 karakter'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Validasi email
      if (email.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Email tidak boleh kosong'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
      if (!emailRegex.hasMatch(email)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Format email tidak valid'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Validasi nomor telepon
      if (phone.isNotEmpty) {
        final phoneRegex = RegExp(r'^[0-9+\-\s()]+$');
        if (!phoneRegex.hasMatch(phone)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Format nomor telepon tidak valid'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        if (phone.length < 10) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Nomor telepon minimal 10 digit'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }

      // Validasi alamat
      if (address.length > 500) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alamat terlalu panjang (max 500 karakter)'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final updatedData = {
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'updated_at': DateTime.now().toIso8601String(),
      };

      // Tampilkan loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      final success =
          await _userService.updateUserProfile(user.id, updatedData);

      // Tutup loading
      if (mounted) Navigator.pop(context);

      if (success) {
        setState(() {
          _isEditing = false;
          _userProfile = {..._userProfile, ...updatedData};
        });

        await _loadUserProfile();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile berhasil diperbarui'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal menyimpan profile. Silakan coba lagi.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan profile: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _signOut() async {
    try {
      await _authService.signOut();
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/login');
      }
    } catch (e) {
      print('❌ Error signing out: $e');
    }
  }

  void _showImagePickerDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Pilih Foto Profile',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.blue),
              title: const Text('Kamera'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.green),
              title: const Text('Galeri'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Colors.black,
              ),
            )
          : SafeArea(
              child: Column(
                children: [
                  // Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () =>
                              Navigator.pushReplacementNamed(context, '/home'),
                          child: const Icon(
                            Icons.arrow_back,
                            color: Colors.black,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Text(
                          'Profile',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        const Spacer(),
                        if (_isEditing)
                          TextButton(
                            onPressed: _saveProfile,
                            child: const Text(
                              'Simpan',
                              style: TextStyle(
                                color: Colors.blue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        else
                          IconButton(
                            onPressed: () {
                              setState(() {
                                _isEditing = true;
                              });
                            },
                            icon: const Icon(
                              Icons.edit,
                              color: Colors.black,
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Profile Content
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          // Profile Photo Section
                          Container(
                            padding: const EdgeInsets.all(30),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                // Profile Photo
                                Stack(
                                  children: [
                                    Container(
                                      width: 120,
                                      height: 120,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.grey[300]!,
                                          width: 3,
                                        ),
                                      ),
                                      child: ClipOval(
                                        child: _isUploadingPhoto
                                            ? const Center(
                                                child:
                                                    CircularProgressIndicator(),
                                              )
                                            : _currentPhotoUrl != null &&
                                                    _currentPhotoUrl!.isNotEmpty
                                                ? Image.network(
                                                    _currentPhotoUrl!,
                                                    fit: BoxFit.cover,
                                                    key: ValueKey(
                                                        _currentPhotoUrl),
                                                    errorBuilder: (context,
                                                            error,
                                                            stackTrace) =>
                                                        _buildDefaultAvatar(),
                                                  )
                                                : _selectedImagePath != null &&
                                                        _selectedImagePath!
                                                            .isNotEmpty
                                                    ? Image.network(
                                                        _selectedImagePath!,
                                                        fit: BoxFit.cover,
                                                      )
                                                    : _buildDefaultAvatar(),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: GestureDetector(
                                        onTap: _showImagePickerDialog,
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.blue,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.camera_alt,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  _userProfile['name'] ?? 'User',
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _userProfile['email'] ?? 'user@example.com',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Profile Details Section
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Informasi Profile',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // Name Field
                                _buildProfileField(
                                  icon: Icons.person,
                                  label: 'Nama Lengkap',
                                  controller: _nameController,
                                  enabled: _isEditing,
                                ),

                                const SizedBox(height: 16),

                                // Email Field
                                _buildProfileField(
                                  icon: Icons.email,
                                  label: 'Email',
                                  controller: _emailController,
                                  enabled: _isEditing,
                                  keyboardType: TextInputType.emailAddress,
                                ),

                                const SizedBox(height: 16),

                                // Phone Field
                                _buildProfileField(
                                  icon: Icons.phone,
                                  label: 'Nomor Telepon',
                                  controller: _phoneController,
                                  enabled: _isEditing,
                                  keyboardType: TextInputType.phone,
                                ),

                                const SizedBox(height: 16),

                                // Address Field
                                _buildProfileField(
                                  icon: Icons.location_on,
                                  label: 'Alamat',
                                  controller: _addressController,
                                  enabled: _isEditing,
                                  maxLines: 3,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Settings Section
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Pengaturan',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // Settings Items
                                _buildSettingsItem(
                                  icon: Icons.notifications,
                                  title: 'Notifikasi',
                                  subtitle: 'Kelola notifikasi aplikasi',
                                  onTap: () {
                                    Navigator.pushNamed(
                                        context, '/notifications-settings');
                                  },
                                ),

                                const Divider(height: 32),

                                _buildSettingsItem(
                                  icon: Icons.security,
                                  title: 'Keamanan',
                                  subtitle: 'Password dan keamanan akun',
                                  onTap: () {
                                    Navigator.pushNamed(
                                        context, '/security-settings');
                                  },
                                ),

                                const Divider(height: 32),

                                _buildSettingsItem(
                                  icon: Icons.help,
                                  title: 'Bantuan',
                                  subtitle: 'FAQ dan dukungan',
                                  onTap: () {
                                    // TODO: Implement help section
                                  },
                                ),

                                const Divider(height: 32),

                                _buildSettingsItem(
                                  icon: Icons.logout,
                                  title: 'Keluar',
                                  subtitle: 'Logout dari aplikasi',
                                  onTap: _signOut,
                                  isDestructive: true,
                                ),
                              ],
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
  }

  Widget _buildDefaultAvatar() {
    return Container(
      color: Colors.grey[200],
      child: const Icon(
        Icons.person,
        size: 60,
        color: Colors.grey,
      ),
    );
  }

  // Tambahkan loading shimmer
  Widget _buildShimmerLoading() {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.grey[300],
      ),
    );
  }

  Widget _buildProfileField({
    required IconData icon,
    required String label,
    required TextEditingController controller,
    required bool enabled,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: Colors.grey[600]),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.blue, width: 2),
            ),
            filled: !enabled,
            fillColor: enabled ? Colors.transparent : Colors.grey[100],
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDestructive ? Colors.red[50] : Colors.blue[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isDestructive ? Colors.red : Colors.blue,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDestructive ? Colors.red : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.grey[400],
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
