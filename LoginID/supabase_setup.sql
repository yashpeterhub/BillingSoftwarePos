-- =====================================================================
-- 🛒 SHRINGAR MANDIR POS SYSTEM - CLIENT REGISTRATION DATABASE SETUP
-- =====================================================================
-- Paste this script into your Supabase SQL Editor (Dashboard > SQL Editor > New Query)
-- and click "Run" to create the tables, RLS policies, and sync triggers.

-- 1. Create the 'clients' table
CREATE TABLE IF NOT EXISTS public.clients (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    name TEXT NOT NULL,
    phone TEXT,
    email TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 2. Enable Row-Level Security (RLS) for security best practices
ALTER TABLE public.clients ENABLE ROW LEVEL SECURITY;

-- 3. Create Row-Level Security Policies
-- Policy A: Allow users to view only their own client profile
CREATE POLICY "Allow clients to select their own profile" 
ON public.clients
FOR SELECT 
USING (auth.uid() = id);

-- Policy B: Allow users to update only their own client profile
CREATE POLICY "Allow clients to update their own profile" 
ON public.clients
FOR UPDATE 
USING (auth.uid() = id);

-- Policy C: Allow insert access so new client registration succeeds
CREATE POLICY "Allow insert access for new client registrations" 
ON public.clients
FOR INSERT 
WITH CHECK (true);

-- 4. Set up an automatic trigger to sync Supabase Auth users to public.clients
-- This ensures that whenever a new user signs up in the app, their Name, 
-- Contact Number (phone), and Email are automatically written to public.clients!
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.clients (id, name, phone, email)
    VALUES (
        new.id,
        COALESCE(new.raw_user_meta_data->>'name', 'New Client'),
        COALESCE(new.raw_user_meta_data->>'phone', ''),
        new.email
    )
    ON CONFLICT (id) DO UPDATE
    SET name = EXCLUDED.name,
        phone = EXCLUDED.phone;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 5. Attach the trigger to the auth.users table
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW 
    EXECUTE FUNCTION public.handle_new_user();
