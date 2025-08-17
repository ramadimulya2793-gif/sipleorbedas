-- Tambah kolom image_url ke tabel notifications_new
ALTER TABLE notifications_new
ADD COLUMN IF NOT EXISTS image_url TEXT;

-- Pastikan kolom image_url dapat menyimpan URL gambar notifikasi
-- Tidak ada constraint khusus, nullable
