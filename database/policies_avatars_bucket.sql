-- SQL policies for Supabase Storage bucket "avatars"

-- Enable RLS on storage.objects if not already enabled
ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

-- Policy to allow authenticated users to insert files into "avatars" bucket
CREATE POLICY "Allow authenticated users to insert avatars" ON storage.objects
FOR INSERT
TO authenticated
USING (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
)
WITH CHECK (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
);

-- Policy to allow authenticated users to select files from "avatars" bucket
CREATE POLICY "Allow authenticated users to select avatars" ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
);

-- Policy to allow authenticated users to update files in "avatars" bucket
CREATE POLICY "Allow authenticated users to update avatars" ON storage.objects
FOR UPDATE
TO authenticated
USING (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
)
WITH CHECK (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
);

-- Policy to allow authenticated users to delete files from "avatars" bucket
CREATE POLICY "Allow authenticated users to delete avatars" ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
);
