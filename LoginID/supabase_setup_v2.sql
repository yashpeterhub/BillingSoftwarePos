-- =====================================================================
-- 👑 SHRINGAR MANDIR POS - CONSOLIDATED DATABASE SETUP (V2)
-- =====================================================================
-- Copy and run this script in your Supabase SQL Editor (Dashboard > SQL Editor > New Query)
-- to instantly configure your entire secure multi-tenant and clerk approval database!

-- 1. Safely add Employee & Role columns to the Clients table
ALTER TABLE public.clients ADD COLUMN IF NOT EXISTS role TEXT DEFAULT 'owner';
ALTER TABLE public.clients ADD COLUMN IF NOT EXISTS employee_id TEXT;
ALTER TABLE public.clients ADD COLUMN IF NOT EXISTS owner_email TEXT;
ALTER TABLE public.clients ADD COLUMN IF NOT EXISTS owner_id UUID REFERENCES public.clients(id) ON DELETE SET NULL;
ALTER TABLE public.clients ADD COLUMN IF NOT EXISTS status TEXT DEFAULT 'approved';

-- 1b. Update Row-Level Security on the Clients table so Owners can see their Clerks!
-- Without this, the database security blocks the owner from seeing new registrations in the Live Approvals list.
DROP POLICY IF EXISTS "Allow clients to select their own profile" ON public.clients;
DROP POLICY IF EXISTS "Allow owners to view their employees" ON public.clients;

CREATE POLICY "Allow owners to view their employees" 
ON public.clients FOR SELECT 
USING (
    auth.uid() = id 
    OR auth.uid() = owner_id 
    OR LOWER(auth.jwt()->>'email') = LOWER(owner_email)
);

-- 1c. Update Row-Level Security on the Clients table so Owners can APPROVE their Clerks!
-- Without this, the database blocks the owner from updating the clerk's status to 'approved'.
DROP POLICY IF EXISTS "Allow clients to update their own profile" ON public.clients;
DROP POLICY IF EXISTS "Allow owners to update their employees" ON public.clients;

CREATE POLICY "Allow owners to update their employees" 
ON public.clients FOR UPDATE 
USING (
    auth.uid() = id 
    OR auth.uid() = owner_id 
    OR LOWER(auth.jwt()->>'email') = LOWER(owner_email)
);

-- 2. Create the Employee Key Pre-Authorization table
CREATE TABLE IF NOT EXISTS public.employees (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    owner_id UUID REFERENCES public.clients(id) ON DELETE CASCADE NOT NULL,
    employee_id TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Safely drop the NOT NULL constraint on "name" if the employees table was previously created with it.
-- This ensures the key generator functions seamlessly since names are handled later during registration!
DO $$ 
BEGIN 
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='employees' AND column_name='name') THEN
        ALTER TABLE public.employees ALTER COLUMN name DROP NOT NULL;
    END IF;
END $$;

-- Enable RLS on employees pre-authorization registry
ALTER TABLE public.employees ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Owners can manage their employees" ON public.employees;
CREATE POLICY "Owners can manage their employees" 
ON public.employees FOR ALL 
USING (auth.uid() = owner_id);

DROP POLICY IF EXISTS "Allow anyone to query employee match during registration" ON public.employees;
CREATE POLICY "Allow anyone to query employee match during registration" 
ON public.employees FOR SELECT 
USING (true);

-- 3. Dedicated BEFORE INSERT trigger on auth.users to auto-confirm employee emails
-- This is executed before the user is written to auth.users, ensuring 100% reliable bypass of OTP locks!
CREATE OR REPLACE FUNCTION public.auto_confirm_employee_email()
RETURNS TRIGGER AS $$
BEGIN
    -- If the raw_user_meta_data role is employee, mark the email as confirmed instantly
    IF (NEW.raw_user_meta_data->>'role') = 'employee' THEN
        NEW.email_confirmed_at = NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_before_insert ON auth.users;
CREATE TRIGGER on_auth_user_before_insert
    BEFORE INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION public.auto_confirm_employee_email();

-- 3b. Upgrade the Auth User Trigger to handle Clerk mappings & Initial Pending States automatically
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    v_role TEXT;
    v_employee_id TEXT;
    v_owner_email TEXT;
    v_owner_id UUID;
    v_status TEXT;
BEGIN
    -- Parse parameters from metadata
    v_role := COALESCE(new.raw_user_meta_data->>'role', 'owner');
    v_employee_id := new.raw_user_meta_data->>'employee_id';
    v_owner_email := new.raw_user_meta_data->>'owner_email';
    
    -- Assign starting status
    IF v_role = 'employee' THEN
        v_status := 'pending';
    ELSE
        v_status := 'approved';
    END IF;

    -- Lookup Owner ID based on email reference
    IF v_role = 'employee' AND v_owner_email IS NOT NULL THEN
        SELECT id INTO v_owner_id FROM public.clients WHERE LOWER(email) = LOWER(TRIM(v_owner_email)) LIMIT 1;
    END IF;

    -- Insert profile entry securely
    INSERT INTO public.clients (id, name, phone, email, role, employee_id, owner_email, owner_id, status)
    VALUES (
        new.id,
        COALESCE(new.raw_user_meta_data->>'name', 'New User'),
        COALESCE(new.raw_user_meta_data->>'phone', ''),
        new.email,
        v_role,
        v_employee_id,
        v_owner_email,
        v_owner_id,
        v_status
    )
    ON CONFLICT (id) DO UPDATE
    SET name = EXCLUDED.name,
        phone = EXCLUDED.phone,
        role = EXCLUDED.role,
        employee_id = EXCLUDED.employee_id,
        owner_email = EXCLUDED.owner_email,
        owner_id = EXCLUDED.owner_id,
        status = EXCLUDED.status;
        
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Enable Row-Level Security on Products Partitioning
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can only select their own products" ON public.products;
CREATE POLICY "Users can only select their own products" 
ON public.products FOR SELECT 
USING (
  -- Owner can select their own products
  auth.uid() = user_id 
  OR 
  -- Salesman employee can select products belonging to their linked Owner
  user_id = (SELECT owner_id FROM public.clients WHERE id = auth.uid())
);

DROP POLICY IF EXISTS "Users can only insert their own products" ON public.products;
CREATE POLICY "Users can only insert their own products" 
ON public.products FOR INSERT 
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can only update their own products" ON public.products;
CREATE POLICY "Users can only update their own products" 
ON public.products FOR UPDATE 
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can only delete their own products" ON public.products;
CREATE POLICY "Users can only delete their own products" 
ON public.products FOR DELETE 
USING (auth.uid() = user_id);

-- 5. Enable Realtime updates for the clients table to support Live Approval notifications in the owner app!
-- (Commented out because "clients" is already a member of your publication from previous setup runs, which is perfect!)
-- ALTER PUBLICATION supabase_realtime ADD TABLE public.clients;

-- 6. Helper query to force-confirm any existing employee accounts currently locked out!
-- Run this in your SQL Editor to immediately fix and activate any previously registered clerk profiles:
UPDATE auth.users
SET email_confirmed_at = NOW()
WHERE id IN (
    SELECT id FROM public.clients WHERE role = 'employee'
);
