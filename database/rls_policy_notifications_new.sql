-- Enable Row Level Security on notifications_new table
ALTER TABLE public.notifications_new ENABLE ROW LEVEL SECURITY;

-- Drop existing check constraint on type column if exists
ALTER TABLE public.notifications_new DROP CONSTRAINT IF EXISTS notifications_new_type_check;

-- Create new check constraint on type column to allow 'Umum' and 'Khusus' only
ALTER TABLE public.notifications_new ADD CONSTRAINT notifications_new_type_check CHECK (type IN ('Umum', 'Khusus'));

-- Create policy to allow insert for authenticated users
CREATE POLICY "Allow insert for authenticated users" ON public.notifications_new
FOR INSERT
TO authenticated
WITH CHECK (auth.uid() IS NOT NULL);

-- Create policy to allow select for authenticated users
CREATE POLICY "Allow select for authenticated users" ON public.notifications_new
FOR SELECT
TO authenticated
USING (auth.uid() IS NOT NULL);

-- Create policy to allow update for authenticated users on their own rows
CREATE POLICY "Allow update own notifications" ON public.notifications_new
FOR UPDATE
TO authenticated
USING (user_id = auth.uid());

-- Create policy to allow delete for authenticated users on their own rows
CREATE POLICY "Allow delete own notifications" ON public.notifications_new
FOR DELETE
TO authenticated
USING (user_id = auth.uid());
