-- create_compensation_vouchers_table.sql

CREATE TABLE public.compensation_vouchers (
    id BIGINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    user_id UUID NOT NULL REFERENCES public.profiles(id),
    booking_id_override UUID NOT NULL REFERENCES public.bookings(id), -- Changed from BIGINT to UUID
    code TEXT NOT NULL UNIQUE,
    description TEXT,
    is_used BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT fk_user FOREIGN KEY (user_id) REFERENCES public.profiles(id),
    CONSTRAINT fk_booking_override FOREIGN KEY (booking_id_override) REFERENCES public.bookings(id)
);

-- RLS Policies for compensation_vouchers
ALTER TABLE public.compensation_vouchers ENABLE ROW LEVEL SECURITY;

-- Admin can do everything
CREATE POLICY "Admin full access"
ON public.compensation_vouchers
FOR ALL
TO service_role
USING (true);

-- Users can view their own vouchers
CREATE POLICY "Users can view their own vouchers"
ON public.compensation_vouchers
FOR SELECT
TO authenticated
USING (auth.uid() = user_id);

-- Grant permissions to the authenticated role
GRANT SELECT, INSERT, UPDATE, DELETE ON public.compensation_vouchers TO authenticated;
GRANT USAGE, SELECT ON SEQUENCE compensation_vouchers_id_seq TO authenticated;