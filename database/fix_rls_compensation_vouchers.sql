-- Fix RLS Policies for compensation_vouchers table
-- This script should be run in Supabase SQL Editor

-- Step 1: Enable RLS if not already enabled
ALTER TABLE compensation_vouchers ENABLE ROW LEVEL SECURITY;

-- Step 2: Drop existing policies (if any)
DROP POLICY IF EXISTS "Allow admin to manage vouchers" ON compensation_vouchers;
DROP POLICY IF EXISTS "Users can view own vouchers" ON compensation_vouchers;
DROP POLICY IF EXISTS "Allow service role" ON compensation_vouchers;

-- Step 3: Create new policies

-- Policy 1: Allow admin users to manage all vouchers
CREATE POLICY "Allow admin to manage vouchers" ON compensation_vouchers
FOR ALL USING (
  auth.uid() IN (SELECT id FROM profiles WHERE role = 'admin')
);

-- Policy 2: Allow users to view their own vouchers
CREATE POLICY "Users can view own vouchers" ON compensation_vouchers
FOR SELECT USING (auth.uid() = user_id);

-- Policy 3: Allow service role (for Edge Functions)
CREATE POLICY "Allow service role" ON compensation_vouchers
FOR ALL USING (auth.jwt() ->> 'role' = 'service_role');

-- Policy 4: Allow authenticated users to create vouchers (temporary for testing)
CREATE POLICY "Allow authenticated users to create vouchers" ON compensation_vouchers
FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

-- Step 4: Grant necessary permissions
GRANT ALL ON compensation_vouchers TO authenticated;
GRANT SELECT ON compensation_vouchers TO anon;

-- Step 5: Add created_by column if not exists
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'compensation_vouchers' 
    AND column_name = 'created_by'
  ) THEN
    ALTER TABLE compensation_vouchers ADD COLUMN created_by UUID REFERENCES auth.users(id);
  END IF;
END $$;

-- Step 6: Add status column if not exists
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'compensation_vouchers' 
    AND column_name = 'status'
  ) THEN
    ALTER TABLE compensation_vouchers ADD COLUMN status VARCHAR(20) DEFAULT 'active';
  END IF;
END $$;

-- Step 7: Create index for better performance
CREATE INDEX IF NOT EXISTS idx_compensation_vouchers_user_id ON compensation_vouchers(user_id);
CREATE INDEX IF NOT EXISTS idx_compensation_vouchers_code ON compensation_vouchers(code);
CREATE INDEX IF NOT EXISTS idx_compensation_vouchers_status ON compensation_vouchers(status);

-- Step 8: Update existing records if needed
UPDATE compensation_vouchers SET status = 'active' WHERE status IS NULL;

-- Step 9: Test the policies
-- This should work for admin users:
-- INSERT INTO compensation_vouchers (user_id, booking_id_override, code, description, expires_at) 
-- VALUES ('user-id-here', 'booking-id-here', 'TEST-CODE', 'Test voucher', NOW() + INTERVAL '30 days');

-- This should work for viewing own vouchers:
-- SELECT * FROM compensation_vouchers WHERE user_id = auth.uid();
