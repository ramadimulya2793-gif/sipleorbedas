-- Migration script to add necessary columns for VIP override feature in bookings table

ALTER TABLE bookings
ADD COLUMN IF NOT EXISTS priority_level INTEGER DEFAULT 1; -- 1=user, 2=leader, 3=admin

ALTER TABLE bookings
ADD COLUMN IF NOT EXISTS cancelled_by VARCHAR(255);

ALTER TABLE bookings
ADD COLUMN IF NOT EXISTS cancelled_reason TEXT;

ALTER TABLE bookings
ADD COLUMN IF NOT EXISTS cancelled_at TIMESTAMP;

-- Create notifications table if not exists for user notifications
CREATE TABLE IF NOT EXISTS notifications (
  id SERIAL PRIMARY KEY,
  user_id VARCHAR(255) NOT NULL,
  title VARCHAR(255) NOT NULL,
  message TEXT NOT NULL,
  type VARCHAR(50),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  is_read BOOLEAN DEFAULT FALSE
);
