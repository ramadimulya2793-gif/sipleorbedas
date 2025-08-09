import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/supabase_auth_service.dart';
import '../../services/network_service.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final SupabaseAuthService _authService = SupabaseAuthService();
  final NetworkService _networkService = NetworkService();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;

    // Cek koneksi internet terlebih dahulu
    final hasInternet = await _networkService.checkInternetConnection();
    if (!hasInternet) {
      if (mounted) {
        Navigator.of(context).pushNamed('/network-error', arguments: {
          'message': 'Tidak ada koneksi internet. Silakan cek koneksi Anda.',
        });
      }
      return;
    }

    // Cek koneksi ke Supabase
    final hasSupabase = await _networkService.checkSupabaseConnection();
    if (!hasSupabase) {
      if (mounted) {
        Navigator.of(context).pushNamed('/network-error', arguments: {
          'message': 'Tidak dapat terhubung ke server. Silakan coba lagi.',
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Menggunakan SupabaseAuthService Anda
      var result = await _authService.signInWithEmailAndPassword(
        _emailController.text.trim(),
        _passwordController.text,
      );

      // --- DEBUGGING BARU DITAMBAHKAN DI SINI ---
      // Setelah signInWithEmailAndPassword, cek apakah ada sesi Supabase yang aktif
      final currentUser = Supabase.instance.client.auth.currentUser;
      print('DEBUG: Supabase Current User after signIn attempt: $currentUser');
      if (currentUser != null) {
        print('DEBUG: Current User ID: ${currentUser.id}');
        print('DEBUG: Current User Email: ${currentUser.email}');
      } else {
        print('DEBUG: No Supabase user session found after sign-in attempt.');
      }
      // --- AKHIR DEBUGGING BARU ---

      if (result['success']) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Login berhasil!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );

          // Ensure user profile exists
          final authService = SupabaseAuthService();
          await authService.ensureUserProfile();

          // Get target page based on user role
          final targetPage = await authService.getTargetPageForUser();
          print('Login: Target page: $targetPage');

          // Use Navigator.pushReplacementNamed instead of direct widget
          Navigator.of(context).pushReplacementNamed(targetPage);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message']),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      print('Login error: $e');
      if (mounted) {
        // Handle network errors specifically
        if (_networkService.isNetworkError(e.toString())) {
          Navigator.of(context).pushNamed('/network-error', arguments: {
            'message': _networkService.formatErrorMessage(e.toString()),
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Terjadi kesalahan: ${e.toString()}'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Temporarily disable Google Sign-In due to configuration issues
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Google Sign-In sedang dalam maintenance. Silakan gunakan email/password.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('Google Sign-In error: $e');
      if (mounted) {
        String errorMessage =
            'Google Sign-In sedang dalam maintenance. Silakan gunakan email/password.';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Terjadi kesalahan: ${e.toString()}'), // --- PERBAIKAN DI SINI ---
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 1),

                // Logo and Welcome Text
                Center(
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/logo/Logo_Sipelor.png',
                        width: 400,
                        height: 200,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 20),
                      const Center(
                        child: Text(
                          'Welcome To App Go Digital',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color.fromARGB(255, 0, 0, 0),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const Center(
                        child: Image(
                          image: AssetImage('assets/logo/New.png'),
                          width: 150,
                          height: 50,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'The most popular venue booking app in Bandung Regency \nSports venue booking app for Venue and other sports.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6B7280),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                // Email Field
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon:
                          Icon(Icons.email_outlined, color: Color(0xFF6B7280)),
                      border: InputBorder.none,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Email wajib diisi';
                      }
                      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                          .hasMatch(value)) {
                        return 'Format email tidak valid';
                      }
                      return null;
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // Password Field
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outlined,
                          color: Color(0xFF6B7280)),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: const Color(0xFF6B7280),
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 16),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Password wajib diisi';
                      }
                      if (value.length < 6) {
                        return 'Password minimal 6 karakter';
                      }
                      return null;
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // Remember Me & Forgot Password
                Row(
                  children: [
                    Checkbox(
                      value: _rememberMe,
                      onChanged: (value) {
                        setState(() {
                          _rememberMe = value ?? false;
                        });
                      },
                      activeColor: const Color(0xFF09FF00),
                    ),
                    const Text(
                      'Ingat saya',
                      style: TextStyle(color: Color(0xFF6B7280)),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        // TODO: Implement forgot password
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Fitur lupa password akan segera tersedia'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                      },
                      child: const Text(
                        'Lupa Password?',
                        style: TextStyle(
                          color: Color(0xFF09FF00),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Login Button
                ElevatedButton(
                  onPressed: _isLoading ? null : _signIn,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF09FF00),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Masuk',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),

                const SizedBox(height: 16),

                // Register Link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      "Don't have an account yet? ",
                      style: TextStyle(color: Color(0xFF6B7280)),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const RegisterPage(),
                          ),
                        );
                      },
                      child: const Text(
                        'Register',
                        style: TextStyle(
                          color: Color(0xFF09FF00),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Divider dan Social Login dihilangkan
                // Row(
                //   children: [
                //     const Expanded(child: Divider()),
                //     Padding(
                //       padding: const EdgeInsets.symmetric(horizontal: 16),
                //       child: Text(
                //         'atau',
                //         style: TextStyle(
                //           color: Colors.grey[600],
                //           fontWeight: FontWeight.w500,
                //         ),
                //       ),
                //     ),
                //     const Expanded(child: Divider()),
                //   ],
                // ),

                // const SizedBox(height: 24),

                // // Social Login Buttons
                // Row(
                //   mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                //   children: [
                //     // Google Sign In Button
                //     Container(
                //       width: 56,
                //       height: 56,
                //       decoration: BoxDecoration(
                //         color: Colors.white,
                //         borderRadius: BorderRadius.circular(16),
                //         border: Border.all(color: const Color(0xFFE5E7EB)),
                //         boxShadow: [
                //           BoxShadow(
                //             color: Colors.black.withOpacity(0.05),
                //             blurRadius: 10,
                //             offset: const Offset(0, 5),
                //           ),
                //         ],
                //       ),
                //       child: Material(
                //         color: Colors.transparent,
                //         child: InkWell(
                //           onTap: _isLoading ? null : _signInWithGoogle,
                //           borderRadius: BorderRadius.circular(16),
                //           child: Center(
                //             child: Container(
                //               width: 24,
                //               height: 24,
                //               decoration: BoxDecoration(
                //                 borderRadius: BorderRadius.circular(4),
                //                 gradient: const LinearGradient(
                //                   colors: [
                //                     Color(0xFF4285F4), // Blue
                //                     Color(0xFF34A853), // Green
                //                     Color(0xFFFBBC05), // Yellow
                //                     Color(0xFFEA4335), // Red
                //                   ],
                //                   begin: Alignment.topLeft,
                //                   end: Alignment.bottomRight,
                //                 ),
                //               ),
                //               child: const Center(
                //                 child: Text(
                //                   'G',
                //                   style: TextStyle(
                //                     color: Colors.white,
                //                     fontSize: 16,
                //                     fontWeight: FontWeight.bold,
                //                   ),
                //                 ),
                //               ),
                //             ),
                //           ),
                //         ),
                //       ),
                //     ),

                //     // Facebook Sign In Button
                //     Container(
                //       width: 56,
                //       height: 56,
                //       decoration: BoxDecoration(
                //         color: Colors.white,
                //         borderRadius: BorderRadius.circular(16),
                //         border: Border.all(color: const Color(0xFFE5E7EB)),
                //         boxShadow: [
                //           BoxShadow(
                //             color: Colors.black.withOpacity(0.05),
                //             blurRadius: 10,
                //             offset: const Offset(0, 5),
                //           ),
                //         ],
                //       ),
                //       child: Material(
                //         color: Colors.transparent,
                //         child: InkWell(
                //           onTap: _isLoading
                //               ? null
                //               : () {
                //                   ScaffoldMessenger.of(context).showSnackBar(
                //                     const SnackBar(
                //                       content: Text(
                //                           'Facebook Sign In akan segera tersedia'),
                //                       backgroundColor: Colors.orange,
                //                     ),
                //                   );
                //                 },
                //           borderRadius: BorderRadius.circular(16),
                //           child: const Center(
                //             child: Icon(
                //               Icons.facebook,
                //               size: 24,
                //               color: Color(0xFF1877F2), // Facebook Blue
                //             ),
                //           ),
                //         ),
                //       ),
                //     ),

                //     // Apple Sign In Button
                //     Container(
                //       width: 56,
                //       height: 56,
                //       decoration: BoxDecoration(
                //         color: Colors.white,
                //         borderRadius: BorderRadius.circular(16),
                //         border: Border.all(color: const Color(0xFFE5E7EB)),
                //         boxShadow: [
                //           BoxShadow(
                //             color: Colors.black.withOpacity(0.05),
                //             blurRadius: 10,
                //             offset: const Offset(0, 5),
                //           ),
                //         ],
                //       ),
                //       child: Material(
                //         color: Colors.transparent,
                //         child: InkWell(
                //           onTap: _isLoading
                //               ? null
                //               : () {
                //                   ScaffoldMessenger.of(context).showSnackBar(
                //                     const SnackBar(
                //                       content: Text(
                //                           'Apple Sign In akan segera tersedia'),
                //                       backgroundColor: Colors.orange,
                //                     ),
                //                   );
                //                 },
                //           borderRadius: BorderRadius.circular(16),
                //           child: const Center(
                //             child: Icon(
                //               Icons.apple,
                //               size: 24,
                //               color: Colors.black,
                //             ),
                //           ),
                //         ),
                //       ),
                //     ),
                //   ],
                // ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
