-- Migration script to remove recommendation_documents_url column from bookings table

ALTER TABLE bookings
DROP COLUMN IF EXISTS recommendation_documents_url;
