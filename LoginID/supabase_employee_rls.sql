-- =====================================================================
-- 👥 SHRINGAR MANDIR POS - SECURE MULTI-TENANT EMPLOYEE RLS UPGRADES
-- =====================================================================
-- Paste this script into your Supabase SQL Editor and click "Run".
-- This upgrades the clients database to secure salesman-owner partitions!

-- 1. Safely add employee columns to the clients profile table
ALTER TABLE public.clients ADD COLUMN IF NOT EXISTS role TEXT DEFAULT 'owner';
ALTER TABLE public.clients ADD COLUMN IF NOT EXISTS employee_id TEXT;
ALTER TABLE public.clients ADD COLUMN IF NOT EXISTS owner_email TEXT;
ALTER TABLE public.clients ADD COLUMN IF NOT EXISTS owner_id UUID REFERENCES public.clients(id) ON DELETE SET NULL;

-- 2. Upgrade the automatic trigger to parse metadata and link owner_id
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    v_role TEXT;
    v_employee_id TEXT;
    v_owner_email TEXT;
    v_owner_id UUID;
BEGIN
    v_role := COALESCE(new.raw_user_meta_data->>'role', 'owner');
    v_employee_id := new.raw_user_meta_data->>'employee_id';
    v_owner_email := new.raw_user_meta_data->>'owner_email';
    
    -- Parse owner_id by email lookup if user registers as an employee
    IF v_role = 'employee' AND v_owner_email IS NOT NULL THEN
        SELECT id INTO v_owner_id FROM public.clients WHERE LOWER(email) = LOWER(TRIM(v_owner_email)) LIMIT 1;
    END IF;

    INSERT INTO public.clients (id, name, phone, email, role, employee_id, owner_email, owner_id)
    VALUES (
        new.id,
        COALESCE(new.raw_user_meta_data->>'name', 'New User'),
        COALESCE(new.raw_user_meta_data->>'phone', ''),
        new.email,
        v_role,
        v_employee_id,
        v_owner_email,
        v_owner_id
    )
    ON CONFLICT (id) DO UPDATE
    SET name = EXCLUDED.name,
        phone = EXCLUDED.phone,
        role = EXCLUDED.role,
        employee_id = EXCLUDED.employee_id,
        owner_email = EXCLUDED.owner_email,
        owner_id = EXCLUDED.owner_id;
        
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Upgrade Row-Level Security on products table for read access
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can only select their own products" ON public.products;
CREATE POLICY "Users can only select their own products" 
ON public.products FOR SELECT 
USING (
  -- Owner has full select access
  auth.uid() = user_id 
  OR 
  -- Employee has select access to their referenced owner's products
  user_id = (SELECT owner_id FROM public.clients WHERE id = auth.uid())
);
