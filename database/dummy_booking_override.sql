-- Dummy data for testing VIP override feature with adjusted column names

INSERT INTO bookings (field_id, user_id, booking_date, time, total_price, status, created_at)
VALUES
(1, 'user_biasa_1', '2024-07-01', '10:00', 100000, 'confirmed', NOW()),
(2, 'user_biasa_2', '2024-07-01', '11:00', 150000, 'confirmed', NOW()),
(3, 'user_biasa_3', '2024-07-02', '09:00', 90000, 'confirmed', NOW());

-- Insert a VIP booking with higher priority for override testing
INSERT INTO bookings (field_id, user_id, booking_date, time, total_price, status, created_at)
VALUES
(1, 'pimpinan_1', '2024-07-01', '10:00', 0, 'pending', NOW());
