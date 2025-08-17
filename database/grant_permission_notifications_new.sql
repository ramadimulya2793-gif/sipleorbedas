-- Berikan permission insert, select, update, delete pada role anon dan authenticated untuk tabel notifications_new

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.notifications_new TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.notifications_new TO authenticated;

-- Jika menggunakan RLS (Row Level Security), pastikan policy sudah dibuat untuk mengizinkan akses
-- Contoh policy untuk insert dan select oleh user yang sesuai user_id

-- Aktifkan RLS jika belum aktif
ALTER TABLE public.notifications_new ENABLE ROW LEVEL SECURITY;

-- Policy untuk insert oleh user yang sesuai user_id
CREATE POLICY "Allow insert for owner" ON public.notifications_new
  FOR INSERT
  WITH CHECK (user_id = auth.uid());

-- Policy untuk select oleh user yang sesuai user_id
CREATE POLICY "Allow select for owner" ON public.notifications_new
  FOR SELECT
  USING (user_id = auth.uid());
