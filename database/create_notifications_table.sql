-- Script untuk membuat tabel notifications baru dengan constraint type yang jelas

CREATE TABLE public.notifications_new (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id uuid NOT NULL,
    title varchar NOT NULL,
    message text NOT NULL,
    type varchar NOT NULL CHECK (type IN ('info', 'warning', 'success', 'cancelled')),
    is_read boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);

-- Index untuk user_id agar query lebih cepat
CREATE INDEX idx_notifications_user_id ON public.notifications_new(user_id);

-- Contoh insert data
INSERT INTO public.notifications_new (user_id, title, message, type)
VALUES
('00000000-0000-0000-0000-000000000000', 'Test Notifikasi', 'Ini adalah notifikasi test', 'info');
