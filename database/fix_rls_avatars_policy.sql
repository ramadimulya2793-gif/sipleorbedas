-- SQL script to add row-level security policies for the "avatars" storage bucket in Supabase

-- Enable RLS on storage.objects if not already enabled
ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if any to avoid conflicts
DROP POLICY IF EXISTS "Allow authenticated users to insert avatars" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated users to select avatars" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated users to update avatars" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated users to delete avatars" ON storage.objects;

-- Create policy to allow authenticated users to insert files in the "avatars" bucket
CREATE POLICY "Allow authenticated users to insert avatars" ON storage.objects
FOR INSERT
TO authenticated
USING (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
)
WITH CHECK (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
);

-- Create policy to allow authenticated users to select files in the "avatars" bucket
CREATE POLICY "Allow authenticated users to select avatars" ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
);

-- Create policy to allow authenticated users to update files in the "avatars" bucket
CREATE POLICY "Allow authenticated users to update avatars" ON storage.objects
FOR UPDATE
TO authenticated
USING (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
)
WITH CHECK (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
);

-- Create policy to allow authenticated users to delete files in the "avatars" bucket
CREATE POLICY "Allow authenticated users to delete avatars" ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
);
