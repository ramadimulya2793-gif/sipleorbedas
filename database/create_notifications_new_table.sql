-- Create notifications_new table with RLS enabled and policies

CREATE TABLE public.notifications_new (
  id SERIAL PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id),
  title VARCHAR(255) NOT NULL,
  message TEXT NOT NULL,
  type VARCHAR(50) NOT NULL CHECK (type IN ('Umum', 'Khusus')),
  is_read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable Row Level Security
ALTER TABLE public.notifications_new ENABLE ROW LEVEL SECURITY;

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
