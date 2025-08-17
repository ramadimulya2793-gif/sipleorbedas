-- Create storage bucket for documents
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'documents',
  'documents',
  true,
  5242880, -- 5MB limit
  ARRAY['image/jpeg', 'image/png', 'image/jpg', 'application/pdf']
);

-- Create policies for documents bucket
-- Allow authenticated users to upload documents
CREATE POLICY "Allow authenticated users to upload documents"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'documents' AND
  auth.role() = 'authenticated'
);

-- Allow authenticated users to view their own documents
CREATE POLICY "Allow users to view their own documents"
ON storage.objects FOR SELECT
USING (
  bucket_id = 'documents' AND
  auth.role() = 'authenticated'
);

-- Allow authenticated users to delete their own documents
CREATE POLICY "Allow users to delete their own documents"
ON storage.objects FOR DELETE
USING (
  bucket_id = 'documents' AND
  auth.role() = 'authenticated'
);

-- Create table for booking documents
CREATE TABLE IF NOT EXISTS booking_documents (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  booking_id UUID REFERENCES bookings(id) ON DELETE CASCADE,
  document_url TEXT NOT NULL,
  document_name TEXT NOT NULL,
  document_type VARCHAR(50),
  uploaded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  uploaded_by UUID REFERENCES auth.users(id)
);

-- Enable RLS for booking_documents
ALTER TABLE booking_documents ENABLE ROW LEVEL SECURITY;

-- Create policies for booking_documents
CREATE POLICY "Users can view their own booking documents"
ON booking_documents FOR SELECT
USING (
  uploaded_by = auth.uid() OR
  booking_id IN (
    SELECT id FROM bookings WHERE user_id = auth.uid()
  )
);

CREATE POLICY "Users can insert their own booking documents"
ON booking_documents FOR INSERT
WITH CHECK (
  uploaded_by = auth.uid()
);

CREATE POLICY "Users can delete their own booking documents"
ON booking_documents FOR DELETE
USING (
  uploaded_by = auth.uid()
);
