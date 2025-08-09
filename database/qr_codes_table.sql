-- Create qr_codes table
CREATE TABLE IF NOT EXISTS qr_codes (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    booking_id UUID REFERENCES bookings(id) ON DELETE CASCADE,
    qr_code TEXT UNIQUE NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    verified_at TIMESTAMP WITH TIME ZONE,
    verified_by UUID REFERENCES auth.users(id)
);

-- Create index for faster queries
CREATE INDEX IF NOT EXISTS idx_qr_codes_qr_code ON qr_codes(qr_code);
CREATE INDEX IF NOT EXISTS idx_qr_codes_booking_id ON qr_codes(booking_id);
CREATE INDEX IF NOT EXISTS idx_qr_codes_is_active ON qr_codes(is_active);

-- Create RLS policies
ALTER TABLE qr_codes ENABLE ROW LEVEL SECURITY;

-- Policy for users to view their own QR codes
CREATE POLICY "Users can view their own QR codes" ON qr_codes
    FOR SELECT USING (
        booking_id IN (
            SELECT id FROM bookings WHERE user_id = auth.uid()
        )
    );

-- Policy for admins to view all QR codes
CREATE POLICY "Admins can view all QR codes" ON qr_codes
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM profiles 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Policy for admins to insert QR codes
CREATE POLICY "Admins can insert QR codes" ON qr_codes
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM profiles 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Policy for admins to update QR codes
CREATE POLICY "Admins can update QR codes" ON qr_codes
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM profiles 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Function to automatically create QR code when booking is confirmed
CREATE OR REPLACE FUNCTION create_qr_code_for_booking()
RETURNS TRIGGER AS $$
BEGIN
    -- Only create QR code when booking status changes to 'confirmed'
    IF NEW.status = 'confirmed' AND (OLD.status IS NULL OR OLD.status != 'confirmed') THEN
        INSERT INTO qr_codes (booking_id, qr_code, expires_at)
        VALUES (
            NEW.id,
            'QR' || substr(md5(random()::text), 1, 8),
            NOW() + INTERVAL '30 days'
        );
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger to automatically create QR code
CREATE TRIGGER trigger_create_qr_code
    AFTER INSERT OR UPDATE ON bookings
    FOR EACH ROW
    EXECUTE FUNCTION create_qr_code_for_booking();

-- Function to get QR code with booking details
CREATE OR REPLACE FUNCTION get_qr_code_with_details(qr_code_param TEXT)
RETURNS TABLE (
    id UUID,
    booking_id UUID,
    qr_code TEXT,
    is_active BOOLEAN,
    created_at TIMESTAMP WITH TIME ZONE,
    expires_at TIMESTAMP WITH TIME ZONE,
    booking_status TEXT,
    field_name TEXT,
    user_name TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        qc.id,
        qc.booking_id,
        qc.qr_code,
        qc.is_active,
        qc.created_at,
        qc.expires_at,
        b.status as booking_status,
        f.name as field_name,
        p.name as user_name
    FROM qr_codes qc
    LEFT JOIN bookings b ON qc.booking_id = b.id
    LEFT JOIN fields f ON b.field_id = f.id
    LEFT JOIN profiles p ON b.user_id = p.id
    WHERE qc.qr_code = qr_code_param
    AND qc.is_active = true;
END;
$$ LANGUAGE plpgsql; 