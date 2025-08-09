import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'pages/splash_screen.dart';
import 'pages/home_page.dart';
import 'pages/search_page.dart';
import 'pages/detail_lapangan_page.dart';
import 'pages/booking_page.dart';
import 'pages/konfirmasi_pembayaran_page.dart';
import 'pages/e_tiket_page.dart';
import 'pages/auth/login_page.dart';
import 'pages/auth/register_page.dart';
import 'pages/admin/admin_dashboard_page.dart';
import 'pages/admin/export_laporan_page.dart';
import 'pages/admin/chat_admin_page.dart';
import 'pages/admin/manage_events_page.dart';
import 'pages/booking_history_page.dart';
import 'pages/profile_page.dart';
import 'pages/notifications_settings_page.dart';
import 'pages/security_settings_page.dart';
import 'pages/error_page.dart';
import 'pages/connection_status_page.dart';
import 'pages/network_error_page.dart';
import 'pages/review_page.dart';
import 'pages/chat_page.dart';
import 'services/connection_service.dart';
import 'services/notification_service.dart';

// Tambahkan page dummy
class DummyPage extends StatelessWidget {
  final String title;
  const DummyPage(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('Ini halaman $title')),
    );
  }
}

class EventGalleryPage extends StatefulWidget {
  const EventGalleryPage({super.key});

  @override
  State<EventGalleryPage> createState() => _EventGalleryPageState();
}

class _EventGalleryPageState extends State<EventGalleryPage> {
  final List<String> _eventImages = [
    'assets/images/ndx.jpg',
    'assets/images/FORNAS.jpeg',
    'assets/images/SO7.jpg',
  ];
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Event Gallery')),
      body: Center(
        child: PageView.builder(
          itemCount: _eventImages.length,
          controller: PageController(initialPage: _currentIndex),
          onPageChanged: (i) => setState(() => _currentIndex = i),
          itemBuilder: (context, i) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  _eventImages[i],
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize locale data for intl package
  await initializeDateFormatting('id_ID', null);

  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://zoflhjahrlhguairqjes.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InpvZmxoamFocmxoZ3VhaXJxamVzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTM2NDUyODgsImV4cCI6MjA2OTIyMTI4OH0.pReb71sag4MNpnBIXDZJI6muNyPjufr-q9dkV0ZrGoc',
  );

  print('Supabase initialized successfully');

  // Setup connection service
  final connectionService = ConnectionService();
  connectionService.setupPeriodicConnectionCheck();

  // Initialize notification service
  await NotificationService.initialize();

  print('App initialized successfully');

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sipelor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: const Color.fromARGB(255, 9, 255, 0)),
        primarySwatch: const MaterialColor(
          0xFF09FF00,
          <int, Color>{
            50: Color.fromARGB(255, 232, 255, 232),
            100: Color.fromARGB(255, 204, 255, 204),
            200: Color.fromARGB(255, 153, 255, 153),
            300: Color.fromARGB(255, 102, 255, 102),
            400: Color.fromARGB(255, 51, 255, 51),
            500: Color.fromARGB(255, 9, 255, 0),
            600: Color.fromARGB(255, 8, 230, 0),
            700: Color.fromARGB(255, 7, 204, 0),
            800: Color.fromARGB(255, 6, 179, 0),
            900: Color.fromARGB(255, 5, 153, 0),
          },
        ),
      ),
      home: const SplashScreen(),
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/home': (context) => const HomePage(),
        '/venue-sjh': (context) => const DummyPage('Venue SJH'),
        '/bupati-cup': (context) => const DummyPage('Bupati Cup'),
        '/multi-event': (context) => const DummyPage('Multi Event'),
        '/tiket': (context) => const DummyPage('Tiket'),
        '/moment': (context) => const DummyPage('Moment'),
        '/kegiatan': (context) => const DummyPage('Kegiatan'),
        '/festival': (context) => const DummyPage('Festival'),
        '/lainnya': (context) => const DummyPage('Lainnya'),
        '/event-gallery': (context) => const EventGalleryPage(),
        '/cari-lapangan': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          final searchQuery = args is String ? args : null;
          return SearchPage(searchQuery: searchQuery);
        },
        '/detail-lapangan': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          final field = args as Map<String, dynamic>;
          return DetailLapanganPage(field: field);
        },
        '/booking': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          final field = args as Map<String, dynamic>;
          return BookingPage(field: field);
        },
        '/konfirmasi-pembayaran': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          final bookingData = args as Map<String, dynamic>;
          return KonfirmasiPembayaranPage(bookingData: bookingData);
        },
        '/e-tiket': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          final bookingData = args as Map<String, dynamic>;
          return ETiketPage(bookingData: bookingData);
        },
        '/login': (context) => const LoginPage(),
        '/register': (context) => const RegisterPage(),
        '/admin-dashboard': (context) => const AdminDashboardPage(),
        '/manage-events': (context) => const ManageEventsPage(),
        '/chat-admin': (context) => const ChatAdminPage(),
        '/booking-history': (context) => const BookingHistoryPage(),
        '/profile': (context) => const ProfilePage(),
        '/notifications-settings': (context) =>
            const NotificationsSettingsPage(),
        '/security-settings': (context) => const SecuritySettingsPage(),
        '/export-laporan': (context) => const ExportLaporanPage(),
        '/error': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          final errorData = args as Map<String, dynamic>;
          return ErrorPage(
            errorMessage:
                errorData['message'] ?? 'Terjadi kesalahan tidak terduga',
            isNetworkError: errorData['isNetworkError'] ?? false,
            onRetry: errorData['onRetry'],
          );
        },
        '/connection-status': (context) => const ConnectionStatusPage(),
        '/network-error': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          final errorData = args as Map<String, dynamic>;
          return NetworkErrorPage(
            errorMessage: errorData['message'],
          );
        },
        '/review': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          final booking = args as Map<String, dynamic>;
          return ReviewPage(booking: booking);
        },
        '/chat': (context) => const ChatPage(),
      },
    );
  }
}
