-- Enable RLS on storage.objects if not already enabled
ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

-- Create policy to allow authenticated users to insert files into "avatars" bucket
CREATE POLICY "Allow authenticated users to insert avatars" ON storage.objects
FOR INSERT
TO authenticated
USING (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
)
WITH CHECK (
  bucket_id = 'avatars' AND auth.uid() IS NOT NULL
);
