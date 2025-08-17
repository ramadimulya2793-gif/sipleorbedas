-- Fixes the data type of the booking_id column in the booking_documents table
-- to match the UUID type of the id column in the bookings table.

-- 1. Drop the existing foreign key constraint which may have an incorrect definition.
ALTER TABLE public.booking_documents
DROP CONSTRAINT IF EXISTS booking_documents_booking_id_fkey;

-- 2. Alter the column type from VARCHAR to UUID.
-- The USING clause will cast the existing string values to the UUID type.
ALTER TABLE public.booking_documents
ALTER COLUMN booking_id TYPE UUID USING booking_id::uuid;

-- 3. Re-add the foreign key constraint with the corrected column types.
-- This ensures data integrity between bookings and their documents.
ALTER TABLE public.booking_documents
ADD CONSTRAINT booking_documents_booking_id_fkey
FOREIGN KEY (booking_id) REFERENCES public.bookings(id) ON DELETE CASCADE;
