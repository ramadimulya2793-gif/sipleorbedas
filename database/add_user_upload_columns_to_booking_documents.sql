-- Tambahkan kolom untuk mendukung file upload pengguna
ALTER TABLE booking_documents 
ADD COLUMN IF NOT EXISTS file_type VARCHAR(50) DEFAULT 'recommendation',
ADD COLUMN IF NOT EXISTS is_user_upload BOOLEAN DEFAULT FALSE,
ADD COLUMN IF NOT EXISTS original_filename VARCHAR(255);

-- Update existing records
UPDATE booking_documents 
SET file_type = 'recommendation', 
    is_user_upload = FALSE 
WHERE file_type IS NULL;

-- Create index untuk performa
CREATE INDEX IF NOT EXISTS idx_booking_documents_user_upload 
ON booking_documents(booking_id, is_user_upload, file_type);
