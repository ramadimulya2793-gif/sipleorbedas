-- Aktifkan Row Level Security (RLS) pada storage.objects
ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

-- Policy untuk mengizinkan pengguna terautentikasi meng-insert file ke bucket avatars
CREATE POLICY "Allow authenticated users to insert avatars" ON storage.objects
FOR INSERT
USING (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
)
WITH CHECK (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
);

-- Policy untuk mengizinkan pengguna terautentikasi membaca file di bucket avatars
CREATE POLICY "Allow authenticated users to select avatars" ON storage.objects
FOR SELECT
USING (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
);

-- Policy untuk mengizinkan pengguna terautentikasi meng-update file di bucket avatars
CREATE POLICY "Allow authenticated users to update avatars" ON storage.objects
FOR UPDATE
USING (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
)
WITH CHECK (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
);

-- Policy untuk mengizinkan pengguna terautentikasi menghapus file di bucket avatars
CREATE POLICY "Allow authenticated users to delete avatars" ON storage.objects
FOR DELETE
USING (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
);
