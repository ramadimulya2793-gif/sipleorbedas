import 'package:flutter/material.dart';
import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth/login_page.dart';
import '../services/supabase_auth_service.dart';
import '../services/permission_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToNextScreen();
  }

  void _navigateToLogin() {
    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              const LoginPage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.0, 0.3),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeInOut,
                )),
                child: child,
              ),
            );
          },
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
    }
  }

  void _navigateToPage(Widget page) {
    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.0, 0.3),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeInOut,
                )),
                child: child,
              ),
            );
          },
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
    }
  }

  void _navigateToNextScreen() async {
    // Wait for 3 seconds
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    // Request storage permissions automatically and silently
    try {
      final permissionService = PermissionService();
      await permissionService.requestStoragePermissionSilently();
      print('✅ Storage permission requested silently');
    } catch (e) {
      print('❌ Error requesting storage permission: $e');
    }

    // Request other permissions on app startup
    try {
      final permissionService = PermissionService();
      await permissionService.requestAllPermissions(context);
    } catch (e) {
      print('❌ Error requesting permissions: $e');
    }

    try {
      // Check if user is logged in via Supabase
      final currentUser = Supabase.instance.client.auth.currentUser;
      print('Splash: Checking user session...');
      print('Splash: Current user: $currentUser');

      if (currentUser != null) {
        print('Splash: User is logged in. User ID: ${currentUser.id}');
        print('Splash: User email: ${currentUser.email}');
        print('Splash: User metadata: ${currentUser.userMetadata}');

        // Check if user session is valid
        try {
          final session = Supabase.instance.client.auth.currentSession;
          print(
              'Splash: Current session: ${session?.accessToken != null ? 'Valid' : 'Invalid'}');

          // Force redirect to login for now (development)
          print('Splash: Development mode - always redirect to login');
          _navigateToLogin();
          return;

          // Uncomment below for production
          /*
          if (session?.accessToken == null) {
            print('Splash: No valid session, navigating to LoginPage');
            _navigateToLogin();
            return;
          }
          */
        } catch (e) {
          print('Splash: Session check error: $e');
          _navigateToLogin();
          return;
        }

        // Get target page based on user role
        final authService = SupabaseAuthService();
        final targetPage = await authService.getTargetPageForUser();
        print('Splash: Target page: $targetPage');

        if (mounted) {
          print('Splash: Navigating to route: $targetPage');

          // Use Navigator.pushReplacementNamed instead of direct widget
          Navigator.of(context).pushReplacementNamed(targetPage);
        }
      } else {
        // No user logged in, go to login page
        print('Splash: No user logged in, navigating to LoginPage');
        _navigateToLogin();
      }
    } catch (e) {
      print('Splash: Error in navigation: $e');
      // Fallback to login page
      _navigateToLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF4F4F4),
        ),
        child: Column(
          children: [
            // Top section with logo (1/3 of screen)
            Expanded(
              flex: 2,
              child: Center(
                child: Image.asset(
                  'assets/logo/Logo_Sipelor.png',
                  width: 450,
                  height: 200,
                  fit: BoxFit.contain,
                ),
              ),
            ),

            // Bottom section with content (2/3 of screen)
            Expanded(
              flex: 3,
              child: Container(
                padding: const EdgeInsets.all(30.0),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 20),

                    // Main heading
                    Text(
                      'Easy Way\nTo Rent A Venue\nIn Bandung Regency',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF211A2C),
                        height: 1.2,
                      ),
                    ),

                    SizedBox(height: 20),

                    // Subheading
                    Text(
                      'Need a pitch to train with your team? Fast order everywhere,\nanytime check here! smart way to exercise.',
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFF6B7280),
                        height: 1.4,
                      ),
                    ),

                    SizedBox(height: 50),
                    // Loading indicator
                    Center(
                      child: Column(
                        children: [
                          CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF09FF00)),
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Loading...',
                            style: TextStyle(
                              color: Color(0xFF6B7280),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 20),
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
