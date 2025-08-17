-- Migration: Add avatar_url column to profiles table
-- This migration adds the missing avatar_url column to the profiles table
-- to resolve the PostgrestException about missing column

ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS avatar_url VARCHAR(500);

-- Add comment to document the column
COMMENT ON COLUMN public.profiles.avatar_url IS 'URL for user avatar image stored in storage.avatars bucket';

-- Create index for better performance when querying by avatar_url
CREATE INDEX IF NOT EXISTS idx_profiles_avatar_url ON public.profiles(avatar_url);

-- Update existing records to have a default NULL value (already handled by ADD COLUMN)
-- No data migration needed as new column will be NULL for existing records
