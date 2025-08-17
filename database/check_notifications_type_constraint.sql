-- Query untuk melihat constraint check pada kolom "type" di tabel "notifications"
SELECT conname, pg_get_constraintdef(oid) AS constraint_definition
FROM pg_constraint
WHERE conrelid = 'notifications'::regclass
  AND contype = 'c';

-- Query untuk melihat nilai valid yang diizinkan oleh constraint (jika berupa check constraint dengan enum-like)
-- Anda bisa menjalankan query ini di SQL editor Supabase untuk mendapatkan daftar nilai valid
