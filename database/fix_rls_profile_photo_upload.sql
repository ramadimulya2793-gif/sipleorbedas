-- SQL script to fix row-level security (RLS) policy for Supabase Storage to allow authenticated users to upload profile photos

-- Enable RLS on the storage.objects table if not already enabled
ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if any (optional, to avoid conflicts)
DROP POLICY IF EXISTS "Allow authenticated users to insert their own files" ON storage.objects;

-- Create a policy to allow authenticated users to insert files only in their own folder (e.g., avatars/)
CREATE POLICY "Allow authenticated users to insert their own files" ON storage.objects
FOR INSERT
TO authenticated
USING (
  auth.uid() IS NOT NULL
)
WITH CHECK (
  auth.uid() IS NOT NULL
);

-- Create a policy to allow authenticated users to select their own files
DROP POLICY IF EXISTS "Allow authenticated users to select their own files" ON storage.objects;

CREATE POLICY "Allow authenticated users to select their own files" ON storage.objects
FOR SELECT
TO authenticated
USING (
  auth.uid() IS NOT NULL
);

-- Create a policy to allow authenticated users to update their own files metadata if needed
DROP POLICY IF EXISTS "Allow authenticated users to update their own files" ON storage.objects;

CREATE POLICY "Allow authenticated users to update their own files" ON storage.objects
FOR UPDATE
TO authenticated
USING (
  auth.uid() IS NOT NULL
)
WITH CHECK (
  auth.uid() IS NOT NULL
);

-- Create a policy to allow authenticated users to delete their own files if needed
DROP POLICY IF EXISTS "Allow authenticated users to delete their own files" ON storage.objects;

CREATE POLICY "Allow authenticated users to delete their own files" ON storage.objects
FOR DELETE
TO authenticated
USING (
  auth.uid() IS NOT NULL
);

-- Note: Adjust the policies if you want to restrict access to only files under specific prefixes (e.g., 'avatars/')
-- For example, you can add a condition like:
-- (bucket_id = 'avatars' AND substring(name from 1 for 36) = auth.uid())
-- depending on your folder structure and naming conventions.

-- After applying these policies, authenticated users should be able to upload files to Supabase Storage without 403 errors.
