-- Migration script to add recommendation_documents_url column to bookings table
-- This column will store URLs of documents from the storage bucket 'documents/documents'

ALTER TABLE bookings
ADD COLUMN IF NOT EXISTS recommendation_documents_url VARCHAR(255);
