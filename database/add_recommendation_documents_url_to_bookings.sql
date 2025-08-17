-- Migration script to add recommendation_documents_url column to bookings table

ALTER TABLE bookings
ADD COLUMN IF NOT EXISTS recommendation_documents_url VARCHAR(255);
