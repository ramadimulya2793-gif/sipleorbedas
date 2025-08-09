# 🏟️ Sipelor Bedas - Aplikasi Booking Lapangan Olahraga

Aplikasi mobile untuk booking lapangan olahraga dengan fitur review dan rating system yang terintegrasi dengan Supabase.

## 📱 Fitur Utama

### 🏟️ **Booking System**
- **Booking Lapangan**: User dapat membooking lapangan dengan pilihan waktu dan metode pembayaran
- **Status Booking**: Pending, Confirmed, Completed, Cancelled
- **E-Tiket**: Generate PDF e-tiket dengan QR code untuk verifikasi
- **Riwayat Booking**: Melihat semua booking history user

### ⭐ **Review & Rating System**
- **Submit Review**: User dapat memberikan rating (1-5 bintang) dan ulasan setelah booking selesai
- **Progress Bar Rating**: Visualisasi distribusi rating di detail lapangan
- **Nama User Sebenarnya**: Menampilkan nama dari tabel profiles, bukan ID
- **Auto Refresh**: Reviews update otomatis setiap 30 detik
- **Satu Review per Lapangan**: User hanya bisa review sekali per lapangan (tidak terpisah per booking)

### 💳 **Payment System**
- **Multiple Payment Methods**: BCA, Mandiri, BNI, QRIS, DANA, OVO
- **Payment Logos**: Menampilkan logo payment method di booking history
- **Konfirmasi Pembayaran**: Halaman konfirmasi dengan detail pembayaran

### 👤 **User Management**
- **Authentication**: Login/Register dengan Supabase Auth
- **User Profiles**: Data user tersimpan di tabel profiles
- **Role-based Access**: User biasa dan Admin
- **Profile Management**: Update nama dan data user

### 🎨 **UI/UX Features**
- **Responsive Design**: Menyesuaikan dengan berbagai ukuran layar
- **Modern UI**: Material Design dengan warna tema hijau
- **Navigation**: Bottom navigation bar dengan blur effect
- **Search Function**: Pencarian lapangan berdasarkan nama, alamat, tipe
- **Loading States**: Indikator loading untuk semua operasi async

## 🗄️ Database Schema

### **Tables**
```sql
-- Fields table
CREATE TABLE fields (
    id UUID PRIMARY KEY,
    name TEXT NOT NULL,
    type TEXT,
    price NUMERIC,
    status TEXT,
    image_url TEXT
);

-- Bookings table
CREATE TABLE bookings (
    id UUID PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id),
    field_id UUID REFERENCES fields(id),
    booking_date DATE,
    time_slot TEXT,
    payment_method TEXT,
    status TEXT DEFAULT 'pending',
    total_price NUMERIC
);

-- Reviews table
CREATE TABLE reviews (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id),
    field_id UUID REFERENCES fields(id),
    booking_id UUID REFERENCES bookings(id),
    rating INTEGER CHECK (rating >= 1 AND rating <= 5),
    review TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Profiles table
CREATE TABLE profiles (
    id UUID REFERENCES auth.users(id) PRIMARY KEY,
    name TEXT,
    email TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### **RPC Functions**
```sql
-- Function untuk mendapatkan reviews dengan nama user
CREATE OR REPLACE FUNCTION get_reviews_with_user_names(field_id_param UUID)
RETURNS TABLE (
    id UUID,
    user_id UUID,
    field_id UUID,
    booking_id UUID,
    rating INTEGER,
    review TEXT,
    created_at TIMESTAMP WITH TIME ZONE,
    user_name TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        r.id,
        r.user_id,
        r.field_id,
        r.booking_id,
        r.rating,
        r.review,
        r.created_at,
        COALESCE(p.name, 'User_' || substring(r.user_id::text, 1, 8)) as user_name
    FROM reviews r
    LEFT JOIN profiles p ON r.user_id = p.id
    WHERE r.field_id = field_id_param
    ORDER BY r.created_at DESC;
END;
$$ LANGUAGE plpgsql;
```

## 🔧 Technical Features

### **State Management**
- **StatefulWidget**: Untuk UI yang dinamis
- **setState**: Untuk update UI
- **FutureBuilder**: Untuk async operations
- **Timer**: Untuk auto refresh dan animations

### **Navigation**
- **Named Routes**: `/home`, `/detail-lapangan`, `/booking`, `/e-tiket`, dll
- **Arguments Passing**: Data passing antar halaman
- **Navigation Stack**: Proper back navigation

### **Error Handling**
- **Try-Catch**: Comprehensive error handling
- **Null Safety**: Safe null handling untuk semua data
- **Fallback Values**: Default values untuk data yang tidak ada
- **User Feedback**: SnackBar untuk error messages

### **File Operations**
- **PDF Generation**: E-tiket dengan QR code
- **Image Assets**: Payment logos dan field images
- **File Download**: Save PDF ke device

## 📊 Rating System Logic

### **Perhitungan Rating**
```dart
// Calculate average rating
double totalRating = 0.0;
for (final review in reviews) {
  final ratingInt = rating is int ? rating : (rating is double ? rating.toInt() : 0);
  totalRating += ratingInt.toDouble();
}
_averageRating = reviews.isNotEmpty ? totalRating / reviews.length : 0.0;
```

### **Progress Bar Rating**
- **Distribusi Visual**: Menampilkan berapa banyak review untuk setiap rating (1-5)
- **Persentase**: Progress bar menunjukkan persentase dari total review
- **Real-time**: Update otomatis saat ada review baru

## 🎯 User Flow

### **Booking Flow**
1. User browse lapangan di Home Page
2. Pilih lapangan → Detail Lapangan
3. Klik "Book Now" → Booking Page
4. Pilih waktu dan payment method
5. Konfirmasi pembayaran
6. Generate E-Tiket dengan QR code

### **Review Flow**
1. Admin konfirmasi booking → Status "Completed"
2. User lihat di Booking History
3. Klik "Berikan Review" → Review Dialog
4. Berikan rating (1-5) dan ulasan
5. Review muncul di Detail Lapangan
6. Button review disembunyikan untuk booking selanjutnya

## 🔐 Security Features

### **Row Level Security (RLS)**
```sql
-- Reviews RLS Policies
CREATE POLICY "Users can view all reviews" ON reviews FOR SELECT USING (true);
CREATE POLICY "Users can insert their own reviews" ON reviews FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update their own reviews" ON reviews FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Users can delete their own reviews" ON reviews FOR DELETE USING (auth.uid() = user_id);
```

### **Authentication**
- **Supabase Auth**: Email/password authentication
- **Session Management**: Auto login dengan session persistence
- **Role-based Access**: User dan Admin permissions

## 📱 Pages & Components

### **Main Pages**
- **SplashScreen**: Loading screen dengan logo
- **HomePage**: Dashboard dengan rekomendasi lapangan
- **DetailLapanganPage**: Detail lapangan dengan reviews
- **BookingPage**: Form booking dengan payment selection
- **KonfirmasiPembayaranPage**: Konfirmasi payment
- **ETiketPage**: Generate dan download e-tiket
- **BookingHistoryPage**: Riwayat booking dengan review buttons

### **Admin Pages**
- **AdminDashboardPage**: Dashboard admin
- **KelolaBookingPage**: Manage semua booking
- **KelolaLapanganPage**: Manage lapangan
- **KelolaUserPage**: Manage users
- **LaporanPage**: Generate laporan

### **Auth Pages**
- **LoginPage**: Login dengan email/password
- **RegisterPage**: Register user baru

## 🎨 UI Components

### **Custom Widgets**
- **CustomNotificationWidget**: Pop-up notification dengan animation
- **RatingProgressBar**: Visualisasi distribusi rating
- **PaymentMethodLogo**: Logo payment method
- **ReviewDialog**: Dialog untuk submit review

### **Animations**
- **Pulse Animation**: Badge notification dengan pulse effect
- **Slide Transition**: Notification slide dari atas
- **Scale Animation**: Rating stars dengan scale effect

## 📈 Performance Optimizations

### **Async Operations**
- **Future.wait()**: Parallel processing untuk multiple reviews
- **Debounced Search**: Search dengan delay untuk performance
- **Lazy Loading**: Load data sesuai kebutuhan

### **Memory Management**
- **dispose()**: Proper cleanup untuk timers dan controllers
- **mounted check**: Prevent setState pada disposed widgets
- **Image Caching**: Efficient image loading

## 🚀 Deployment

### **Platforms**
- **Android**: APK build untuk Android devices
- **iOS**: iOS build (jika diperlukan)
- **Web**: Web version (jika diperlukan)

### **Dependencies**
```yaml
dependencies:
  flutter: ^3.0.0
  supabase_flutter: ^1.0.0
  pdf: ^3.8.0
  qr_flutter: ^4.0.0
  open_file: ^3.3.0
  permission_handler: ^10.0.0
  device_info_plus: ^8.0.0
```

## 🔄 Recent Updates

### **v1.2.0 - Review System Enhancement**
- ✅ **Progress Bar Rating**: Visualisasi distribusi rating
- ✅ **Nama User Sebenarnya**: Dari tabel profiles
- ✅ **Auto Refresh**: Update otomatis setiap 30 detik
- ✅ **Satu Review per Lapangan**: Tidak terpisah per booking
- ✅ **Button Review Hidden**: Jika sudah review
- ✅ **Rating Konsisten**: Sama di rekomendasi dan detail

### **v1.1.0 - Payment & E-Tiket**
- ✅ **Multiple Payment Methods**: BCA, Mandiri, BNI, QRIS, DANA, OVO
- ✅ **Payment Logos**: Di booking history
- ✅ **E-Tiket PDF**: Dengan QR code
- ✅ **Konfirmasi Pembayaran**: Detail payment

### **v1.0.0 - Core Features**
- ✅ **Booking System**: Complete booking flow
- ✅ **User Authentication**: Login/Register
- ✅ **Admin Dashboard**: Manage bookings
- ✅ **Responsive UI**: Modern design

## 📞 Support

Untuk pertanyaan atau bug report, silakan hubungi tim development.

---

**Sipelor Bedas** - Making sports booking easier! 🏟️⚽🏀 